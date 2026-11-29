# Fronts strategy review

Read-only review of new strategy behavior, independent of implementation. User authorized conditional workbook changes and six fronts strategies. Do not edit or run tests; principal owns integration.

Read `campaign/commander/fronts_strategy.gd`, changed portions of `fronts_commander.gd`, `knowledge.gd`, `orders.gd`, `campaign/breaching.gd`, `tools/fronts_match.gd`, and relevant callers as necessary. Existing focused fronts Red/Blue checks passed; behavior fixtures are running. Workbook specialist and test specialist have exclusive scopes elsewhere.

Acceptance: report concrete bugs in the new behavior, prioritizing rejected orders, stalled pickup/landing, unsafe information access, save/load loss, artillery deployment and missions, resource supply, and actual paid construction. Explain trigger and smallest fix with paths/lines. No speculative feature requests or tuning proposals. Return no findings if no material bugs are found. Principal will fix and test findings.
