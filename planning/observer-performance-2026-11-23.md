# Per-refresh observer shortlist — 2026-11-23

The fourth measured physics optimization is implemented. The paired developed fixture drops from **17.30 to 12.77 ms/tick**, about **26%**, while full save state and live contacts match across all five phases. In the normal rendered loop, the whole-map stress case now sustains approximately normal simulation speed; close view remains slower and FPS is still low.

## Implementation and limits

`campaign/forces.gd::_update_observations` builds a local grid from the current friendly mobile observers, then supplies only possible observers to `_observed_by`. Cells are 128 map units, independent of movement/terrain cells. Each observer is placed in every cell touched by its conservative sight bounding square, including possible ground hill bonus, attached-drone reach and operational battery sensor range. Bounds are padded for float/cell-edge rounding; the existing `_can_see` still determines exact visibility. Original observer order is preserved within each cell.

The grid and dictionary references live only during that synchronous refresh. No answers, positions or settings are retained across ticks, and there is no new saved state. Direct `_observed` queries outside the refresh still scan all mobile observers. Building sight checks and last-seen memory rules are unchanged. Sensor/settings changes, unit movement/spawning and restore all get a fresh index on the next call, including the normal immediate refreshes on existing unit actions.

**Known performance limitation:** very wide sensors or more than 256 cells of coverage per observer cause the entire refresh to use its full-scan fallback. Extreme/non-finite coordinates also avoid integer indexing and use the original path. These guardrails bound grid construction and preserve existing visibility semantics; they may forgo the speedup for wide-sensor armies. This pass does not optimize building sight or queries outside refresh. No balance, sensor rule, update cadence, workbook or save schema changed; save remains 50.

## Verification

New `tests/test_observer_shortlist.gd` passes **131 refresh comparisons** and a **180-tick main-world replay**. Checks cover:

- A separated 12-observer/8-enemy fixture reduces exact sight checks from 96 to zero without changing contacts.
- Exact and just-outside sight at positive/negative cell boundaries; padding never grants extra sight.
- Moving sensors/targets, explicit/missing/zero/negative sight, ground/air/battery/legacy observers, changing range settings, sensor/build state, facing/stealth, smoke and jamming.
- The dynamic matrix must exercise at least 30 actual indexed cases as well as wide-sensor fallbacks, preventing a test that only compares the fallback against itself.
- Neutral assets crossing the world boundary, building-only sight, destroyed buildings, contact memory and revisiting empty last-known positions.
- Per-tick identical full save state, contacts/memory and live shots while normal-world movement/combat runs, enemies leave/re-enter sight and sight values change. Combat RNG must advance.

**Nine suites passed:** observer_shortlist, sight_lookup, visibility_range, hills, drones, anti_air, world_combat, world_save and commander_decisions. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-observer-checks.ps1`. The new suite was rerun after strengthening the active-grid/boundary fixtures using `-Suites observer_shortlist`. Final logs `outputs/test_*_observer_shortlist.log` are clean. Scoped `git diff --check` passes. No player save was accessed, full regression or commit performed.

## Paired CPU measurement

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -ObserverComparison
```

The same workbook-loaded 82-friendly/40-enemy/31-building main scene runs full-scan/shortlist/profiled-shortlist/shortlist/full-scan, using fresh scenes/seeds, 10 warmup and 60 sampled fixed ticks per phase. Both sides retain earlier bunker, target-range and sight-lookup optimizations. Old refresh/observation methods exist only in the profiling subclass. An extra fine-instrumented refresh outside the timing window counts exact sight work and must leave saved state unchanged. All saved state, live contacts, population, view flush and step-count checks pass. Raw result/log/environment: `outputs/theatre-observer-comparison*`; final exit 0 and clean PASS.

Milliseconds, median / p95:

| Phase | Physics excluding view | Full world tick | Exact unit sight queries/refresh |
| --- | --- | --- | --- |
| Full scan 1 | 17.37 / 20.17 | 47.70 / 62.50 | 3280 |
| Shortlist 1 | 12.86 / 13.73 | 42.23 / 48.58 | 0 |
| Shortlist, coarse timers | 13.48 / 15.25 | 43.91 / 52.28 | 0 |
| Shortlist 2 | 12.67 / 14.08 | 41.54 / 48.26 | 0 |
| Full scan 2 | 17.23 / 17.89 | 46.41 / 53.35 | 3280 |

Coarse grid construction costs **0.30 ms/tick**; total observation refresh remains **5.35 ms/tick**, versus the previous ~10.62 ms measurement. Forces.step is 12.89 ms, target acquisition 2.34 ms and movement/fuel 2.45 ms in this early moving window. Timers are inclusive and overlap. With no exact mobile-sight queries in this separated fixture, the remaining refresh cost is consistent with the source's repeated per-enemy building-sight scans; it is not a separately measured building-only stage yet. Background/thermal conditions are uncontrolled, and this is fixed-tick CPU attribution, not FPS or active-combat performance.

## Rendered normal-loop follow-up

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Rendered -TagSuffix after-observers` passed on Godot 4.7.2 / GTX 1650 Compatibility at 1280×720. Raw artifacts are `outputs/theatre-baseline-rendered-after-observers*`, with earlier results preserved. Both factions' Technical checks remain 250 m in 412 ticks / 6.8667 sim seconds, and new game stays approximately normal-speed. Final exit 0, clean PASS.

Compared with the previous sight-lookup rendered run:

| View | Frame median before → after (ms) | Physics median before → after (ms/tick) | Sim seconds/wall second before → after |
| --- | --- | --- | --- |
| Close | 207.55 → 170.51 | 16.37 → 12.36 | 0.609 → 0.806 |
| Whole map | 154.70 → 83.22 | 15.49 → 11.49 | 0.823 → 0.999 |
| Camera away | 154.69 → 102.64 | 14.40 → 10.75 | 0.840 → 0.978 |

This is about **5.9–12.0 fps**. Map view sustains normal simulation speed in the sampled window; camera-away is near normal and close view is still about 20% slow. Physics samples across 60 frames are now 480 close / 296 map / 394 away, so map/away no longer spend every frame at the eight-tick catch-up limit. View medians remain **37.32 / 12.45 / 16.37 ms**. Separate real-loop runs evolve with scheduling and are noisier than the paired fixed-tick comparison; these results establish neither active-combat nor enlarged-map performance.

## One next action

**Follow-up completed:** [per-refresh building-sight setup](building-sight-performance-2026-11-23.md) passes ten focused suites and construction/combat/save/contact parity, reducing corrected paired physics time another ~22%. Its report records the latest rendered results and the next visual-stage profiling task. Direct queries remain fresh; no visibility answers are cached across ticks.

Visual-update cost remains substantial and needs separate profiling/optimization. Candidate enlarged terrain, two/four-site comparisons, active-combat performance and the remaining slice 0 layout gates are still open. Proposed map dimensions remain provisional; prior full regression and commit remain outstanding.
