# Enemy commander as a recorded decision system

## Restart brief - 2026-11-16

Handover prepared after the user's match summary request. No passivity correction
or second paid run has been requested. Resume the existing uncommitted tree; do
not reset to the committed baseline. The concrete next action is to audit the
brief and compact legal-action feedback against saved decisions, then propose a
small correction. Relevant entry points: primer.md and helper.py (compact,
legal_summary, build_user), shared orders.gd, and this run's decisions/execution.
Free acceptance should distinguish legal ground advance from current-contact
requirements for FPV strikes, and expose operator range/position requirements.
Do not force a scripted attack to make the models appear more competent.

Read the active handoff in planning/M1.md. The selected priority is now visible
two-model play. The two strategy axes remain settled; do not reopen that interview.
The user authorized committing the integrated training/art/EW and commander work
on 2026-11-16. Preserve remaining user-owned notes and unrelated UID files.
Save version is 22, with no migration. Baseline is committed as 38b17e3; subsequent
budget/preflight changes are uncommitted. The user authorized $3 total for the
real match. The user now reports it complete and asks why the armies did not attack.

Reviewed run: outputs/real-duel-47f8970ab2; match live-1794845953-10300.
Red is anthropic/claude-haiku-5.5; blue is openai/gpt-5.4-mini, both pinned to
OpenRouter. Read-only key/catalogue checks passed. Both models have returned
decisions and executed accepted orders, with no provider errors at initial check.
Final local ledgers total $1.27159705: red $0.23385730, blue $1.03773975.
The game auto-paused near 18:55 on red's 200-request limit, not its dollar guard;
blue made 171 calls. No terminal victory/draw was recorded.

Post-match: blue never issued attack_objective; it kept its main army at home.
Red's first accepted ground attack was at 1086.6s against a blue Technical. Five
attacks retargeted the same Bradley group, superseding previous orders; the first
base assault was at 1128.5s, seconds before pause. Both models repeatedly justified
holding a home screen while waiting for contacts/gold. Those conditions do not
prevent ground movement to the public enemy_base objective. Operators largely
stayed near home, causing repeated invalid strike attempts (red 27 rejected FPV,
1 accepted; blue 25 rejected, 15 accepted). The transport was functioning, but the
real-model decisions formed a passive defence/ISR loop. Do not substitute scripted
assaults or reopen the settled strategy classification to hide this behavior.

`PlayModelDuel.cmd` now starts two free labeled mock helpers and the normal visible
world in spectator mode. Both external controllers receive independent faction
observations, legal orders, memory namespaces and async connections. They produce
forces and attack through the ordinary world simulation. Spectator visibility is
render-only; it does not reveal hidden enemies to either commander.

Space/Pause, 0.5x-4x speed, camera/minimap navigation, dual provider/cost/status HUD,
victory, restart and both commanders' save/load state are implemented. Human army
input and selection/production controls are disabled in spectator mode. The
existing human-blue/scripted-red game remains available. `Model duel` in the world
connects to existing helpers; it does not configure or start them.

The last full Godot regression passed 58/58 before the budget changes. Final HUD changes were checked with focused
human/world/async tests and rendered duel acceptance; the screenshot was inspected
at planning/media/world-model-duel.png. Four Python provider-pinning tests pass.
The actual launcher smoke check also passes with both mocks completing decisions,
then automatic helper cleanup. See M1 for log paths and exact acceptance limits.

The async HTTP/1.0 completion repair is retained. Explicit helper backends
`--backend openrouter|anthropic --model <verified-model-id>` pin one provider/model
instead of switching providers on credit exhaustion. Legacy auto retains fallback.
The real launcher splits the authorized $3 local guard equally. Per-helper limits
are $1.50, 200 outbound attempts, 4096 output tokens, 60000 request bytes and low
reasoning effort. Conservative cost is reserved before sending and persisted in
a ledger; uncertain failures retain reservations, successful cost reports settle
them, and price ceilings constrain routing. These are local controls, not changes
to the account's provider-side credit limit. A limit pauses the spectator game.
Restart in the same game shares the allowance; a new launch creates a new run.
The 11 Python limit/pinning tests and four focused Godot budget/external/duel
checks pass. The real provider readiness check made no model calls before launch.

