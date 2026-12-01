# Hard difficulty — improvement ideas

2026-11-30. Ideas only; nothing implemented. Grounded in the frozen lifecycle-defence traces (`outputs/commander-lifecycle-defence-20261130/comparison/lifecycle-evidence.json`) and the [six-loss diagnosis](commander-hard-loss-diagnosis-20261130.md). Snapshot source: `outputs/commander-lifecycle-defence-20261130/project/campaign/commander/difficulty_strategy.gd`.

## What the two Red losses show

| Fixture | Home point lost | Army at the time | Gold floated | Where the money went |
|---|---|---|---|---|
| infantry_rush Red Hard vs Easy | red_north 388 s | 7 infantry from 60 s to 300 s, then 4 infantry + 0 technicals at 360 s | 230–300g held from 120 s to 300 s | Two hub Miners, Embassy 60 s, UAV factory 240 s, Iron Mine 330 s, Steel Mill 420 s |
| armor Red Hard vs Medium | red_north 538 s | Flat ~3,600 HP from 60 s to 540 s; 5 infantry all game | 180–280g held from 120 s to 360 s | Embassy, UAV factory 240 s, Artillery factory 360 s, Iron 420 s, Steel 510 s |

In both games the opening buys tech while the opponent fields units, and the home point falls while Hard's only field force is away or rebuilding. The armor wave left for **blue_south** at 371 s and was still "attacking" there when red_north fell, and it was never recalled. The infantry wave died between 300 and 360 s, and red_north fell 28 s later. Easy's opponent fields three infantry formations by about 31 s.

## Ideas, ranked by expected value per effort

1. **Hard = Easy plus surplus (structural floor).** Run the native strategy's spending and allocation first, unchanged. Hard extras (tech branch, works, exports, oil, recon) may use only gold that Easy would have left unspent and units outside Easy's wave and defence. Hard then cannot field a smaller army than Easy at any point, and "Hard ≥ Easy" becomes something we can test: the army-HP curve must dominate Easy's in the mirrored fixture.
2. **Threat-gated greed.** Defer Embassy, UAV factory, Iron and Steel (and the two extra hub Miners against rush) until army HP reaches parity with the latest estimate of the enemy's field force, or until no enemy wave has been seen for N seconds. Against a detected early wave, switch to all-unit production until the wave breaks.
3. **Home-threat interrupt.** While a wave is out, an enemy force approaching a held outpost with odds above the local defence recalls the wave, or the nearest part of it, before the point falls. Interior lines make this cheap. Today `change_lane` fires 19–42 times but nothing defends home.
4. **Defend, then counter-punch.** Against Easy and Medium, let their scheduled wave break on works and the local company, then launch while their survivors regroup. Trigger on "enemy wave just took losses near our outpost" rather than a strength threshold. This uses Hard's fortification ability for the purpose it serves well.
5. **No float rule.** Cap the construction fund so gold above a ceiling (for example 150g) is spent on the strategy's core unit whenever recruitment is possible. `_save_investment` ring-fences half of the unreserved gold every tick; at about 11 g/s, a 1,200g branch means minutes with no reinforcements.
6. **Single-lane concentration.** Send the whole wave plus spare defenders to one target, chosen from recon as the weaker lane. Don't split or switch lanes mid-operation; replace repeated `change_lane` with "commit or withdraw".
7. **Attack only with a margin; relaunch only after rebuilding.** Bounded regroup stopped the 500 s stalls, but the Red infantry wave relaunched into the same defence and bled. Require odds of at least 1.3 for relaunch, or wait until the wave has its pre-loss HP back.
8. **Strategy-amplifying Hard rather than one tech overlay.** Hard rush is a better rush: earlier mass, focused targets, and woodland routes. Hard armor gets earlier breachers and artillery prep. Air and steel join only where the strategy uses them.
9. **Soften before contact.** Use attack drones and artillery already owned to fire on the target outpost for X seconds before ground arrival. Measure the defender HP removed, not orders issued.
10. **Drop low-yield economy until mid-game.** Fuel exports (3–7 orders per game), contested mines and oil expansion come only after the army reaches parity. Each currently competes with units in the first 600 s.

## Measurement ideas (cheap, do first)

- **Ablation flags.** Add `personality` toggles for each Hard addition (tech branch, opening Miners, works/garrisons, exports, recon gate, air) and run the six-loss fixtures with one addition off at a time. This estimates what each costs. The diagnosis explicitly lacks this.
- **Sample the enemy force in the probe.** Record opponent army HP every 30 s so that army-HP parity at 300/600 s becomes a continuous metric. Wins and losses with 27/36 timeouts are a weak signal.
- **Score by outpost-seconds and army-HP difference** as well as result. Add a second seed and one more map before claiming ordering.
- **Check the side asymmetry.** Both new losses are Red and both lost red_north first. Run a Hard-vs-Hard mirror to see whether the map or spawn favours Blue's north.

## Suggested first step

Do ideas 1 and 2 (surplus-only extras plus threat-gated tech) behind ablation flags in a new isolated snapshot copied from lifecycle-defence. Then rerun the four lifecycle fixtures and the two original Red losses. Acceptance: Hard's army HP is at least Easy's at 300 s and 600 s in each fixture, no home point is lost before 600 s, and Easy's 180 s parity is unchanged.
