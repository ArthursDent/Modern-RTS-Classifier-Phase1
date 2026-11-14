# Hardpoint — Russia/China — brutalist concrete base (v1.0) — FREE SAMPLE

This free sample holds C_hq_BASTION, C_hq_BASTION_RUIN from the full pack, with the same
quality, LODs, textures, rig and licence. The full pack is on https://itsashn.itch.io

## Contents
- `models/<asset>/<asset>.glb`: glTF 2.0 binary with three LODs (`LOD0`, `LOD1`, `LOD2` node trees) and
  embedded PBR materials. Opens in Godot 4, Unity (glTFast), Unreal 5, Blender and three.js.
- `models/<asset>/textures/`: the baked maps per LOD as loose PNGs:
  - `albedo` (base colour, sRGB)
  - `orm` (R ambient occlusion, G roughness, B metallic; linear)
  - `normal` (tangent space, OpenGL / +Y)
  - `team` (team-colour mask, R channel)
- Texture sizes: LOD0 2048², LOD1 1024², LOD2 512².
- `previews/`: Cycles renders and in-engine captures (hero, RTS camera, opened door / recoil, ruin).
  `specs.csv`: footprints, heights, triangle counts, parts, sockets.

## Conventions
- Units are metres. Y up. The front (gate, door, loading bay) faces −Z (glTF).
- The origin is the ground centre of the building and the footprint is centred on it, so a build-up
  effect can reveal the model from the ground up with a height clip (no build-stage meshes needed).
- The root node's extras carry `footprint`: `[x, z]` in metres (the area to reserve on the map).
- Budgets: LOD0 at most 60k triangles (relay and emplacements 15k), LOD1 about 30 %, LOD2 about 10 %.
  Suggested LOD ranges: 0–90 m, 90–260 m, beyond, for a 35° FOV RTS camera.
- Moving parts are their own nodes `<asset>_<part>_<LOD>` with the pivot at the node origin:

  | Part | Motion | Node extras |
  |---|---|---|
  | `radar` | spins about +Y (HQ, FOB tier 3, AA emplacement, airfield tower); clip `idle_spin` loops it | |
  | `door`, `door_1` | factory and hangar door(s), hinged; clip `door_open` (play backwards to close) | `axis`, `open` (rad) |
  | `turret` | yaws about +Y at the ring (emplacements) | |
  | `gun` (child of turret) | pitches about X at the trunnion | |
  | `barrel`, `barrel_1` … (child of gun) | slides back along +Z on clip `fire` | `recoil` (m) |

- Sockets are empty nodes `<asset>_socket_<name>_<LOD>`:

  | Socket | Use |
  |---|---|
  | `rally` | default rally point in front of the building (outside the footprint) |
  | `exit` | factory, airfield: where a new vehicle or aircraft stops after rolling out of the door |
  | `pad` | airfield: VTOL / helicopter pad centre (aircraft spawn and landing point) |
  | `dock` | depot: where supply trucks stop to load |
  | `repair` | FOB: where damaged units park to be repaired |
  | `smoke_0..n` | damage smoke and fire (ruins: on the rubble heaps) |
  | `light_0..n` | relay mast: blinking aviation lights (blink them in code) |
  | `muzzle_0..n` | emplacements: one per barrel |

- Ruins: `<asset>_RUIN` shares the footprint and origin of its building. Swap the model when the building
  dies; it has no moving parts and no team paint.
- Team colour: multiply your player colour into the texels where `team` > 0.5 (keep the albedo's luminance
  for wear). Flags, roof panels, kerb stripes, mast bands and wall caps are team paint (5–10 % of the texels),
  readable from an RTS camera. The maps ship with the faction's default paint.

## Engine notes
- **Godot 4:** import the glb; clips arrive in an `AnimationPlayer`; node extras (including the root's
  `footprint`) land in each node's `extras` metadata.
- **Unity (glTFast or UnityGLTF):** clips import as legacy or Mecanim clips; rotate `radar` and aim
  `turret`/`gun` from script by node name; read the footprint from the root extras or `specs.csv`.
- **Unreal 5:** import as a static mesh hierarchy; drive parts in Blueprint by name.
- **Blender:** File › Import › glTF; clips appear as actions on the part objects (NLA tracks).

## Licence
See LICENSE.txt.
