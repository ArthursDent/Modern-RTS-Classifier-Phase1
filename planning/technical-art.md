# Technical and UAS pickup art (2026-11-25)

Own pickup model completed as a standalone asset. Appearance review and gameplay integration remain; no game source, workbook or saves changed by this art task. Other-session service work is untouched.

- Editable source: `art_source/vehicles/technical.blend` (179 mesh parts).
- Geometry builder: `art_source/vehicles/technical_build.py`, run after `art_source/pipeline/model_kit.py` in a fresh Blender file.
- Export: `assets/models/vehicles/technical.glb`, **2,976 triangles, six meshes, one shared material**, 1,114,936 bytes. Embedded 1024 px colour and ORM atlases, with camouflage and a cyan roof ID panel.
- Metric pickup, nose Blender -Y, ground near Z=0. Same PI Godot-Y import turn as existing vehicles. Open bed, single cab, raked glass, four rolling wheels, heavy machine gun, ammunition box and cargo crate. No modeled crew. This is the base machine-gun Technical, not an anti-armor/engineer/UAS variant.
- Pivots: `TP_Hull`, lowercase `gun`, `TP_Muzzle` (gun child), `TP_WheelL0`, `TP_WheelL1`, `TP_WheelR0`, `TP_WheelR1`. Front/rear wheel indices 0/1; wheel radius 0.462 m. Exported `wheel-roll` clip drives all four wheels, exactly one second/turn, with linear motion and no leading pause.

## Verification

Geometry builder asserts bounds, muzzle hierarchy and <4,000 triangles. Final GLB imported in isolated Godot 4.7.2 project `outputs/technical-art/`, without touching the main project's import cache. Existing import checker verifies all seven pivots, six meshes, one material and `wheel-roll`: PASS.

`check_motion.gd` loads the final GLB and verifies a one-second clip, a quarter turn at 0.25 s on all wheels without leaving their axles, and independent gun traverse moving the muzzle without moving the hull: PASS. Initial check caught the NLA export's 1/24-second leading offset; the dedicated exporter now slides animation start to zero. Final import/motion logs clean; final render error log empty. Evidence/hashes: `outputs/technical-art/verification.json`.

Five Compatibility renders on GTX 1650 inspected: [close](media/models/technical-close.png), [overhead](media/models/technical-overhead.png), [120 m](media/models/technical-game-120m.png), [500 m](media/models/technical-game-500m.png), [turned-gun pose](media/models/technical-posed.png). Distance renders apply the current 1.65 world display scale; at 500 m an individual pickup is only a few pixels and will depend on world labels/group symbols. These are isolated asset views, not a normal-world playtest or performance benchmark.

## Rebuild and integration notes

After building geometry and saving the source, run the shared `atlas_pipeline.py`: `unwrap_atlas('Technical', body_mats=['M_TP_Body'])`, then `bake_textures('Technical','Technical_Root','TP',body_mats=['M_TP_Body'],panel=None,size=1024,samples=16,camo_scale=0.5)`. Require `error == None`, then `finalize('Technical','TP')` and `save()`.

Run `art_source/vehicles/technical_export.py` inside interactive Blender with `__file__` set to that path. It joins only for export, retains six moving mesh groups, exports the zero-offset NLA track, then reverts to editable source. Do not substitute the older default atlas export for this step: it preserves the unwanted animation offset.

The existing `prototype3d/technical_visual.gd` still loads the third-party pickup. This is not yet a drop-in replacement: integrate the new resource path, explicit muzzle pivot and weapon aim frame, confirm the 0.462 m wheel-distance mapping, and handle team ID appearance. Verify normal movement, firing, selection, production previews and enemy display before replacing the runtime asset. No integration/full regression/commit in this task.

## Anti-armor variant

Standalone Anti-Armor Technical completed 2026-11-25. The current `production_data.gd` catalogue specifies an armor-piercing **machine gun**; this model retains that weapon type. It adds a heavier barrel, shoulder-cut gun shield and wings, optic, ammunition feed/boxes and light door/bed armor. No missile capability or game rule was introduced.

