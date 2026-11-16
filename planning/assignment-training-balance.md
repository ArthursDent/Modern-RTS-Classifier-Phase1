# Training balance integration

Specialist: production and economy. Principal owns training rules and integration.

Scope: add ten approved Barracks upgrade and training inputs to Game Placeholders, map their labels in `campaign/balance.gd`, and add focused runtime load/reset/reload coverage. Preserve all existing workbook package parts and rows outside the appended settings. Do not edit `planning/balance-data.md` or production defaults.

Acceptance: all ten settings load as numeric values, altered fixture inputs reach live training helpers, missing-file fallback and world F6 reset/reload restore the expected settings, workbook package preservation checks pass, and appended rows render legibly.

Principal extended this assignment to include provisional EW inputs: pair baseline 20 map units, origin radius 40 map units, report lifetime 30 seconds.

Workbook checks: rows 53:65 rendered and visually inspected; all labels, numeric values and explanations legible. Artifact Tool formula-error scan found zero entries. Package verification passes: every part other than sheet6 is byte-identical, all 52 existing rows and styles preserved. Ten training and three EW settings appended.

Runtime checks: `test_training_balance` and `test_balance_sheet` both pass cleanly after the concurrent factory GLB import completed. All thirteen altered inputs load from a fixture, reset on missing-file fallback, and restore through normal world F6. Training inputs reach upgrade gates, costs, timers, bonus, retraining cost and exact radius boundaries. Logs: `%TEMP%/drone-rts-training-balance.log` and `%TEMP%/drone-rts-balance-training-regression.log`. Three existing workbook warnings remain unchanged.

Independent integration review reported Drone Infantry launch damage/range inheritance, posthumous projectile global kill accounting, and hardcoded training tooltip tuning to the principal for correction. Queue profiles, Javelin ordering/concurrency, replacement bonus math and save metadata reviewed without additional findings.
