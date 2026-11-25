# Art integration brief (2026-11-25)

Next task: bring the Blender art from 2026-11-25 (commits `03b15ce` through `bf1c012`) into the normal game. **None of these 37 assets is loaded by game code yet** (checked by grepping `world/`, `campaign/`, `prototype3d/` and `shared/` for each file name). Each asset's art note has the pivots, sizes, rebuild steps and isolated-check evidence; this brief says where each one plugs in, in what order, and how to accept it.

## Before starting

- **File ownership.** Integration edits gameplay files that have large uncommitted edits from the gameplay session (save 61 population and capture-point work): `world/world.gd`, `world/production_view.gd`, `world/world_save.gd` and others. Commit or settle that work first, or do the integration in that session. Never stash, reset or overwrite it.
- **Appearance approval** of the new art is still with the user. Integrating is fine; flag any asset the user asks to restyle.
- **First main-project import** of the new GLBs writes `.import` files next to them; commit those with the integration.
- **Orientation rules:**
  - Vehicles, buildings, drones and rail stock face Blender −Y. They take the usual PI turn about Godot Y to face −Z (see `vehicle_models.gd::_face_forward`).
  - Defenses and road props take **no** PI turn: walls span X, trench and bunker fronts face Godot −Z, and road props face their road side at +Z.
- **Materials.** Every GLB has one `M_<P>_Atlas` material with embedded textures, and no external files are needed. Team colour is not baked in, so each adapter decides how to mark hostile units, matching the existing models.
- **Checks.** Add focused checks to the existing suites (`test_vehicle_models`, `test_art_integration`, `test_building_visuals`, `test_defensive_models`, `test_combat_visuals`). Render through the normal world in Compatibility, and look at the renders. Keep test runs to the focused suites, then run the full regression once at the end.

## Work packages, in order

### Ready now: the rules already exist

**1. Technical family:** `technical`, `anti_armor`, `engineer_technical`, `uas_team_medium`, `uas_team_large`. See [technical-art.md](technical-art.md).
- **Where:** `prototype3d/technical_visual.gd` still loads `assets/third_party/technical_pickup/technical_pickup.glb`.
- **What:**
  - Switch to the matching model for each product.
  - Pivots: `<P>_Hull`, lowercase `gun`, `<P>_Muzzle`, `<P>_WheelL0/L1/R0/R1`.
  - Wheel radius is 0.462 m, with a 1 s `wheel-roll` loop; drive it from distance travelled.
  - The two UAS vehicles have **no gun or muzzle**, so they need a weaponless path.
- **Accept:** each product builds its own model. Movement rolls the wheels, firing comes from the muzzle, and UAS vehicles never try to aim. Selection, production previews, both factions and the enemy display all work.

**2. Delivery truck:** `vehicles/delivery_truck.glb`. See [delivery-truck-art.md](delivery-truck-art.md).
- **Where:** `world/world.gd::_make_member`, case `"delivery_truck"`, which currently builds a primitive truck.
- **What:** the placeholder is oversized: a 6 m cargo width, 10 m box and 1.1 m wheels. The model is a normal 7.7 m truck with 0.6 m wheels.
- **Accept:** check display scale, picking, and alignment at the Center and loading point. Import/export payment and fleet behaviour stay the same, and capture points still see the truck.

**3. Training Complex:** `buildings/training_complex.glb`. See [training-complex-art.md](training-complex-art.md).
- **Where:** `world/building_details.gd::_training_complex`, which is procedural, and the `factory_visual.gd` GLB path that the other factories use.
- **What:** a 70 × 60 m plot with the PI turn. Do not also draw the old 6 m placeholder box.
- **Accept:** the model shows through placement, construction tint, selection, fog, the upgrade button and both factions.

