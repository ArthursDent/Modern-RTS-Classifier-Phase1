> Historical analysis from 2026-11-14, not current tuning advice. Later user decisions supersede these numbers; see [production.md](production.md). Do not rerun the harness as cleanup: it overwrites user-owned balance-data.md.

# Balance report · 2026-11-14

Overnight task: build a headless balance harness and use it to check the placeholder numbers. The harness is [tools/balance_sim.gd](../tools/balance_sim.gd). It changes no game code and no workbook: it sweeps numbers in memory, restores them after each sweep, and writes [balance-data.md](balance-data.md) (every table, regenerated each run). This report is the readable part: what the data says and what I would change. **Nothing below has been applied.** The numbers are your call, and several live in the workbook, which I did not touch.

Rerun: `godot --headless --path . --script res://tools/balance_sim.gd` (about 25 s; add `-- quick` for a 3 s smoke run). It exits 1 if a soak invariant fails. It reads the balance workbook the same way the game does, so close Excel first; if the workbook cannot be read it falls back to the code defaults and says so at the top of the data file.

## Recommended numbers

| # | Setting | Now | Recommended | Where it lives | Evidence |
|---|---|---|---|---|---|
| 1 | Explosive drone damage | 25 (Drone Infantry sheet, FPV Drone row) | **100** (the workbook's Medium Attack UAV row already says 125 for 50g) | workbook, Attack cell of the Drone Infantry row | B1 |
| 2 | Miner load rate | 5 g/s | **2.5 g/s** | workbook "Game Placeholders" tab, row "Miner load rate (g/s)" | C1, C2, D3, E |
| 3 | Armored raider HP | 220 | **180** (armor 50%, gun 1.6x, penetration 30%, speed 38 stay) | `ARMORED_RAIDER` in `campaign/forces.gd` (no workbook row yet) | A2, A3, A6 |
| 4 | ISR flight time / speed | 90 s / 12 u/s | **keep** | Game Placeholders tab | B3 |
| 5 | Explosive drone flight time / speed / cost | 45 s / 20 u/s / 50g | **keep** | Game Placeholders tab | B2 |
| 6 | Miner capacity, Gold Mine baseline and cost, miner speed | 100, 1 g/s, 250g, 65 sheet (16.3 u/s) | **keep** | workbook | C1, C3, C4 |

## 1. Explosive drone: 25 damage is too small to be worth 50g (B1)

At the sheet's 25 damage (18.8 against the raider's 50% armor, since the drone penetrates half of it):

| Sheet damage | Strikes to kill a rifle squad (100 HP) | Gold | Strikes to kill the raider (180–220 HP) | Gold |
|---|---|---|---|---|
| 25 (now) | 4 | 200g | 12 | 600g |
| 50 | 2 | 100g | 6 | 300g |
| 100 | 1 | 50g | 3 | 150g |
| 125 | 1 | 50g | 3 | 150g |

A rifle squad deals about 60 damage a second, so a 25-damage strike is 0.4 s of one squad's fire for 50g. The drone's job is reach (it strikes a target 290 units away in 15 s) and it should kill something for that price. **At 100 damage one 50g drone removes one rifle squad, and three remove the armored raider (150g, about the price of one Anti-Armor Technical).** Damage above 100 buys nothing against 100 HP squads, so 100 is the lowest number that does the job.

Reach and timing are fine as they are (B2): at 20 u/s the strike lands in 5 s at 100 units, 10 s at 200, 15 s at 290. Flight time never limited a strike (30, 45 and 60 s give identical results), the 300-unit range limit does: a target at 320 units is never hit, the drone turns back and lands. If you want flight time to matter, shorten it; at 12 u/s a 290-unit strike needs 24 s.

The ISR drone watches for 43 s at 280 units with 90 s of flight (12 u/s). Dropping to 60 s leaves 13 s on station; going to 120 s gives 73 s. 90 s is a reasonable middle, so I would keep it.

## 2. Mining pays too much, too fast (C, D, E)

- A miner next to its Gold Mine earns **about 260–287 gold per minute**. It costs 75g, so it pays itself back in about 17 seconds of work. The treasury starts at 100 g/min.
- A 250g Gold Mine plus one miner at 30 units pays back in **1.0 minute**; with four miners in **0.5 minutes** (C4).
- One near miner funds a whole Vehicle Factory building Technicals or Anti-Armor (they absorb 200–225 g/min), and two fund a factory of Abrams (525 g/min) (E). Past two or three miners per factory gold stops being the limit; production time is.
- In the 30-minute soak with a simple player the treasury hoards **34,000 gold** by the end (28,100 hauled by miners), far more than the player spent (2,340). The player is limited by the build queue, not by gold.

**Recommendation: halve the load rate to 2.5 g/s** (leave capacity at 100). A near miner then earns about 140 g/min (payback 32 s) and the soak hauls half the gold (14,300 vs 28,100). The distance incentive stays strong: a miner 300 units (1250 m) away earns 52% of a near one at 2.5 g/s, against 41% at 5 g/s (C2). Halving the rate softens the penalty a little because loading becomes a bigger share of each trip, so section 3 still holds.

If you would rather keep the sheet's 5 g/s, the other levers are the miner's price and a cap on miners per mine. A 200g miner would take about 46 s to pay back at 260 g/min (arithmetic from C1, not a sweep). Finite deposits, from your backlog, would limit total mining in a way no rate change can.

