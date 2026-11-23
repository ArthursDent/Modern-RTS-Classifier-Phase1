# Per-refresh building-sight setup — 2026-11-23

The fifth measured physics optimization is implemented. The corrected paired developed-fixture comparison drops from **12.71 to 9.96 ms/tick**, about **22%**, with identical complete save state and live contacts across all five phases. Rendered map and camera-away stress cases maintain approximately normal simulation speed; close view improves to about 0.92× but remains visually slow.

## Implementation and correctness

`campaign/forces.gd::_building_sensors` prepares the standard building sight value once and each live building's effective squared radius once per synchronous observation refresh. Operational batteries retain the maximum of standard sight and their current anti-air sensor value; unfinished batteries retain standard sight. The prepared array holds current building references and is local to the refresh. No visibility answer or sensor setting is retained across ticks or saved.

`_observed_by` accepts the prepared records during refreshes. It retains the existing exact distance, health, smoke, stealth, central-terrain and building-occlusion checks. Direct `_observed` queries omit the records and keep fresh, lazy per-building calculations, so edits are visible immediately without needing a refresh. No balance value, rule, update cadence, workbook or save schema changed; save remains version 50.

New `tests/test_building_sight.gd` passes **45 refresh comparisons** and a **180-tick main-world replay**, checking:

- Exact/just-outside standard radius, unfinished/completed battery sight, changed sensor sheet values and range settings.
- Immediate direct-query changes without an intervening refresh; health, removal, stealth, neutral assets and smoke.
- Hill occlusion, clear terrain and another building blocking sight.
- Per-tick matching full save state, contacts/memory and live shots during actual movement/combat, construction-state changes, destruction, range changes and replacement-building arrival. Explicit assertions require the returning enemy to stay hidden after destruction and reappear when the replacement reveals it; combat RNG must advance.

**Ten focused suites passed:** building_sight, observer_shortlist, sight_lookup, visibility_range, hills, drones, anti_air, world_combat, world_save and commander_decisions. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-observer-checks.ps1 -ExtraSuite building_sight -Tag building_sight`. The strengthened new suite was rerun with `-Suites building_sight -Tag building_sight`. Logs `outputs/test_*_building_sight.log` are clean; scoped `git diff --check` passes. No player save was accessed, full regression or commit performed.

## Paired CPU measurement

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -BuildingComparison
```

The workbook-loaded 82-friendly/40-enemy/31-building main scene runs per-target/per-refresh/profiled-per-refresh/per-refresh/per-target, with fresh scenes/seeds, 10 warmup and 60 measured fixed ticks per phase. Both sides retain the bunker, target-range, sight-lookup and observer-grid improvements. The old refresh/helper are retained only in the profiling subclass. All full save snapshots, live contacts, population, view-flush, step-count and untimed-probe checks pass. Final exit 0 and clean PASS; artifacts `outputs/theatre-building-comparison*`.

The first measurement included a building-sight call-counter override, which added overhead disproportionately to the old hot path. That diagnostic run was archived as `outputs/theatre-building-comparison-instrumented*`. The counter was removed and the paired measurement rerun; **only the corrected timings below are accepted**. The final driver records prepared sensor-list size outside the CPU timing window instead.

Milliseconds, median / p95; reductions use averages of the two uninstrumented phase medians:

| Phase | Physics excluding view | Full world tick | Prepared building records |
| --- | --- | --- | --- |
| Per-target 1 | 12.73 / 14.41 | 42.40 / 52.15 | 0 |
| Per-refresh 1 | 9.88 / 11.09 | 38.99 / 46.08 | 31 |
| Per-refresh, coarse timers | 10.27 / 11.18 | 39.31 / 45.09 | 31 |
| Per-refresh 2 | 10.05 / 11.08 | 40.01 / 47.76 | 31 |
| Per-target 2 | 12.70 / 13.52 | 41.28 / 46.85 | 0 |

Coarse observation refresh is **2.33 ms/tick** (previously ~5.35 ms), including **0.10 ms** of building sensor preparation and **0.29 ms** of mobile grid construction. Forces.step is 9.63 ms, target search 2.29 ms and movement/fuel 2.44 ms in this early moving window. Timers are inclusive and overlap. Exact mobile sight queries remain zero in this separated-force fixture. This is fixed-tick CPU attribution, with uncontrolled background/thermal conditions; it does not establish active-combat performance.

## Rendered normal-loop follow-up

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Rendered -TagSuffix after-buildings` passed on Godot 4.7.2 / GTX 1650 Compatibility at 1280×720. New artifacts are `outputs/theatre-baseline-rendered-after-buildings*`; earlier results remain intact. Both factions' Technical checks remain 250 m in 412 ticks / 6.8667 sim seconds, and new game maintains approximately normal simulation speed. Final exit 0, clean PASS.

Compared with the preceding observer-shortlist rendered run:

| View | Frame median before → after (ms) | Physics median before → after (ms/tick) | Sim seconds/wall second before → after |
| --- | --- | --- | --- |
| Close | 170.51 → 147.04 | 12.36 → 9.54 | 0.806 → 0.922 |
| Whole map | 83.22 → 52.57 | 11.49 → 8.72 | 0.999 → 0.998 |
| Camera away | 102.64 → 98.20 | 10.75 → 8.66 | 0.978 → 1.004 |

This is about **6.8 fps close / 19.0 fps map / 10.2 fps away**. Map/away maintain approximately normal simulation time; close view remains about 8% slow. The 60-frame windows contain 469 / 190 / 342 physics ticks respectively. View CPU medians remain **37.62 / 12.49 / 24.55 ms**. The camera-away view time is higher than in the preceding run despite lower physics cost; the fixtures evolve with simulation/frame scheduling and background conditions are uncontrolled, so separate rendered runs are less controlled than the paired CPU comparison. No visual optimization was made here. These measurements are a separated population/routing stress fixture, not an active battle or enlarged-map benchmark.

## One next action

Build a fresh rendered close-view profile of visual-update stages, including unit posing, production/works sync, detail/HUD updates and available renderer counters. Use the same fixture and bracketing controls to quantify instrumentation overhead and retain matching simulation state. Identify the largest measured visual CPU/render cost before choosing one reversible optimization. Current visual CPU alone exceeds a smooth-frame budget in close view, and changing physics frequency or increasing catch-up limits would not remove that cost.

Wide-sensor full-scan fallback remains a known limit of the mobile index. Candidate enlarged terrain, two/four-site comparisons, representative active-combat performance and remaining slice 0 layout gates are still open. Proposed map dimensions remain provisional; prior full regression and commit remain outstanding.
