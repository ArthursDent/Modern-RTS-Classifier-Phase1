# Two-site theatre baseline — 2026-11-23

The travel/current-map harness acceptance passed in headless and rendered modes. This completes the first measurement deliverable, not all of slice 0. Gameplay, terrain, workbook and save schema are unchanged. The enlarged map remains provisional because the current developed fixture already runs below normal simulation speed. The subsequent [physics-stage profile](theatre-physics-profile-2026-11-23.md) identifies combat's visibility, target search and bunker-membership work as the main costs and records the next bounded optimization.

## Reproduction and conditions

Use [the harness instructions](../tools/theatre-baseline.md). Driver: `tools/theatre_baseline.gd`; runner: `tools/run-theatre-baseline.ps1`; timing-only subclasses: `tools/theatre_baseline_{world,forces,fog}.gd`. Raw results, environment metadata and logs are in ignored `outputs/theatre-baseline-{headless,rendered}*`.

Godot 4.7.2 official `ed1daf0bf`, AMD Ryzen 5 4600H, NVIDIA GeForce GTX 1650, OpenGL Compatibility (driver 621.01), requested viewport 1280×720, High performance power scheme. Both runs use normal game speed, 60 Hz physics, a 60 fps cap, vsync disabled, seed 123456, 10 warmup frames and 60 sampled frames per view. Revision `1fa223b92ebca9732a19068b34dff5e6d716b638` has extensive pre-existing uncommitted changes; each environment JSON records the dirty paths. Workbook SHA-256: `8a7032ef575183576e1a281dcac3370ccabb8d5591e54f914c51dfb342f304dd`. Background workload, thermals and AC/battery state are uncontrolled.

The production main scene is instantiated with profiling subclasses before initialization. The workbook is explicitly loaded because scripted SceneTrees otherwise skip it. The first harness attempt needed an explicit variable type; the first completed headless run also exposed orphaned Nodes from replacing an already-instantiated world script. The final harness replaces the scene script before instantiation and frees the replaced fog instance. Both final logs contain PASS and no ERROR/WARNING/FAIL lines. Earlier timings were superseded.

## Technical travel and sizing

Both factions drove the same verified Open-terrain straight lane from simulation `(320,60)` to `(380,60)`: **250 m**, **412 ticks**, **6.8667 simulation seconds**. Blue uses the normal world's `order_to_point`; Red uses the same route-assignment method as its structured orders. Each drive advances the full world with fixed 1/60 s ticks. Endpoint error is below 0.001 simulation units; arrival agrees with measured speed within one tick (0.01667 s). Neither unit is suppressed, formation-capped or fuel-starved.

Loaded Technical speed is 17.5 simulation units/s, theatre movement scale 0.5, metre conversion 4000/960. Measured moving-tick speed is **36.4609 m/s** on both sides and in both modes. Distance divided by tick-rounded arrival time is 36.4078 m/s; the small difference is arrival quantization. Float position stepping also gives slight deviation from the nominal 36.4583 m/s, so use metre-rounded planning dimensions.

- Approved 20% slowdown implies **about 29.17 m/s**.
- `120 × 0.8 × measured speed` gives **about 3,500 m** north/south Center separation.
- Proposed extent becomes **8,030 × 5,900 m**, about **47.38 km²**, versus the current 27 km² (about 1.75× area).
- This extrapolates current speed. The slowdown, full-length reference drive and final Construction Center placement are not yet implemented or verified.

Dimensioned layout for review, rounded to metres; all coordinates below remain proposals:

| Feature | Position/extent (m) |
| --- | --- |
| Blue north / south | `(0,0)` / `(0,3500)` |
| Red north / south | `(2830,0)` / `(2830,3500)` |
| Outer bounds | x `-2600..5430`, y `-1200..4700` |
| Each site clearing | 1000×1000, centred on its Center |
| Clear gap between friendly clearings | 2500 m along the north/south centre line |
| Western / central / eastern resource pocket | `(-600,1750)` / `(1415,1750)` / `(3430,1750)` |
| Intermediate objectives | `(1415,1167)` and `(1415,2333)` |
| Blue / Red rear reserve | x `-2600..-700` / `3530..5430` |

The clearings fit this measured separation without consuming the intervening countryside. Exact terrain copies, resource quantities and access routes still require a footprint audit. A clearing is not an approved economic territory: fixed boundaries must include the intended home assets and be reviewed separately; intervening countryside stays neutral and assets are not assigned to whichever site is nearest. Keep rear reserves undeveloped. The current fog-density formula would request approximately 2008×1476 pixels per visibility viewport on this extent, versus 1000×1688 now; this is an arithmetic size check, not a rendered candidate test or allocation guarantee.

