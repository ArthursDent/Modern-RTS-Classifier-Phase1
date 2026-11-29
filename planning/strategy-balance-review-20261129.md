# Test Version 1 strategy balance review

Reviewed November 29, 2026. The user subsequently authorized both workbook passes and the new commander behavior; implementation status is below. Scope: workbook, production and combat rules, commanders, and the two completed workbook-backed fronts batches. The six strategies need different advantages, counters and timings. Cheaper heavy combat units alone would also strengthen turtle.

## Implementation status

All four groups in First workbook experiments were applied together on November 29: suppression 10/5/3 per second, Artillery Facility 300g/45s, Helo Factory 450g/45s, Chinook 225g/35s and fuel multiplier 3. The user then authorized every conditional candidate: infantry 16s, Drone Infantry 30s and 125 attack, UAV Factory 200g, Apache 400g/50s and fuel multiplier 5, Air Factory 600g/60s, S300 attack 25. Twenty cells changed across the two passes; unrelated values, formulas and workbook features were preserved. First-pass and conditional-stage backups are in `outputs/strategy-balance-20261129/` and `outputs/strategy-conditional-20261129/`. Final workbook SHA256: `ff74f2b610a78d3a712288e924068021f8b2604c31e503be66d1935aa829e8b7`.

Focused checks cover direct workbook loading and world F6, fuel consumption, AA volley timing, weapons, actual aircraft sorties and paid fuel imports, smoke and breaching, supplied drone targeting, helicopter pickup/delivery and a save during an active two-sided lift. Controlled fixtures establish execution rather than natural timing or win rates; the natural raid opening and air-chain checks separately exercise construction from the usual fronts start. Full regression completed at 223/226 in 1,688 seconds; the three failures were resolved and passed targeted reruns. They were old aircraft price/fuel expectations, a logistics test that missed transient staging and captured payment too late, and an optional product-field access in commander offers. Affected fire-mission and breach checks also passed. All 226 suites are verified across the full run and focused reruns; evidence is in `outputs/fronts-strategies/verification.json`, with the original full-run failures preserved. Save version is 100; older saves are rejected. Edited workbook ranges were rendered and inspected.

The six selectable fronts plans are `infantry_rush`, `armor`, `air`, `helicopter_flank`, `turtle` and `drone_raid`; `balanced` and `infantry_technical` remain available. Use `PlayFronts.cmd helicopter_flank turtle` to watch a matchup. The batch runner defaults to six by six, including mirrors. The new tactics are confined to fronts providers; other map commanders retain their previous behavior. Workbook changes apply globally.

Rush avoids an unnecessary Embassy and uses observed weak lanes and flanking routes. Armor waits for its Breacher and artillery before committing, with siege fire and smoke support. Air buys Apaches and jets rather than Chinooks, sorties against observed valuable ground targets, and imports fuel when low. Helicopter flank reserves Barracks infantry for a single lift, starts ground pressure with loaded transport, and finishes each flight at its saved landing zone even when objectives change. Raid builds its UAV factory and Embassy, negotiates UAS access, allocates output and prioritizes observed supply units and guns. Commanders can buy up to two S300s after seeing aircraft or UAVs. Purchases reserve queue space, materials and crew. Shared integration fixes advance Red breach work and assign Red-produced units to Red's economy; tactical state survives saves on both sides.

No post-change match batch was run. The pending odds 2.0 baseline was not completed with the old workbook before implementation. Future comparisons therefore combine the odds change, workbook tuning and new behavior unless a separate control is run. The recommendations and proposed sequencing below retain the original review context; their conditions were superseded by the user's instruction to apply the changes.

## Match evidence

Each batch contains 25 games at a 1,800 second limit, including five mirrors. Each strategy has eight non-mirror appearances. Draws remain in the denominator.

| Strategy | Baseline wins | Odds and fill wins | Latest losses and draws |
|---|---:|---:|---|
| Balanced | 1/8 | 0/8 | 1 loss, 7 draws |
| Infantry and Technical | 2/8 | 1/8 | 2 losses, 5 draws |
| Armor | 0/8 | 0/8 | 2 losses, 6 draws |
| Air | 0/8 | 0/8 | 3 losses, 5 draws |
| Turtle | 5/8 | 7/8 | 0 losses, 1 draw |

Baseline: Red 6 wins, Blue 4, 15 draws. Odds and fill: Red 4, Blue 5, 16 draws. These saved results correct the handoff's older claim: turtle won eight of nine decisive games, including its mirror. Blue Infantry and Technical beat Red Air in the ninth.

