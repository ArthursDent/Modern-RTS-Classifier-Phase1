# Import/export delivery truck art (2026-11-25)

Standalone model completed for the existing trade delivery truck. Olive cab and khaki freight box, no camouflage: ribbed side panels, neutral package markings, twin rear doors/lock bars, mirrors/lights, side safety rails, rear step and dual rear tires. Doors and cargo box are static; no capacity, trade, loading, combat or save rules changed.

- Source: `art_source/vehicles/delivery_truck.blend` (213 editable mesh parts).
- Geometry: `art_source/vehicles/delivery_truck_build.py`, run after `art_source/pipeline/model_kit.py` in a fresh Blender file.
- Export: `assets/models/vehicles/delivery_truck.glb`, **3,400 triangles, five meshes, one material**, 1,162,184 bytes. Embedded 1024 px color/ORM atlases. Four wheel assemblies contain six tires (front singles/rear duals).
- Metric size: roughly 7.7 m long, 2.5 m cargo width (3 m including mirrors), 3.5 m high. Nose Blender -Y, ground Z=0, origin at vehicle centre. Use the common PI Godot-Y import turn for nose -Z.
- Pivots: `DT_Hull`, `DT_WheelL0/L1/R0/R1`; front/rear indices 0/1. Wheel radius **0.6 m**, with a one-second `wheel-roll` loop starting at zero. The clip rotates +X in the authored frame, matching forward travel after the common import turn. Drive playback from distance using this radius, not the pickup's 0.462 m.

## Verification

Builder bounds/budget assertions PASS. Final GLB checked in isolated Godot 4.7.2 project `outputs/delivery-truck-art/`: five meshes, one `M_DT_Atlas` material and all named pivots present. Motion check verifies the one-second clip, fixed axle centres, a quarter-turn at 0.25 seconds, correct forward rotation sign and unchanged cargo-body transform: PASS.

Five Compatibility views rendered on GTX 1650 and inspected: [close](media/models/delivery_truck-close.png), [rear doors](media/models/delivery_truck-rear.png), [overhead](media/models/delivery_truck-overhead.png), [120 m](media/models/delivery_truck-game-120m.png), [500 m](media/models/delivery_truck-game-500m.png). Final error log empty. Distant identification still needs game labels/symbols. Logs, focused harness and final hashes: `outputs/delivery-truck-art/verification.json` and neighbouring files. No full regression, normal-world playtest, FPS benchmark or commit.

## Rebuild and integration

After building and saving the source, use `atlas_pipeline.py`: collection/root `DeliveryTruck` / `DeliveryTruck_Root`, prefix `DT`, `body_mats=[]`, `panel=None`, 1024 px and 16 samples. Require a successful bake, then finalize/save. Execute shared `art_source/vehicles/technical_export.py` with `__file__` set to that script and `variant='delivery_truck'`; it keeps four wheel groups, combines the static body and exports the zero-offset clip before restoring editable source.

The normal world still draws primitive trucks in `world/world.gd::_make_member`. Its placeholder is unusually broad (6 m cargo width, 10 m box length, 1.1 m wheel radius); this asset uses normal truck proportions. Review display scale, orientation, picking and Center/loading alignment during integration rather than assuming a direct size match. Preserve import/export payment, fleet ownership, routing and save behaviour; verify Blue/Red deliveries, export return/payment and mid-route replay through normal world entry points. Rendering adapter must handle a weaponless vehicle and the 0.6 m wheels.

Appearance review and integration remain. Other-session gameplay files/workbook/save state were untouched by this art task. Next art candidate: modular concrete wall kit, matching the current 5 m placement pieces.
