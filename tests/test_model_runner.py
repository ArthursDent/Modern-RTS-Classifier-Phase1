"""Offline unit tests for tools/model_runner/run.py (group scheduling, Fronts Red/Blue, BudgetLedger)."""
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import threading
import time
import unittest
from unittest import mock

RUNNER_PATH = Path(__file__).resolve().parents[1] / "tools/model_runner/run.py"
spec = importlib.util.spec_from_file_location("model_runner", RUNNER_PATH)
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class ModelRunnerTests(unittest.TestCase):
    def test_budget_ledger_enforces_model_stage_and_total_caps_across_reloads(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "budget-ledger.json"
            budget = {
                "total_max_cost_usd": 10.0,
                "stage_max_cost_usd": {"pilot": 3.0, "main": 7.0},
                "per_model_max_cost_usd": {"openai/gpt-oss-20b": 2.0, "deepseek/deepseek-v4.1-flash-1017": 8.0},
            }
            ledger = runner.BudgetLedger(path, budget)
            ledger.check_can_launch("openai/gpt-oss-20b", "pilot")
            ledger.record("m1", "openai/gpt-oss-20b", "pilot", 2.0)

            # Reload from disk and verify persistence + model cap block
            reloaded = runner.BudgetLedger(path, budget)
            with self.assertRaisesRegex(ValueError, "Model .* budget cap reached"):
                reloaded.check_can_launch("openai/gpt-oss-20b", "pilot")

            # Another model still allowed in pilot until stage cap hit
            reloaded.check_can_launch("deepseek/deepseek-v4.1-flash-1017", "pilot")
            reloaded.record("m2", "deepseek/deepseek-v4.1-flash-1017", "pilot", 1.0)
            with self.assertRaisesRegex(ValueError, "Stage 'pilot' budget cap reached"):
                reloaded.check_can_launch("deepseek/deepseek-v4.1-flash-1017", "pilot")

            # Main stage still allowed until total cap hit
            reloaded.check_can_launch("deepseek/deepseek-v4.1-flash-1017", "main")
            reloaded.record("m3", "deepseek/deepseek-v4.1-flash-1017", "main", 7.0)
            with self.assertRaisesRegex(ValueError, "Total budget cap reached"):
                reloaded.check_can_launch("deepseek/deepseek-v4.1-flash-1017", "main")

    def test_group_plan_expands_all_maps_both_sides_starts_and_playbook(self):
        plan = {
            "name": "v2-smoke",
            "models": ["openai/gpt-oss-20b", "deepseek/deepseek-v4.1-flash-1017"],
            "model_sides": ["blue", "red"],
            "groups": [
                {"group": "pilot-F-01", "map": "fronts", "partition": "pilot", "playbook": False,
                 "start": "start_2", "opponent": "armor", "difficulty": "medium", "seed": 4390, "time_limit_s": 300},
                {"group": "F-01", "map": "fronts", "partition": "train", "playbook": True,
                 "start": "start_4", "opponent": "drone_raid", "difficulty": "hard", "seed": 4301, "time_limit_s": 1800},
            ],
        }
        all_cells = list(runner.cells(plan))
        self.assertEqual(len(all_cells), 8)
        pilot_cells = list(runner.cells(plan, stage="pilot"))
        main_cells = list(runner.cells(plan, stage="main"))
        self.assertEqual(len(pilot_cells), 4)
        self.assertEqual(len(main_cells), 4)
        # Fronts includes both blue and red sides
        self.assertEqual({c["model_side"] for c in pilot_cells}, {"blue", "red"})
        self.assertEqual({c["playbook"] for c in pilot_cells}, {False})
        self.assertEqual({c["playbook"] for c in main_cells}, {True})
        self.assertEqual({c["time_limit_s"] for c in main_cells}, {1800.0})
        self.assertEqual(len({c["match_id"] for c in all_cells}), 8)

    def test_run_cells_parallel_jobs_is_thread_safe_and_enforces_caps(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            budget = {
                "total_max_cost_usd": 10.0,
                "stage_max_cost_usd": {"pilot": 10.0},
                "per_model_max_cost_usd": {"openai/gpt-oss-20b": 10.0},
            }
            ledger = runner.BudgetLedger(folder / "budget-ledger.json", budget)
            todo = [
                {"match_id": f"par-test-{i}", "model": "openai/gpt-oss-20b", "stage": "pilot"}
                for i in range(6)
            ]
            active = 0
            peak = 0
            lock = threading.Lock()

            def fake_play(plan, cell, helpers, f, frozen, paid=False):
                nonlocal active, peak
                with lock:
                    active += 1
                    peak = max(peak, active)
                time.sleep(0.05)
                with lock:
                    active -= 1
                return {"match_id": cell["match_id"], "result": "timeout", "decisions": {"blue": 3, "red": 3}, "model_spent": 0.25}

            with mock.patch.object(runner, "play", side_effect=fake_play):
                failed, stop_errors = runner.run_cells({}, todo, {}, folder, {"sha256": "abc"}, ledger, paid=True, jobs=3)

            self.assertEqual(failed, 0)
            self.assertEqual(stop_errors, [])
            self.assertGreaterEqual(peak, 2)
            rows = [json.loads(line) for line in (folder / "results.jsonl").read_text(encoding="utf-8").splitlines()]
            self.assertEqual(len(rows), 6)
            self.assertEqual(len({r["match_id"] for r in rows}), 6)
            self.assertAlmostEqual(ledger.data["total_spent_usd"], 1.50, places=4)

            # Verify cap stops subsequent launches cleanly
            tight_ledger = runner.BudgetLedger(folder / "tight-ledger.json", {
                "total_max_cost_usd": 0.20,
                "stage_max_cost_usd": {"pilot": 0.20},
                "per_model_max_cost_usd": {"openai/gpt-oss-20b": 0.20},
            })
            tight_ledger.record("pre", "openai/gpt-oss-20b", "pilot", 0.20)
            with mock.patch.object(runner, "play", side_effect=fake_play) as patched:
                failed2, stop_errors2 = runner.run_cells({}, todo[:2], {}, folder, {"sha256": "abc"}, tight_ledger, paid=True, jobs=2)
            self.assertGreaterEqual(failed2, 1)
            self.assertTrue(stop_errors2)
            self.assertEqual(patched.call_count, 0)


if __name__ == "__main__":
    unittest.main()
