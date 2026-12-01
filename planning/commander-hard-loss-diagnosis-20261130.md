# Hard's six decisive losses — diagnosis before tuning

2026-11-30. Scope: the first isolated Fronts difficulty prototype, six decisive Hard losses from the 36-match batch, and their reverse-side fixtures. [Extracted evidence](../outputs/difficulty-work/diagnosis/evidence.json); original summaries under `outputs/difficulty-work/batch/`. No balance or gameplay changes are part of this diagnosis. Full regression, visual playtest, integration and a strength-ordering claim remain outstanding.

## Finding

Hard's added capabilities compete with the army they are supposed to support. It buys an air/industrial branch for every strategy, assigns rifle companies to individual defensive pieces, and permanently reserves a deposit guard. Its economy expands into Rare Earth Mines without a processor. The resulting force is smaller and has very few units available at staging. Reconnaissance and aircraft do not reliably become a coordinated attack. These are policy and execution problems to settle before changing combat values or granting resources.

This is a supported explanation of the observed behavior, not a controlled estimate of each policy's contribution to the losses. No ablation or tuned comparison was run.

## All six losses

Times are simulated seconds. First attack means a ground-wave phase transition, not first contact or aircraft fire. Army HP is the runner's force measure, including engineers/support; it is not damage-adjusted combat power.

| Strategy | Hard side / opponent tier | Opponent's first wave | Hard's first wave | Hard's first outpost loss | Defeat | Army HP at 600 s, Hard / opponent |
|---|---|---:|---:|---:|---:|---:|
| Infantry rush | Blue / Easy | 31, 3 formations | 483, 3 formations | 336.0, north | 1346.1 | 3587 / 12100 |
| Infantry rush | Red / Easy | 33, 3 formations | 960, 3 formations | 823.2, south | 1689.7 | 3867 / 12100 |
| Turtle | Blue / Easy | 421, 6 formations | 1006, 4 formations | 652.5, north | 1662.9 | 2600 / 6435 |
| Turtle | Red / Easy | 423, 5 formations | Never | 655.1, north | 1637.1 | 2800 / 6267 |
| Drone raid | Red / Easy | 126, 4 formations | Never | 774.7, north | 1069.9 | 3174 / 6527 |
| Armor | Red / Medium | 571, 5 formations | 1320, 4 formations | 802.5, north | 1704.9 | 3450 / 4550 |

Hard captures no enemy outpost in these six games. In all four games where it sends a ground wave, that happens after losing a home outpost. At 600 s it has only 30–76% of the opponent's recorded army HP.

The rush result repeats on both sides, as does turtle. Armor's reverse (`armor-medium-vs-hard`) times out: Blue Hard never sends a ground wave, loses north at 1422.5 and recovers it at 1767.3. Drone raid's reverse (`drone_raid-easy-vs-hard`) also times out: Blue Hard never sends a ground wave and loses north at 822.6. Thus side assignment changes whether those two disadvantages become terminal losses; it does not turn them into Hard victories. These are fixed-seed comparisons, not six independent strategy samples.

Actual execution in the replay samples:

| Hard fixture | First sampled Apache | Observed Hellfires expended, lower bound | Same-outpost ground/air proximity samples | Confirmed export receipts, lower bound, before costs |
|---|---:|---:|---:|---:|
| Blue infantry rush | 750 s | 24 | 0 | 840g |
| Red infantry rush | 660 s | 24 | 5 | 1260g |
| Blue turtle | 720 s | 40 | 0 | 1140g |
| Red turtle | 630 s | 40 | 0 | 1380g |
| Red drone raid | 780 s | 0 | 0 | 600g |
| Red armor | 810 s | 16 | 0 | 1200g |

Aircraft do fire in five fixtures, including Red turtle despite its absent ground wave. This supports a coordination problem, not a universal aircraft-execution failure. Every fixture has observed fuel export orders. **All six have zero rare-earth deliveries/chips in the shared mining counters, and no sampled completed mine at the guarded contested deposit.**

## Causes traced to policy

### The army pays for every capability before it can use it

