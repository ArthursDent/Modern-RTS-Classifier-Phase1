"""Turn recorded commander matches (data/matches/<id>/decisions.jsonl) into classifier inputs.

Outputs (default outputs/classifier-data/):
  decisions.csv  one row per eligible decision: identifiers, label, group, then numeric features
  windows.csv    fixed-length windows of consecutive decisions from one commander in one run (mean features)
  runs.csv       one row per commander-run: label, group, decision counts, exclusions
  features.md    what every feature column means, and what was deliberately left out

Label = the commanding model (provider.model) for external commanders, or "scripted:<personality>" for the
scripted commander. Group = the match folder: every decision and window from one match shares it, so a
train/test split by group never puts related decisions on both sides (both sides of a duel share one group).

Leakage controls (planning/school-project.md): no model/provider fields, cost, latency, token counts,
annotations or other free text, unit/building/order ids, faction/side or absolute map coordinates. Positions
only enter as side-neutral ratios (distance from own home / distance between the two bases).
Eligibility: API failures and budget sentinels (provider.error set) are dropped and counted; genuine empty
order lists from a working model are kept as behaviour.

Standard library only:  py tools/classifier_data/build_dataset.py [--window 6] [--stride 3] [--out DIR]
"""
import argparse, csv, json, math, os
from collections import Counter

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
ORDER_TYPES = ["scout_area", "attack_objective", "defend_position", "withdraw", "hold", "build_unit", "build_work",
               "trade", "launch_uav", "return_to_base", "land", "board", "unload", "build_structure"]
TARGETS = ["enemy_base", "home", "contact", "site", "launch_line"]
# Product groups instead of product names keep the feature list short and stable across game versions.
PRODUCT_GROUPS = {
    "infantry": "infantry", "engineer": "engineer", "drone_infantry": "drone", "uas_team_medium": "drone", "uas_team_large": "drone",
    "technical": "light_vehicle", "anti_armor": "light_vehicle", "engineer_technical": "engineer", "ew_vehicle": "light_vehicle",
    "bmp2": "armor", "bradley": "armor", "abrams": "armor", "apc": "armor", "s300": "air_defense",
    "artillery_105": "artillery", "artillery_155": "artillery", "miner": "economy", "bulldozer": "economy",
    "chinook": "aircraft", "apache": "aircraft", "f18": "aircraft",
}
GROUPS = sorted(set(PRODUCT_GROUPS.values()))
ROLES = ["combat", "miner", "engineer", "builder", "artillery", "support", "truck"]
EVENT_KINDS = ["first_contact", "unit_lost", "building_lost", "unit_built", "trade", "order_completed", "order_interrupted",
               "order_accepted", "order_rejected"]


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def features(record):
    obs, ctx, dec = record["observation"], record["context"], record["decision"]
    home = obs["home"]
    enemy = obs["objectives"][0]["position"] if obs.get("objectives") else home
    span = max(dist(home, enemy), 1.0)
    own = obs["own"]
    units = [u for u in own["units"] if u.get("role") != "truck"]
    f = {"time_min": ctx.get("time", obs.get("time", 0.0)) / 60.0, "trigger_event": 1.0 if ctx.get("trigger") == "event" else 0.0}
    events = Counter(e.get("kind", e.get("type", "")) for e in ctx.get("events", []))
    for kind in EVENT_KINDS:
        f["event_" + kind] = float(events.get(kind, 0))
    # State the commander saw.
    roles = Counter(u.get("role", "") for u in units)
    for role in ROLES:
        f["own_" + role] = float(roles.get(role, 0))
    groups = Counter(PRODUCT_GROUPS.get(u.get("product", ""), "other") for u in units)
    for g in GROUPS:
        f["own_group_" + g] = float(groups.get(g, 0))
    hp = sum(u.get("hp", 0.0) for u in units)
    max_hp = sum(u.get("max_hp", 0.0) for u in units)
    f["own_units"] = float(len(units))
    f["own_hp_total"] = hp
    f["own_hp_fraction"] = hp / max_hp if max_hp else 0.0
    f["own_moving_share"] = sum(1 for u in units if u.get("moving")) / len(units) if units else 0.0
    f["own_idle_share"] = sum(1 for u in units if not u.get("order")) / len(units) if units else 0.0
    f["own_suppressed_share"] = sum(1 for u in units if u.get("suppression", 0.0) > 0.0) / len(units) if units else 0.0
    combat = [u for u in units if u.get("role") in ("combat", "artillery")]
    advance = [dist(u["position"], home) / span for u in combat]
    f["combat_advance_mean"] = sum(advance) / len(advance) if advance else 0.0
    f["combat_advance_max"] = max(advance) if advance else 0.0
    economy = own.get("economy") or {}
    f["gold"] = float(economy.get("gold", 0.0))
    stock = economy.get("stockpiles", {})
    f["steel"] = float(stock.get("steel", 0))
    f["fuel"] = float(stock.get("fuel", 0))
    f["uav_stock"] = float(sum(v for k, v in stock.items() if k.startswith("uas_")))
    buildings = economy.get("buildings", [])
    f["buildings"] = float(len(buildings))
    f["queued_units"] = float(sum(len(b.get("queue", [])) for b in buildings))
    f["buildable_products"] = float(sum(1 for c in economy.get("catalogue", []) if c.get("error", "x") == ""))
    sites = own.get("sites", [])
    f["sites_built"] = float(sum(1 for s in sites if s.get("state") == "built"))
    reports = obs.get("reports", [])
    f["contacts_visible"] = float(len(obs.get("contacts", [])))
    f["reports_known"] = float(len(reports))
    f["reports_buildings"] = float(sum(1 for r in reports if r.get("type") != "unit"))
    near = [dist(r["position"], home) / span for r in reports if r.get("type") == "unit"]
    f["nearest_threat_to_home"] = min(near) if near else 1.5
    f["report_age_mean"] = sum(r.get("age", 0.0) for r in reports) / len(reports) if reports else 0.0
    # The decision itself.
    orders = dec.get("orders", [])
    types = Counter(o.get("type", "") for o in orders)
    f["orders"] = float(len(orders))
    f["no_orders"] = 1.0 if not orders else 0.0
    for t in ORDER_TYPES:
        f["order_" + t] = float(types.get(t, 0))
    targets = Counter()
    ordered_units = set()
    for o in orders:
        target = str(o.get("target", ""))
        targets[next((t for t in TARGETS if target.startswith(t)), "none" if not target else "other")] += 1
        ordered_units.update(o.get("units", []))
    for t in TARGETS:
        f["target_" + t] = float(targets.get(t, 0))
    f["units_ordered_share"] = len(ordered_units) / len(units) if units else 0.0
    builds = Counter(PRODUCT_GROUPS.get(o.get("product", ""), "other") for o in orders if o.get("type") == "build_unit")
    for g in GROUPS:
        f["build_" + g] = float(builds.get(g, 0))
    status = Counter(e.get("status", "") for e in dec.get("executions", []))
    f["executions_rejected"] = float(status.get("rejected", 0))
    f["rejected_share"] = status.get("rejected", 0) / len(orders) if orders else 0.0
    return f


