# Field defense art (2026-11-25)

## Concrete wall kit

Standalone art kit completed: two beveled concrete panels per 5 m span, concrete footing/coping, mould joints/lifting recesses, centre support and two barbed-wire strands. One separate square post serves straight joins, corners and ends. No gameplay, collision, health, breach or placement rules changed.

| Asset | Export | Triangles | Meshes/materials |
| --- | --- | ---: | --- |
| 5 m wall span | `assets/models/defenses/wall_straight_5m.glb` | 512 | 1 / 1 |
| Joint/corner/end post | `assets/models/defenses/wall_joint_post.glb` | 128 | 1 / 1 |

Editable source: `art_source/defenses/concrete_wall_kit.blend`, 44 mesh parts and a shared 512 px color/ORM atlas. Both GLBs embed the atlas and are self-contained; one material per imported module. Geometry builder: `concrete_wall_kit_build.py`; exporter: `concrete_wall_kit_export.py` in the same directory.

### Dimensions and assembly

- Metres, ground Blender Z=0, span along Blender X. Exported Godot span remains along X with vertical Y; **do not apply the vehicle/building PI turn**.
- `Wall_Start` and `Wall_End` are at X=-2.5/+2.5, ground level. Centres of adjacent spans are 5 m apart. Concrete panels reach 2.6 m; coping/posts are slightly higher; wire brackets reach 3.26 m. Panel thickness 0.4 m; joint column 0.6 m square, footing 0.72 m square.
- Place **one** joint post at each path vertex, including exposed ends. Adjacent spans share that post; do not place duplicate posts at the same vertex. `Wall_Junction` marks its centre at ground level. The same post supports a right-angle corner.
- Panel ends overlap posts by a hidden **5 mm**. Initial exact-touch geometry failed a triangle probe at a rotated contact edge; the overlap fixes it without changing the 5 m endpoint pitch.
- The `.blend` displays the post at X=4 to keep both source modules visible. The exporter resets each GLB's own root to zero; the source offset is not an integration offset.

### Verification

Builder bounds/budget assertions and both Godot import checks PASS. Final `outputs/concrete-wall-art/check_joins.gd` uses the actual exported triangles, not mesh bounds: exact endpoint/post origins, a three-span 15 m line sampled every 5 cm at heights 0.5/1.3/2.45 m, and both arms of a 90-degree corner at 1.3 m have continuous concrete. Initial seam failure retained in the evidence folder; final join check PASS.

Five Compatibility renders on GTX 1650 inspected: [one assembled span](media/models/concrete_wall-close.png), [15 m line](media/models/concrete_wall-line.png), [corner](media/models/concrete_wall-corner.png), [120 m](media/models/concrete_wall-game-120m.png), [500 m](media/models/concrete_wall-game-500m.png). Straight-run framing adjusted to keep the camera above the ground plane. Distance views show the 15 m line at native metre scale. Render error log empty. Evidence/hashes and isolated project: `outputs/concrete-wall-art/verification.json` and neighbouring files. These are flat-ground asset checks, not normal-world placement/terrain, fog, performance or full regression coverage.

### Rebuild and integration

Fresh Blender file: execute `model_kit.py`, then the builder with `__file__` set to its path, and save the source. Use `atlas_pipeline.py` on collection/root `ConcreteWallKit` / `ConcreteWallKit_Root`, prefix `CW`, no camo/panel pattern, 512 px, 16 samples and the concrete/steel roughness settings used in the task. Require a successful bake, finalize/save, then execute the dedicated exporter with `__file__` set. It exports one joined mesh per module and restores the separate source parts.

Appearance review and game integration remain. `world/defensive_models.gd` still makes procedural walls. An adapter must compose spans/posts without duplicate junctions and preserve direct-mesh construction/ghost tinting, terrain contact, selection, fog, paid 5 m placement, rotation, breach/cancellation and save/load. Validate through normal world input before replacing those visuals. No game source, workbook or save edits; other-session changes preserved; no commit.

## Infantry trench kit

Four standalone 5 m trench modules completed 2026-11-25: straight, right-angle corner, T-junction and stair entrance. Open channels have timber lining, duckboards, firing ledges and sandbag parapets; no roof, props or beams block the passage. **User chose normally sized occupants inside trenches** after reviewing the current field magnification. Use the authored rifleman at **scale 1.0** for these interiors; the present game's 2.0 x 1.65 field magnification is not the interior fit scale. No game rendering scale was changed in this art task.

