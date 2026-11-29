# Fronts strategy integration checks

User authorized conditional workbook tuning and new commander behavior on November 29. Principal is implementing game code; balance specialist owns workbook tests. Add meaningful focused tests only in new `tests/test_fronts_strategies.gd` and output evidence under `outputs/fronts-strategies/`. Do not edit other files. Read relevant existing tests and normal entry points. No commits or full match batch.

## Principal implementation contract

- Fronts exposes old `balanced`, `infantry_technical`, `armor`, `air`, `turtle` plus new `infantry_rush`, `helicopter_flank`, `drone_raid` via `FrontsCommander.names()` and `provider_for`.
- Fronts providers extend shared scripted behavior in new `campaign/commander/fronts_strategy.gd`.
- Infantry rush builds no Embassy. Armor includes Breacher and artillery. Air produces Apache and F18, no Chinook. Helicopter flank produces one Chinook, picks up at hub Barracks and delivers at `flank_landing`; ground infantry also attacks. Raid builds Embassy and UAV Factory, negotiates UAS access, allocates small ISR and attack pools, prioritizes observed high-value targets, keeps operators out of ordinary waves. Balanced/turtle obtain artillery support. All may respond to seen air with limited S300s.
- Fronts observation adds `waypoints` dictionary with `pickup` and `flank_landing` positions, plus `breaches` named public trench/mine entry points. Orders.resolve handles these names. `breach` order uses one own Breacher and one named breach target through the existing Breaching rules on either faction.
- Save version 100; fronts exports and restores strategy state on both sides including transport pickup/boarding and wave state.

## Acceptance

Exercise actual normal world entry point `map_options={template:fronts,red:...,blue:...}` on both factions. Verify legal orders execute and movement/transport/breaching/strikes occur, not just personality fields. Controlled scenarios may place purchased-type units/factories near their normal staging points, grant resources/population, and hold the opponent idle to isolate behavior; do not claim those fixtures prove natural build timing or match balance. At least one unmodified economic start should demonstrate the new infrastructure plan progressing. Use helper observation/provider calls for targeted edge cases where running long matches adds no value. Save and load during a lift or other active plan and ensure both sides resume. Keep bounded sim loops and use regression runner only. Read first then message principal with the test plan; code can be written while implementation is in progress, coordinate any contract details. Report tests actually run and remaining issues.
