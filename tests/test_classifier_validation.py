"""Offline unit & leakage-contract tests for validate_classifiers.py (pure numpy + PIL)."""
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import unittest

import numpy as np

TOOLS = Path(__file__).resolve().parents[1] / "tools/classifier_data"
sys.path.insert(0, str(TOOLS))

spec_c = importlib.util.spec_from_file_location("comparison", TOOLS / "prepare_comparison.py")
comparison = importlib.util.module_from_spec(spec_c)
spec_c.loader.exec_module(comparison)

spec_v = importlib.util.spec_from_file_location("validator", TOOLS / "validate_classifiers.py")
validator = importlib.util.module_from_spec(spec_v)
spec_v.loader.exec_module(validator)


def make_record(step, model, side="red", aggressive=True):
    """Build a valid synthetic decision record with distinct commander signatures."""
    if aggressive:
        orders = [
            {"type": "attack_objective", "units": ["U-1"], "target": "enemy_base", "route": "north", "priority": "armor"},
            {"type": "build_unit", "product": "technical"},
        ]
    else:
        orders = [
            {"type": "attack_objective", "units": ["U-1"], "target": "enemy_base", "route": "south", "priority": "infantry",
             "withdraw_at": 0.6},
            {"type": "trade", "action": "buy", "supplier": "steel", "quantity": 5},
        ]
    return {
        "side": side,
        "context": {"decision": step, "time": step * 10.0, "match_id": "must-never-leak"},
        "provider": {"model": model, "backend": "test"},
        "observation": {
            "home": [0.0, 0.0],
            "time": step * 10.0,
            "objectives": [{"id": "enemy_base", "position": [300.0, 0.0]}],
            "contacts": ["C-1"],
            "reports": [{"id": "C-1", "kind": "infantry", "type": "unit", "position": [180.0, 20.0],
                         "age": 5.0, "hp_fraction": 0.9}],
            "own": {
                "units": [{"id": "U-1", "product": "technical" if aggressive else "infantry",
                           "kind": "technical" if aggressive else "rifle",
                           "role": "combat", "position": [40.0 + step * 5.0, 0.0], "hp": 100.0, "max_hp": 100.0}],
                "economy": {"gold": 500.0 if aggressive else 1200.0, "baseline_per_second": 5.0, "buildings": []},
            },
        },
        "available_actions": {"orders": ["attack_objective", "build_unit", "trade"], "unavailable": []},
        "options": {"total": 4, "non_move": 2},
        "decision": {"orders": orders, "executions": [{"status": "accepted"}]},
        "annotation": "secret prose",
        "evaluation": {"hidden_enemy": [250.0, 10.0]},
    }


def write_match(root: Path, name: str, condition: str, seed: int, records, collection_sha="sha-v1"):
    folder = root / name
    folder.mkdir(parents=True, exist_ok=True)
    manifest = {
        "condition": condition,
        "seed": seed,
        "decision_seconds": 10,
        "collection": {"sha256": collection_sha},
    }
    comparison.dump(folder / "manifest.json", manifest)
    (folder / "decisions.jsonl").write_text("".join(json.dumps(r) + "\n" for r in records), encoding="utf-8")