## Current-map timing results

Times are milliseconds, shown as **median / p95**. New game has 2 friendly units, 3 garrisons and 1 building. Developed stress has 82 friendly units, 40 enemies and 31 buildings, with initial blue move orders. It is a population/routing fixture, not a combat balance playthrough. Close is centred at `(300,300)` with altitude 500 m; map uses altitude 9000 m; away focuses `(300,-300)` at 500 m. Views run sequentially and units can settle between them, so differences cannot be attributed solely to camera position.

| Mode / fixture / view | Frame interval | Physics CPU per tick | View CPU | Simulation seconds / wall second |
| --- | --- | --- | --- | --- |
| Headless / new / close | 16.66 / 17.42 | 0.63 / 1.14 | 0.49 / 0.86 | 1.00 |
| Headless / new / map | 16.63 / 17.36 | 0.69 / 1.32 | 0.43 / 0.89 | 1.00 |
| Headless / new / away | 16.71 / 17.25 | 0.69 / 1.06 | 0.52 / 0.88 | 1.00 |
| Headless / developed / close | 309.50 / 328.30 | 33.09 / 34.55 | 34.70 / 37.98 | 0.43 |
| Headless / developed / map | 278.94 / 318.74 | 32.40 / 36.73 | 13.35 / 17.97 | 0.47 |
| Headless / developed / away | 278.79 / 308.57 | 31.48 / 36.27 | 16.29 / 22.13 | 0.47 |
| Rendered / new / close | 16.68 / 17.68 | 0.69 / 1.28 | 0.53 / 1.13 | 1.00 |
| Rendered / new / map | 16.64 / 17.47 | 0.67 / 1.13 | 0.44 / 0.99 | 1.00 |
| Rendered / new / away | 16.67 / 17.49 | 0.63 / 0.87 | 0.53 / 0.96 | 1.00 |
| Rendered / developed / close | 338.91 / 355.40 | 33.35 / 35.68 | 37.52 / 40.27 | 0.39 |
| Rendered / developed / map | 291.84 / 298.01 | 32.54 / 33.71 | 13.75 / 15.13 | 0.46 |
| Rendered / developed / away | 291.64 / 302.35 | 31.52 / 33.41 | 16.84 / 18.84 | 0.46 |

Each new-game window has 60 physics samples; each developed window has 480 (8 catch-up ticks per rendered/process frame). The developed fixture exceeds the 16.67 ms physics budget and cannot maintain normal simulation time. Rendered frame medians imply roughly 3 fps in this fixture; the simulation-speed column is essential to interpreting that result. Headless frame intervals are not rendered FPS.

Fog CPU sync medians are about 0.02 ms new / 0.40 ms developed; developed p95 is at most 0.65 ms. This timer excludes GPU compositing and is included in the view time, so do not add it again. Twelve explicit routing probes per case, outside frame samples, have medians 0.075–0.079 ms new, 0.201–0.210 ms developed headless, and 0.219–0.262 ms developed rendered; p95 at most 0.359 ms. These local routes do not measure enlarged-map or cross-seam path costs. No incidental route calls occurred in the sampled windows.

Headless warm-cache scene initialization took about 5.77 s new / 5.72 s developed, before adding the developed population. These are not cold application startup times: workbook parsing, import and shader warmup are excluded. Godot static memory was about 330.5 MB new / 445.9–447.8 MB developed headless; rendered values are in the raw JSON. This excludes GPU memory and OS process working set.

## Remaining gates and next action

**Follow-ups completed:** [physics-stage profile](theatre-physics-profile-2026-11-23.md), [direct bunker-membership optimization](bunker-performance-2026-11-23.md), [nearest-target range rejection](target-performance-2026-11-23.md), [conditional sight lookup](sight-performance-2026-11-23.md), [observer shortlisting](observer-performance-2026-11-23.md) and [building-sight setup](building-sight-performance-2026-11-23.md). The latter records the latest measurements (paired physics ~9.96 ms/tick; rendered stress simulation 0.92× close, ~1.00× map/away). **Next action:** fresh rendered close-view visual-stage profiling with controls and simulation-state parity, then select the largest measured visual bottleneck. Active-combat/enlarged-map performance gates remain open.

Slice 0 still needs candidate bounds/terrain/routing, two/four-site population comparisons, representative active combat, route freedom across old seams/rear reserves, terrain/fog limits, and the 120-second post-slowdown drive. Territory boundaries and exact resource layout remain proposals. No FPS guarantee or final map approval follows from this baseline. The previous session's full regression and commit are still outstanding; this measurement pass does not validate those earlier gameplay changes.
