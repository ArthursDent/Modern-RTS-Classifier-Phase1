# Balance workbook update, 2026-11-15

Scope: `balance/RTS Buildout.xlsx` and `campaign/balance.gd`. Acceptance: existing workbook loader suite passes through the real workbook and F6 reload with no new missing-building warnings.

Implemented Gold Mine baseline 0.25 g/s, Miner loading 1.25 g/s, Miner cost 100g, fuel settings 1/min moving and 0.1/min stationary per formation, Artillery Facility copied from the Vehicle Factory, and Advanced Munitions Foundry (300g, 60s, 400 HP), including recipe settings (1 Steel + 1 Chip + 1 Fuel per 30s). Workbook building/setting labels map to the corresponding game ids.

Preserved all unrelated workbook archive members exactly. Used targeted XML edits because openpyxl could not initially load a pre-existing numeric-typed text cell at Game Placeholders C32. Corrected that cell's type; openpyxl now reads the workbook. Existing spreadsheet layout/styles were preserved, with wrapped text and fitted height only for the new building rows.

Verification: `tests/test_balance_sheet.gd` passes including fixture parsing, real-workbook loading and F6 reload. Remaining warnings are pre-existing: Infantry G6 contains a descriptive drone flight rule rather than a numeric attack rate, and Wall/Road have no workbook rows. Artifact Tool inspected and rendered the changed ranges before and after editing.

Next action: principal runs integrated gameplay checks and updates the milestone handoff. No commits made.
