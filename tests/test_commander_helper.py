"""Provider pinning for comparisons. No network calls or real credentials."""
import importlib.util
import io
import json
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
    def test_fallback_is_restricted_to_verified_hosts(self):
        backend = helper.OpenRouter("fake")
        backend.limits = {"provider": ["Parasail", "DeepInfra"]}
        routing = json.loads(backend.payload("s", "u"))["provider"]
        self.assertEqual(routing["order"], ["Parasail", "DeepInfra"])
        self.assertEqual(routing["only"], ["Parasail", "DeepInfra"])
        self.assertTrue(routing["allow_fallbacks"])
        backend.limits = {"provider": "Darkbloom"}
        self.assertFalse(json.loads(backend.payload("s", "u"))["provider"]["allow_fallbacks"])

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


class RateLimits(unittest.TestCase):
    def test_capped_429_waits_and_is_asked_again(self):
        limits = {"max_cost": 1, "max_calls": 5, "max_tokens": 4096,
                  "prices": {"prompt": "0.000001", "completion": "0.000005", "input_bound": "0.000001"}}
        limited = urllib.error.HTTPError("u", 429, "rate limited", {}, io.BytesIO(b'{"error":"rate-limited upstream"}'))
        body = json.dumps({"choices": [{"message": {"content": json.dumps({"orders": [], "annotation": "fine", "notes": ""})},
                                        "finish_reason": "stop"}], "provider": "DeepInfra", "usage": {"prompt_tokens": 1, "completion_tokens": 1, "cost": 0.0}})
        class Reply:
            def __enter__(self): return self
            def __exit__(self, *a): return False
            def read(self): return body.encode("utf-8")
        with patch.dict(os.environ, {"COMMANDER_HELPER_BACKEND": "openrouter", "OPENROUTER_API_KEY": "fake"}, clear=True):
            commander = helper.Commander(limits)
            with patch.object(helper, "RATE_LIMIT_WAIT", 0),                  patch.object(helper.urllib.request, "urlopen", side_effect=[limited, Reply()]) as send:
                request = DroppedConnections._request(None)
                reply = commander.decide(request)
                self.assertEqual(reply["annotation"], "fine")
                self.assertEqual(reply["usage"]["provider"], "DeepInfra")
                self.assertEqual(send.call_count, 2)


class DroppedConnections(unittest.TestCase):
    """A connection reset while reading the reply is retried once, then reported as an error, never left unanswered."""

    def _commander(self, replies):
        class Flaky:
            name, model = "flaky", "flaky"
            def __init__(self):
                self.calls = 0
            def ask(self, system, user):
                self.calls += 1
                reply = replies[min(self.calls, len(replies)) - 1]
                if isinstance(reply, Exception):
                    raise reply
                return reply, {"input_tokens": 0, "output_tokens": 0, "cost": 0.0, "finish": "stop"}
        commander = helper.Commander()
        commander.backends = [Flaky()]
        return commander

    def _request(self):
        return {"match_id": "m", "observation": {"time": 0.0, "home": [0, 0], "contacts": [], "reports": [], "objectives": [],
                                                  "own": {"units": [], "economy": {}}},
                "actions": {"orders": [], "unavailable": []}, "context": {}}

    def test_reset_then_success_is_retried(self):
        ok = json.dumps({"orders": [], "annotation": "fine", "notes": ""})
        commander = self._commander([helper.TransientError("OpenRouter connection dropped: ConnectionResetError"), ok])
        self.assertEqual(commander.decide(self._request())["annotation"], "fine")
        self.assertEqual(commander.backends[0].calls, 2)

    def test_two_resets_raise_a_provider_error(self):
        commander = self._commander([helper.TransientError("dropped")] * 2)
        with self.assertRaises(helper.ProviderError):
            commander.decide(self._request())