- Source: `art_source/vehicles/anti_armor.blend` (214 editable parts); geometry: `anti_armor_build.py`, which reuses `technical_build.py` in a fresh file and replaces its weapon module.
- Export: `assets/models/vehicles/anti_armor.glb`, **3,636 triangles, six meshes, one material**, 1,174,840 bytes. Embedded 1024 px color/ORM atlases. Same metric chassis and rolling-wheel radius as the base pickup.
- Pivots: `AT_Hull`, lowercase `gun`, `AT_Muzzle`, `AT_WheelL0/L1/R0/R1`. `wheel-roll` remains a one-second, zero-offset loop.
- Isolated Godot import and motion checks PASS: all pivots/clip present, four wheels turn on fixed axles at the expected speed, muzzle follows gun traverse without moving the hull. Five Compatibility renders inspected: [close](media/models/anti_armor-close.png), [overhead](media/models/anti_armor-overhead.png), [120 m](media/models/anti_armor-game-120m.png), [500 m](media/models/anti_armor-game-500m.png), [turned gun](media/models/anti_armor-posed.png). Error log empty. Logs, harness and final artifact hashes: `outputs/anti-armor-art/verification.json` and neighbouring files. At distance the variants still require game symbols/labels.

Build after `model_kit.py` with `__file__` set to `anti_armor_build.py`. Bake as for the base pickup, substituting collection/root `AntiArmorTechnical` / `AntiArmorTechnical_Root`, prefix `AT` and body material `M_AT_Body`. Shared `technical_export.py` now accepts `variant='anti_armor'`; omission still exports the original machine-gun Technical. Set that value in the script namespace before executing it. Both sources remain editable and separate.

User appearance review, gameplay integration and team-color adaptation remain. No main-world/full regression, performance benchmark or commit. Other-session gameplay files were untouched.

## Engineer variant

Standalone Engineer Technical completed 2026-11-25. Its catalogue entry retains a machine gun alongside engineer works, so the model keeps the original gun and adds low tool lockers, a rack, side ladder, cable reel, shovel/pick, sandbags, tied timber, crossed-tool door badges, rear hazard markings and an amber work beacon. Equipment and beacon are decorative; no new game capability or animation was introduced.

- Source: `art_source/vehicles/engineer_technical.blend` (239 editable mesh parts); builder: `engineer_technical_build.py`, reusing the pickup in a fresh file after `model_kit.py`, with `__file__` set to the builder path.
- Export: `assets/models/vehicles/engineer_technical.glb`, **3,980 triangles, six meshes, one material**, 1,227,872 bytes. Embedded 1024 px color/ORM atlases. Cable-reel segmentation was reduced to meet the existing 4,000-triangle vehicle budget.
- Pivots: `ET_Hull`, lowercase `gun`, `ET_Muzzle`, `ET_WheelL0/L1/R0/R1`; one-second zero-offset `wheel-roll` retained. Shared `technical_export.py` accepts `variant='engineer_technical'`; the other two variants keep their existing mappings.
- Geometry bounds/budget assertions, isolated Godot import and wheel/gun motion checks PASS. Four wheel pivots rotate on fixed axles; the muzzle follows gun traverse without moving the hull. Five Compatibility renders inspected: [close](media/models/engineer_technical-close.png), [overhead](media/models/engineer_technical-overhead.png), [120 m](media/models/engineer_technical-game-120m.png), [500 m](media/models/engineer_technical-game-500m.png), [turned gun](media/models/engineer_technical-posed.png). Error log empty. Logs, copied focused harness and final hashes: `outputs/engineer-technical-art/verification.json` and neighbouring files.

Bake with collection/root `EngineerTechnical` / `EngineerTechnical_Root`, prefix `ET` and body material `M_ET_Body`, otherwise the same atlas settings as the base pickup. User appearance review and normal-world integration remain, including team markings, movement/firing and engineer-work controls. No game source/workbook/save changes, full regression, performance benchmark or commit in this art task; the other session's gameplay edits were preserved.

## Medium UAS control pickup

Standalone Medium UAS Team vehicle completed 2026-11-25. Catalogue `uas_team_medium` is vehicle-based (`kind=technical`, four members) and uses Medium UAVs. This model replaces the pickup's direct-fire gun with a compact electronics shelter, two rear-facing control displays, joysticks, transit cases, power equipment, two whip antennas and a short directional data panel. Flying Medium ISR/Attack UAVs already have separate models; no extra drone stock, personnel, deployment or weapon rules are implied.