Uncommitted budget files: new tools/commander_helper/budget.py, preflight.py,
PlayRealModelDuel.cmd and tests/test_commander_budget.gd; modified helper.py,
launch_duel.py, provider/duel controller, Python tests and docs. M1 lists all paths
and verification logs. Do not stage user-owned planning/balance-data.md or unrelated
UID/import files. Ignored local match/ledger evidence must remain available.

Next: audit the brief/action feedback and propose a correction; implement only
when requested, with free verification before any new paid run. Do not start
another paid game automatically. Current bases/native faction
combat and model latency are asymmetric; paired side swaps and timing policy are
needed for a controlled comparison.

Duel recordings label both factions and retain binary snapshots/checkpoints;
deterministic replay still supports headless matches only. Loading resumes with
recording off and reissues fresh observations rather than serializing pending
HTTP calls. Helper history remains process-local. Windows computer-use has no
connected native pipe in this VS Code session; sandboxed shell startup is repaired.

## Agreed strategy refinement - 2026-11-15

The user selected two independent axes, giving nine combinations:

| Force preference | Rush | Turtle | Balanced |
|---|---|---|---|
| Drones | Early reconnaissance and repeated attack-drone raids; infantry screens operators. | Defended launch positions, surveillance and strikes against approaching forces. | Reconnaissance and strikes support ground advances when an opening appears. |
| Infantry | Frequent infantry waves with anti-armor support. | Garrisoned bunkers and reserves for counterattacks. | Infantry holds ground; specialists and vehicles support deliberate attacks. |
| Armor | Affordable armor prioritized for an early concentrated attack. | Protect the economy, accumulate tanks, then counterattack. | Armor leads attacks with infantry protection and reconnaissance. |

These are preferences, not exclusive catalogues. All need an economy and supporting
forces. Rush commits earlier with smaller forces; turtle invests more in defence
and preparation; balanced divides investment between pressure and security.
Difficulty and decision provider remain separate from both axes.

**First visible test: scripted Drones + Balanced**, confirmed by the user. The
second run will use the external model, after checking configuration and making
live requests non-blocking. No external calls are part of the first test.

Acceptance: launch the normal visible world into a blue-human/red-commander game;
red legally produces supporting forces, launches reconnaissance and attack UAVs
from its own stock, uses only faction knowledge, and operates while blue moves,
builds and fights. Identify the provider and provide an end/restart path. Preserve
the existing training, factory art, EW and headless recording/replay architecture.

## Historical decisions and implementation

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
- **Orders (updated 2026-11-16):** targets are names (`enemy_base`, `home`, `contact:<id>` for a report red holds), so the action space is finite and a commander cannot aim at what it has not seen. Scout and withdraw set `disengage` on either faction and hold fire until replaced, including after arrival. Recruited direct-fire formations attack/defend while continuing along their route, like human-controlled blue; artillery fires only when stopped. A unit given a new order leaves its old one; an order left with no units is `interrupted` (superseded).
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

## Slice 2 as built (2026-11-14, Claude; tests pass)

**Economy scenario.**
- Red has a base in the east: Barracks, Vehicle Factory, Gold Mine, Construction Center, UAV Factory and an Embassy. It also has two red deposits and starts with 600g, a technical, an infantry company and a Miner.
- Red's unlimited stockpile is gone. Red vehicles need Steel, as the player's do.
- Blue has a Gold Mine and a Miner. The scripted defender rebuilds toward `{miner 2, infantry 3, technical 1, anti_armor 1}`, and adds infantry when it has 250g spare.
- The match ends when either base is destroyed, or at the time limit (default 900 s).
- Test: `tests/test_commander_economy.gd`.

