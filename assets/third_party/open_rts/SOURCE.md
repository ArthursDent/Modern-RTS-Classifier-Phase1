# Open RTS fog subset

Cleanup 2026-11-22: removed the unused upstream `simple_fog_of_war.gdshader` snapshot and UID. The adapted `prototype3d/fog_overlay.gdshader`, DynamicCircle2D, upstream license and provenance remain.

- Author: Lampe Games and contributors.
- Repository: https://github.com/lampe-games/godot-open-rts
- Pinned revision: `a628ad3bb6a9a903587a181a7ee3300dbf735e81`.
- Retrieved: 2026-11-13. Cost: $0. License: MIT; complete notice retained in `LICENSE`.
- Retained upstream files: `source/match/FogOfWar.gd` (stored as `FogOfWar.gd.txt` to avoid importing unused Match-specific dependencies), `source/generic-scenes-and-nodes/2d/DynamicCircle2D.gd`, and `source/shaders/3d/simple_fog_of_war.gdshader`.
- `prototype3d/fog.gd` adapts the viewport composition from `FogOfWar.gd` and `source/match/Match.tscn`. It builds the needed viewport/circle/overlay nodes at runtime and accepts explicit formation revealers. The upstream circle script is used directly.
- `prototype3d/fog_overlay.gdshader` derives from the retained upstream shader. Changes: Godot 4.7 reverse-Z / OpenGL depth reconstruction handling; explicit overlay depth/fog modes; a nine-sample mask edge filter.
- No other Open RTS gameplay, scenes, artwork or combat logic is included. This is a scoped adaptation, not the whole RTS template.
- Prototype limitation: accumulated exploration is held in a viewport for the current visit only. No checkpoint serialization, terrain occlusion or woodland observer specialization is claimed in this fixture.
