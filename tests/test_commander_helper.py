"""Provider pinning for comparisons. No network calls or real credentials."""
import importlib.util
import os
import tempfile
import threading
import urllib.error
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "commander_helper", Path(__file__).resolve().parents[1] / "tools/commander_helper/helper.py")
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)


class ProviderSelection(unittest.TestCase):
    def test_pinned_openrouter_does_not_fall_back_to_anthropic(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            commander = helper.Commander()
            self.assertEqual([b.name for b in commander.backends], ["openrouter"])
            with patch.object(commander.backends[0], "ask", side_effect=helper.CreditsExhausted("empty")):
                with self.assertRaises(helper.ProviderError):
                    commander._ask("system", "user")

    def test_pinned_anthropic_ignores_openrouter_key(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "anthropic",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            self.assertEqual(helper.Commander().backends, ["anthropic"])

    def test_missing_selected_key_does_not_use_other_provider(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            with self.assertRaises(helper.ProviderError):
                helper.Commander().backend()

    def test_mock_ignores_real_provider_keys(self):
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "mock",
                                   "OPENROUTER_API_KEY": "fake", "ANTHROPIC_API_KEY": "fake"}, clear=True):
            self.assertEqual(helper.Commander().backend().name, "mock")


class BudgetTests(unittest.TestCase):
    def test_reservation_prevents_overshoot_before_send(self):
        budget = helper.RequestBudget("0.10", 10)
        budget.reserve("0.06")
        with self.assertRaises(helper.BudgetLimit):
            budget.reserve("0.06")
        self.assertEqual(budget.describe()["attempts"], 1)
        self.assertAlmostEqual(budget.describe()["charged"], 0.06)

    def test_actual_cost_releases_unused_reservation_and_caps_attempts(self):
        budget = helper.RequestBudget("0.10", 2)
        held = budget.reserve("0.06")
        budget.settle(held, "0.01")
        budget.reserve("0.06")
        with self.assertRaises(helper.BudgetLimit):
            budget.reserve(0)
        self.assertAlmostEqual(budget.describe()["charged"], 0.07)

    def test_missing_cost_and_restart_keep_reservation(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "budget.json"
            budget = helper.RequestBudget("0.10", 5, path)
            held = budget.reserve("0.06")
            self.assertEqual(budget.settle(held, None), (0.06, True))
            restored = helper.RequestBudget("0.10", 5, path)
            with self.assertRaises(helper.BudgetLimit):
                restored.reserve("0.06")
            with self.assertRaises(ValueError):
                helper.RequestBudget("0.20", 5, path)

    def test_concurrent_requests_cannot_spend_same_allowance(self):
        budget = helper.RequestBudget("0.10", 5)
        accepted = []
        def reserve():
            try:
                budget.reserve("0.06")
                accepted.append(True)
            except helper.BudgetLimit:
                pass
        threads = [threading.Thread(target=reserve) for _ in range(2)]
        for thread in threads: thread.start()
        for thread in threads: thread.join()
        self.assertEqual(len(accepted), 1)

    def test_unexpected_price_stops_further_requests(self):
        budget = helper.RequestBudget("1", 5)
        held = budget.reserve("0.06")
        budget.settle(held, "0.07")
        with self.assertRaises(helper.BudgetLimit):
            budget.reserve(0)

    def test_capped_http_failure_is_not_retried_or_refunded(self):
        limits = {"max_cost": 1, "max_calls": 5, "max_tokens": 4096,
                  "prices": {"prompt": "0.000001", "completion": "0.000005", "input_bound": "0.000001"}}
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter", "OPENROUTER_API_KEY": "fake"}, clear=True):
            commander = helper.Commander(limits)
            with patch.object(helper.urllib.request, "urlopen", side_effect=urllib.error.URLError("test offline")) as send:
                with self.assertRaises(helper.ProviderError):
                    commander._ask("rules", "observation")
                self.assertEqual(send.call_count, 1)
            self.assertGreater(commander.budget.describe()["charged"], 0)
            self.assertEqual(commander.budget.describe()["attempts"], 1)

    def test_prompt_limit_rejects_before_network(self):
        limits = {"max_cost": 1, "max_calls": 5, "max_prompt_bytes": 1,
                  "prices": {"prompt": "0.000001", "completion": "0.000005", "input_bound": "0.000001"}}
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter", "OPENROUTER_API_KEY": "fake"}, clear=True):
            commander = helper.Commander(limits)
            with patch.object(helper.urllib.request, "urlopen") as send:
                with self.assertRaises(helper.ProviderError):
                    commander._ask("rules", "observation")
                send.assert_not_called()


if __name__ == "__main__":
    unittest.main()
