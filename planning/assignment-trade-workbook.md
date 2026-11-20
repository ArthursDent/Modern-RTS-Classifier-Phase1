# Trade workbook integration

Principal owns gameplay/UI/tests/docs. Specialist exclusively owns `balance/RTS Buildout.xlsx` and `outputs/trade-balance/` scripts/evidence. Preserve all other files and prior uncommitted changes. Use the Spreadsheets skill at `C:/Users/Andrew/.codex/plugins/cache/openai-primary-runtime/spreadsheets/26.1116.12020/skills/spreadsheets/SKILL.md`.

Update existing workbook production building cost inputs: Oil Well 250g, Oil Refinery 250g, Steel Mill 250g, Chip Factory 250g, Advanced Munitions Foundry 400g. Iron/Rare Earth Mine remain 250g; Miner remains 100g and existing Steel/Chip rates unchanged. Fuel crude rate becomes 0.5/s and refinery seconds/Fuel 10, keeping 5 crude/Fuel (6 Fuel/min).

In existing Diplomacy sheet set meeting fees for Fuel/Steel/Chips/Munitions to 100g each, import prices 10g each except Munitions 30g. Preserve UAS. Append settings to Game Placeholders using exact labels: `Export agreement cost (g)` 200, `Export low price (g/unit)` 6, `Export middle price (g/unit)` 7, `Export high price (g/unit)` 8, `Munitions export price (g/unit)` 25. Parent will map these labels in balance.gd.

Acceptance: artifact-tool authoring plus before/after render inspected; verify exact values and original workbook parts/styles/rows preserved outside intended cells and five appended settings. Use established `outputs/oil-balance/{edit.mjs,preserve.py}` workflow as reference. Workbook mtime before edits must still match the file inspected. No tests, commits or extra deliverables requested. Report changed paths, inspected cells and checks actually run, including any preexisting workbook limitations.
