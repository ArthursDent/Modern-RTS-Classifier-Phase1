"""Commander helper: lets an AI model command red in Modern Drone RTS.

Godot (campaign/commander/external_provider.gd) posts red's observation, the legal
orders and context to this local server at each decision; the helper asks the model
and returns structured orders. Godot validates and executes them exactly as it does
for the scripted commander, and records everything (planning/enemy-commander.md).

Backends, chosen by which key is set (keys come only from the environment):
  OPENROUTER_API_KEY  -> OpenRouter, model anthropic/claude-haiku-5.5 (tried first)
  ANTHROPIC_API_KEY   -> Anthropic's Python SDK, model claude-haiku-5-5
If OpenRouter reports that its credits are used up (HTTP 402), the helper moves to
the Anthropic key for the rest of its run, if one is set.
COMMANDER_HELPER_BACKEND=mock answers without any model (for tests; free).

Run:  py tools/commander_helper/helper.py [--port 8765]
"""

import argparse
import json
import os
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
PRIMER = (HERE / "primer.md").read_text(encoding="utf-8")
VERSION = "0.1"
OPENROUTER_MODEL = os.environ.get("COMMANDER_OPENROUTER_MODEL", "anthropic/claude-haiku-5.5")
ANTHROPIC_MODEL = os.environ.get("COMMANDER_ANTHROPIC_MODEL", "claude-haiku-5-5")
EFFORT = os.environ.get("COMMANDER_EFFORT", "medium")
MAX_TOKENS = 16000
HISTORY = 5  # previous decisions shown to the model

ORDER_TYPES = ["scout_area", "attack_objective", "defend_position", "withdraw", "hold",
               "build_unit", "build_work", "trade", "launch_uav"]
NULLABLE_STRING = {"anyOf": [{"type": "string"}, {"type": "null"}]}
SCHEMA = {
    "type": "object",
    "properties": {
        "orders": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "type": {"type": "string", "enum": ORDER_TYPES},
                    "units": {"anyOf": [{"type": "array", "items": {"type": "string"}}, {"type": "null"}]},
                    "target": NULLABLE_STRING,
                    "product": NULLABLE_STRING,
                    "work": NULLABLE_STRING,
                    "site": NULLABLE_STRING,
                    "action": NULLABLE_STRING,
                    "supplier": NULLABLE_STRING,
                    "quantity": {"anyOf": [{"type": "integer"}, {"type": "null"}]},
                    "role": NULLABLE_STRING,
                    "size": NULLABLE_STRING,
                },
                "required": ["type", "units", "target", "product", "work", "site", "action", "supplier", "quantity", "role", "size"],
                "additionalProperties": False,
            },
        },
        "annotation": {"type": "string"},
        "notes": {"type": "string"},
    },
    "required": ["orders", "annotation", "notes"],
    "additionalProperties": False,
}


class ProviderError(Exception):
    pass


class CreditsExhausted(ProviderError):
    pass


# ------------------------------------------------------------------ backends