**Rules, shared with the player (`campaign/forces.gd`, `campaign/diplomacy.gd`).**
- **Engineer works.** `order_work`, `work_error`, `_engineers_at` and `_step_works` take either side. A site records its side, and the other side cannot take it over.
- **Bunkers.** One infantry company per bunker, either side. Red sheet formations get the player's bunker cover, armor and range bonus.
- **Artillery (parity update 2026-11-16).** Both sides use one selector: prefer a named contact if currently seen, alive, in range and clear of friendly ground formations; otherwise use the nearest eligible opposing ground formation/building. Commander `attack_objective` on a contact sets that preference. UAVs do not block friendly artillery or become its targets; neutral trucks and friendly buildings are not targets. No extra idle reload delay. HE still damages all objects in its blast; the safety guard protects ground formations.
- **Red trade.** `Diplomacy` with `side = "red"`. Its four trucks are red formations (`add_enemy_truck`) waiting off the east edge. They enter at (959, 290) and deliver to the red Construction Center. Blue can see and destroy them, and a destroyed truck's paid cargo is lost.

**Orders (`orders.gd`).**
- `build_work` (`units`: engineers, `work`: wall or bunker, `site`). Paid when a site starts. It completes when the work stands.
- Named sites (`match.gd` `RED_SITES`) are one cell west of red home:
  - north wall (870, 250)
  - north bunker (870, 270)
  - south bunker (870, 310)
  - south wall (870, 330)

  The gap at home stays open.
- Minefields are left out for red: a minefield still hits the first *red* unit to enter it, so mines need an owner first.
- `trade` (`action`: negotiate or import, `supplier`, `quantity`). It needs an operational Embassy.
- `defend_position` takes `site:<id>`. Infantry sent to a built bunker occupies it.
- Artillery given `attack_objective` stops at 80% of its range from the target.
- Trucks are listed with role `truck`; movement orders cannot use them.
- The observation adds:
  - `own.sites`: state, work, time remaining, occupant.
  - `own.economy.stockpiles`.
  - `own.economy.trade`: Embassy, suppliers, agreements, imports in transit, idle trucks.
  - A `cover` field on each unit, plus roles `engineer`, `artillery` and `truck`.

**Personalities (`scripted_commander.gd` 0.3).** Every personality runs one loop with its own numbers:
1. Trade.
2. Works.
3. Builds: Miners, then engineers, then the cheapest gap in the mix. It saves for a gap that is short of gold, or short of materials when it trades.
4. Garrisons.
5. Scout once, then mass at home.
6. Push at `attack_at` health (and after `push_after`), withdraw at `withdraw_at`, then regroup.

Idle engineers go home, which also clears them out of a bunker they finished in.

Results below are seed 1:

| | rush | turtle | balanced |
|---|---|---|---|
| Builds per decision | 4 | 3 | 3 |
| Miners | 3 | 4 | 3 |
| Works | none | both bunkers and both walls | both bunkers |
| Garrison | none | both bunkers | north bunker |
| Trade | none | Steel, batches of 4 | Steel, batches of 3 |
| Mix | infantry | infantry 3, Abrams 2, Bradley 1, 105 mm 1 | infantry 3, technical, BMP-2, Bradley, 105 mm |
| Push | from 450 HP at home | 1400 HP, from 420 s | 800 HP, from 150 s |
| What happened | waves of 3-4 infantry from 50 s, about every 60 s, each withdrawn when it breaks | works done by about 90 s; pushed 21 formations at 420 s and wiped out blue's 27 in 20 s | pushes at 170 s and 250 s |

**Test: `tests/test_commander_personalities.gd`** (about 2.5 minutes).
- Rule checks:
  - red works and blue lock-out
  - red bunker cover, armor and range, one company per bunker
  - red artillery fires on seen blue, and holds when blue is unseen or red is danger close
  - red trucks from the east deliver Steel, and a destroyed truck loses its cargo
- Rush: attacks by 90 s and again; builds only infantry and Miners; no trade or works; at least 3 Miners.
- Turtle (300 s): every work built; both bunkers held by infantry; negotiates and imports; fields Steel-built units; does not attack.
- Balanced (240 s): builds works, trades and holds a bunker; pushes after 150 s; replays with identical hashes.

**Not yet / to watch.**
- Red mines about 23 g/s with four Miners. The turtle hoards gold, and the blue defender cannot match its late push.
- No red fire-support or smoke orders; artillery fires on its own.
- Red never captures deposits.
- No commander in the live world.

## Slice 3: an external AI model as red's commander (2026-11-14, Claude; acceptance met)

