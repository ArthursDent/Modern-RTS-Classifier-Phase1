# Modular river kit

Original Blender geometry, 2026-11-22. **Staged for later integration with the scenery library after the parallel gameplay task finishes.** Terrain3D remains the ground and simulation terrain remains responsible for river passability.

| Module | Near triangles | Far triangles |
| --- | ---: | ---: |
| Straight | 144 | 48 |
| 45 degree bend | 144 | 48 |
| 90 degree bend | 288 | 96 |
| S bend | 288 | 96 |
| Y junction | 108 | 36 |

Each GLB contains two origin-aligned LOD nodes, each with two surfaces: water and banks. Five GLBs total **132,964 bytes**. Water is static, opaque and texture-free, with a vertex-colour depth gradient and moderate roughness; there are no added reflection/refraction passes. Banks reference the existing ambientCG Ground054 albedo through an external image URI, with no duplicated image payload. Ground054 is CC0; see `assets/third_party/ambientcg/SOURCE.md`.

The water channel is 14 m wide, with 6 m of bank on each side. Every open port shares the exact same cross-section in both LODs: water at Z=0, bank waterline Z=-0.04, crest Z=0.65 and buried outer skirt Z=-0.9. Widths from the centre are 7, 10 and 13 m. `manifest.json` records port positions and outward directions in Blender metres/Z up; convert to Godot with `(x,z,-y)`. Match opposing outward directions when joining modules. Junctions have three open ports, with no bank blocking the channel.

Sources: `art_source/terrain/river_kit.blend`, `build_river_kit.py`, `preview_river_kit.py`. Preview: `planning/media/terrain/library/rivers.png` (near row in front, far row behind). Regeneration preserves unrelated Blender scenes and exports only the selected near/far pair from the active scene.

Acceptance: `validate_river_ports.py` passed **22 LOD-port checks**, verifying the exported water edges/centres and every bank profile point. The general structural validator and isolated Godot importer passed **29 total staged models / 58 meshes / seven shared texture resources**, including upward water normals, finite geometry, exact triangle budgets, and opaque water. Enable `vertex_color_use_as_albedo` in the later runtime material cache, including water; imported color arrays are retained but the bank material flag needs explicit enabling.

Integration remains pending. Fit the centreline to the existing river map and carved Terrain3D channel, align neighbouring water levels, conform banks to the actual ground and preserve the ports. Avoid overlapping coplanar water or introducing collision/navigation from these decorative meshes. Reuse shared materials and mesh instances. Visual seam, shoreline, fog, picking and measured FPS checks in the real game are still required; no game-wide performance claim is made from the isolated import test.

**Current map hold (user instruction, 2026-11-22):** retain this asset for a future map; do not place it in the current theatre. Named vertex-color export is corrected and the combined 30-model/60-mesh validation passes; geometry/port budgets are unchanged.
