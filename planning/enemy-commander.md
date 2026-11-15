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

## Slice 1 as built (2026-11-14, Claude; acceptance check passes)

Files: `campaign/commander/` — `match.gd` (headless runner: fixed 1/60 s ticks, one seed for the combat dice, built-in balance values, the decision schedule, blue, outcome, state hash), `knowledge.gd` (red's view: what red units see now via `Forces._can_see`, plus dated reports; a report is dropped when a red unit looks at the spot and finds nothing), `orders.gd` (vocabulary, legal actions, validation, execution, tracking to completed or interrupted), `scripted_commander.gd`, `replay_provider.gd`, `blue_defender.gd`, `recorder.gd`. Runner: `tools/commander_match.gd` (`-- seeds=1-5 withdraw_at=0.55`, or `-- replay=<match id>`). Test: `tests/test_commander_replay.gd`.

- **Scenario:** blue has the starting base (Barracks, Vehicle Factory, Construction Center) with an infantry company and a technical. Red has a scout technical and two rifle formations at (900, 250 to 330), home (900, 290). The one known objective is `enemy_base`, at the centre of the blue buildings. A match ends when red is destroyed, the blue buildings are destroyed, every surviving red unit has finished a withdraw home, or after 480 s.
- **Orders:** targets are names (`enemy_base`, `home`, `contact:<id>` for a report red holds), so the action space is finite and a commander cannot aim at what it has not seen. Scout and withdraw set `disengage` on the formation (new in `Forces`: it keeps moving instead of stopping to fire); attack and defend stop to fire at anything in reach. A unit given a new order leaves its old one; an order left with no units is `interrupted` (superseded).
- **Decisions:** every 10 s, and on events (first contact, unit lost, order completed or interrupted) at most once a second. A decision may contain several orders, or none (carry on).
- **Scripted commander `scripted-probe` 0.1:** scout with the technical; on first contact (or when the scout's order ends) attack with the rifles and pull the scout home; withdraw everyone when strength falls below `withdraw_at` (personality, default 0.55). Annotations say why.
- **Blue defender `scripted-defender` 0.1:** every 2 s; when blue observes red within 160 of the base, each armed unit targets the nearest and closes to 80% of its reach; otherwise it walks back to its post. Its orders go into `inputs.jsonl`.
- **Replay:** `replay_provider.gd` serves red decisions by index and blue orders by tick; a replay never runs the commander or the defender.
- **Outcomes vary by seed** with the default personality: of seeds 1-6, four destroyed the blue base (210-293 s) and two withdrew (84-91 s).
- **Not yet:** the commander in the live world, a committed golden fixture (the replay test records and replays in the same run, so balance changes do not break it; a fixture can be added once the rules settle), red economy and `build_unit` (slice 2), external model provider (slice 3).

Reference datasets (for format and personalities, not training data): StarData (Brood War, BSD, 65,646 replays), MSC (StarCraft II macro actions, no stated data license), Blizzard StarCraft II replay packs (AI and Machine Learning License), microRTS bots.

## Slice 2 decisions (user, 2026-11-14)

| Topic | Decision |
|---|---|
| Red income | Red Miners: a red Gold Mine, Miner Vehicles hauling from red-owned deposits (the player's mining rules). |
| Catalogue | The player's full catalogue through `build_unit`. |
| Blue | The scripted defender also earns (income, a Gold Mine and Miner) and rebuilds its losses. |
| Commander behaviours | Three personalities: **rush** (early infantry waves to gain an advantage, a few extra Miners to keep gold coming, withdraws broken waves and sends the next, outscaled late), **turtle** (engineer works, walls and occupied bunkers at home; push the economy and trade to reach advanced tech), **balanced** (a blend). |
| Trade | Same rules as the player: red gets an Embassy and imports Steel, Advanced Munitions and Chips under the Diplomacy rules (meeting fee, per-unit price, delivery trucks from its own map edge that blue can intercept). Red's unlimited stockpile goes away: red vehicles need Steel like the player's. New order: `trade`. |
| Advanced tech | Bradley, Abrams and 105/155 mm artillery. Red artillery fires HE at blue targets red has observed (red's knowledge, the player's artillery rules). |
| Works sites | A fixed set of named defensive sites around the red base; `build_work` names the work (wall, bunker, minefield) and the site; `defend_position` at a bunker site occupies it. |

## Slice 1 acceptance check

A headless match on a fixed seed records a complete scout → attack → withdraw
sequence by the scripted commander against the scripted blue defender. Replaying
`inputs.jsonl` from the same starting state and seed gives an identical state
hash at every decision point and the same outcome.
