# Defensive visuals specialist

Player-visible outcome: thinner, recognizable trench, concrete wall and marked minefield models; preserve the bunker.

Interface: `world/defensive_models.gd` exposes static `make(kind, cell_metres) -> Node3D`; principal integrates world rendering.

Exclusive writes: this assignment, `world/defensive_models.gd`, `tests/test_defensive_models.gd`.

Acceptance: geometry stays within one cell, walls are at most 0.55 m thick, trenches have a narrow dark channel with timber and sandbag details, mines sit close to ground with light perimeter markers. Run a focused headless geometry test and provide an optional render scene for inspection.

Status: complete. Headless geometry check and Compatibility renderer both pass. Inspected planning/media/defensive-models.png: thin panel perimeter, low zigzag trench and subtle warning stakes/buried discs. Helper intentionally returns empty geometry for bunker. Principal owns normal-world integration and final hand-check. No campaign, save or workbook changes.
