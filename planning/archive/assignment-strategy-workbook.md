# Conditional strategy workbook assignment

Implement the conditional workbook candidates authorized by the user on November 29, 2026. Principal handles all commander code and save version. Work independently within the exclusive paths below.

## Exclusive write scope

- `balance/RTS Buildout.xlsx`
- `tests/test_balance_sheet.gd`, `tests/test_fuel_rebalance.gd`
- new `tests/test_strategy_aa.gd` if needed for meaningful AA timing validation
- `outputs/strategy-conditional-20261129/` for builders, backups, previews and evidence

Do not edit handoff, other tests or game code. Existing first-pass edits are authorized and must be retained. Use the spreadsheets and ponytail skills. Reuse the Artifact Tool plus surgical ZIP preservation workflow in `outputs/strategy-balance-20261129/` where useful. Do not overwrite its backup. Follow spreadsheet authoring and visual verification instructions; preserve unrelated workbook content.

## Exact edits

- Infantry R3 `20s` to `16s`
- Infantry R6 `40s` to `30s`
- Infantry F6 `100` to `125`
- Vehicle Information Sheet P50 `450` to `400`; R50 `60s` to `50s`
- Vehicle Information Sheet B51 `8` to `5`
- Vehicle Information Sheet F37 `500` to `25`
- Buildings B54 `800g` to `600g`; C54 `75s` to `60s`
- Buildings B19 `250` to `200`

## Acceptance

Exactly these ten additional cell changes; first-pass values retained. Direct workbook load and normal world F6 checks assert conditional values. Fuel checks distinguish Apache workbook 5 from fallback 8. Exercise actual AA: a full-health S300 deals 100 per volley, a 300 HP helicopter survives two volleys and dies on third; verify UAV interception remains functional. Use existing tests where possible. Run only focused suites through `tools/run_regression.py` (bundled Python and escalated permissions may be necessary to start Godot). No full match batch, no commits. Report paths changed, exact verification run and remaining issues. Root will integrate and run broader regression.
