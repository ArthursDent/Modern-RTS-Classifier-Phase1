# Developed theatre physics profile — 2026-11-23

Acceptance passed: repeated timing phases identify combat processing as the main physics cost, with identical complete save snapshots across all five phases. No production rules or performance optimizations were changed in this profiling pass. **Follow-up:** the [direct bunker-membership optimization](bunker-performance-2026-11-23.md) is now implemented and verified, reducing paired physics time by about 26%; its report records the remaining work.

## Method and verification

Reproduce with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Physics
```

The new `tools/theatre_physics_profile.gd` reuses the [baseline](theatre-baseline-2026-11-23.md) main scene, workbook and developed population helper: 82 friendly units, 40 enemies, 31 buildings. Each phase uses a fresh scene, seed 123456, the same camera, 10 warmup ticks and 60 measured 1/60 s ticks. `tools/theatre_physics_forces.gd` wraps production methods with inclusive timers and always calls the originals. Controls use the same subclass with stage timers disabled. The five phases alternate off/coarse/fine/coarse/off. Normal-world physics and view methods are explicitly invoked; deferred views are flushed once per tick, and their time is subtracted from the full tick to isolate physics.

This is headless CPU attribution on Godot 4.7.2 / Ryzen 5 4600H, not a rendered frame benchmark. It samples an early moving window, whereas the preceding real-loop baseline let units evolve through much longer catch-up windows; their absolute CPU timings are not interchangeable. Background load/thermal conditions are uncontrolled. Revision, dirty paths, power scheme and timestamp are in `outputs/theatre-physics-profile-environment.json`. Raw result/log: `outputs/theatre-physics-profile.{json,log}`. Workbook hash remains `8a7032ef575183576e1a281dcac3370ccabb8d5591e54f914c51dfb342f304dd`.

All phases retained the expected population, every measured tick flushed a view, every instrumented phase recorded exactly 60 Forces steps, and all final complete in-memory `WorldSave.snapshot` dictionaries matched exactly. No player save was read or written. The final runner exited 0 and its log contains PASS with no ERROR/WARNING/FAIL lines. Earlier attempts exposed an inferred-type parse error and the need to flush deferred views consistently; those results were superseded. `git diff --check` passes. The shared fixture was extracted without changing its contents; this run exercises it through normal-world initialization and updates. No gameplay regression suite or new rendered run was needed for this profiling-only deliverable.

## Results

Milliseconds, median / p95; 60 ticks per row:

| Phase | Physics excluding view | View CPU | Full world tick |
| --- | --- | --- | --- |
| Control 1 | 38.02 / 42.60 | 30.41 / 37.43 | 68.75 / 85.20 |
| Coarse 1 | 38.16 / 40.56 | 28.82 / 37.21 | 67.35 / 75.66 |
| Fine | 51.92 / 53.94 | 28.75 / 34.30 | 80.64 / 86.80 |
| Coarse 2 | 38.03 / 39.18 | 28.72 / 34.22 | 66.81 / 72.50 |
| Control 2 | 37.72 / 45.89 | 29.54 / 35.87 | 67.28 / 77.16 |

The coarse physics medians are close to the bracketing controls (about 0.6% higher on average). Fine instrumentation raises the physics median by about 37%, so use its call counts to explain work, not its timings as production budgets. Full-tick medians need not equal the sum of the separate medians.

Coarse **mean inclusive milliseconds per tick**:

| Stage | Pass 1 | Pass 2 | Calls/tick |
| --- | --- | --- | --- |
| Forces.step | 37.77 | 37.53 | 1 |
| Theatre combat | 34.74 | 34.51 | 1 |
| Observation refresh | 12.84 | 12.76 | 1 |
| Nearest-target search | 10.24 | 10.18 | 121 |
| Bunker membership (`in_bunker`) | 9.64 | 9.56 | 121 |
| General cover (`cover_of`) | 9.43 | 9.36 | 121 |
| Movement/fuel wrapper | 2.40 | 2.39 | 122 |
| Cover occupancy update | 0.07 | 0.07 | 1 |

Theatre combat accounts for about 92% of Forces.step. Observation refresh, target search and bunker membership are major children of combat. General cover is a child of bunker membership here. **Do not sum these overlapping rows.** Physics cost outside Forces.step is small in this fixture; view work is separately substantial and is not solved by optimizing physics alone.

Fine call counts are stable and explain the work: 7,760 engagement checks, 3,280 sight checks, 40 observed-enemy checks and 3,741 building-footprint computations per tick. The fixture has no active fight, so much of this work searches for possible contacts/targets even while both sides are separated.

## Source finding and one next action

`campaign/forces.gd::bunker_range_bonus` calls `in_bunker`, which calls the full `cover_of` routine. That routine checks terrain, engineer works and every building's footprint to choose the strongest general cover. In this fixture the resulting chain costs about **9.6 ms/tick**, despite the caller only needing to know whether bunker membership applies. The bunker result is decided at the beginning of `cover_of`; the later terrain/building search cannot produce Bunker.

**Next action:** implement a direct bunker-membership predicate in `in_bunker` that preserves the current unit-cover and garrison/structure rules. Verify parity against `cover_of(unit) == "Bunker"` across normal-world entry/exit, movement, destruction and save/load, then compare the same profiling fixture before/after. Do not change general cover selection, sensor accuracy, target rules or update cadence. Measure the actual saving rather than treating 9.6 ms as guaranteed recoverable time.

Visibility and nearest-target searches remain additional costs after that bounded change. The current evidence does not establish their best optimization. Expanded terrain, two/four-site population comparisons, active-combat performance, route freedom, fog/terrain limits and the 120-second slowed reference drive remain open in slice 0. Map dimensions remain provisional, and the earlier full regression/commit remain outstanding.