| Module | Export under `assets/models/defenses/` | Triangles |
| --- | --- | ---: |
| Straight | `trench_straight_5m.glb` | 2,228 |
| Corner | `trench_corner_5m.glb` | 2,228 |
| T-junction | `trench_t_junction_5m.glb` | 2,396 |
| Stair entrance | `trench_access_5m.glb` | 2,372 |

Each module has one mesh/material, embedded 1024 px color/ORM atlases and no animation. Source: `art_source/defenses/trench_kit.blend`; generator/exporter: `trench_kit_build.py` / `trench_kit_export.py` beside it. The editable source has 24 material groups containing mesh islands; batching before baking avoids hundreds of separate jobs. Total geometry across all four modules is 9,224 triangles. Opposite sandbag directions have an 8 mm course offset to avoid coplanar faces at turns.

### Occupant and connection contract

- Ground is Blender Z=0 / Godot Y=0; floor is **-1.20 m**. Interior wall-face width is **2.4 m**, with a **1.3 m central walking lane** between the standing ledges. Firing ledges are **0.55 m above the floor** (foot height -0.65 m). The current posed rifleman is about 1.78 m tall at scale 1.0.
- Tiles use a 5 m grid. Local W/E ports are X=-2.5/+2.5; N is Blender Y=+2.5, exported Godot Z=-2.5. All trench ports are at floor level except the entrance's E port, which reaches ground level. **No vehicle-style PI turn** on the trench mesh.
- Each module retains `TR_<kind>_PortW/E/N` as applicable, `TR_<kind>_WalkCentre`, and `*_Fire` candidate standing positions/orientations. Access retains `TR_access_StairTop0..5`: six **0.20 m rises**, approximately **0.417 m treads**, ending at ground. Markers are visual fitting candidates, **not a decision about squad capacity or occupancy rules**.
- Preview troops stand on the floor/ledges with their existing idle, walking, crouched, aimed and firing poses. Current rifle geometry is attached to the normal hand socket. Do not bake those preview actors into the trench assets.
- Terrain must have an opening: this is a genuinely depressed interior, not a dark decal laid over opaque ground. The preview cuts the tile footprint out of its ground plane; **runtime terrain openings are not implemented**. Normal-world occupants also need floor/ledge height placement and the agreed interior scale.
- Source modules are arranged at 7 m spacing for editing. Exporter resets each module root to zero while preserving local markers.

### Verification and limits

All four isolated Godot 4.7.2 import checks PASS. `outputs/trench-art/check_occupancy.gd` builds collision shapes from the actual exports: clear sampled channels in all modules, floor/ledge heights, six stair tops, torso/head and boot clearance, and matching connected ports. **60 connected-path samples** across two straight tiles and an entrance pass.

**54 posed-actor placements PASS** using the current rifleman/rifle at normal scale: skinned poses are baked to align feet, capsule queries check body clearance, and barrel rays in aim/fire poses check parapet clearance. These are sampled poses and fit proxies, not an exhaustive animation sweep, full mesh-to-mesh collision proof or implemented navigation/enter-exit controller. Rendered checking was used because headless mode cannot bake the skinned mesh; the successful measurement/occupancy logs are the rendered ones. Existing campaign trench-cover rules remain unchanged.

Five final Compatibility renders inspected on GTX 1650: [occupied channel](media/models/trench-occupied.png), [entrance](media/models/trench-entrance.png), [corner](media/models/trench-corner.png), [junction](media/models/trench-junction.png), [connected run](media/models/trench-connected.png). Corner sandbag faces adjusted once; final occupancy/render error logs empty. Evidence, infantry pose measurements, fit results, import logs and final hashes: `outputs/trench-art/verification.json`, `occupancy-results.json` and neighbouring files.

Rebuild in a fresh file after `model_kit.py`, with `__file__` set to the builder path. Save, unwrap/bake/finalize collection/root `TrenchKit` / `TrenchKit_Root`, prefix `TR`, no camo/panel pattern, 1024 px, 16 samples and the material roughness settings used in the task. Then run the dedicated exporter with `__file__` set.

