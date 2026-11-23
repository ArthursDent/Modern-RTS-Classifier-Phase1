# Nearest-target range rejection — 2026-11-23

The second measured physics optimization is implemented. In the same-process paired developed fixture, physics time fell another **27%**, from **27.96 to 20.36 ms/tick** (averages of the two uninstrumented phase medians). All five complete save snapshots match. Relative to the original ~37.68 ms paired measurement before the bunker fix, the combined reduction is about 46%; the new paired comparison isolates only the target-search change.

## Change and rule verification

`campaign/forces.gd::_nearest` now calculates squared weapon reach once and rejects candidates outside it before calling `_can_engage`. Within-range candidates still pass all existing special-forces visibility, drone eligibility, terrain, wall, smoke and building checks. Iteration order and the strict nearest-distance comparison are unchanged, retaining equal-distance tie behaviour. Chosen-priority delegation to `_preferred` is unchanged. No range, accuracy, targeting rule, simulation frequency, workbook or save schema changed; save remains version 50.

New `tests/test_target_range.gd` uses the configured main scene and both factions. It checks exact/fractionally-outside range boundaries, nearest selection, first-in-order ties and reversed ties, ineligible drones, hidden/visible special forces, every target-priority mode, building and wall blockers, and actual combat replay from the same in-memory world save. Legacy/current runs must produce identical complete save state, visible contacts and live shot records; the combat fixture must advance the combat RNG so an idle replay cannot pass accidentally.

**Six focused suites passed:** target_range, combat_accuracy, world_combat, commander_decisions, commander_combat_params and world_save. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-target-checks.ps1`; ignored logs `outputs/test_*_target_range.log` are clean. The first target fixture put a shot exactly on a float-rounded 5 m wall boundary; it was corrected to cross the piece interior and now asserts that the fixture is actually blocked. No wall-rule change was made. `git diff --check` passes. No player save was accessed, no full regression or commit performed.

## Paired performance result

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -TargetComparison
```

The same workbook-loaded 82-friendly/40-enemy/31-building main-scene fixture runs legacy/range-first/profiled-range-first/range-first/legacy in one process, using fresh scenes/seeds, 10 warmup and 60 sampled fixed ticks each. Both implementations use the direct bunker predicate. The old target loop is retained only in the profiling subclass; production has no compatibility switch. All complete save snapshots, population counts, view flushes and instrumented step counts match expectations. Final runner exit 0 and PASS; raw JSON/log/environment files: `outputs/theatre-target-comparison*`.

Milliseconds, median / p95:

| Phase | Physics excluding view | Full world tick |
| --- | --- | --- |
| Legacy target loop 1 | 28.04 / 30.22 | 57.49 / 65.46 |
| Range-first 1 | 20.45 / 21.26 | 49.59 / 55.39 |
| Range-first, coarse timers | 21.03 / 26.14 | 51.88 / 62.59 |
| Range-first 2 | 20.26 / 21.04 | 49.11 / 54.80 |
| Legacy target loop 2 | 27.88 / 29.57 | 56.53 / 62.70 |

Coarse target acquisition is now **2.34 ms/tick** for 121 searches, versus about 10.16 ms/tick after the bunker optimization. Observation refresh remains **13.28 ms/tick**, about 64% of the measured Forces.step cost (20.90 ms/tick). Movement/fuel costs 2.52 ms/tick in this early moving window. Stage timers are inclusive and overlap. The paired test measures fixed-tick CPU work, not FPS; view work is timed separately and background/thermal conditions remain uncontrolled.

## Rendered normal-loop follow-up

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Rendered -TagSuffix after-target` passed on GTX 1650 / Godot 4.7.2 Compatibility at 1280×720. Raw output is in `outputs/theatre-baseline-rendered-after-target*`; earlier artifacts are preserved. Final exit 0 and log is clean. Both factions' Technical checks remain 250 m in 412 ticks / 6.8667 sim seconds. New-game samples remain approximately normal-speed (0.98–1.00 sim seconds/wall second in these short windows).

Developed fixture compared with the preceding bunker-only rendered run:

| View | Frame median before → after (ms) | Physics median before → after (ms/tick) | Sim seconds/wall second before → after |
| --- | --- | --- | --- |
| Close | 267.20 → 223.00 | 24.62 → 19.09 | 0.505 → 0.610 |
| Whole map | 220.84 → 175.30 | 23.78 → 18.19 | 0.604 → 0.762 |
| Camera away | 221.81 → 177.04 | 22.87 → 17.27 | 0.585 → 0.736 |

The stress fixture now renders about **4.5–5.7 fps** and advances **0.61–0.76× normal simulation time**. All developed windows still have 8 catch-up ticks/frame. View medians remain 36.92 / 13.11 / 16.61 ms; no view optimization was made. Real-loop runs evolve with scheduling and were separate, so the same-process fixed-tick comparison is the stronger measure of the isolated CPU saving. This remains a separated population/routing stress fixture, not an active-combat or enlarged-map benchmark.

## Remaining work

**Follow-up completed:** [conditional sight lookup](sight-performance-2026-11-23.md) preserves old/new visibility and combat/save state, passes seven focused suites, and reduces paired physics time another ~16%. Its report records the latest rendered results and next conservative visibility-shortlist task. The old `get("sight", base_sight(...))` expression performed its fallback calculation even for observers with explicit sight; production now retains that fallback only for absent fields.

Visibility and view CPU remain the priority before enlarging the theatre. This change alone does not establish smooth rendering or normal-speed simulation in the developed scene. Active-combat performance, expanded terrain and two/four-site comparisons remain gates in slice 0; the proposed map dimensions remain provisional.