- Source: `art_source/vehicles/uas_team_medium.blend` (233 editable mesh parts); builder: `uas_team_medium_build.py`, reusing the pickup in a fresh file after `model_kit.py`, with `__file__` set to the builder path.
- Export: `assets/models/vehicles/uas_team_medium.glb`, **3,680 triangles, five meshes, one material**, 1,195,416 bytes. Embedded 1024 px color/ORM atlases; equipment shares the body mesh, only four wheels remain separate. Door aircraft markings refined once after visual inspection.
- Pivots: `MU_Hull`, `MU_WheelL0/L1/R0/R1`; one-second zero-offset `wheel-roll`. No `gun` or muzzle node. Data antennas and displays are static decorative geometry.
- Geometry bounds/budget assertions and isolated Godot import/motion checks PASS. Four wheels stay on their axles and turn at the expected rate while the equipment body stays fixed; no direct-fire gun is present. Five final Compatibility views inspected: [close](media/models/uas_team_medium-close.png), [rear console](media/models/uas_team_medium-rear.png), [overhead](media/models/uas_team_medium-overhead.png), [120 m](media/models/uas_team_medium-game-120m.png), [500 m](media/models/uas_team_medium-game-500m.png). Error log empty. Logs, harness and final hashes: `outputs/medium-uas-art/verification.json` and neighbouring files. Distant identification still requires normal unit symbols/labels.

Bake with collection/root `MediumUASTeam` / `MediumUASTeam_Root`, prefix `MU`, body material `M_MU_Body` and the base pickup atlas settings. Shared `technical_export.py` accepts `variant='uas_team_medium'` and exports the body plus wheel groups when there is no gun. Existing armed variant mappings remain.

Appearance review and gameplay integration remain. The existing `TechnicalVisual` expects a gun, so changing its resource path alone is insufficient: use a weaponless adapter for UAS variants, preserve wheel-distance mapping/team identification, and verify actual production, movement, drone launch/return and both-faction display through the normal world. No game source/workbook/save edits, full regression, performance benchmark or commit in this art task; the other session's work was preserved.

## Long Range UAS control pickup

Standalone Long Range UAS Team vehicle completed 2026-11-25. The existing vehicle-based `uas_team_large` uses the shared pickup chassis with a taller enclosed communications shelter, windows/service vents, rear door/step, roof radios/whips and a fixed concave dish with feed horn and struts. Its silhouette differs from the Medium vehicle's open rear console. Flying Large ISR/Attack UAVs remain separate existing assets.

- Source: `art_source/vehicles/uas_team_large.blend` (231 editable mesh parts); builder: `uas_team_large_build.py`, run after `model_kit.py` in a fresh file with `__file__` set to the builder path.
- Export: `assets/models/vehicles/uas_team_large.glb`, **3,780 triangles, five meshes, one material**, 1,220,068 bytes. Embedded 1024 px color/ORM atlases. Dish and shelter share the static body mesh; the dish has no tracking, folding or deployment animation.
- Pivots: `LU_Hull`, `LU_WheelL0/L1/R0/R1`; one-second zero-offset `wheel-roll`, no direct-fire gun/muzzle. No gameplay, stock, range or personnel changes are implied by the equipment.
- Bounds/budget assertions, isolated Godot import and wheel-motion checks PASS. All wheels remain on fixed axles and turn at the expected speed without moving the equipment body; no gun is present. Five final Compatibility renders inspected: [close](media/models/uas_team_large-close.png), [rear shelter](media/models/uas_team_large-rear.png), [overhead](media/models/uas_team_large-overhead.png), [120 m](media/models/uas_team_large-game-120m.png), [500 m](media/models/uas_team_large-game-500m.png). Close/rear framing adjusted once to include the full dish. Final render error log empty. Logs, harness and hashes: `outputs/long-range-uas-art/verification.json` and neighbouring files.

Bake with collection/root `LongRangeUASTeam` / `LongRangeUASTeam_Root`, prefix `LU`, body material `M_LU_Body` and the base atlas settings. Shared `technical_export.py` accepts `variant='uas_team_large'`. Appearance review and the same weaponless-adapter/normal-world integration checks as Medium remain. No game source/workbook/save changes, full regression, performance benchmark or commit; other-session gameplay edits preserved.

Next art candidate: import/export delivery truck. Coordinate game integration with the other session.