## 3. Distance incentive works as designed (C1, C3)

With the workbook's miner speed (65 sheet = 16.3 u/s), one miner earns:

| Mine to deposit | Gold/min | Share of near |
|---|---|---|
| 10 units (42 m) | 287 | 100% |
| 60 units (250 m) | 220 | 77% |
| 100 units (417 m) | 187 | 65% |
| 200 units (833 m) | 133 | 47% |
| 300 units (1250 m) | 107 | 37% |
| 400 units (1667 m) | 87 | 30% |

Building 100 units further out costs about a third of a miner's income, and 300 units out loses nearly two thirds. That is a clear reason to build close without making a slightly bad placement a disaster. Faster miners would flatten it (150 sheet: far/near 59%) and slower ones steepen it (24 sheet: 21%), so **keep the workbook speed**. The bare Gold Mine baseline (1 g/s) is the same everywhere.

## 4. Armored raider: slightly too tough for a mixed 300g defense (A)

Raid against stationary defenders at the raid goal, plain raid (two rifle squads) first for context: every defender mix repels it; six Infantry lose 39% of their hit points. With the armored raider added (A2, 220 HP, 50% armor):

| Defenders (all 300g unless stated) | Outcome | hp lost |
|---|---|---|
| 6 Infantry | **breached** | 100% (all six die) |
| 3 Technicals (machine guns) | **breached** | 100% |
| 2 Anti-Armor Technicals | repelled | 0% |
| 1 Anti-Armor + 3 Infantry | repelled | **53%** |
| 1 Abrams (350g) | repelled | 0% |
| 2 BMP-2 (400g) | repelled | 7% |
| 1 Bradley + 2 Infantry (325g) | repelled | 28% |

So anti-armor is exactly what the raider asks for, which was the point. Two issues: rifles alone are not just weaker but hopeless (even a 150 HP raider wipes six Infantry, A3), and a mixed force with one Anti-Armor loses more than half its hit points, which feels punishing. My target (A6): rifles and technicals alone are not enough, 1 Anti-Armor + 3 Infantry repels it losing at most 45%, 2 Anti-Armor lose at most 35%, 1 Abrams at most 25%. Of the 45 settings in the fine sweep, 26 meet it; the nearest to the current ones is **180 HP, 50% armor, gun 1.6x**, which drops the mixed loss from 53% to 26%. Raising or lowering the armor class barely moves anything because Anti-Armor penetrates almost all of it. Gun strength and speed (A5) matter less than HP: a 1.0x gun brings the mixed loss to 45% at 220 HP.

Results move in steps (26%, 45%, 53%, 63%) because combat resolves in 0.8-second volleys; do not read the exact percentages as precise. HP 150 to 180 is the safe zone.

## 5. Soak: 30 minutes, no failures (D)

The harness runs 30 simulated minutes of a simple player with two Gold Mines, production in three buildings, drones on raids, and a raid every four minutes (alternating armored and plain). Across eleven 30-minute runs (the current numbers twice, defenders left at their spawn point, six mining variants and two raid-stress runs that start a raid every 60 s and 120 s) it found **zero invariant failures**:

- gold never negative or non-finite, and the books balance to 0.000 (start + treasury + baselines + hauled − spent = end);
- no drone outlived its flight time or its squad, and none was still up at the end of any run;
- every raid ended, miners always kept delivering, nothing exceeded 300 units;
- two identical runs matched exactly (gold 34,675.71 both times, so the simulation is deterministic).

What the soak says about play:

- Raids come from the east along the same road as the central Gold Mines. **With no forward defense the raiders walk through the miners: 28 miners were lost over seven raids against 4 when defenders stood just east of the mines** (and 19 infantry died at that forward line instead of 7 at the outpost). The mines are exposed by position, which is worth knowing when you decide where raids spawn and how mines get protected.
- With defenders on that forward line six of seven raids were repelled; one got through. Without it all seven were repelled but the miners paid for it.
- At a raid every 60 s the soak player repels only 2 of 27, at every 120 s 3 of 14: the economy and production cannot keep up with that pressure, which is a reasonable ceiling for later enemy production.

## Caveats

- Defenders stand still and shoot the nearest enemy. There is no player micro, no fog, no walls, bunkers or minefields, and no artillery in these runs. A real player does better than the harness on all of those.
- The soak player is deliberately simple and capped at 16 defenders, so its gold hoard overstates how much a real player would hoard. The conclusion that production time rather than gold limits spending comes from the build-queue arithmetic (E), not only from the soak.
- Everything is placeholder: the raider is not in the workbook, the drone damage conflicts between two sheet rows, and the Game Placeholders tab holds guesses. These are recommendations, not measurements of a finished game.
- The soak player queues through `Production.queue_error(id, product, gold)` without a material stockpile. If supplier materials become required for vehicles (an uncommitted change was in progress), the soak would stop building them; rerun and check the "units made" row.
- Numbers came from the workbook as it stood on 2026-11-14: miner and Bulldozer 65 sheet speed, technical 70, infantry 25, 24 changes from the code defaults.

## To apply

Nothing was applied. If you agree: set the Drone Infantry FPV attack to 100 and the miner load rate to 2.5 in the workbook, press F6, and change `ARMORED_RAIDER.hp` to 180 in `campaign/forces.gd` (a workbook row for the raider would be better and is a small follow-up). Then rerun the harness and the full regression.