**4. Infantry gear:** six socket props in `infantry/`. See [infantry-gear-art.md](infantry-gear-art.md).
- **Where:** `prototype3d/rifle_visual.gd`. Variant coats are `VARIANT_COATS` in `world/world.gd`.
- **What:**
  - Add each prop as an identity child of its socket, as `rifle.glb` is.
    - `engineer` gets `engineer_pack` on `Socket_Back`.
    - `drone_infantry` gets `operator_pack` on the back, and `drone_controller` in `Socket_Hand_R` in place of the `BoxMesh` placeholder.
    - `commander` gets `command_radio` on the back.
  - Members equipped by `forces.equip_javelin` / `equip_sa7` swap the rifle for `javelin_launcher` / `sa7_launcher` and play the `*_heavy` clips.
  - Hostile variants get the same treatment.
- **Accept:** each variant reads as distinct at game zoom. Launchers sit on the shoulder in `aim_heavy`/`fire_heavy`, and the drone controller stays in the hand.

**5. Road kit:** two textures and three props in `terrain/road_kit/`. See [road-kit-art.md](road-kit-art.md), section "Integration notes".
- **Where:** `world/production_view.gd::_road_model` (around line 988).
- **What:**
  - Texture the bed and shoulder with **world-space UVs** (`world_xz / 5`).
  - Add edge props only on open edges: gabions where the ground falls away, otherwise kerbs plus a post on alternate edges.
  - Remove edge props when a neighbouring piece is built, and include them in the ghost tint.
- **Accept:** no visible seams on an L-shaped road or a mine pad. Props sit at `world.ground()` height and follow construction.

**6. Concrete wall and minefield props:** `defenses/wall_*`, `defenses/minefield_*`. See [defense-art.md](defense-art.md).
- **Where:** `world/defensive_models.gd` (`_wall`, `_minefield`), which is procedural.
- **What:**
  - Walls: 5 m spans plus posts, without doubled joints.
  - Minefields: markers only on the region boundary, with markers and ground detail separately controllable.
  - Never reveal enemy fields: respect fog and detection rules.
- **Accept:** paid 5 m placement, rotation, ghost tint, breach and cancel, and save/load are unchanged.

### Needs engine work first

**7. Trenches and bunker:** `defenses/trench_*`, `defenses/dug_in_bunker.glb`. See [defense-art.md](defense-art.md).
- **Blocked on:** runtime **terrain openings**, which do not exist yet; both models are genuinely sunk.
- **Also agreed:** occupants use infantry at **scale 1.0**, not the 3.3× field display. Feet go on the floor markers (`BK_*` markers in the bunker). Bunker roof visibility is a presentation choice.
- **Plan:** treat this as its own slice after packages 1–6.

### Blocked on rules: art waits for gameplay

**8. Pending drones:** `drones/fiber_fpv.glb`, `drones/strike_hexacopter.glb`. See [drone-airframe-art.md](drone-airframe-art.md).
- **Blocked on:** the `fpv_drone` and `short_range_drone` products are `pending` in `campaign/production_data.gd` and have no stats.
- **When they land:** give them their own keys in `prototype3d/drone_visual.gd`, which picks a model from `size_class` plus role. Give the hexacopter a display span of about 4–6 m rather than the 3 m small-class span. Optionally draw the fibre line to the operator.

**9. Rail and cargo truck:** `rail/*` (track, broken track, locomotive, boxcar, tank car, flatcar, station) and `vehicles/cargo_truck.glb`. See [rail-art.md](rail-art.md) and [cargo-truck-art.md](cargo-truck-art.md).
- **Blocked on:** rail slices 4–6 in [two-site-theatre.md](two-site-theatre.md) are not implemented.
- **When they land:** follow the rail note's convention (track origin, coupler pitches, bogie and axle pivots, 5 m modules yawed to the chord, broken-module swap). The cargo truck uses `CT_Wheel*` at 0.55 m and hides `CT_Cargo` when empty.

## Done when

- Packages 1–6 are loaded through the normal world for both factions, with focused tests and inspected renders.
- Saves are unaffected. These are visual-only changes, so no save-version bump is needed unless state is added.
- The full regression suite passes.
- [M1.md](M1.md) is updated with the result.
- Packages 7–9 are recorded as next steps with their prerequisites.