class StandardPrompt(unittest.TestCase):
    def test_factual_state_and_eligible_ids_survive_prompt_compaction(self):
        request = DroppedConnections._request(self)
        observation = request["observation"]
        observation.update(holds=[{"id": "hold:north", "position": [10, 20]}],
                           waypoints={"pickup": [0, 2], "flank_landing": [80, 30]},
                           breaches=[{"id": "breach:north", "position": [9, 19]}],
                           outposts=[{"id": "outpost:north", "owner": "blue", "own_capture_seconds": 12.5}])
        observation["objectives"] = [{"id": "outpost:north", "position": [10, 20], "works": [[9, 19]]}]
        observation["own"]["units"] = [{"id": "breacher-1", "product": "breacher", "kind": "technical", "role": "combat",
                                         "position": [0, 0], "hp": 100, "max_hp": 100, "breaching": True,
                                         "order": {"type": "breach", "target": "breach:north", "status": "accepted"}}]
        observation["own"]["economy"] = {
            "gold": 100, "baseline_per_second": 0.25, "stockpiles": {}, "deposits": [],
            "buildings": [{"id": "barracks", "kind": "barracks", "hp": 100, "max_hp": 100,
                           "queue": [{"product": "infantry", "remaining": 7.5}]}],
            "catalogue": [{"product": "infantry", "cost": 50, "seconds": 16, "error": ""}],
            "production_limits": [{"kind": "barracks", "slots": 4, "materials": {}, "operational": True}],
            "structures": [{"kind": "iron_mine", "cost": 250, "seconds": 45, "position": [30, 40], "error": "Gold"}]}
        request["actions"] = {"orders": [{"type": "breach", "units": ["breacher-1"], "targets": ["breach:north"],
                                           "constraints": "One Breaching Vehicle"},
                                          {"type": "hold", "units": ["breacher-1"], "targets": []}], "unavailable": []}
        memory = helper.Memory()
        memory.notes = "Retained uncertainty"
        user = helper.build_user(memory, observation, request["actions"], {}, [])
        compacted = json.loads(user.split("OBSERVATION:\n")[1].split("\nLEGAL ORDERS:")[0])
        legal = json.loads(user.split("LEGAL ORDERS:\n")[1].split("\nDecide")[0])
        for key in ("holds", "waypoints", "breaches", "outposts"):
            self.assertEqual(compacted[key], observation[key])
        self.assertEqual(compacted["objectives"][0]["works"], [[9, 19]])
        self.assertTrue(compacted["units"][0]["breaching"])
        self.assertIn("breach:north", compacted["units"][0]["order"])
        self.assertEqual(compacted["economy"]["buildings"][0]["queue"][0]["remaining_s"], 7.5)
        self.assertEqual(compacted["economy"]["production_limits"][0]["slots"], 4)
        self.assertEqual(compacted["economy"]["build_times_s"], {"infantry": 16})
        self.assertEqual(compacted["economy"]["construction_details"]["iron_mine"]["position"], [30, 40])
        self.assertEqual(legal["hold"]["units"], ["breacher-1"])
        self.assertEqual(legal["breach"]["units"], ["breacher-1"])
        self.assertIn("Retained uncertainty", user)
        order = helper._order("breach", units=["breacher-1"], target="breach:north")
        self.assertEqual(helper.clean_order(order), ({"type": "breach", "units": ["breacher-1"], "target": "breach:north"}, 0))

    def test_fire_mission_fields_reach_schema_legal_prompt_and_clean_orders(self):
        order = {"type": "fire_mission", "units": ["gun"], "target": "contact:old", "ammo": "HE", "quantity": 2}
        self.assertEqual(helper.clean_order(order)[0], order)
        self.assertIn("ammo", helper.SCHEMA["properties"]["orders"]["items"]["required"])
        legal = {"orders": [{**order, "constraints": "frozen aim"}], "unavailable": []}
        self.assertEqual(helper.legal_summary(legal)["fire_mission"][0]["constraints"], "frozen aim")

    def test_separate_battery_choices_ranges_and_completion_feedback_reach_prompt(self):
        actions = {"orders":[{"type":"fire_mission","units":["near-gun"],"ammunition":["HE"],"targets":["contact:near"]},
                            {"type":"fire_mission","units":["far-gun"],"ammunition":["smoke"],"targets":["enemy_base"]}],"unavailable":[]}
        self.assertEqual(len(helper.legal_summary(actions)["fire_mission"]),2)
        request = DroppedConnections._request(self)
        request["observation"]["own"]["units"] = [{"id":"near-gun","product":"artillery_105","kind":"artillery","role":"artillery",
            "position":[0,0],"hp":100,"max_hp":100,"fire_range":150,"blast_radius":10}]
        request["observation"]["capture_points"] = [{"id":"flag","owner":"blue"}]
        request["context"]["events"] = [{"kind":"unit_built","id":"new-unit"}]
        user = helper.build_user(helper.Memory(),request["observation"],actions,request["context"],[])
        for text in ['"far-gun"','"near-gun"','"fire_range_map_units":150.0','"blast_radius_map_units":10.0','unit_built','capture_points']:
            self.assertIn(text,user)

    def test_normal_decision_uses_standard_prompt_and_live_information(self):
        request = DroppedConnections._request(self)
        request.update(mission="Observe the crossing.", rules="Decisions every 10 seconds; paused for replies.")
        request["observation"]["reports"] = [{"id": "C-1", "kind": "infantry", "type": "unit",
                                             "position": [10, 20], "age": 35, "hp_fraction": 0.8}]
        request["actions"]["orders"] = [{"type": "scout_area", "units": [], "targets": ["contact:C-1"]}]
        commander = helper.Commander()
        reply = json.dumps({"orders": [], "annotation": "Wait for an available scout.", "notes": "Reassess C-1."})
        usage = {"input_tokens": 0, "output_tokens": 0, "cost": 0}
        with patch.object(commander, "_ask", return_value=(reply, usage, helper.Mock())) as ask:
            result = commander.decide(request)
            self.assertEqual(result["orders"], [])
            self.assertEqual(result["usage"]["prompt"]["schema"], helper.SCHEMA)
        system, user = ask.call_args.args
        self.assertEqual(system, helper.build_system(request))
        self.assertIn(request["mission"], system)
        self.assertIn(request["rules"], system)
        self.assertIn('"seen_ago":35', user)
        self.assertIn('"targets":["contact:C-1"]', user)
        self.assertIn("An empty list is valid", system)
        self.assertEqual(helper.compact({**request["observation"], "spatial": {"version": "test"}}, {})["spatial"], {"version": "test"})

    def test_prompt_documents_every_order_and_does_not_invent_fire_missions(self):
        for kind in helper.ORDER_TYPES:
            self.assertIn("| `" + kind + "` |", helper.PRIMER)
        self.assertIn("frozen at that report's request-time location", helper.PRIMER)
        self.assertIn("`ammo` is `HE` or `smoke`", helper.PRIMER)
        self.assertNotIn("20-minute", helper.build_system({}))