def label_of(record, manifest_commander, side):
    provider = record.get("provider") or {}
    if provider.get("model"):
        return provider["model"], "model"
    commander = manifest_commander.get(side, {}) if isinstance(manifest_commander, dict) else {}
    if commander.get("id") == "scripted-commander" or str(commander.get("id", "")).startswith("scripted"):
        personality = commander.get("personality", {})
        name = personality.get("name", "") if isinstance(personality, dict) else str(personality)
        return "scripted:" + (name or "default"), "scripted"
    return "", "unknown"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--matches", default=os.path.join(ROOT, "data", "matches"))
    parser.add_argument("--out", default=os.path.join(ROOT, "outputs", "classifier-data"))
    parser.add_argument("--window", type=int, default=6, help="decisions per window")
    parser.add_argument("--stride", type=int, default=3, help="decisions between window starts")
    parser.add_argument("--min-decisions", type=int, default=6, help="skip commander-runs with fewer eligible decisions")
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    decision_rows, run_rows = [], []
    for match in sorted(os.listdir(args.matches)):
        folder = os.path.join(args.matches, match)
        path = os.path.join(folder, "decisions.jsonl")
        if match.endswith("-replay") or not os.path.exists(path):
            continue  # Replays repeat another run's decisions.
        try:
            manifest = json.load(open(os.path.join(folder, "manifest.json"), encoding="utf-8"))
        except (OSError, ValueError):
            continue
        commanders = {"red": manifest.get("commander", {}), "blue": manifest.get("blue", {})}
        per_side = {}
        broken = 0
        for line in open(path, encoding="utf-8"):
            try:
                record = json.loads(line)
            except ValueError:
                broken += 1  # A live session closed mid-write leaves a truncated last line.
                continue
            side = record.get("side", record.get("context", {}).get("side", "red"))
            per_side.setdefault(side, []).append(record)
        for side, records in per_side.items():
            excluded = Counter({"truncated_line": broken} if broken else {})
            broken = 0
            kept = []
            for record in records:
                provider = record.get("provider") or {}
                if provider.get("error"):
                    excluded["api_failure_or_budget"] += 1
                    continue
                if provider.get("backend") == "mock" or provider.get("model") == "mock":
                    excluded["test_mock"] += 1  # Test fixture backend, not a model.
                    continue
                label, kind = label_of(record, commanders, side)
                if not label:
                    excluded["unknown_commander"] += 1
                    continue
                kept.append((record, label, kind))
            run_id = "%s/%s" % (match, side)
            labels = sorted(set(l for _, l, _ in kept))
            run_rows.append({"run_id": run_id, "group": match, "label": ";".join(labels), "source": kept[0][2] if kept else "",
                             "scenario": manifest.get("scenario", ""), "mode": manifest.get("mode", ""), "decisions_recorded": len(records),
                             "decisions_kept": len(kept), "excluded": ";".join("%s=%d" % kv for kv in sorted(excluded.items())),
                             "used": len(kept) >= args.min_decisions})
            if len(kept) < args.min_decisions:
                continue
            for step, (record, label, kind) in enumerate(kept):
                row = {"run_id": run_id, "group": match, "label": label, "source": kind, "step": step}
                row.update(features(record))
                decision_rows.append(row)
    if not decision_rows:
        raise SystemExit("No eligible decisions found under " + args.matches)
    feature_names = [k for k in decision_rows[0] if k not in ("run_id", "group", "label", "source", "step")]
    write(os.path.join(args.out, "decisions.csv"), decision_rows)
    write(os.path.join(args.out, "runs.csv"), run_rows)
    windows = []
    by_run = {}
    for row in decision_rows:
        by_run.setdefault(row["run_id"], []).append(row)
    for run_id, rows in by_run.items():
        for start in range(0, len(rows) - args.window + 1, args.stride):
            chunk = rows[start:start + args.window]
            window = {"run_id": run_id, "group": chunk[0]["group"], "label": chunk[0]["label"], "source": chunk[0]["source"],
                      "first_step": start, "start_min": chunk[0]["time_min"], "end_min": chunk[-1]["time_min"]}
            for name in feature_names:
                window[name] = sum(r[name] for r in chunk) / len(chunk)
            windows.append(window)
    write(os.path.join(args.out, "windows.csv"), windows)
    with open(os.path.join(args.out, "features.md"), "w", encoding="utf-8") as out:
        out.write(FEATURE_NOTES % {"window": args.window, "stride": args.stride, "count": len(feature_names),
                                   "names": "\n".join("- `%s`" % n for n in feature_names)})
    summary = Counter((r["label"]) for r in decision_rows)
    print("decisions: %d  windows: %d  commander-runs used: %d  groups: %d" % (
        len(decision_rows), len(windows), len(by_run), len(set(r["group"] for r in decision_rows))))
    for label, count in sorted(summary.items()):
        runs = len(set(r["run_id"] for r in decision_rows if r["label"] == label))
        groups = len(set(r["group"] for r in decision_rows if r["label"] == label))
        print("  %-34s %4d decisions  %2d runs  %2d groups" % (label, count, runs, groups))
    print("written to", os.path.abspath(args.out))


def write(path, rows):
    names = list(rows[0].keys())
    with open(path, "w", newline="", encoding="utf-8") as out:
        writer = csv.DictWriter(out, fieldnames=names)
        writer.writeheader()
        for row in rows:
            writer.writerow({k: (round(v, 6) if isinstance(v, float) else v) for k, v in row.items()})


FEATURE_NOTES = """# Classifier features

Built by `tools/classifier_data/build_dataset.py`. Window = %(window)s consecutive eligible decisions, stride %(stride)s;
window features are the mean of the decision features. %(count)s numeric features per row.

Columns before the features are identifiers, not inputs: `run_id` (match/side), `group` (match: split by this),
`label` (target), `source` (model or scripted), `step` / `first_step`, and window times.

Left out on purpose: provider/model fields, cost, tokens, latency, budget, annotations and notes (free text), unit,
building and order ids, side/faction, absolute coordinates. Positions appear only as ratios of the distance between
the two bases (0 = own home, 1 = enemy base), so red and blue are measured the same way.

## Feature list

%(names)s
"""

if __name__ == "__main__":
    main()
