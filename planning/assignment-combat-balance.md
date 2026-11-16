# Combat balance workbook assignment

Scope: exclusively `balance/RTS Buildout.xlsx`, `campaign/balance.gd`, `tests/test_balance_sheet.gd`, and this assignment. Add the fifteen agreed combat settings to Game Placeholders, map their labels, and apply Combat settings at both loader reset and successful overlay. Preserve unrelated workbook values and formatting. Principal owns Combat, Forces, production defaults, integration and milestone handoff.

Acceptance: artifact-rendered changed rows remain legible; workbook preservation comparison passes; `test_balance_sheet.gd` passes including fixture overrides, fallback reset, actual workbook and normal F6 reload, with only the three existing actual-workbook warnings.

Status: complete, uncommitted. Game Placeholders rows 38:52 contain the fifteen agreed numeric defaults. Loader maps all labels and applies `Forces.Combat.apply_settings` at reset and overlay; Forces must not duplicate that call.

Verification: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_balance_sheet.gd` passed. Tests cover all fifteen fixture overrides in live settings, missing-workbook fallback, numeric settings in the actual workbook, and normal F6 reload. Actual workbook remains at 41 changes, three existing warnings (Infantry!G6 and missing Wall/Road), and seven rows not in the game yet. Artifact Tool rendered the changed range and found no formula errors. Package comparison confirmed every original part except sheet6 byte-identical and all 37 original rows/styles preserved. Temporary verification support is in `%TEMP%/drone-combat-balance/`.

Open issues: none within assignment. Next action: principal reviews and runs integrated combat checks. No commit authorized.