class NewerOrders(unittest.TestCase):
    """Aircraft, transport and construction orders reach the model's schema, prompt and reply handling."""

    def test_gun_orders_and_deployment_reach_prompt(self):
        actions = {"orders": [{"type": kind, "units": ["E-7"], "targets": []}
                               for kind in ("lay_guns", "recover_guns")], "unavailable": []}
        summary = helper.legal_summary(actions)
        for kind in ("lay_guns", "recover_guns"):
            self.assertEqual(summary[kind], {"units": ["E-7"]})
            self.assertEqual(helper.clean_order({"type": kind, "units": ["E-7"], "target": None})[0],
                             {"type": kind, "units": ["E-7"]})
        unit = {"id": "E-7", "product": "artillery_105", "kind": "105mm", "role": "artillery",
                "position": [1, 2], "hp": 100, "max_hp": 100, "gun_deployment": 0.5, "gun_action": "lay"}
        observation = {"time": 0, "home": [0, 0], "contacts": [], "reports": [], "objectives": [],
                       "own": {"units": [unit], "economy": {}}}
        out = helper.compact(observation, {})
        self.assertEqual(out["units"][0]["gun_deployment"], 0.5)
        self.assertEqual(out["units"][0]["gun_action"], "lay")

    def test_schema_offers_all_order_types_with_every_field_required(self):
        item = helper.SCHEMA["properties"]["orders"]["items"]
        for kind in ("return_to_base", "land", "board", "unload", "build_structure", "allocate_uav", "upgrade_uav_factory", "lay_guns", "recover_guns"):
            self.assertIn(kind, item["properties"]["type"]["enum"])
        self.assertEqual(len(helper.ORDER_TYPES), 21)
        allocation = item["properties"]["allocation"]["anyOf"][0]
        self.assertEqual(sorted(allocation["required"]), ["large", "medium", "small"])
        self.assertEqual(sorted(item["required"]), sorted(k for k in item["properties"]))  # strict schemas need every field
        for key in ("carrier", "kind", "rejoin", "price", "allocation", "route", "priority", "stance", "withdraw_at"):
            self.assertIn(key, item["properties"])
        self.assertEqual(item["properties"]["route"]["anyOf"][0]["enum"], ["north", "centre", "south"])

    def test_primer_offers_no_removed_order(self):
        self.assertNotIn("set_economy", helper.PRIMER)

    def test_economy_policy_and_expansions_reach_the_prompt(self):
        actions = {"orders": [
            {"type": "allocate_uav", "factory": "UAV-1", "roles": ["isr", "attack"], "sizes": ["small"],
             "capacity_per_minute": {"small": 10, "medium": 3, "large": 1}, "current": {"isr": {"small": 10}}, "constraints": ""},
            {"type": "upgrade_uav_factory", "factory": "UAV-1", "cost": {"gold": 500.0}, "seconds": 60.0, "constraints": "Level 1 -> 2"},
        ], "unavailable": []}
        summary = helper.legal_summary(actions)
        self.assertEqual(summary["allocate_uav"]["sizes"], ["small"])
        self.assertEqual(summary["upgrade_uav_factory"]["cost"], 500.0)
        observation = {"time": 310.0, "home": [212, 321], "contacts": [], "reports": [], "objectives": [],
                       "own": {"units": [], "economy": {}},
                       "expansions": [{"id": "gold-west", "resource": "gold", "position": [300.0, 220.0], "yield_per_second": {"gold": 0.75},
                                       "open": True, "opens_at": 300.0, "owner": "none", "owner_seen_ago": 10.0}]}
        out = helper.compact(observation, {})
        self.assertEqual(out["expansions"][0]["owner"], "none")
        self.assertEqual(out["expansions"][0]["owner_seen_ago"], 10)
        moves = helper.legal_summary({"orders": [{"type": "attack_objective", "units": ["B-1"], "targets": ["enemy_base"]}], "unavailable": []})
        self.assertIn("withdraw_at", moves["combat_parameters"])
        self.assertIn("route=north", helper._describe({"type": "attack_objective", "route": "north", "withdraw_at": 40}))
        filled = helper._order("build_unit", product="infantry", route="north", withdraw_at=50, share=25)
        self.assertEqual(helper.clean_order(filled), ({"type": "build_unit", "product": "infantry"}, 3))
        move = helper._order("scout_area", units=["B-1"], target="enemy_base", route="north", stance="cautious")
        self.assertEqual(helper.clean_order(move)[0], {"type": "scout_area", "units": ["B-1"], "target": "enemy_base", "route": "north"})
        self.assertEqual(set(helper.FIELDS_BY_TYPE), set(helper.ORDER_TYPES))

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

    def test_observation_passes_economy_facts(self):
        economy = {"gold": 600.0, "baseline_per_second": 0.25, "base_income_per_second": 0.4167, "stockpiles": {}, "deposits": [], "trade": {},
                   "mining": {"miner_load_per_second": 1.25, "miner_trip_capacity": 50.0}, "buildings": [],
                   "outpost_income": {"held": 2, "gold_per_second_each": 0.1667},
                   "catalogue": [{"product": "abrams", "cost": 350.0, "seconds": 40.0, "error": "Needs 1 Steel", "materials": {"steel": 1}},
                                 {"product": "infantry", "cost": 50.0, "seconds": 20.0, "error": ""}],
                   "structures": [{"kind": "iron_mine", "cost": 250.0, "seconds": 45.0, "error": "", "makes": ["miner"], "unlocks": ["steel_mill"],
                                   "unlocks_products": [], "effect": "Claims an iron deposit"}]}
        observation = {"time": 0.0, "side": "blue", "home": [0.0, 0.0], "own": {"units": [], "economy": economy, "sites": []},
                       "contacts": [], "reports": [], "objectives": []}
        out = helper.compact(observation, {"decision": 1})["economy"]
        self.assertEqual(out["base_gold_per_second"], 0.42)
        self.assertEqual(out["mining"]["miner_trip_capacity"], 50.0)
        self.assertEqual(out["materials_per_unit"], {"abrams": {"steel": 1}})
        self.assertEqual(out["outpost_income"]["held"], 2)
        self.assertEqual(out["construction_details"]["iron_mine"],
                         {"seconds": 45.0, "makes": ["miner"], "unlocks": ["steel_mill"], "effect": "Claims an iron deposit"})

    def test_reply_drops_unused_null_fields(self):
        order = helper._order("board", units=["E-1"], carrier="E-9")
        self.assertEqual({k: v for k, v in order.items() if v is not None}, {"type": "board", "units": ["E-1"], "carrier": "E-9"})


