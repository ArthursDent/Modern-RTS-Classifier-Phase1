# Player cargo truck art (2026-11-25)

Standalone model for the player cargo truck in rail slice 5 of [the theatre plan](two-site-theatre.md): a Vehicle Factory product with Technical speed and fuel, 200 HP, carrying a mixed two-boxcar-equivalent load between sites and stations, with no unit cargo. It is deliberately distinct from the import/export [delivery truck](delivery-truck-art.md), which is a cab-over with a closed khaki box and no camo. This one is a **bonneted 6×6 tactical truck with an open dropside bed and woodland camo**, and its mixed load is visible from the RTS camera. No gameplay source is changed.

- **Source:** `art_source/vehicles/cargo_truck.blend`, built by `art_source/vehicles/cargo_truck_build.py` after `model_kit.py` in a fresh file (199 editable parts).
- **Export:** `assets/models/vehicles/cargo_truck.glb`, **3,704 triangles, 8 meshes, one `M_CT_Atlas` material** with an embedded 1024 px colour/ORM atlas and camo on `M_CT_Body`.
- **Size:** about 8.3 m long, 2.9 m wide including mirrors, 3.1 m to the exhaust top. Nose Blender −Y, ground Z=0, origin at the vehicle centre; use the common PI Godot-Y import turn for nose −Z.
- **Pivots:**
  - `CT_Hull`.
  - `CT_WheelL0..2` / `CT_WheelR0..2`: front axle 0, then the rear tandem; wheel radius **0.55 m**. They carry a one-second `wheel-roll` NLA loop with the same forward sign as the delivery truck; drive playback from distance using 0.55 m.
  - `CT_Cargo`: the load on the bed floor (bed top 1.35 m). Hide it when the truck is empty.
- **Load contents:** two palletised crate stacks, four fuel drums, a strapped steel-bar bundle, ammunition boxes and a striped chip case. These stand for the approved boxcar goods (gold, fuel, steel, chips, munitions) in one generic mixed load, not a per-good display.

## Verification

Isolated Godot 4.7.2 project `outputs/cargo-truck-art/`: import clean. `check.gd` PASS:
- 8 meshes: body, cargo and six wheels
- an atlas on every mesh
- ground contact
- the `wheel-roll` loop lasts 1.0 s and makes a quarter turn at 0.25 s
- axle centres stay fixed while rolling
- the roll sign matches the delivery truck
- `CT_Cargo` hides cleanly

The first motion check ran the clip while waiting a frame, a test error that was fixed by pausing the clip.

Inspected Compatibility renders:
- [close-up beside the delivery truck](media/models/cargo_truck-close.png)
- [loaded bed from behind at the rail station](media/models/cargo_truck-load.png)
- [empty bed](media/models/cargo_truck-empty.png)
- [station at about 120 m](media/models/cargo_truck-station-120m.png)

Fixes during review:
- Floating cargo-net straps were removed.
- A step bracket was added.
- Ammunition boxes were moved off a drum.
- The load's contact shadows had been baked into the bed floor, leaving ghost shapes on the empty truck. The load is now lifted away during the bake.

Hashes and bake parameters: `outputs/cargo-truck-art/verification.json`.

## Rebuild

1. Build in a fresh file, save, and reopen it in a separate MCP call (unwrap needs a 3D viewport).
2. `unwrap_atlas('CargoTruck', body_mats=['M_CT_Body'])`.
3. Raise `CT_Cargo` 100 m, run `bake_textures('CargoTruck','CargoTruck_Root','CT', body_mats=['M_CT_Body'], panel=None, size=1024, samples=16, camo_scale=0.5, rough=...)`, then restore it.
4. `finalize`, `save()`.
5. Exec the shared `art_source/vehicles/technical_export.py` with `__file__` set and `variant='cargo_truck'`.

That exporter was generalised for this truck: it now exports every wheel pivot present and keeps a `<P>_Cargo` pivot as its own mesh. The pickups and the delivery truck have neither extra wheels nor a cargo pivot, so their exports are unchanged; they were not re-exported.

**Open:** appearance approval (user); slice 5 rules, Vehicle Factory product and normal-world adapter (gameplay session).
