# Commander policy comparison specialist

Build a free, read-only comparison harness for the four-policy revision. Principal owns all gameplay, tests, integration and handoff.

Exclusive write scope: `outputs/difficulty-policy-20261130/comparison/` only. Do not edit other paths or run matches until the principal says gameplay is ready.

Project: `outputs/difficulty-policy-20261130/project/`. Frozen originals: `outputs/difficulty-work/project/`, `outputs/difficulty-work/batch/`, `outputs/difficulty-work/diagnosis/`. Fuel-only reference: `outputs/difficulty-fuel-20261130/`. Use bundled Python at `C:/Users/Andrew/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe`.

Read normal runner `project/tools/fronts_match.gd`, the original external diagnostic `outputs/difficulty-work/diagnosis/probe.gd` and `test_replays.py`, and `tools/run_regression.py`. Reuse the regression runner for fatal-error/time-limit/process-tree protection. Use two below-normal-priority jobs. No model calls, grants, workbook changes or gameplay replacement.

Select the six original decisive Hard losses plus their reverse tier-side assignments; deduplicate repeated pairs (eight unique fixtures). Preserve original baseline comparisons. Build a probe/report measuring completed builds, first ground waves, Hard assignments and staging availability, completed scout orders, actual hub reach and observed hub building damage, mining output and mine completion, physical ground/air same-target support and observed aircraft firing. Distinguish issued orders from execution; note sampling limitations. Include new tactical state/counters generically if present; do not invent gameplay interfaces.

Acceptance: harness runs through normal Fronts world, produces complete per-match summaries/logs and a matched before/after report for all eight fixtures, rejects fatal/rejected-order runs, and verifies both previous snapshot manifests remain unchanged. Report changed paths, checks actually run and remaining gaps. Wait for principal readiness before starting full matches; send principal the launch command.