class OpenRouter:
    name = "openrouter"

    def __init__(self, key):
        self.key = key
        self.model = OPENROUTER_MODEL

    def ask(self, system, user):
        body = {
            "model": self.model,
            "max_tokens": MAX_TOKENS,
            "messages": [{"role": "system", "content": system}, {"role": "user", "content": user}],
            "response_format": {"type": "json_schema",
                                "json_schema": {"name": "commander_orders", "strict": True, "schema": SCHEMA}},
            "reasoning": {"effort": EFFORT},
            "usage": {"include": True},
        }
        request = urllib.request.Request(
            "https://openrouter.ai/api/v1/chat/completions",
            data=json.dumps(body).encode("utf-8"),
            headers={"Authorization": "Bearer " + self.key, "Content-Type": "application/json",
                     "X-Title": "Commander helper"},
            method="POST")
        for attempt in range(3):
            try:
                with urllib.request.urlopen(request, timeout=180) as response:
                    data = json.loads(response.read().decode("utf-8"))
                break
            except urllib.error.HTTPError as error:
                detail = error.read().decode("utf-8", "replace")[:300]
                if error.code == 402:
                    raise CreditsExhausted("OpenRouter credits used up: " + detail)
                if error.code in (408, 429, 500, 502, 503, 504) and attempt < 2:
                    time.sleep(2 ** attempt * 2)
                    continue
                raise ProviderError("OpenRouter HTTP %d: %s" % (error.code, detail))
            except urllib.error.URLError as error:
                if attempt < 2:
                    time.sleep(2 ** attempt * 2)
                    continue
                raise ProviderError("OpenRouter unreachable: %s" % error.reason)
        if "error" in data:
            raise ProviderError("OpenRouter: %s" % data["error"])
        choice = data["choices"][0]
        text = choice["message"].get("content") or ""
        usage = data.get("usage", {})
        return text, {"input_tokens": usage.get("prompt_tokens", 0), "output_tokens": usage.get("completion_tokens", 0),
                      "cost": float(usage.get("cost", 0.0) or 0.0), "finish": choice.get("finish_reason", "")}


class Anthropic:
    name = "anthropic"

    def __init__(self):
        try:
            import anthropic
        except ImportError:
            raise ProviderError("The anthropic package is not installed: py -m pip install anthropic")
        self.sdk = anthropic
        self.client = anthropic.Anthropic()  # Reads ANTHROPIC_API_KEY from the environment.
        self.model = ANTHROPIC_MODEL

    # Haiku 5.5 list prices per million tokens; cache reads are cheaper, so this is an upper bound.
    PRICE = {"input": 0.10, "output": 0.50}

    def ask(self, system, user):
        sdk = self.sdk
        try:
            response = self.client.messages.create(
                model=self.model,
                max_tokens=MAX_TOKENS,
                cache_control={"type": "ephemeral"},
                system=system,
                messages=[{"role": "user", "content": user}],
                output_config={"effort": EFFORT, "format": {"type": "json_schema", "schema": SCHEMA}},
            )
        except sdk.AuthenticationError:
            raise ProviderError("Anthropic: invalid API key")
        except sdk.RateLimitError as error:
            raise ProviderError("Anthropic: rate limited (%s)" % error.message)
        except sdk.APIStatusError as error:
            raise ProviderError("Anthropic HTTP %d: %s" % (error.status_code, error.message))
        except sdk.APIConnectionError:
            raise ProviderError("Anthropic unreachable")
        if response.stop_reason == "refusal":
            raise ProviderError("Anthropic declined: %s" % (response.stop_details.category if response.stop_details else ""))
        if response.stop_reason == "max_tokens":
            raise ProviderError("Anthropic: reply cut off at max_tokens")
        text = next((block.text for block in response.content if block.type == "text"), "")
        usage = response.usage
        cost = (usage.input_tokens * self.PRICE["input"] + usage.output_tokens * self.PRICE["output"]) / 1e6
        return text, {"input_tokens": usage.input_tokens, "output_tokens": usage.output_tokens, "cost": cost,
                      "finish": response.stop_reason}


class Mock:
    delay = 0.0
    """No model: buys one infantry when it can, attacks with everything at home every
    sixth decision. For plumbing tests only."""
    name = "mock"
    model = "mock"

    def ask(self, system, user):
        if self.delay:
            time.sleep(self.delay)
        state = json.loads(user.split("OBSERVATION:\n", 1)[1].split("\n\nLEGAL ORDERS:", 1)[0])
        orders = []
        if "infantry" in state["economy"].get("can_build", {}):
            orders.append(_order("build_unit", product="infantry"))
        if state["decision"] % 6 == 5:
            fighters = [u["id"] for u in state["units"] if u["role"] == "combat"]
            if fighters:
                orders.append(_order("attack_objective", units=fighters, target="enemy_base"))
        seen = "results seen" if "RESULTS OF YOUR LAST ORDERS:" in user else "no results"
        return json.dumps({"orders": orders, "annotation": "mock, " + seen, "notes": "mock"}), \
            {"input_tokens": 0, "output_tokens": 0, "cost": 0.0, "finish": "mock"}