`difficulty_strategy.gd::_init` raises miner/engineer targets, installs Steel trade and adds Bradley to Medium/Hard. Hard additionally enables the air chain and Apache production for **every** strategy, removes Chinook from the mix, and disables transport. This changes strategy identity as well as capability. Chinook removal cannot explain these six losses: none uses the helicopter-flank strategy.

The normal spending order in `scripted_commander.gd::_waves` is trade, structures, works, then unit recruitment. `_structures` can set the entire remaining unit budget to zero while saving for the next required building. Consequently this is more than the eventual cost of buildings: recruitment repeatedly waits while the branch is funded.

Both Hard rush sides complete Embassy, Iron Mine, Steel Mill, Helo Factory and one/two Rare Earth Mines; Easy rush completes no new buildings. The copied workbook prices the Embassy/iron/steel/helo branch at **1200g**, plus **250g per Rare Earth Mine**, before aircraft, works, miners, imports and agreements. Hard rush builds 14/24 infantry versus Easy's 55/60. Turtle Hard builds only 7 Abrams on each side versus Easy's 12/13, and 4/3 Bradleys versus 11/7. Armor Hard builds 5 Abrams, 4 Bradleys and 4 BMP-2s versus Medium's 7 of each. This establishes the production shortfall; an ablation is needed to assign its size to individual spending decisions.

### Fortification consumes the rifle reserve

`difficulty_strategy.gd::_waves` walks every built eligible defensive site and reserves a separate non-wave rifle company for it, changing its role to `reserved` before the base wave code runs. It also excludes `expansion_guard` and active raid IDs. There is no shared limit on the fraction of the army assigned to these jobs. The base attack pool then requires combat units within **60 map units of staging**; troops distributed among works/deposits cannot simply count toward that wave.

The forward construction gate uses a rifle within 8 map units of the previous piece. Pieces are only 1.2 map units apart, so a single nearby company can satisfy several successive occupation tests. Construction can therefore advance faster than distinct companies can man the resulting line, while the garrison loop still tries to allocate a company per built piece. `occupied_sites` in the diagnostic evidence is a proximity count and must not be read as distinct garrisons.

The permanent guard is selected independently of a funded mine project. Its ID is cleared only when the unit disappears; successful guard arrival, inability to fund the mine, changed ownership and changed priorities do not release it. There is also no explicit recall policy for units left at obsolete defensive sites after staging moves.

Concrete samples: at 300 s, armor Hard has four rifle companies, three assigned to works and one to the deposit. At 600 s, Blue turtle Hard has only two rifle companies left, one assigned to a site and the other to the deposit; **no ground combat unit is within 60 units of staging**. Sixteen sites are built, but only eight pass the broad 8-unit proximity test, which can count the same company repeatedly. After the first outpost loss, forward works are built around the remaining hold, drawing reinforcements into another garrison line.

### The 180 s fallback does not bound the total attack delay

The Hard gate temporarily replaces `attack_at` with infinity while massing and waiting for reconnaissance/Apache readiness. Its 180-second fallback restores the ordinary HP threshold, but leaves all normal staging, odds, siege/breacher and reservation requirements in force. The waits to 483–1320 s, and the two games with no wave at all, are therefore **not evidence of an infinite air-gate timer**. Relaxing that timer alone would leave the force-allocation problem.

Reconnaissance is repeatedly issued to an available Technical every 60 s, without requiring it to be idle or excluding a current scout assignment. A new scout order can replace the previous one. The armor replay's last sampled order book contains **16 superseded scout orders, three ended by unit losses, and no completed scout order**. Recon/combined counters are plan counters: they cannot prove arrival, fresh intelligence at the chosen target, or simultaneous support. `combined_attacks` increments only at a qualifying ground-phase transition and itself does not check actual aircraft participation.

The reverse error matters too: **Red Hard rush has an armed Apache and a ground attacker within 150 map units of blue_north at 1110 s, assigned to that same outpost, despite a zero combined counter**. That is late physical support, not evidence that reconnaissance informed the operation. Blue Hard rush's first ground wave at 483 s precedes its first sampled Apache at 750 s. Do not describe all six games as having no air participation merely because the counters are zero.

### Hub raids do not complete their job