class ProviderPinning(unittest.TestCase):
    def test_pinned_host_has_no_fallback(self):
        backend = helper.OpenRouter("fake")
        backend.limits = {"provider": "DeepInfra", "prices": {"prompt": "0.00000003", "completion": "0.00000003"}}
        body = __import__("json").loads(backend.payload("system", "user"))
        self.assertEqual(body["provider"]["order"], ["DeepInfra"])
        self.assertFalse(body["provider"]["allow_fallbacks"])
        self.assertTrue(body["provider"]["require_parameters"])
        self.assertIn("max_price", body["provider"])

    def test_unpinned_payload_unchanged(self):
        backend = helper.OpenRouter("fake")
        self.assertNotIn("provider", __import__("json").loads(backend.payload("system", "user")))

class LocalCallersOnly(unittest.TestCase):
    def test_browser_and_foreign_host_requests_are_refused(self):
        server = helper.ThreadingHTTPServer(("127.0.0.1", 0), helper.Handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)

        def status(method, path, headers):
            connection = helper.http.client.HTTPConnection("127.0.0.1", server.server_port, timeout=10)
            self.addCleanup(connection.close)
            connection.request(method, path, "{}" if method == "POST" else None, headers)
            return connection.getresponse().status

        for headers in ({"Origin": "https://example.com"}, {"Sec-Fetch-Site": "cross-site"}, {"Host": "attacker.example"}):
            for method, path in (("GET", "/info"), ("GET", "/probe"), ("POST", "/decide"), ("POST", "/quit")):
                self.assertEqual(status(method, path, headers), 403, (method, path, headers))
        self.assertEqual(status("GET", "/info", {}), 200)


if __name__ == "__main__":
    unittest.main()
