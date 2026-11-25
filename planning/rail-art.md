# Railway art

Standalone art, 2026-11-25, for the approved but unimplemented rail slices 4–6 in [the theatre plan](two-site-theatre.md):
- stations placed anywhere suitable
- free-routed track priced per 25 m
- trains of one locomotive plus up to 20 cars carrying gold, fuel, steel, chips and munitions, with a ground group taking two cars
- broken track and derailment

No gameplay source is changed. Where the rules are still open (station footprint, curve limits), these assets choose sensible values, recorded below for the rail slices to adopt or change.

## Shared convention (`art_source/rail/rail_common.py`)

- Metres, standard gauge (1.435 m). Track runs along the model's length: Blender −Y is the front, which becomes Godot +Z.
- **Z = 0 is the track origin** (subgrade under the ballast). The rail top is at **0.54 m**, and axles at **1.00 m** (wheel radius 0.46).
- All rolling stock is authored on the track origin, so placing a car at the track centreline point puts its wheels on the rails.
- Coupler faces are at ±half the **coupler pitch**. Chain cars by placing each centre one half-pitch past the previous car's rear face. Coupler centre height is 1.41 m.
- **Pivots:** `<P>_BogieF` / `<P>_BogieR` sit at the bogie centres on track height; yaw them to the track tangent beneath. `<P>_Axle0..n` spin about their local X. Each pivot carries its own mesh, so integration can drive them like the miner's wheels.
- Each GLB has one `M_<P>_Atlas` material with an embedded 1024 px colour/ORM atlas (track 512 px), flat colours with AO and edge wear, and no camo or animation.

## Assets (`assets/models/rail/`)

| Asset | File | Prefix | Triangles | Key dimensions |
| --- | --- | --- | --- | --- |
| Track, 5 m straight | `rail_track_5m.glb` | RW | 656 for both modules | Ballast 4.2 m at the base and 3.0 m on top; 8 concrete sleepers at 0.625 m pitch; rail top 0.54; Z −2.5..2.5 |
| Track, 5 m broken | `rail_track_5m_broken.glb` | RW | (above) | Same envelope: rails severed and bent up, a sleeper blown out, others displaced or burnt, scorched spoil and debris |
| Diesel locomotive | `locomotive.glb` | LO | 3,564 | Generic six-axle road-switcher (not a real class), 20.0 m pitch; nose hood, cab, long hood, fans, walkway rails; dark green with yellow safety striping; `LO_Axle0..5` |
| Boxcar | `boxcar.glb` | BX | 2,352 | 15.2 m pitch, 4.94 m high; sliding door each side, ladders, oxide red; goods (gold, steel, chips, munitions) |
| Tank car | `tank_car.glb` | TK | 2,532 | 14.0 m pitch; 2.84 m barrel, dome, walkway, hazard placards, dark grey; fuel |
| Flatcar | `flatcar.glb` | FL | 2,188 | 15.2 m pitch; plank deck **top at 1.79 m** for loads (a vehicle's ground origin goes there), fish-belly sills, tie-downs; vehicles / ground groups |
| Freight station | `rail_station.glb` | RS | 1,580 | Origin on the through-track centreline; footprint X −10..24, Z −32..32 (34 × 64 m) |

**Station** (track not included: the rail graph runs through along the origin line and is drawn with track modules):
- A 58 m dock-height platform (1.66 m, level with car floors) 2.2 m from the track centre, with yellow coping, bumpers and a truck ramp.
- A warehouse with three roll-up doors facing the track, and a two-storey office with a sign board.
- An overhead loading gantry spanning the track, clearing the 4.9 m car height.
- A fuel tank with a swing-arm filling column over the track for tank cars, plus platform lights and a paved yard.

**Curves:** chain 5 m modules along the route, each yawed to its chord. At the tested 120 m radius the joints are not visible from the game camera. The approved 25 m pricing unit is five modules.

## Integration notes (rail slices)

- **Train length:** 20 m locomotive + 20 cars at about 15 m is about 320 m. Consider showing a representative consist (e.g. one car per loaded cargo type, plus flatcars for passengers) rather than all 20 cars.
- **Visual choice per car:** fuel → tank car; ground groups → two flatcars, with the unit model on the deck; other goods → boxcars.
- **Damaged track:** swap the affected 5 m modules for `rail_track_5m_broken`.

## Rebuild

All builders run in a fresh file (`read_homefile(use_empty=True)`). Exec `art_source/pipeline/model_kit.py`, then `rail_common.py`, then the builder (`freight_car_build.py` needs `CAR = 'boxcar' | 'tank' | 'flat'`), and save as `art_source/rail/<name>.blend`. Reopen the file in a **separate** MCP call so a 3D viewport exists, then bake/export:
- Rolling stock: `rolling_stock_bake_export.py` with `PROJECT`, `COL`, `PREFIX`, `BODY`, `PIVOTS`, `OUT` and `ROUGH` set; the roughness values, body meshes and pivot lists are recorded under `bake_roughness` and `bake_bodies_and_pivots` in `outputs/rail-art/verification.json`.
- Track and station: run the atlas pipeline (`kit_begin`, `unwrap_atlas(col, body_mats=[])`, `bake_textures(..., panel=None)`, `finalize`, `save`), then `rail_static_export.py` with `BLEND` and `EXPORTS` set.

## Verification

Isolated project `outputs/rail-art/` (Godot 4.7.2 Compatibility, GTX 1650): import clean. `check.gd` PASS:
- every pivot is present
- one atlas per mesh
- wheel treads at exactly 0.54 m and axles at 1.00 m on all four vehicles
- lengths equal the coupler pitches (20.0 / 15.2 / 14.0 / 15.2 m)
- the track module is 5.00 m with the rail top at 0.54 m

Inspected renders: [overview](media/models/rail-overview.png) (station, consist and a 120 m curve with a boxcar on yawed bogies), [station with train](media/models/rail-station-train.png), [consist close-up under the gantry](media/models/rail-consist-close.png) (the flatcar carries the game's BMP-2) and [broken section](media/models/rail-curve-broken.png).

Fixes found by the check:
- The 14-sided wheels' flats sat 1.15 cm above the rail; the polygons are now sized by apothem.
- Coupler heads overshot the coupling plane by 4 cm per end; they now sit on it.
- The flatcar's brake wheel floated above the deck end; it is now on the end sill.

Hashes: `outputs/rail-art/verification.json`.

**Open:** appearance approval (user); rail rules and integration (slices 4–7); a player cargo truck (slice 5) is not modelled here.
