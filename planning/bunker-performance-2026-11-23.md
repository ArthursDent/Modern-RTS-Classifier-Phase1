# Direct bunker-membership optimization — 2026-11-23

The first measured physics optimization is implemented. In the paired developed fixture, physics time fell about **26%**, from **37.68 to 27.90 ms/tick** (averages of the two uninstrumented phase medians). Complete in-memory save snapshots match across the legacy and direct implementations. This improves the measured bottleneck but does not yet bring the stress fixture within the 16.67 ms physics budget.

## Change and acceptance

`campaign/forces.gd::in_bunker` now checks the current occupancy cover directly, followed by the existing garrison/structure fallback. It no longer calculates general terrain and nearby-building cover for every armor/range query. `cover_of` remains unchanged. The fallback retains both the coarse bunker key and fine-piece query from the old rule. No health, armor, range, movement, update cadence, workbook or save-schema values changed; save version remains 50.

New `tests/test_bunker_membership.gd` exercises normal-world move orders into and out of a completed bunker, parity with `cover_of(unit) == "Bunker"` while travelling, armor/range bonuses, occupied save/load, removal before/after the normal occupancy refresh, destruction save/load, garrison fallback and non-bunker cover combinations. It preserves the old transient behaviour between removal and the next occupancy refresh.

**Seven focused suites passed:** bunker_membership, world_engineer_works, combat_accuracy, world_combat, world_save, anti_air and defense. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-bunker-checks.ps1`. Logs: ignored `outputs/test_*_bunker_fast.log`; all are free of ERROR/WARNING/FAIL. No player save was accessed. No full regression or commit was performed.

## Paired CPU measurement

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -BunkerComparison
```

The same workbook-loaded main-scene fixture and seeds as the [physics profile](theatre-physics-profile-2026-11-23.md) run legacy/direct/direct-profiled/direct/legacy in one process, each with 10 warmup + 60 measured ticks. The legacy expression is retained only in the timing subclass. No production switch selects it. Exact complete save snapshots, expected population, view flushes and instrumented step counts all pass. Raw output: `outputs/theatre-bunker-comparison.{json,log}` and environment metadata. Final exit 0, PASS, no errors/warnings.

Milliseconds, median / p95:

| Phase | Physics excluding view | Full world tick |
| --- | --- | --- |
| Legacy 1 | 37.75 / 46.15 | 68.13 / 79.84 |
| Direct 1 | 28.07 / 28.59 | 57.00 / 62.23 |
| Direct, coarse timers | 28.70 / 31.33 | 58.34 / 64.95 |
| Direct 2 | 27.73 / 28.46 | 56.55 / 61.97 |
| Legacy 2 | 37.60 / 39.13 | 66.91 / 73.46 |

The direct coarse profile measures bunker checks at **0.135 ms/tick for 121 calls**, compared with about 9.6 ms in the previous coarse profile. Observation refresh still costs **12.94 ms/tick** and nearest-target search **10.16 ms/tick**. These remaining costs explain why one optimization cannot restore normal simulation speed. Timers are inclusive; child times overlap their parents. Controls use the same profiling subclass with timers disabled. The paired test is fixed-tick CPU attribution, not an FPS benchmark; background/thermal variation remains uncontrolled.

## Rendered normal-loop follow-up

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/run-theatre-baseline.ps1 -Rendered -TagSuffix after-bunker` passed on the same GTX 1650 / Compatibility renderer and 1280×720 viewport. It preserves the original baseline artifacts; new raw JSON/log/environment files are `outputs/theatre-baseline-rendered-after-bunker*`. Final log is clean. Both factions' 250 m Technical travel checks still pass unchanged at 412 ticks / 6.8667 sim seconds; new game continues at normal simulation speed under the 60 fps cap.

Developed fixture comparison to the preceding rendered baseline:

| View | Frame median before → after (ms) | Physics median before → after (ms/tick) | Sim seconds/wall second before → after |
| --- | --- | --- | --- |
| Close | 338.91 → 267.20 | 33.35 → 24.62 | 0.393 → 0.505 |
| Whole map | 291.84 → 220.84 | 32.54 → 23.78 | 0.458 → 0.604 |
| Camera away | 291.64 → 221.81 | 31.52 → 22.87 | 0.455 → 0.585 |

This improves the stress fixture to about **3.7–4.5 fps** and **0.50–0.60× simulation speed**, so the original slowdown is reduced but remains substantial. All developed cases still hit 8 catch-up ticks/frame. View medians remain 36.74 / 13.07 / 15.37 ms respectively; view work was not optimized here. These real-loop before/after runs were separate and their moving populations evolve with wall-time scheduling, so treat the same-process paired fixed-tick comparison as stronger evidence for the exact CPU saving. Do not infer active-combat or enlarged-map performance.

## Remaining work

**Follow-up completed:** [nearest-target range rejection](target-performance-2026-11-23.md) preserves target/combat/save parity and reduces paired physics time another ~27%. Its report records the latest rendered results and next visibility optimization. The original fine profile recorded 7,760 engagement checks/tick in this separated-force fixture.

Visibility still checks many observer/enemy pairs. If a broader shortlist is needed, use spatial range queries with conservative sensor bounds and keep the existing exact visibility tests. View CPU also remains expensive and needs separate attribution before optimizing offscreen/unit/HUD updates. Passing the physics budget alone does not establish smooth rendering. Keep the actual game clock at normal speed and measure both simulation seconds per wall second and frame intervals after each change.

Expanded terrain, two/four-site comparisons and representative active combat remain unverified. The map-size proposal is unchanged and is not finalized by this improvement.