class ClassifierValidationTests(unittest.TestCase):
    def test_end_to_end_four_models_group_disjoint_cv(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            matches = root / "matches"
            # 3 matched groups (seeds 1, 2, 3), each containing both classes
            match_ids = []
            for seed in (1, 2, 3):
                m_a = f"m-seed{seed}-a"
                m_b = f"m-seed{seed}-b"
                write_match(matches, m_a, "cond", seed, [make_record(i, "model/alpha", "red", True) for i in range(8)])
                write_match(matches, m_b, "cond", seed, [make_record(i, "model/beta", "blue", False) for i in range(8)])
                match_ids.extend([m_a, m_b])

            export_dir = root / "export"
            comparison.prepare(matches, match_ids, export_dir, window=3, stride=2)

            ds = validator.load_datasets([export_dir])
            self.assertTrue(ds["training_eligible"])
            self.assertFalse(ds["mixed_collections"])
            report = validator.run_validation(ds, max_folds=3, cnn_size=32, seed=7)

            self.assertTrue(report["audit"]["passed"])
            self.assertTrue(report["audit"]["cv_ready"])
            self.assertEqual(len(report["folds"]), 3)
            self.assertEqual(report["audit"]["checks"]["group_structure"]["groups"], 3)
            self.assertEqual(report["audit"]["checks"]["group_structure"]["runs"], 6)
            self.assertGreater(report["audit"]["checks"]["image_integrity"]["param_vs_image_only_differ"], 0)

            expected_models = {
                "0_majority_baseline",
                "1_logistic_regression",
                "2_structured_attention",
                "3_cnn_with_order_parameters",
                "4_cnn_image_only",
            }
            self.assertEqual(set(report["models"].keys()), expected_models)
            for name in ("1_logistic_regression", "2_structured_attention", "3_cnn_with_order_parameters", "4_cnn_image_only"):
                m = report["models"][name]
                self.assertEqual(m["window"]["n"], len(ds["windows"]))
                self.assertEqual(m["run"]["n"], 6)
                self.assertEqual(m["run"]["n_groups"], 3)
                self.assertGreaterEqual(m["window"]["balanced_accuracy"], 0.85, f"{name} failed on separable synthetic data")
                self.assertEqual(sum(sum(row) for row in m["window"]["confusion_matrix"]), len(ds["windows"]))

    def test_causal_attention_has_zero_future_leakage(self):
        rng = np.random.default_rng(123)
        X1 = rng.normal(size=(2, 5, 10))
        X2 = X1.copy()
        # Mutate future steps 3 and 4 strongly
        X2[:, 3:, :] += 50.0
        mask = np.ones((2, 5), dtype=np.float64)
        model = validator.CausalSelfAttentionClassifier(d_in=10, n_classes=2, d_model=16, seed=9)
        _, Z1, _ = model.forward_sequence(X1, mask)
        _, Z2, _ = model.forward_sequence(X2, mask)
        # Earlier steps 0, 1, 2 must be bit-for-bit identical
        np.testing.assert_allclose(Z1[:, :3, :], Z2[:, :3, :], atol=1e-12, rtol=0.0)
        # Future steps 3, 4 should differ
        self.assertGreater(float(np.max(np.abs(Z1[:, 3:, :] - Z2[:, 3:, :]))), 1e-3)

    def test_structured_encoder_is_entity_id_and_faction_invariant(self):
        rec1 = make_record(0, "model/alpha", "red", True)
        inp1 = {
            "observation": rec1["observation"],
            "available_actions": rec1["available_actions"],
            "context": {"time": 0.0, "decision": 0, "events": []},
            "options": rec1["options"],
            "orders": rec1["decision"]["orders"],
        }
        inp2 = json.loads(json.dumps(inp1))
        # Rename unit and contact IDs consistently everywhere
        inp2["observation"]["own"]["units"][0]["id"] = "RENAMED_UNIT_999"
        inp2["orders"][0]["units"] = ["RENAMED_UNIT_999"]
        inp2["observation"]["contacts"] = ["RENAMED_CONTACT_777"]
        inp2["observation"]["reports"][0]["id"] = "RENAMED_CONTACT_777"
        inp2["observation"]["side"] = "blue"  # faction label must be ignored

        enc = validator.StructuredEncoder().fit([inp1])
        v1 = enc.encode_step(inp1)
        v2 = enc.encode_step(inp2)
        np.testing.assert_allclose(v1, v2, atol=1e-12, rtol=0.0)

    def test_leakage_audit_detects_forbidden_keys_and_columns(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            matches = root / "matches"
            write_match(matches, "m1", "c", 1, [make_record(i, "model/a", "red", True) for i in range(4)])
            export_dir = root / "export"
            comparison.prepare(matches, ["m1"], export_dir, window=2, stride=1)

            # Inject forbidden key into one sample JSON
            first_sample = next((export_dir / "samples").glob("*.json"))
            data = json.loads(first_sample.read_text(encoding="utf-8"))
            data["annotation"] = "leaked prose"
            first_sample.write_text(json.dumps(data), encoding="utf-8")

            ds = validator.load_datasets([export_dir])
            audit = validator.audit_dataset(ds)
            self.assertFalse(audit["passed"])
            self.assertFalse(audit["checks"]["sample_json_leakage"]["passed"])

            # Inject forbidden column into baseline feature list
            ds["feature_columns"].append("rejected_share")
            audit2 = validator.audit_dataset(ds)
            self.assertFalse(audit2["checks"]["baseline_schema"]["passed"])

    def test_mixed_collections_require_explicit_opt_in(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            matches = root / "matches"
            write_match(matches, "m1", "", 1, [make_record(i, "model/a", "blue", True) for i in range(4)], "sha-1")
            write_match(matches, "m2", "", 2, [make_record(i, "model/a", "blue", True) for i in range(4)], "sha-1")
            write_match(matches, "m3", "", 3, [make_record(i, "model/b", "blue", False) for i in range(4)], "sha-2")
            write_match(matches, "m4", "", 4, [make_record(i, "model/b", "blue", False) for i in range(4)], "sha-2")

            exp1 = root / "exp1"
            exp2 = root / "exp2"
            comparison.prepare(matches, ["m1", "m2"], exp1, window=2, stride=1)
            comparison.prepare(matches, ["m3", "m4"], exp2, window=2, stride=1)

            with self.assertRaisesRegex(ValueError, "allow-mixed-collections"):
                validator.load_datasets([exp1, exp2], allow_mixed_collections=False)

            ds = validator.load_datasets([exp1, exp2], allow_mixed_collections=True)
            self.assertTrue(ds["mixed_collections"])
            self.assertFalse(ds["training_eligible"])
            report = validator.run_validation(ds, max_folds=2, cnn_size=32, seed=5)
            self.assertTrue(report["audit"]["passed"])
            self.assertEqual(len(report["folds"]), 2)
            # Every fold must have both classes in training
            for fold in validator.make_group_folds(ds["windows"], max_folds=2):
                tr_labels = {ds["windows"][i]["label"] for i in fold["train_indices"]}
                self.assertEqual(tr_labels, {"model/a", "model/b"})

    def test_train_only_scalers_do_not_depend_on_test_data(self):
        rng = np.random.default_rng(1)
        X_tr = rng.normal(0.0, 1.0, (20, 5))
        s1 = validator.StandardScaler().fit(X_tr)
        # Transforming extreme test values must not mutate fitted stats
        _ = s1.transform(np.full((10, 5), 1e6))
        np.testing.assert_allclose(s1.mean_, np.mean(X_tr, axis=0))

        imgs_tr = rng.uniform(0.0, 1.0, (4, 32, 32, 3)).astype(np.float32)
        cnn = validator.NumpyCNNExtractor(seed=3).fit_normalization(imgs_tr)
        mean_before = cnn.mean_.copy()
        _ = cnn.extract(np.full((2, 32, 32, 3), 100.0, dtype=np.float32))
        np.testing.assert_allclose(cnn.mean_, mean_before)


if __name__ == "__main__":
    unittest.main()