Attacking and converting advantages into captures are the main problems suggested by these results. Balanced versus turtle lost 42 formations to 12; infantry versus turtle lost 73 to 6. Red Armor versus Blue Balanced lost 21 versus 47 but still timed out. Turtle preserves its army, launches later and targets four Miners against armor's two. Tactics and economy are confounded.

The latest completed batch used odds 1.5. Current source uses odds 2.0 and doubles the count of enemies near works; that batch remains pending. A higher launch threshold may also increase draws.

## Six different ways to win

| Strategy | Winning opportunity | Required execution | Intended counter |
|---|---|---|---|
| Infantry rush | Concentrate cheap troops before expensive production pays off | Scout the weaker lane; use woods, smoke and transport; avoid unnecessary opening infrastructure | Prepared works and a mobile counterattack |
| Armored breach and assault | Open a protected lane and send infantry through to capture | Coordinate armor, Breacher, infantry and artillery or smoke | Anti-armor screen, mines, supply raids and pressure on the other lane |
| Air power | Strike armor, guns and logistics across terrain | Attack aircraft, ground spotting, fuel and repeated sorties | AA, dispersion, woods concealment and attacks on air infrastructure |
| Helicopter and infantry flank | Bypass the defended approach and create a second threat | Load near the pickup point, choose a covered flank landing zone and coordinate ground pressure | AA around landing zones and an infantry reserve |
| Turtle | Preserve forces, invest and counterattack after a failed assault | Cover both lanes and recognize when to move out | Artillery, supply raids and simultaneous pressure |
| Drone raid | Trade replaceable UAVs for valuable exposed units and disrupt reinforcement | Supply operators, scout and prioritize trucks, Miners, guns and isolated armor | Jammers, AA, concealment and hunting operators |

All six need ground troops to capture outposts. Air and drones can be the primary investment while infantry completes the win condition.

The existing personalities do not validate all six. Infantry and Technical is not a pure rush. Armor buys no Breacher. Balanced and turtle list artillery but never build its dedicated facility; neither batch produced any artillery. Air combines Apaches and Chinooks and has no jet construction plan. Its transport routine delivers along the home-to-objective line rather than choosing a flank. Eligible riders are near forward staging while the Chinook starts at the rear hub, creating an expensive pickup problem. No fronts drone personality exists, and the shared drone routine does not add a UAV Factory to the construction plan. Every fronts personality also inherits Embassy construction, even when its intended opening does not need trade.

## First workbook experiments

These are starting hypotheses. Compare one group at a time after the pending odds 2.0 baseline, keeping commander behavior fixed within each comparison.

| Group | Sheet and cells | Current to proposed | Purpose and risk |
|---|---|---|---|
| Assault suppression | Global Settings B25, B48, B49 | 20 to 10; 10 to 5; 6 to 3 per second | Restore the rates in the agreed combat design. Slower suppression may give exposed infantry time to close; it also helps exposed defenders. |
| Support access | Buildings B44, C44 | Artillery Facility 500 to 300 gold; 60 to 45 seconds | Make siege and smoke support accessible. Requires commanders to build, advance and deploy guns. HE currently bypasses direct-fire cover in its damage calculation, so artillery is a promising existing answer to works; turtle can use it too. |
| Helicopter access | Buildings B53, C53 | Helo Factory 600 to 450 gold; 60 to 45 seconds | Reduce the investment before first aircraft. On fronts, Iron Mine, Steel Mill and Helo Factory currently cost 1,100 gold before aircraft; proposed total 950. Other starts also need oil infrastructure. |
| Infantry lift | Vehicle Information Sheet P45, R45, B46 | Chinook 300 to 225 gold; 45 to 35 seconds; fuel multiplier 6 to 3 | Make one useful transport affordable. Keep 300 HP and capacity 24. Fix pickup and flank behavior before judging this group. Cheap replacement fleets are a risk. |

Keep infantry health and rifle damage, tank health and damage, global movement and global range unchanged initially. Infantry already supplies 300 formation HP for 50 gold. Infantry buffs improve bunker occupants; Abrams buffs improve turtle's main investment. Raising bunker prices does not weaken the free starting bunkers. Keep existing cover and flank multipliers in the first experiments.

## Conditional follow-up candidates