Five of the six Hard sides issue no hub raid. Red Hard rush issues two: **1210–1304.1 s** and **1485–1604.05 s**. Both terminate with `units lost`; the closest sampled raider is still **814 map units** from the hub. There is no sampled damage to the opponent's hub buildings, and none of its initial hub buildings disappears by the last sample. This fails the agreed requirement for a force to reach and attack the economic hub; two issued raids are not two completed raids.

### Mining has an unfinished production chain

All six Hard sides complete one or two additional Rare Earth Mines. None completes an additional Gold Mine or a Chip Factory. The added `_plan` requires Iron Mine and Steel Mill but never adds Chip Factory. `mining.gd::_deliver` requires the appropriate processor to deliver rare earth, so those completed Rare Earth Mines do not establish an income/usable-chip benefit.

Securing a contested deposit is a separate assignment from choosing/funding its mine. A guard reaching a `secure:` waypoint is insufficient acceptance: a mine at that deposit must complete and deliver output. The replay evidence checks this explicitly rather than treating `mine_orders == 2` as two useful expansions.

### Fuel exclusion uses the wrong field

In `_trade`, `supplier.resource == "fuel"` attempts to protect fuel. The observation supplies a display label in that field (`"Fuel"`); the canonical key is `supplier.supplier == "fuel"`. Hard therefore negotiates fuel export agreements and exports fuel in the actual replay. This contradicts the policy's stated fuel reserve. Its flat free-stock threshold also does not account for queued military requirements or the import/export price spread.

Exports do execute; they are not merely a counter. Loaded shipments and their subsequent completion can be traced in Diplomacy state. Armor Hard's replay observes **12 fuel export orders and four paid fuel import orders of 20 units at 200g each**; its export unit price is 6g versus 10g to import. They must be evaluated as net proceeds after agreements and replacement inputs, not automatically counted as successful economic growth. No sampled `fuel_empty` flag is true for Hard in any of the six original matches. Fuel sales are a correctness defect and a future supply risk, not a demonstrated fuel-out explanation for these defeats.

## Verification and limits

The diagnostic harness lives outside the frozen project under `outputs/difficulty-work/diagnosis/`. `probe.gd` extends the unchanged normal Fronts runner and samples observations, order books, Diplomacy, building HP and mining state every 30 simulated seconds. It does not replace a provider or call a policy to obtain hypothetical orders. `test_replays.py` runs through `tools/run_regression.py::run_suite`, detects fatal script markers/timeouts, compares every original summary field except wall time (including final tactical state), and checks the implemented source/workbook manifest before and after. `summarize.py` produces `evidence.json` and asserts six-loss/reverse-fixture coverage, two absent Hard ground waves, zero combined counters and zero sampled fuel-out flags.

**Passed:** all six full replays match every original summary field except wall time, including final tactics; all implemented manifest hashes unchanged before/after. Runner suite `hard_loss_replays` passed in **1116.97 s**, followed by the final evidence-extraction assertions. [Verification record](../outputs/difficulty-work/diagnosis/verification.json); runner log `outputs/difficulty-work/diagnosis/regression/hard_loss_replays.log`. The probe's first sandboxed launch was denied permission to start Godot; the approved rerun completed successfully.

Sampling can miss short interactions. Ammo decreases give a lower bound on aircraft firing, not attributed damage. Joint-target proximity is a physical/ordering observation, not proof of effective coordination. Mining totals belong to the shared Mining object and combine both factions; the report does not attribute those totals to Hard. Export completion lower bounds require a previously observed loaded shipment to disappear with its carrier still alive (or a hub quantity reduction backed by live carriers), following the actual Diplomacy completion rules; they exclude unseen shipments and uncertain losses. No paid inference, new balance batch, full regression or visual playtest is part of this diagnosis.

## One next action

Create a **new isolated snapshot** for correctness changes: budget and bound defensive/guard assignments, tie mine expansion to a usable production chain, fix fuel-key handling, and make coordinated-attack acceptance measure actual participation. Preserve this first snapshot and its 36 results. Then compare the six loss fixtures and their reverse sides before numerical tuning. Full regression and a visual playtest remain required before integration.
