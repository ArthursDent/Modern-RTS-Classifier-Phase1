# Mountain road kit art

Standalone art, 2026-11-25, for the Bulldozer-built mountain roads. Finished road pieces are not models: `production_view._road_model` builds a terrain-following mesh per 5 m piece, a gravel bed over a 7 m darker shoulder, in flat colours. The rules store pieces as cells on a 5 m grid joined in four directions, with mine pads as 4 × 4 blocks, so roads form blobs and have no direction. A rigid road GLB could not follow the slope. This kit therefore supplies **tileable textures** for that mesh and **edge props** placed one by one at sampled terrain heights. No gameplay source is changed.

## Contents (`assets/models/terrain/road_kit/`)

| Asset | File | Size / triangles | Notes |
| --- | --- | --- | --- |
| Gravel bed texture | `road_gravel_bed.png` | 1024 px, one 5 m period | Light grey-tan compacted fines, mixed gravel at three sizes, no ruts (direction-neutral) |
| Shoulder texture | `road_shoulder_dirt.png` | 1024 px, one 5 m period | Brown soil with a faint olive cast and sparse larger stones |
| Delineator post | `road_marker_post.glb` | 72 | White post with a black band; red reflector toward the road, small white one behind; concrete footing; 0.3 m buried |
| Kerb stones | `road_kerb_stones.glb` | 240 | Three flat-topped stones along X (about 1.9 m), tops 0.30 m above the origin, sunk below it for slopes |
| Gabion module | `road_gabion_2_5m.glb` | 2,736 | Stone-filled wire basket 2.5 × 1.0 × 1.0 m retaining the downhill edge; origin at the **top inner edge midpoint** (road level) |

**Prop axes (Godot):** the road side is **+Z**, outward is −Z, and the ground origin is at Y=0. To place a prop on a road edge with outward normal `n` (XZ), use `rotation.y = atan2(-n.x, -n.y)` (`n.y` being the Z component). The gabion runs X −1.25..1.25, outward to Z −1.05, and down to Y −1.0. Its top sits about 0.05 m above the origin, so put the origin at road-surface height. Each prop is one mesh with an embedded 1024 px colour/ORM atlas (`M_RK_Atlas`) and no animation.

**Textures:** both were rendered top-down with an orthographic camera covering exactly 5 × 5 m, so one image equals one road piece. Every pebble near a tile edge is duplicated one period over, shadows included. The ground colour is 4D noise sampled on a torus, `(cos u, sin u, cos v)` plus `W = sin v`, so the colour repeats exactly. Seam metric (wrap-seam pixel step ÷ interior step; 1.0 means invisible): bed 1.21 / 1.35, shoulder 0.80 / 1.75. Lighting is soft sky plus a high sun, balanced to roughly 1× so the PNG behaves as albedo with mild baked relief.

## Integration notes (gameplay session)

- In `_road_model`, use **world-space UVs** `uv = world_xz_metres / 5` for both layers rather than 0..1 per piece. This is identical for the 5 m bed on the grid, and makes the 7 m shoulders, which overlap their neighbours, continuous. The test network does this.
- Edge props: for each piece side without a road neighbour, add two gabions (offset ±1.25 m along the edge) where the ground falls away beyond the edge. Otherwise add two kerb clusters (offset ±1.6 m, 0.4 m outward) and a post on alternate edges, each at its own `world.ground()` height. Remove them when a neighbouring piece is built, and include them in the ghost/construction tint.
- On a climbing road the level gabions step, which reads as a stepped retaining wall. Under the game's terrain cut the downhill side falls away, so more of each basket shows.

## Rebuild

- **Textures:** in a fresh file saved as `art_source/terrain/road_textures.blend`, reopen it (separate MCP call), set `OUT_DIR` and exec `build_road_textures.py`. It takes about 25 s per texture in Cycles at 48 samples with denoising. Check seams with `python outputs/road-kit/seam_check.py assets/models/terrain/road_kit outputs/road-kit`.
- **Props:** in a fresh file, exec `model_kit.py`, then `build_road_kit.py`, and save as `art_source/terrain/road_kit.blend`. Reopen it, then exec `atlas_pipeline.py` with `kit_begin('RoadKit','RK')`, `unwrap_atlas('RoadKit', body_mats=[])` and `bake_textures('RoadKit','RoadKit_Root','RK', body_mats=[], panel=None, size=1024, samples=16, rough={...})` with roughness `M_RK_Pale` .8, `Dark` .7, `Red` .35, `Concrete`/`Stone`/`StoneWarm` .95, `StoneDark` 1.0 and `Wire` .5. Then run `finalize`, `save()`, and `road_kit_export.py` with `__file__` set; it reverts the source.

## Verification

Isolated project `outputs/road-kit/` (Godot 4.7.2 Compatibility, GTX 1650): import clean. `check.gd` PASS: one mesh per prop, identity roots, embedded atlas, bounds within the contract, and both textures imported at 1024 px. `-- render` builds a sloped hillside with an L-shaped road and a 20 m mine pad, drawn like `_road_model` with world-space UVs, plus edge props by the rule above. Inspected: [game view](media/models/road-network-game.png), [close run with gabions and kerbs](media/models/road-network-close.png), [pad](media/models/road-pad-close.png), and tiled previews [bed](media/models/road-gravel-bed-tiled.png) / [shoulder](media/models/road-shoulder-dirt-tiled.png). No texture seams are visible across pieces. Fixes during review:
- The first shoulder had a 7.5× seam, because colour patches overhung the wrap margin; it was rebuilt with torus noise.
- The first props were too bright.
- The kerb boulders looked like dice and were reshaped.
- The gabion wire was darkened and thinned.

Hashes: `outputs/road-kit/verification.json`.

**Open:** appearance approval (user) and normal-world integration as noted above. No gameplay source, workbook or saves changed.