Appearance review and normal-world integration remain: terrain render/picking/openings, troop scale and stance/foot placement, formation-to-slot behaviour, movement/entry/exit, construction ghosts, fog, normal 5 m placement/costs, cover and save/load. No gameplay source, workbook or save changes; no full regression, native playtest, FPS benchmark or commit; other-session work preserved.

## Dug-in bunker

Standalone hollow bunker completed 2026-11-25, fitted to the same authored scale 1.0 infantry used for trench interiors. Concrete chamber, two open firing slits, rear stair entrance, benches/equipment case, low front sandbags and an earth-covered roof with vent. Roof and shell export separately so a renderer can hide the roof for interior views; no automatic runtime cutaway behaviour was added.

Source: `art_source/defenses/dug_in_bunker.blend`, with ten editable material groups. Builder/exporter: `bunker_build.py` / `bunker_export.py` beside it. Export: `assets/models/defenses/dug_in_bunker.glb`, **1,236 triangles, two meshes, one material**, embedded 1024 px color/ORM atlas, no animation. Preview infantry/rifles are separate assets and are not included in the bunker GLB.

### Occupant and placement contract

- Metres; terrain Blender Z=0 / Godot Y=0. Front is Blender +Y / Godot -Z; no vehicle-style PI turn. Shell footprint **8.4 x 6.6 m**, earth apron **15 x 15 m**. Roof reaches 2.35 m above terrain; vent reaches 2.73 m.
- Room clear dimensions **7.2 x 5.4 m**; floor **-0.8 m**, roof underside **1.4 m**, hence **2.2 m headroom**. Rear doorway is **1.4 m wide, 2.1 m high**. Four **0.20 m rises**, 0.65 m treads reach a ground-level approach.
- Two apertures have 1.5 m structural width, with their sill trim narrowing clear height to **0.35..0.80 m above terrain**, or 1.15..1.60 m above the floor. `BK_FireLeft` / `BK_FireRight` mark candidate normal-scale firing positions, set back from the projecting sills. They do not establish squad capacity.
- `BK_WalkCentre`, `BK_EntryFloor`, `BK_GroundEntry`, and `BK_StepTop0..3` retain foot-height placement references. Pose feet must be normalized to the marker; the existing rifleman animation root alone does not ensure floor contact.
- `BK_Roof` parents the roof mesh; `BK_Shell` parents the chamber, apron and entry mesh. Roof visibility is a presentation choice for integration. Terrain needs an opening beneath the chamber and stairwell; the preview removes the full apron square from the ground plane, filled by the model's banks/approach. Runtime terrain openings are not implemented.

### Verification and remaining integration

Isolated Godot 4.7.2 import PASS. `outputs/bunker-art/check_occupancy.gd` builds actual exported triangle colliders: **19 centre passage samples**, chamber floor, **2.2 m headroom**, four stair heights and torso/boot clearance pass. **Seven posed actor fits** use the current rifleman/rifle at scale 1.0: idle/walk/crouch at the chamber centre and aim/fire at both firing positions, with foot normalization, body capsule and rifle barrel checks. Initial sill/body overlap was corrected by moving the firing markers back 10 cm. Side-wall corner overlaps, apron cracks and the approach gap were also corrected before final renders. Final occupancy/render error logs are empty.

Five Compatibility views inspected: [front](media/models/bunker-front.png), [rear](media/models/bunker-rear.png), [cutaway](media/models/bunker-cutaway.png), [entrance](media/models/bunker-entry.png), [occupied firing slits](media/models/bunker-occupied.png). Evidence, final hashes and check results: `outputs/bunker-art/verification.json`, `occupancy-results.json` and neighbouring logs. These are sampled fit proxies, not exhaustive animation or mesh-to-mesh collision checks.

Rebuild in a fresh Blender file after `art_source/pipeline/model_kit.py`, setting `__file__` to the builder path. Save; unwrap/bake/finalize collection/root `DugInBunker` / `DugInBunker_Root`, prefix `BK`, no camo or panel pattern, 1024 px, 16 samples. Roughness: Earth/Sand 1.0, Concrete 0.9, Trim/Wood 0.85, Dark 0.7. Run the dedicated exporter with its `__file__` set; it restores the editable source after export.

