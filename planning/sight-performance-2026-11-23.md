# Conditional sight lookup — 2026-11-23

The third measured physics optimization is implemented. In a paired developed-fixture run, physics time fell about **16%**, from **21.21 to 17.88 ms/tick** (averages of the two uninstrumented phase medians). All five complete save snapshots match. Both sides keep the previous bunker and target-range optimizations, so this comparison isolates the sight lookup.

## Change and verification

`campaign/forces.gd::_can_see` now reads an observer's explicit `sight` when present and calls `base_sight` only when the field is absent. The previous `Dictionary.get` expression eagerly evaluated its default for every query, even when that result was discarded. Explicit zero/negative values retain their previous meaning. No sensor range, hill bonus, airborne/attached sensor rule, anti-air battery state, smoke, jammer, terrain, stealth, update cadence or save schema changed; save remains version 50. No visibility result is cached or delayed.

New `tests/test_sight_lookup.gd` compares old/new results **28,808 times** across both factions, open/hill/woodland locations, ground/air/battery/legacy kinds, missing/zero/positive/negative sight, attached sensors, construction states, stealth, jammers and smoke. It explicitly checks missing-field fallback, zero sight and exact sight boundaries. A main-scene combat replay from the same in-memory save must advance the combat RNG and produce identical full save state, visible contacts and live shot records.

**Seven focused suites passed:** sight_lookup, visibility_range, hills, drones, anti_air, world_combat and world_save. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-sight-checks.ps1`; raw logs `outputs/test_*_sight_lookup.log` are clean. The first new test driver omitted its startup hook and idled without running checks; only its exact identified processes were stopped, the hook was added, and the corrected run passed. The runner now requires a PASS marker and caps idle process frames. Existing player/editor sessions were preserved. No player save was accessed, full regression or commit performed. `git diff --check` passes for the changed paths.

## Paired CPU measurement

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -SightComparison
```

The same workbook-loaded main-scene fixture (82 friendly units, 40 enemies, 31 buildings) runs legacy/conditional/profiled-conditional/conditional/legacy in one process. Each phase uses fresh scenes/seeds, 10 warmup and 60 measured 1/60 s ticks, with views flushed and timed separately. The old visibility method exists only in the profiling subclass. Full saved state, population counts, view flushes and instrumented step counts all pass. Raw result/log/environment: `outputs/theatre-sight-comparison*`; final exit 0 and clean PASS.

Milliseconds, median / p95:

| Phase | Physics excluding view | Full world tick |
| --- | --- | --- |
| Legacy lookup 1 | 21.51 / 37.56 | 53.89 / 112.10 |
| Conditional lookup 1 | 18.26 / 23.04 | 50.49 / 66.65 |
| Conditional, coarse timers | 18.37 / 25.29 | 50.23 / 67.49 |
| Conditional lookup 2 | 17.49 / 20.12 | 47.36 / 55.02 |
| Legacy lookup 2 | 20.91 / 22.00 | 50.64 / 55.82 |

Background/thermal conditions are uncontrolled, with substantial early tail-latency variation in this run. Both paired medians nevertheless improve. Use these same-process pairs rather than subtracting measurements from earlier sessions. This is fixed-tick CPU attribution, not rendered FPS or active-combat performance.

Coarse observation refresh is now **10.62 ms/tick**, about 57% of Forces.step (18.64 ms/tick). Target acquisition remains 2.45 ms/tick and movement/fuel 2.65 ms/tick in this early moving window. Stage timers are inclusive and overlap. The conditional lookup reduces per-query work; it does not reduce the number of observer/enemy pairs visited.

## Rendered normal-loop follow-up

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Rendered -TagSuffix after-sight` passed on GTX 1650 / Godot 4.7.2 Compatibility at 1280×720. Raw output is `outputs/theatre-baseline-rendered-after-sight*`; earlier artifacts remain intact. Final exit 0 and log clean. Both factions' Technical travel checks remain 250 m in 412 ticks / 6.8667 simulation seconds. New-game samples stay approximately normal-speed (1.00–1.02 in these short windows).

Compared with the preceding target-range rendered run:

| View | Frame median before → after (ms) | Physics median before → after (ms/tick) | Sim seconds/wall second before → after |
| --- | --- | --- | --- |
| Close | 223.00 → 207.55 | 19.09 → 16.37 | 0.610 → 0.609 |
| Whole map | 175.30 → 154.70 | 18.19 → 15.49 | 0.762 → 0.823 |
| Camera away | 177.04 → 154.69 | 17.27 → 14.40 | 0.736 → 0.840 |

This is about **4.8–6.5 fps** and **0.61–0.84× normal simulation speed**, still 8 catch-up ticks/frame in every developed window. Close-view simulation throughput was effectively flat despite a better frame median; that window had high tail latency (frame p95 307.56 ms and view p95 70.07 ms). View medians remain 39.28 / 14.01 / 16.70 ms. Background conditions are uncontrolled and the real-loop fixture evolves with scheduling, so these separate runs do not isolate the CPU saving as tightly as the paired test. A physics median near/below 16.67 ms is insufficient by itself: view and other frame work share time with physics. This remains a separated population/routing stress fixture; active-combat and enlarged-map performance are not established.

## Remaining work

**Follow-up completed:** [per-refresh observer shortlisting](observer-performance-2026-11-23.md) preserves contacts/memory/combat/save state, passes nine focused suites and reduces paired physics time another ~26%. Its report records the latest rendered results, wide-sensor fallback limitation and next building-sight setup optimization. No visibility answers are cached across ticks and simulation frequency is unchanged.

View CPU still needs separate attribution/optimization. Enlarged terrain, two/four-site comparisons and representative active-combat performance remain unverified; the map-size proposal remains provisional.
