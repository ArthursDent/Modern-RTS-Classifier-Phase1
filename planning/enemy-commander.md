# Enemy commander as a recorded decision system

Agreed with the user 2026-11-14. The game is both a playable RTS and a source of
training data for a learned commander.

## Principle

Observation → commander → structured order → simulation → outcome.

- The commander gets a snapshot of only what its faction knows and returns
  structured orders. The simulation validates and executes them. A scripted
  commander, a replay of recorded orders, a human, and a learned or external
  AI model all sit behind the same interface (a *decision provider*).
- Recording a scripted commander trains a model to imitate that script. To
  distil a particular AI model, that model must supply the decisions through
  this interface, or label recorded observations with the order it would give.
- Any explanation a commander gives is an optional annotation. The training
  signal is what it knew, what it chose and what happened.
- Full world state goes in a separate evaluation record that no commander ever
  reads, so mistakes can be analysed without teaching the use of hidden
  information.

## Agreed decisions

| Topic | Decision |
|---|---|
| Cadence | A decision every 10 s of simulation time, plus an immediate decision on key events: first contact, a unit lost, an order completed or failed. |
| Blue in data matches | A scripted blue defender (a few variants, as the fixed evaluation opponents). Live games against the user use the same record format; replay uses the logged human orders. |
| Enemy economy | Slice 2. Slice 1 uses a fixed red force; `build_unit` is in the vocabulary but reported as unavailable. |
| Storage | JSON Lines under `data/matches/<match id>/`, gitignored. One small golden replay fixture is committed under `tests/fixtures/` for the regression test. |

## Layout (slice 1)

- `campaign/commander/` holds rules only, no rendering, so the same code runs in the
  world and in a headless match runner (like `tools/balance_sim.gd`).
  - Red-side observation with the same fog rules as blue: what red units see now,
    plus dated last-seen reports; known objectives.
  - Available actions: the legal orders now, eligible units, costs, constraints.
  - Providers: scripted (personality and difficulty parameters), replay, and
    later external (a model or human through a file or socket).
  - Validation and execution: accepted or rejected with a reason. Execution is
    followed to interrupted or completed.
- Order vocabulary v1: `scout_area`, `attack_objective`, `defend_position`,
  `withdraw`, `hold`, with `build_unit` added in slice 2. Orders address
  formations (company-scale units) by id, not individual soldiers.

## Records (one folder per match)

| File | Contents |
|---|---|
| `manifest.json` | Match id, map seed, game version, save version, commander id, version, personality and difficulty, blue opponent, start time. |
| `decisions.jsonl` | Per decision: context (match id, sim time, decision index, trigger), observation, available actions, decision (order, target, units, parameters), optional annotation. |
| `execution.jsonl` | Per order: accepted / rejected (reason) / interrupted / completed, with sim times. |
| `outcome.jsonl` | Periodic and final: losses on both sides, resources, territory (deposits, objectives), match result. |
| `evaluation.jsonl` | Full world state at each decision point (both sides). Never read by a commander. |
| `inputs.jsonl` | Every order from both sides with its sim time, used for replay. |

## Development path

1. Interface and recorder with a simple scripted commander and reproducible matches. **(slice 1)**
2. Collect demonstrations across maps, opponents, personalities and difficulties; optionally human or AI-model decisions through the same interface.
3. Train an imitation model: observation plus relevant history to the demonstrated order. Strategic decisions first.
4. Evaluate on unseen matches: valid-order rate, economic efficiency, losses and win rate against fixed opponents. Matching recorded decisions alone does not establish good play.
5. Run the learned commander in Godot by swapping the provider; observation, validation and execution rules stay the same.

## Slice 1 acceptance check

A headless match on a fixed seed records a complete scout → attack → withdraw
sequence by the scripted commander against the scripted blue defender. Replaying
`inputs.jsonl` from the same starting state and seed gives an identical state
hash at every decision point and the same outcome.
