# Model variance pilot

Question: do two models make measurably different decisions across matched runs, enough to support the classifier study
([school-project.md](../../planning/school-project.md))?

## Design (set 2026-11-19)

- **Opponent:** the scripted `aggressive` commander (changed from `balanced` 2026-11-19): economy share 10%, small waves
  from 45 s that press on to 30% strength, and one company holding the richest expansion site.
- **Scheduled events** (`"schedule": true`; `match.gd` `RAIDS`, `EXPANSIONS`): the scripted side gets a free probing raid at
  120 s (1 infantry, 1 Technical) and 400 s (2 infantry, 1 Technical, 1 Anti-Armor; both weakened 2026-11-19) that attacks the model's base; the model
  learns of it only by seeing it (defend, counterattack or ignore). At 300 s four neutral expansion sites open, announced in
  advance: a poor gold site near each home (0.75 g/s) and two rich contested ones midway (oil: 1.5 g/s + 0.2 Fuel/s; Rare
  Earth: 1.5 g/s + 0.1 Chips/s). Ground units standing 20 s at a site with no enemy within 40 units capture it.
- **Model decisions added:** `set_economy` (War/Economy split), `allocate_uav` (Small/Medium/Large per ISR and Attack pool),
  `upgrade_uav_factory`, and `expansion:<id>` move targets. Owners of sites the model cannot see are its last sighting.
- **Choice measurement:** every decision record carries `options` (`Orders.option_count`: distinct legal choices, total and
  without movement orders).
- **Models (iteration, cheapest):** `openai/gpt-oss-20b` pinned to the Darkbloom host and `mistralai/mistral-nemo` pinned to
  DeepInfra: the cheapest hosts that serve each with structured (JSON-schema) replies, about $0.0001 per decision.
  Pinning keeps every request on the same weights and precision; a host outage fails the request instead of silently
  switching host. For final runs, swap in stronger models in `plan.json` (`models`, `providers`, budget caps).
- **Starting conditions, identical for both sides** (`campaign/commander/match.gd` `CONDITIONS`; every side also has its Construction Center):
  - **current:** the normal new-game start: 500 gold, 1 infantry, 1 Bulldozer.
  - **accelerated:** 1000 gold; Barracks, Gold Mine, Vehicle Factory; 1 Miner, 2 Bulldozers, 2 Technicals, 2 infantry.
  - **contested:** 700 gold, 2 infantry, 1 Bulldozer: enough for one path (economy: Gold Mine + Miners; military: Barracks +
    Vehicle Factory; tech: UAV Factory + Barracks + Drone Infantry), not all.
  - **advanced:** 2000 gold; Barracks, Gold Mine, Oil Well piped to a Refinery, Rare Earth Mine, Chip Factory, UAV Factory; 2 Miners, 2 Bulldozers, 4 Drone Infantry, 4 infantry, 2 Technicals, 2 Engineer Technicals. As written: no Vehicle Factory or Embassy.
- **Sides:** each model plays every condition once as blue and once as red (side-swapped).
- **Repetitions:** 2, giving 32 runs (4 conditions). Runs sharing a condition and repetition share a seed: that matched set is the classifier's group.
- **Prompt:** your mission text, then the match rules (side, win condition, time limit, pause, cadence), then the standard rules primer. Identical for every model; fresh conversation each run.
- **Run mode:** headless; the game pauses while waiting for each reply; orders every 10 s of game time only; 25-minute game-time limit; destroying the enemy Construction Center wins, otherwise a draw.

## Running

```
py tools/experiments/run_experiment.py experiments/model-variance/plan.json --list      # the 24 runs
py tools/experiments/run_experiment.py experiments/model-variance/plan.json --dry-run   # free mock models (plumbing check)
py tools/experiments/run_experiment.py experiments/model-variance/plan.json --pilot     # paid check: one 5-min match per model
py tools/experiments/run_experiment.py experiments/model-variance/plan.json --paid      # real models: costs money
```

`--paid` needs `OPENROUTER_API_KEY`, runs the read-only key/pricing preflight, and caps each model's helper
(`budget` in `plan.json`: $1 and 2,200 calls per model), budgeting against the pinned host's own prices. Results append to `results.jsonl`; an
interrupted plan resumes where it stopped. Recordings go to `data/matches/<match_id>/`; rebuild classifier inputs with
`py tools/classifier_data/build_dataset.py`.

## Rough cost and time (estimate, not measured on this plan)

About 151 decisions per model per run, at about 4,400 prompt and 450 reply tokens each (the earlier duel's sizes):
roughly **$0.22 gpt-oss-20b + $0.20 mistral-nemo for all 24 runs**, and well under a cent for the pilot. gpt-oss-20b
also writes hidden reasoning tokens, billed as output, so its real cost may be a few times higher (still under $1).
At a few seconds per reply, one run takes about 10–15 minutes, so the plan is roughly **4–6 hours** sequentially.