| Strategy or counter | Sheet and cells | Current to candidate | When to test |
|---|---|---|---|
| Infantry rush | Infantry R3 | 20 to 16 seconds | If a properly executed rush still arrives too late. This increases production capacity 25 percent and also strengthens defensive replenishment. |
| Attack helicopters | Vehicle Information Sheet P50, R50 | Apache 450 to 400 gold; 60 to 50 seconds | After separating attack aircraft from transport purchases. In eight latest non-mirror air appearances, commanders produced 25 Apaches and 22 Chinooks, spending 11,250 and 6,600 gold respectively before infrastructure. |
| Air fuel | Vehicle Information Sheet B51 | Apache multiplier 8 to 5 | If fuel telemetry confirms excessive starvation. A well supplies 6 Fuel/min; one continuously airborne Apache and Chinook currently demand 14 before ground forces, proposed pair 8. |
| Jet access | Buildings B54, C54 | Air Factory 800 to 600 gold; 75 to 60 seconds | Only with a jet commander and AA opposition. Existing air results contain no jet evidence. Keep bomb damage and ammunition initially. |
| AA engagement | Vehicle Information Sheet F37 | S300 attack 500 to 25 | Test separately alongside aircraft and UAVs. Four launchers currently deal 2,000 guaranteed damage per full-health volley every four seconds, ignoring armor; aircraft have 200 or 300 HP. Candidate: 100 per volley, killing a 300 HP helicopter on the third volley, about eight seconds after the first. This large reduction needs focused checks. Keep range and reload fixed. |
| Drone availability | Buildings B19; Infantry R6 | UAV Factory 250 to 200 gold; operator training 40 to 30 seconds | After a raid commander builds the factory, sets output and receives stock through normal logistics. Keep capacity 10 small UAVs/min and attack 100 initially. |
| Drone lethality | Infantry F6 | 100 to 125 damage | Only if supplied raids against exposed valuable targets still underperform. Current expected damage into an unarmored trench occupant is 40 from 80 percent hit chance and 50 percent damage; candidate 50. Bunker armor reduces this further. Preserve incentives to raid exposed targets. |

Keep turtle's economy policy initially while testing assault tools. If it still dominates, compare equal Miner policies before attributing the result to unit stats. Raising outpost income first would reward initiative but also amplify an early capture into a snowball.

## Workbook traps

- Buildings A27 is named `Trenches`, which the loader does not recognize. Displayed 10 gold and 8 seconds are ignored; active built-in values are 25 gold and 10 seconds. Adding its loader mapping would activate cheaper defenses and must be treated as a separate balance change.
- Infantry B8/B11 display ISR and explosive launch costs of 30/50 gold. Actual launch code consumes UAV stock and charges no gold. Lowering these cells will not make raids cheaper. Manufacturing adds stock without a recurring gold charge.
- Breacher stats copy the Bulldozer after workbook loading. Buffing the Bulldozer also changes construction units. Breach times are code constants: trench 10 seconds, mine piece 5, river 20.
- Bunker ground cover and armor are code rules. Workbook construction health is separate from the occupant's health and its 75 percent direct-fire cover.
- Blue uses hauling and Red receives instant stock. Near-even aggregate side wins do not establish logistics parity. Older built-in-value batches and the November 14 balance harness cannot be treated as current workbook evidence.

## Verification and next action

Review acceptance: independently aggregate the 50 saved games, check proposed cells against the workbook and loader, distinguish current code from completed runs, and identify execution requirements for all six strategies. These checks passed. Proposed values remain untested; no workbook or gameplay experiment was run.

Next action: complete the unchanged-workbook odds 2.0/works batch and record its workbook and code identity. Then test the suppression group with fixed commanders. Add missing strategy behavior separately and compare each workbook group against that fixed behavior.

Screen both colors against a prepared turtle and a mobile opponent. A flank test must actually load and deliver infantry to a flank; a breach test must use the Breacher and support; a raid test must receive stock and strike useful targets. Track first useful attack, spending, losses by type and value, fuel shortages, logistics waits, captures retained and result. The existing timeline's army field excludes aircraft and cannot establish first aircraft arrival.

Six strategies require 30 ordered non-mirror games, plus six optional mirrors. Repeat with independent seeds if supported, otherwise controlled start variations clearly labeled. Aim for 30 to 70 percent wins per strategy with draws in the denominator and fewer than 20 percent time limits overall. Three to seven wins out of ten is an initial screening range, not statistical proof. Confirm global workbook changes on original and two-site starts before adopting them; fronts results do not certify those maps.

## Evidence

- [Baseline summary](../outputs/fronts-batch/workbook-baseline-20261129/summary.md) and JSON files beside it.
- [Odds and fill summary](../outputs/fronts-batch/odds-fill-20261129/summary.md) and [timelines](../outputs/fronts-batch/odds-fill-20261129/review.md).
- [Workbook](../balance/RTS%20Buildout.xlsx), [loader](../campaign/balance.gd), [production](../campaign/production.gd), [fronts commander](../campaign/commander/fronts_commander.gd), [shared commander](../campaign/commander/scripted_commander.gd).
- [Forces](../campaign/forces_core.gd), [AA](../campaign/anti_air.gd), [fuel](../campaign/fuel.gd), [breaching](../campaign/breaching.gd), [agreed combat design](combat-rules.md).