def _order(kind, **fields):
    order = {key: None for key in SCHEMA["properties"]["orders"]["items"]["required"]}
    order.update(fields, type=kind)
    return order


# ------------------------------------------------------------------ prompt

def _xy(point):
    return [round(point[0]), round(point[1])] if isinstance(point, list) else point


def compact(observation, context):
    """Red's observation, trimmed for the model: rounded numbers, no internal ids it cannot use."""
    economy = observation["own"].get("economy", {})
    units = []
    for unit in observation["own"]["units"]:
        entry = {"id": unit["id"], "unit": unit["product"] or unit["kind"], "role": unit["role"],
                 "at": _xy(unit["position"]), "hp": round(100 * unit["hp"] / max(unit["max_hp"], 0.001))}
        if unit.get("moving"):
            entry["moving"] = True
        if unit.get("has_drone"):
            entry["drone_operator"] = True
            entry["airborne"] = unit.get("drones", {})
        if unit.get("drone_role"):
            entry["uav_role"] = unit["drone_role"]
        if unit.get("order"):
            entry["order"] = "%s %s (%s)" % (unit["order"]["type"], unit["order"]["target"], unit["order"]["status"])
        if unit.get("suppression", 0) >= 10:
            entry["suppressed"] = round(unit["suppression"])
        if unit.get("cover") and unit["cover"] != "Open":
            entry["cover"] = unit["cover"]
        units.append(entry)
    out = {"time": round(observation["time"], 1), "side": observation.get("side", "red"), "decision": context.get("decision", 0), "home": _xy(observation["home"]),
           "units": units,
           "seen_now": observation["contacts"],
           "reports": [{"id": r["id"], "what": r["kind"], "type": r["type"], "at": _xy(r["position"]),
                        "seen_ago": round(r["age"]), "hp": round(100 * r["hp_fraction"])} for r in observation["reports"]],
           "objectives": [{"id": o["id"], "at": _xy(o["position"])} for o in observation["objectives"]]}
    if economy:
        out["economy"] = {
            "gold": round(economy["gold"]),
            "gold_per_second_from_mine": round(economy["baseline_per_second"], 2),
            "stockpiles": economy.get("stockpiles", {}),
            "buildings": [{"id": b["id"], "kind": b["kind"], "hp": round(100 * b["hp"] / max(b["max_hp"], 0.001)),
                           "queue": [q["product"] for q in b["queue"]]} for b in economy["buildings"]],
            "can_build": {c["product"]: round(c["cost"]) for c in economy["catalogue"] if c["error"] == ""},
            "cannot_build": {c["product"]: c["error"] for c in economy["catalogue"]
                             if c["error"] not in ("", "Stats pending")},
            "deposits": [{"id": d["id"], "at": _xy(d["position"]), "owner": d["owner"]} for d in economy["deposits"]],
            "trade": economy.get("trade", {}),
        }
        out["sites"] = [{"id": s["id"], "state": s["state"], "work": s["work"], "occupant": s["occupant"],
                         "allowed": s["works"]} for s in observation["own"].get("sites", [])]
    return out


def legal_summary(actions):
    out = {}
    for entry in actions["orders"]:
        kind = entry["type"]
        if kind == "build_unit":
            out[kind] = {"products": {p["product"]: p["cost"]["gold"] for p in entry["products"]}}
        elif kind == "build_work":
            out[kind] = {"engineers": entry["units"], "sites": entry["sites"]}
        elif kind == "trade":
            out[kind] = entry["actions"]
        elif kind == "launch_uav":
            out.setdefault(kind, []).append(entry)
        else:
            out[kind] = {"units": len(entry["units"]), "targets": entry["targets"]}
    out["unavailable"] = sorted({"%s: %s" % (u["type"], u["reason"]) for u in actions["unavailable"]
                                 if u["type"] != "build_unit"})
    return out


