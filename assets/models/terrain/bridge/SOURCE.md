# River bridge

Original concrete-deck, painted steel-girder bridge authored in Blender, 2026-11-22. **Staged; live-game integration remains queued until the parallel task finishes.** No third-party geometry or bridge textures.

- Source: `art_source/terrain/bridge.blend`; reproducible builder `build_bridge.py`.
- Export: `bridge_girder.glb`, 86,444 bytes, two origin-aligned LOD nodes, one opaque vertex-colour material and one surface per LOD. No textures, animation, collision or navigation meshes.
- Near: **732 triangles**. Far: **246 triangles**, retaining the same roadway, ramp ports, span and silhouette dimensions while simplifying posts and under-deck structure.
- Geometry: 36 m deck, 52 m road length including ramps, 14.4 m clear asphalt width. Abutment inner faces are 21.5 m apart, fitting the river kit's 14 m water channel. Minimum underside height across that water channel is 1.4 m. Approach road ports are `(0,-26,0.665)` and `(0,26,0.665)` in Blender metres/Z up. glTF/Godot conversion is `(x,z,-y)`.
- Details: concrete curbs, guardrails and posts, asphalt with lane markings, buried abutment feet, longitudinal girders, cross-members, approach ramps. All share one material; enable `vertex_color_use_as_albedo` during later integration.

`preview_bridge.py` stages the model across the river kit and imports the existing Abrams only as a scale reference. Preview tanks, river, ground, road stubs and lighting live in a separate preview collection and are excluded from the GLB. The preview uses two Abrams at the game's 1.65x visual scale: each is 6.27 m wide, leaving **1.86 m of combined lateral margin** on the 14.4 m roadway. This is an asset-pose clearance check, not formation/pathfinding verification.

Inspected previews: `planning/media/terrain/library/bridge-near.png` and `bridge-far.png`. `validate_bridge.py` checks actual exported road/ramp corners in both LODs and clips all triangles to the water-channel footprint to verify that no support intrudes below the 1.4 m clearance. Export geometry and vehicle-width checks PASS. Structural validation and isolated Godot import PASS for the combined **30 models / 60 meshes / seven shared textures**, with zero failures.

Integration still needs terrain-conforming approach heights, bridge deck height for vehicles/selection, simulation passability and pathfinding across the existing river, placement restrictions, fog, save state if a crossing is buildable, and actual-world visual/FPS checks. A decorative GLB alone does not create a usable crossing. Preserve Terrain3D and the existing river rules until that work is explicitly integrated after file ownership is released.

**Current map hold (user instruction, 2026-11-22):** retain this asset for a future map; do not place it in the current theatre. Named vertex-color export is corrected and the combined 30-model/60-mesh validation passes; geometry/port budgets are unchanged.