**User decisions:**
- A helper program beside the game (option b).
- Claude Haiku.
- OpenRouter until its $40 limit is used up, then an Anthropic key.
- Headless first.

**How it fits:**
- `campaign/commander/external_provider.gd` is a decision provider like the scripted one. Each decision it posts red's observation, the legal orders, the context and the results of its previous orders to `tools/commander_helper/helper.py`, a local HTTP server on 127.0.0.1:8765 written in Python with no extra packages.
- The helper asks the model and returns orders. The match validates, executes and records them as usual.
- Each decision record also carries `provider`: the model's notes, backend, model name, tokens, cost and time taken.
- The manifest names the backend and model.
- Replay uses `inputs.jsonl` and never calls the model. `tools/commander_match.gd -- replay=<id>` now also reads the time limit from the manifest.
- Headless matches wait for each reply; the live game will need a non-blocking request.

**Routes.** The helper picks its route from whichever key is set in the environment:
- `OPENROUTER_API_KEY`: OpenRouter, model `anthropic/claude-haiku-5.5`, raw HTTP. Tried first.
- `ANTHROPIC_API_KEY`: Anthropic's Python SDK, model `claude-haiku-5-5`. Taken over automatically when OpenRouter returns HTTP 402 (credits used up).
- `--backend mock`: no model at all, for tests.

Keys live only in the environment, never in the repository.

**What the model gets:**
- **System prompt:** `primer.md` (rules, units, economy, defences, order format), plus an optional style brief (`personality=free|rush|turtle|balanced`).
- **Each call:**
  - its last five decisions;
  - the results of its last orders (accepted, or rejected with the reason);
  - events;
  - its own running notes;
  - a trimmed observation: rounded numbers, only buildable products with prices;
  - a summary of the legal orders.
- **Reply:** a strict JSON schema with `orders`, `annotation` and `notes`. Every order field is present, and unused fields are null; the helper drops the nulls.
- **Settings:** reasoning effort `medium`. A reply that isn't valid JSON is asked for once more.

**Measured, seed 1, model choosing its own strategy (`free`):**
- **180 s match:** 36 decisions, $0.033, every order accepted, exact replay.
- **Full match:** it destroyed the blue base at 494 s.
  - 99 decisions; 89 orders accepted and 2 rejected (Bradleys it couldn't yet afford).
  - 1 reply cut short; the re-ask now handles that case.
  - $0.106 in total. Each call is about 6,700 tokens in and 800 out, about 5 s and $0.001.
  - It replays with identical hashes at all 99 decisions.
  - Play: it opened with a Steel deal, extra Miners and a scout. It built and garrisoned both bunkers, shelled blue's forward force with three 105 mm guns spotted by a forward rifle line, then attacked with infantry and armor.

**Test:** `tests/test_commander_external.gd` (mock helper, free, about 80 s). It checks:
- the helper-down fallback (no orders, with the reason);
- `/info` and the manifest;
- that orders are carried out and recorded;
- that results are fed back;
- exact replay.

**Next:**
- Compare the model with the rush, turtle and balanced scripts over several seeds: win rate, valid-order rate, cost per match.
- Collect matches as training data.
- A non-blocking request for the live game.
- Balance: the model beat the scripted blue defender at 494 s.

## Slice 1 acceptance check

A headless match on a fixed seed records a complete scout → attack → withdraw
sequence by the scripted commander against the scripted blue defender. Replaying
`inputs.jsonl` from the same starting state and seed gives an identical state
hash at every decision point and the same outcome.

## Red and blue parity (2026-11-19)

Both commanders use one `Orders` catalogue (`faction` "red" or "blue") and the same simulation rules. Added for both: `return_to_base`, `land`, `board`, `unload` (aircraft and transports), trade `negotiate_export` / `export` / `cancel_export`, and Bulldozers as builders for `build_work`. Red aircraft fly, burn Fuel, fire, land on red pads and carry troops through the shared `Forces` functions; red aircraft wait on their pad instead of walking to a rally point. `tests/test_commander_parity.gd` runs one mirrored scenario per side and requires identical results. Still blue-only or red-only by scenario: the scripted red force lists no Helo/Air Factory or aircraft, and the scripted commanders do not yet choose the new orders on their own (external/model commanders see them in the catalogue).