class Memory:
    def __init__(self):
        self.notes = ""
        self.history = []  # [{"time", "orders", "annotation", "results"}]


def build_user(memory, observation, actions, context, results):
    lines = []
    if memory.history:
        lines.append("YOUR RECENT DECISIONS (oldest first):")
        for past in memory.history[-HISTORY:]:
            orders = ", ".join(_describe(o) for o in past["orders"]) or "none"
            lines.append("- t=%ss: %s. Why: %s" % (past["time"], orders, past["annotation"]))
        lines.append("")
    if results:
        lines.append("RESULTS OF YOUR LAST ORDERS: " + "; ".join(
            "%s %s%s" % (_describe(o), r["status"], (" (" + r["reason"] + ")") if r.get("reason") else "")
            for o, r in results))
    events = [e for e in context.get("events", []) if e.get("kind") != "unit_built"]
    if events:
        lines.append("EVENTS SINCE LAST DECISION: " + json.dumps(events[:20]))
    lines.append("YOUR NOTES: " + (memory.notes or "(none yet)"))
    lines.append("")
    lines.append("OBSERVATION:\n" + json.dumps(compact(observation, context), separators=(",", ":")))
    lines.append("\nLEGAL ORDERS:\n" + json.dumps(legal_summary(actions), separators=(",", ":")))
    lines.append("\nDecide your faction's orders now.")
    return "\n".join(lines)


def _describe(order):
    parts = [order.get("type", "?")]
    for key in ("units", "target", "product", "work", "site", "action", "supplier", "quantity", "role", "size"):
        if order.get(key) not in (None, [], ""):
            parts.append("%s=%s" % (key, order[key]))
    return " ".join(str(p) for p in parts)


# ------------------------------------------------------------------ server

class Commander:
    def __init__(self):
        self.lock = threading.Lock()
        self.backends = []
        mode = os.environ.get("COMMANDER_HELPER_BACKEND", "auto")
        if mode == "mock":
            self.backends = [Mock()]
        else:
            if mode in ("auto", "openrouter") and os.environ.get("OPENROUTER_API_KEY"):
                self.backends.append(OpenRouter(os.environ["OPENROUTER_API_KEY"]))
            if mode in ("auto", "anthropic") and os.environ.get("ANTHROPIC_API_KEY"):
                self.backends.append("anthropic")  # Created on first use (needs the SDK).
        self.matches = {}
        self.spent = 0.0
        self.calls = 0

    def backend(self):
        if not self.backends:
            raise ProviderError("No key: set OPENROUTER_API_KEY or ANTHROPIC_API_KEY")
        if self.backends[0] == "anthropic":
            self.backends[0] = Anthropic()
        return self.backends[0]

    def info(self):
        try:
            backend = self.backend()
            return {"backend": backend.name, "model": backend.model, "version": VERSION, "effort": EFFORT,
                    "spent": round(self.spent, 4), "calls": self.calls}
        except ProviderError as error:
            return {"backend": "", "model": "", "version": VERSION, "error": str(error)}

    def _ask(self, system, user):
        while True:
            backend = self.backend()
            try:
                text, usage = backend.ask(system, user)
                return text, usage, backend
            except CreditsExhausted as error:
                print("[helper] %s" % error, flush=True)
                self.backends.pop(0)
                if not self.backends:
                    raise ProviderError(str(error) + "; no configured fallback available")
                print("[helper] switching to %s" % self.backends[0], flush=True)

    def decide(self, request):
        match_id = request.get("match_id", "match")
        memory = self.matches.setdefault(match_id, Memory())
        personality = request.get("personality", "")
        system = PRIMER + ("\n\n## Your style\n\n" + personality if personality else "")
        user = build_user(memory, request["observation"], request["actions"], request["context"],
                          request.get("results", []))
        started = time.time()
        reply = None
        for attempt in range(2):  # A reply cut short (not valid JSON) is asked for once more.
            text, usage, backend = self._ask(system, user)
            try:
                reply = json.loads(text)
                break
            except json.JSONDecodeError:
                print("[helper] reply was not JSON (%s, %d chars); %s" % (
                    usage.get("finish", ""), len(text), "asking again" if attempt == 0 else "giving up"), flush=True)
                with self.lock:
                    self.spent += usage["cost"]
        if reply is None:
            raise ProviderError("Model reply was not JSON: %s" % text[:200])
        orders = [{k: v for k, v in order.items() if v is not None} for order in reply.get("orders", [])]
        memory.notes = reply.get("notes", "")[:1500]
        memory.history.append({"time": round(request["observation"]["time"]), "orders": orders,
                               "annotation": reply.get("annotation", "")})
        with self.lock:
            self.spent += usage["cost"]
            self.calls += 1
        seconds = time.time() - started
        print("[helper] %s t=%5.0f %d orders  %d in / %d out tokens  $%.4f (total $%.3f, %d calls)  %.1fs" % (
            match_id, request["observation"]["time"], len(orders), usage["input_tokens"], usage["output_tokens"],
            usage["cost"], self.spent, self.calls, seconds), flush=True)
        return {"orders": orders, "annotation": reply.get("annotation", ""), "notes": memory.notes,
                "backend": backend.name, "model": backend.model, "usage": usage, "seconds": round(seconds, 2)}


