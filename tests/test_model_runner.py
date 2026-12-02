"""Offline unit tests for tools/model_runner/run.py (group scheduling, Fronts Red/Blue, BudgetLedger)."""
import importlib.util
from pathlib import Path
import sys
import tempfile
import unittest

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


if __name__ == "__main__":
    unittest.main()
