# Strategy followup after opening repairs

2026-11-29. Independent read-only analysis of the completed 108-match baseline, followed by this requested planning record. No matches, paid calls, code edits or workbook changes were performed for this analysis. The principal owns execution fixes and any subsequent run.

## Observable acceptance check

After natural openings pass on all three fixtures, run the bounded 16-match set below with the unchanged workbook and the same seed, limits and declared starts as the completed baseline. All matches must complete without script errors or rejected orders. Record whether repaired commanders actually deliver their signature actions, then compare the same pairings and orientations against the baseline. This is a mechanism and direction check, not enough evidence to certify the 30-70% full-matrix target.

## What the existing results establish

The [three-map assessment](../outputs/strategy-batch/original-two-site-mirrored-20261129/assessment.md) reports 36 completed matches per map. Original and Two-site meet the under-20% time-limit target; Fronts has 20/36 time limits. Each ordered pairing ran once.

Helicopter flank's 0/10 record on every map includes confirmed execution defects. Removing its ten matches per map removes two wins from each other strategy. The remaining non-mirror records are:

| Strategy | Original | Two-site | Fronts |
|---|---:|---:|---:|
| infantry_rush | 4/8 | 3/8 | 1/8 |
| armor | 6/8 | 0/8 | 0/8 |
| air | 2/8 | 7/8 | 0/8 |
| turtle | 8/8 | 2/8 | 3/8 |
| drone_raid | 0/8 | 7/8 | 2/8 |

These are wins per eight side-games, with time limits retained as non-wins. They are descriptive controls, not corrected estimates of future balance. Fronts rush and drone's previously reported viability depends partly on beating a broken helicopter opening.

## Execution defects and balance hypotheses

**Do not infer aircraft dominance from Two-site air's 9/10 score.** In [air versus armor](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-air-vs-armor.json) and [armor versus air](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-armor-vs-air.json), air wins at 298/294 simulated seconds without aircraft. Its first sampled attacking phase is 90 seconds; armor never reaches an attacking sample. Air also beats turtle at [677 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-air-vs-turtle.json) and [292 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-turtle-vs-air.json), without aircraft. In Original, air loses to turtle at [870 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-turtle-vs-air.json) and [871 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-air-vs-turtle.json), also without aircraft. These are primarily opening and ground-force outcomes. The natural infrastructure repairs must precede aircraft-price conclusions.

**Armor's equipment gate is the smallest next commander change to investigate.** `campaign/commander/fronts_strategy.gd::_waves` requires both a Breacher and artillery in the opening massing phase before any ground wave. The Two-site fixture already has a gun, but the commander can lose before obtaining its Breacher. [Drone versus armor](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-drone_raid-vs-armor.json) ends at 298 seconds and [armor versus drone](../outputs/strategy-batch/original-two-site-mirrored-20261129/two_site-armor-vs-drone_raid.json) at 461 seconds; armor never reaches a sampled attack. This is a brittle opening policy, distinct from evidence that armor weapon or price numbers are wrong.

Minimal recommendation, contingent on the repaired opening traces: allow an ordinary infantry/mobile response under the existing strength and sight-based odds rules while siege equipment is pending. Keep the equipment prerequisite for a deliberate breach assault. Do not turn armor into infantry rush by globally deleting its siege requirement or reducing every attack threshold. Verify that its later equipped assault actually performs breach work, rather than treating the presence of a Breacher as success. The principal may first establish whether the existing siege gate still causes the observed failure after construction fixes.

**Original turtle's economy is a balance hypothesis.** In [turtle versus armor](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-turtle-vs-armor.json) and [armor versus turtle](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-armor-vs-turtle.json), turtle wins at 971/993 seconds. At the end it fields three to four Abrams, two guns and four Miners, against armor's one Abrams and two Miners. Against rush it wins at [592 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-turtle-vs-infantry_rush.json) and [596 seconds](../outputs/strategy-batch/original-two-site-mirrored-20261129/original-infantry_rush-vs-turtle.json), with three Abrams and a gun while rush retains nineteen infantry companies. This supports investigating economy and composition, but does not isolate either cause.

The smallest possible numeric experiment is an explicit `FRONTS.turtle.miners` override from inherited 4 to 3 in `campaign/commander/fronts_commander.gd`. It is a candidate for a later isolated test, not an applied recommendation: turtle has only 2/8 wins on Two-site after helicopter exclusion and 3/8 on Fronts, so a global nerf could worsen those maps. Do not combine it with opening repairs in the first comparison.

