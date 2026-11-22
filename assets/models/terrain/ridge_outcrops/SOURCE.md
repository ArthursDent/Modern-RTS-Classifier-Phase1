# Ridge outcrop trial

Original geometry authored in Blender for Modern Drone RTS, 2026-11-22. No third-party geometry. Runtime reuses the existing ambientCG Rock051 terrain albedo (CC0; see `assets/third_party/ambientcg/SOURCE.md`); no new texture files.

- Editable source: `art_source/terrain/ridge_outcrops.blend`.
- Deterministic builder: `art_source/terrain/build_ridge_outcrops.py`, run in Blender via MCP with its `__file__` set to the script path.
- Four variants, each GLB containing `Ridge_XX_Near` and `Ridge_XX_Far` at the origin. Metres, Godot Y up after glTF conversion; the base extends below ground.
- Each near mesh: 386 triangles. Each distant mesh: 134 triangles. One opaque material with authored vertex colours, face-projected UVs and the terrain's resident stone albedo; no animation or extra normal/roughness maps. Runtime material is shared across all variants and both detail levels.
- Runtime integration: `world/ridge_outcrops.gd` and `world/scenery.gd`; GPU instancing, 500 m chunks, existing rock distance cutoffs (700 m near, 5,000 m distant), distant shadows off. No collision/navigation nodes.
- Trial area: theatre map rectangle `(400,-525)` to `(600,-415)`, on the north mountain. Only existing boulder sites surrounded by mountain terrain qualify. The outcrops follow the ground normal with tilt limited to 25 degrees and have buried feet. Terrain3D and gameplay terrain remain authoritative.
- The world's `ridge_outcrops_enabled` inspector property supports art comparisons. It defaults on and is not save state. Rock count and random-number draw order remain unchanged outside the trial.
- Verification: `tests/test_ridge_outcrops.gd`, headless and rendered. Rendered checks include all eight world-space bounds corners staying on mountain ground. Performance comparison: `outputs/profile_ridge_trial.gd`; preview pairs: `planning/media/terrain/ridge-*-{baseline,ridge}.png`.

To regenerate, rebuild only the generator's `RidgeOutcrops_Original` collection in its dedicated Blender scene; other open scenes are preserved. Exports explicitly use only the active scene and selected outcrop pair. The source file shows near meshes in the front row and distant meshes behind them.