COMMANDER = Commander()


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/info":
            self._send(200, COMMANDER.info())
        else:
            self._send(404, {"error": "unknown path"})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        try:
            request = json.loads(self.rfile.read(length).decode("utf-8"))
        except (json.JSONDecodeError, UnicodeDecodeError):
            self._send(400, {"error": "bad JSON"})
            return
        if self.path == "/decide":
            try:
                self._send(200, COMMANDER.decide(request))
            except ProviderError as error:
                print("[helper] error: %s" % error, flush=True)
                self._send(200, {"orders": [], "annotation": "", "error": str(error)})
        elif self.path == "/quit":
            self._send(200, {"ok": True})
            threading.Thread(target=self.server.shutdown, daemon=True).start()
        else:
            self._send(404, {"error": "unknown path"})

    def log_message(self, *args):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--backend", choices=["auto", "mock", "openrouter", "anthropic"], default="auto",
                        help="mock is free; explicit real backends disable cross-provider fallback")
    parser.add_argument("--model", help="model ID for an explicit openrouter or anthropic backend")
    parser.add_argument("--mock-delay", type=float, default=0.0,
                        help="mock-only response delay in seconds for live responsiveness checks")
    parser.add_argument("--mock-name", default="mock", help="display identity for a mock helper")
    args = parser.parse_args()
    port = args.port
    global COMMANDER, OPENROUTER_MODEL, ANTHROPIC_MODEL
    if args.model and args.backend not in ("openrouter", "anthropic"):
        parser.error("--model requires --backend openrouter or --backend anthropic")
    if args.backend != "auto":
        os.environ["COMMANDER_HELPER_BACKEND"] = args.backend
    if args.model:
        if args.backend == "openrouter":
            OPENROUTER_MODEL = args.model
        else:
            ANTHROPIC_MODEL = args.model
    if args.backend == "mock":
        Mock.delay = max(0.0, args.mock_delay)
        Mock.model = args.mock_name
        os.environ["COMMANDER_HELPER_BACKEND"] = "mock"
    COMMANDER = Commander()
    info = COMMANDER.info()
    print("[helper] listening on 127.0.0.1:%d  backend=%s model=%s %s" % (
        port, info.get("backend"), info.get("model"), info.get("error", "")), flush=True)
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()


if __name__ == "__main__":
    sys.exit(main())
