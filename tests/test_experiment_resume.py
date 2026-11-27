"""Reruns preserve damaged research recordings and skip healthy matches."""
import importlib.util
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("experiment", Path(__file__).resolve().parents[1] / "tools/experiments/run_experiment.py")
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class ResumeTests(unittest.TestCase):
    def test_prompt_rules_use_exact_overridden_duration(self):
        self.assertIn("after 20 seconds", runner.rules_text({"time_limit_s":20,"decision_interval_s":10}, "blue"))

    def test_collection_fingerprint_changes_with_source_and_preserves_plan(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"campaign").mkdir()
            script = root/"campaign/rules.gd"
            script.write_text("first rules")
            plan = {"mission": "same mission"}
            with patch.object(runner, "ROOT", root):
                before = runner.collection_manifest(plan, "test-revision")
                script.write_text("changed rules")
                after = runner.collection_manifest(plan, "test-revision")
            self.assertEqual(before["plan"], plan)
            self.assertNotEqual(before["sha256"], after["sha256"])
            self.assertIn("campaign/rules.gd", before["source_sha256"])

    def test_rerun_archives_originals_and_appends_replacement(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            plan = {"name": "sample", "models": ["test/model"], "conditions": ["advanced"],
                    "model_sides": ["blue", "red"], "repetitions": 1, "seed_base": 100,
                    "time_limit_s": 1500, "decision_interval_s": 10, "mission": "test",
                    "opponent": {"personality": "aggressive"}}
            plan_path = root / "plan.json"
            plan_path.write_text(json.dumps(plan))
            runs = runner.runs_of(plan)
            rows = [dict(run, result="timeout", decisions={"blue": 10, "red": 10},
                         model_errors=8 if run["model_side"] == "blue" else 0) for run in runs]
            results = root / "results.jsonl"
            original = "".join(json.dumps(row) + "\n" for row in rows)
            results.write_text(original)
            recording = root / "data/matches" / runs[0]["match_id"]
            recording.mkdir(parents=True)
            (recording / "decisions.jsonl").write_text("original\n")
            def execute(*args, **kwargs):
                (recording / "decisions.jsonl").write_text("replacement\n")
                return SimpleNamespace(stdout='RESULT_JSON {"result":"timeout","model_errors":0}\n', stderr="", returncode=0)
            with patch.object(runner, "ROOT", root), patch.object(runner, "godot_path", return_value="godot"), \
                 patch.object(runner, "git_revision", return_value="test"), \
                 patch.object(runner, "start_helpers", return_value=({"test/model": {"port": 8771, "info": {}}}, [])), \
                 patch.object(runner.subprocess, "run", side_effect=execute) as run, \
                 patch.object(runner.sys, "argv", ["runner", str(plan_path), "--paid", "--rerun-errors-over", "0.2"]):
                runner.main()
            self.assertEqual(run.call_count, 1)
            archived = next((root / "reruns").iterdir())
            self.assertEqual((archived / "results.jsonl").read_text(), original)
            self.assertEqual((archived / runs[0]["match_id"] / "decisions.jsonl").read_text(), "original\n")
            self.assertEqual(len(results.read_text().splitlines()), 3)


if __name__ == "__main__":
    unittest.main()