**Fronts draws do not justify blindly lowering odds.** The [Fronts review](../outputs/fronts-batch/six-strategies-20261129/review.md) shows repeated attack and regroup cycles. [Armor mirror](../outputs/fronts-batch/six-strategies-20261129/armor-vs-armor.json) sends multiple waves and captures one outpost at 1492 seconds before timing out. [Armor versus air](../outputs/fronts-batch/six-strategies-20261129/armor-vs-air.json) also repeatedly attacks. Complete siege actions, fire missions and capture follow-through need checking before changing the shared `odds: 2.0`, withdrawal fractions or map spacing. There is no evidence here supporting a global workbook price change.

## Bounded matched matchup plan

Use 1800 simulated seconds, workbook enabled, seed 1, and the existing prepared fixture definitions. Each listed unordered pairing means both Red/Blue orientations, preserving the known production-delivery asymmetry in the comparison. Freeze and record the post-fix source/workbook manifest before the run; do not compare across further source edits.

| Map | Red then Blue pairings to run | Matches | Question |
|---|---|---:|---|
| original | helicopter_flank / infantry_rush; infantry_rush / helicopter_flank | 2 | Does a natural repaired lift and ground opening survive early pressure? |
| two_site | helicopter_flank / infantry_rush; infantry_rush / helicopter_flank | 2 | Does the construction repair allow the intended opening under pressure? |
| fronts | helicopter_flank / infantry_rush; infantry_rush / helicopter_flank | 2 | Does bounded reserve and delivered-passenger tracking improve real captures? |
| original | turtle / drone_raid; drone_raid / turtle | 2 | Does turtle still dominate a functioning alternative strategy? |
| two_site | armor / air; air / armor | 2 | Does armor still die before its equipped opening? |
| two_site | armor / drone_raid; drone_raid / armor | 2 | Is armor's early failure common to two different opponents? |
| fronts | armor / air; air / armor | 2 | Do functioning siege and sorties resolve the baseline draw? |
| fronts | armor / turtle; turtle / armor | 2 | Do siege actions overcome the defensive stalemate? |
| **Total** | | **16** | |

The existing `tools/strategy_batch.py` accepts map, Red and Blue filters, but filters form a Cartesian product. Use separate invocations/output subfolders for these exact directed pairs, or an equally bounded wrapper around its existing runner; avoid accidentally expanding this plan into all combinations.

For each side, collect first infrastructure order/completion, first signature unit, first ground wave, actual passenger IDs delivered and their subsequent attack, completed strikes and breach work, fuel interruptions, and objective transitions or Construction Center destruction. Existing sampled army composition and `attacking` phase alone cannot establish these actions. Preserve any missing telemetry as an explicit limitation.

Accept the execution part when the normal entry points demonstrate the intended actions under pressure, with no script errors/rejected orders and no persistent army lock caused by a missing transport or siege unit. Judge the balance part by the paired outcomes and mechanism: retain improvements only when they address the diagnosed failure without removing the strategy's distinct behaviour. If a loss occurs before signature equipment can exist, label it an opening-policy result. If a Fronts match still times out, identify whether it repeatedly attacked, completed support actions and captured/recaptured points before proposing another change. Do not claim the whole game balanced from these sixteen observations.

## Next action

The exact 16-case post-fix run is complete: unchanged sources/workbook, zero
errors and rejected orders. [Matched assessment](../outputs/strategy-followup-20261129/post-fix/assessment.md)
and `verification.json` preserve the final evidence. Original 4/4 and Two-site
6/6 are decisive; Fronts has three time limits in six matches. Infantry rush
still beats helicopter flank in both orientations on every map; Original turtle
still beats drone raid twice; Two-site armor still loses all four air/drone
matchups. The opening-policy and siege hypotheses remain open; these selected
cases do not certify overall strategy balance.

The user changed priority to [exploratory model wins](model-winseek-20261129.md),
with a new $5 total API allowance. Keep the selected infantry-rush opponent,
gameplay and workbook fixed during those model attempts. Afterward, reassess
armor's minimal opening response before global price changes or the turtle
Miner experiment. Signature-action telemetry limitations above still apply.
