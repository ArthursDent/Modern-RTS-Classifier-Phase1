# Unit and effect visuals

Render-only scripts used by the merged world (`world/world.gd`). They draw simulation state and never change it.

| Script | Draws |
| --- | --- |
| `rifle_visual.gd` | One soldier: Toolbench Low-poly Squad Kit model (CC0) with idle, run and fire clips, tinted per side and variant |
| `technical_visual.gd` | One armed pickup (3DAssets.dev, CC0), wheels turning with travel, gun aiming at the target |
| `drone_visual.gd` | Quadcopter (CC0) with spinning rotors |
| `building_visual.gd` | Kenney City Kit Suburban houses (CC0) beside towns |
| `fog.gd`, `fog_overlay.gdshader` | Fog of war adapted from Open RTS (MIT) |
| `projectile_visuals.gd` | Kenney Particle Pack muzzle flash, tracers, dirt and smoke from simulation shot events |

Asset sources, hashes and licenses are in each `assets/third_party/*/SOURCE.md` and [planning/assets.md](../planning/assets.md). This folder held the standalone 3D trial before the merge; its old README is in [planning/archive](../planning/archive/prototype3d-README.md).