Appearance review and normal-world integration remain: terrain opening/picking, normal-scale infantry foot placement, movement/entry/exit, occupancy/cover rules, roof presentation, construction/ghost tint, fog, placement and save/load. The game still uses its procedural bunker visual. No gameplay source, workbook or save changes, full regression, native playtest, FPS benchmark or commit; other-session work preserved.

## Minefield prop kit

Three standalone props completed 2026-11-25. The warning sign has a red plate, pale skull/crossbones and readable **MINES** lettering on both sides. Painted marker stakes and a shallow mine/soil detail export separately so the eventual adapter can control their visibility independently. No wire enclosure or fixed field layout is baked into the assets.

| Prop | Export under `assets/models/defenses/` | Triangles | Bounds, metres (Godot X/Y/Z) |
| --- | --- | ---: | --- |
| Warning sign | `minefield_warning_sign.glb` | 510 | 0.80 / 1.30 / 0.102 |
| Marker stake | `minefield_marker_stake.glb` | 36 | 0.079 / 1.10 / 0.079 |
| Mine/soil detail | `minefield_ground_detail.glb` | 148 | 0.77 / 0.095 / 0.71 |

Source: `art_source/defenses/minefield_kit.blend`, nine editable mesh groups, 694 triangles across all three props. Builder/exporter: `minefield_kit_build.py` / `minefield_kit_export.py` beside it. Each GLB has **one mesh/material**, embedded 1024 px color/ORM atlas and no animation. Lettering is mesh geometry converted from Blender's built-in font; no external font is needed at runtime.

### Placement and visibility contract

- Metres, terrain Blender Z=0 / Godot Y=0. Sign and stake bottoms are at ground level; soil detail extends from **-0.010 to +0.085 m**. Align roots to sampled terrain height and account for slope; no terrain excavation is required for these props.
- Each export has its own root at zero and a ground marker: `MF_SignGround`, `MF_StakeGround`, `MF_MineGround`. Source props are arranged at X=0/2/4 m for editing; those offsets are removed on export. Sign faces Blender +/-Y, exported Godot -/+Z; it reads correctly from both sides without the vehicle PI turn.
- These are presentation assets, not a mine count, density, damage, detection, clearance or collision specification. The 5 x 5 m and 15 x 5 m previews are illustrative assemblies only. Use the existing paid 5 m piece keys and approved visibility rules when integrating. Keep warning markers and ground details separately controllable; do not reveal enemy fields through an unconditional art pass.
- Place boundary markers for the assembled region rather than blindly duplicating signs/stakes at every shared tile edge. Preview skips stakes occupied by signs. These props do not imply a physical barrier to movement.

### Verification and remaining integration

Three isolated Godot 4.7.2 imports PASS: expected ground markers, one mesh/material per prop, no animation. `outputs/minefield-art/check_layout.gd` checks actual transformed mesh bounds, metre scale, zero roots, ground contact and embedded textures. Final layout check PASS with no errors; an initial check ran before the nodes entered the tree and was corrected to use deferred execution.

Five Compatibility views inspected on GTX 1650: [sign front](media/models/minefield-sign-front.png), [sign rear](media/models/minefield-sign-rear.png), [three props](media/models/minefield-props.png), [5 m assembly](media/models/minefield-tile.png), [15 m assembly](media/models/minefield-line.png). Posts were shortened to clear the lettering and overlapping icon faces separated before final export. Final render error log is empty. Evidence, hashes and measured bounds: `outputs/minefield-art/verification.json`, `layout-results.json` and neighbouring logs.

Rebuild in a fresh Blender file after `art_source/pipeline/model_kit.py`; run the builder, save, then unwrap/bake/finalize collection/root `MinefieldKit` / `MinefieldKit_Root`, prefix `MF`, no camo or panel pattern, 1024 px, 16 samples. Roughness: Red/Pale 0.9, Wood 0.95, Dark/Olive 0.85, Soil 1.0. Run the dedicated exporter with its `__file__` set; it restores the editable source after export.

Appearance review and normal-world integration remain: terrain contact, field-boundary assembly, faction/fog/detection visibility, construction/ghost tint, selection and save/load. `world/defensive_models.gd` still draws the procedural minefield. No gameplay source, workbook or save changes, full regression, native playtest, FPS benchmark or commit; other-session work preserved.

Next art action: check the remaining roster against Blender/GLB coverage before selecting another asset.
