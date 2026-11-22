# Terrain scenery handoff

**2026-11-22 - assets complete; integration queued by user.** Keep Terrain3D. Priority is maintaining or improving measured FPS. User clarified **scenery models only**, then requested that all models be authored in Blender and integrated **after the other task finishes**. Do not interpret a completed test log as proof that the parallel task has released the files; the user will supply that completion signal.

## Completed deliverable

- Four ridge outcrop variants in `art_source/terrain/ridge_outcrops.blend`, exports under `assets/models/terrain/ridge_outcrops/`.
- Twenty more variants in `art_source/terrain/scenery_library.blend`: four conifers, four broadleaf trees, two shrubs, two grass clumps, four boulders, four modular cliffs. Exports and machine-readable `manifest.json` under `assets/models/terrain/scenery_library/`.
- Every asset has near/far meshes, static foliage, bounded triangle counts and shared existing CC0 textures. All 24 GLBs total **935,020 bytes**, excluding the six existing PNGs. Exact budgets and integration notes: [asset source notes](../assets/models/terrain/scenery_library/SOURCE.md).
- Reproducible Blender builders, family-render script, structural validator and isolated Godot check are in `art_source/terrain/`. Blender previews inspected: `planning/media/terrain/library/{trees,understory,boulders,cliffs}.png`.

## Verification actually run

- Structural validation: **24 variants / 48 LOD meshes PASS**, including finite vertex data, buffer bounds, indices, UVs/colors, origin-aligned LOD nodes, material/draw budgets, external image paths and MASK foliage.
- Godot 4.7.2 isolated import: **24 models / 48 meshes / six shared textures / zero failures**. Files: `outputs/scenery-review/{structural-results.json,import-results.json,check-import.log,editor-import.log}`. This project is a copied asset sandbox with no Terrain3D or live gameplay code.
- Important integration requirement: Godot retained vertex-color arrays but left `vertex_color_use_as_albedo` false for 48 surfaces. Enable this in the shared runtime material cache. Do not replace green canopy vertex colors with uncolored bark materials.
- No full-game integration, simulation regression or final FPS acceptance has been run for the twenty new models. Their cost is budgeted, not a measured FPS promise.

## Earlier ridge trial state and shared-file caution

Before the user deferred integration, the ridge trial was wired through `world/ridge_outcrops.gd`, `world/scenery.gd` and two lines in `world/world.gd` (`ridge_outcrops_enabled`, the `Scenery.rocks` argument). It replaced 195 boulders inside a bounded north-mountain area; original total 2,235 rocks and all seeded tree/cover counts were retained. Its focused test passed headless and rendered, including all 195 outcrop bounds, terrain picking, slope alignment and budgets. Final existing checks also passed `world_terrain` and `world_selection` (`outputs/test_*_ridge_final.log`, `outputs/test_ridge_outcrops_render.log`). Terrain3D, passability, navigation and saves were untouched.

The user confirmed another task still needs `world/scenery.gd`, `world/tree_builder.gd`, `world/foliage.gdshader` and `world/world.gd`. Those shared files changed during work, dropping some temporary profiling metadata. **No further shared gameplay-file edits were made after the user requested staging.** Verify the live tree after the other task finishes; preserve its formations/advisors/commander changes. Earlier wind removal and vertex indexing should also be rechecked, since the parallel task reported an independent working-tree rollback.

The earlier ridge performance work is **not final acceptance**. A short single-world comparison showed a strong close/ridge GPU reduction, but the theatre control's median frame time regressed 5.7% with unchanged primitive/GPU counts. Evidence remains `outputs/ridge-performance-short.{json,log}`. A longer rerun could not proceed after its temporary scatter RNG metadata was overwritten. Earlier two-world profiling attempts also produced Terrain3D lifecycle errors or missing ground and must not be used as evidence. `outputs/profile_ridge_trial.gd` currently expects that missing metadata; repair the fixture after file ownership is available. FPS was intermittently driver/power capped at 30; other runs were uncapped. Do not present any of these partial figures as an accepted game-wide gain.

## Integration recipe when released

1. Read the current `planning/M1.md` handoff and current shared sources. Obtain the user's signal that the parallel task has finished. Scope the next playable change and record its observable performance check.
2. Add a small cached imported-mesh/material loader. Map `Scenery.TREES` indices 0-3 to `pine_01`-`pine_04`, 4-7 to `broadleaf_01`-`broadleaf_04`; map ground cover to `grass_01`, `grass_02`, `shrub_01`, `shrub_02`; map the four scanned-rock variants to `boulder_01`-`boulder_04`. Keep the separate ridge trial; use modular cliffs only in a bounded mountain trial until reviewed.
3. Preserve the existing RNG draw sequence, instance counts/transforms, world-space heights, chunk sizes, near/far cutoffs, shadow rules, fog and picking. Normalize LOD pairs against the same near reference bounds and share textures/materials by role. Enable vertex tint flags and retain alpha scissor. No gameplay, balance-workbook or save fields are required for scenery.
4. Run the focused normal-world terrain/ridge/selection checks, then render close/battle/theatre and fog views. Inspect silhouettes, burial, roads and LOD transitions. Use one Terrain3D throughout the benchmark, alternate art datasets frequently in balanced order, and compare both frame time and GPU time/primitive counts. Resolve the 5% median-regression gate and compare a representative active battle before calling FPS acceptance complete.

**One next action:** wait for the user to report that the parallel task has finished, then integrate one bounded family and benchmark it through the normal world before rolling the library out.
