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


class NewerOrders(unittest.TestCase):
    """Aircraft, transport and construction orders reach the model's schema, prompt and reply handling."""

    def test_schema_offers_all_fourteen_order_types_with_every_field_required(self):
        item = helper.SCHEMA["properties"]["orders"]["items"]
        for kind in ("return_to_base", "land", "board", "unload", "build_structure"):
            self.assertIn(kind, item["properties"]["type"]["enum"])
        self.assertEqual(len(helper.ORDER_TYPES), 14)
        self.assertEqual(sorted(item["required"]), sorted(k for k in item["properties"]))  # strict schemas need every field
        for key in ("carrier", "kind", "rejoin", "price"):
            self.assertIn(key, item["properties"])

    def test_legal_summary_lists_carriers_bulldozers_and_structures(self):
        actions = {"orders": [
            {"type": "board", "units": ["E-1"], "carriers": ["E-9"]},
            {"type": "unload", "units": ["E-9"]},
            {"type": "return_to_base", "units": ["E-9"], "targets": []},
            {"type": "build_structure", "units": ["E-4"], "targets": [], "structures": [{"kind": "steel_mill", "cost": {"gold": 250.0}, "seconds": 45.0}]},
        ], "unavailable": [{"type": "build_structure", "kind": "helo_factory", "reason": "Needs Steel Mill"}]}
        out = helper.legal_summary(actions)
        self.assertEqual(out["board"], {"infantry": ["E-1"], "carriers": ["E-9"]})
        self.assertEqual(out["unload"], {"units": ["E-9"]})
        self.assertEqual(out["return_to_base"], {"units": ["E-9"]})
        self.assertEqual(out["build_structure"], {"bulldozers": ["E-4"], "structures": {"steel_mill": 250.0}})
        self.assertIn("build_structure: Needs Steel Mill", out["unavailable"])

    def test_observation_shows_aircraft_cargo_and_construction(self):
        unit = {"id": "E-9", "product": "chinook", "kind": "large_drone", "role": "combat", "position": [1.0, 2.0], "hp": 50.0,
                "max_hp": 100.0, "aircraft": True, "helicopter": True, "landed": True, "capacity": 24, "cargo_load": 12, "ammo": {}}
        economy = {"gold": 300.0, "baseline_per_second": 0.25, "stockpiles": {}, "catalogue": [], "deposits": [], "trade": {},
                   "buildings": [{"id": "R-1", "kind": "steel_mill", "hp": 400.0, "max_hp": 400.0, "queue": [], "build_remaining": 20.0}],
                   "structures": [{"kind": "refinery", "cost": 250.0, "seconds": 45.0, "error": ""},
                                  {"kind": "helo_factory", "cost": 600.0, "seconds": 60.0, "error": "Needs Steel Mill"}]}
        observation = {"time": 1.0, "side": "red", "home": [0.0, 0.0], "own": {"units": [unit], "economy": economy, "sites": []},
                       "contacts": [], "reports": [], "objectives": [{"id": "enemy_base", "position": [9.0, 9.0]}]}
        out = helper.compact(observation, {"decision": 1})
        self.assertEqual((out["units"][0]["aircraft"], out["units"][0]["landed"], out["units"][0]["carrying"]), ("helicopter", True, "12/24"))
        self.assertEqual(out["economy"]["buildings"][0]["under_construction_s"], 20)
        self.assertEqual(out["economy"]["can_construct"], {"refinery": 250})
        self.assertEqual(out["economy"]["cannot_construct"], {"helo_factory": "Needs Steel Mill"})

    def test_reply_drops_unused_null_fields(self):
        order = helper._order("board", units=["E-1"], carrier="E-9")
        self.assertEqual({k: v for k, v in order.items() if v is not None}, {"type": "board", "units": ["E-1"], "carrier": "E-9"})


if __name__ == "__main__":
    unittest.main()
