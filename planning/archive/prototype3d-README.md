> **Archived 2026-11-13.** The small 3D trial README from before the merged world (merge stage 7). It describes retired scenes (the Macedonia campaign map, battalions, the Stonecross encounter, the small 3D trial). Screenshots of those scenes, the hamlet map and LimboAI were deleted in the cleanup, so some links no longer resolve. Current state: [the handoff](../M1.md).

# Small 3D battlefield

Launch the existing game and click **3D battlefield** at the bottom of the right sidebar. The campaign checkpoints before switching. Finish any active campaign battle before entering. **Back to campaign** returns to the campaign. This battlefield is a separate fixture and resets each visit.

The standalone 3D trial scene was retired in merge stage 7; these scripts (soldier, vehicle and drone visuals, fog, projectile effects) are now used by the merged world at `res://world/world.tscn`.

The battlefield now loads a saved, editable **Roadside Hamlet** Terrain3D region: curved gravel road, hamlet access track and clearings, meadow, western rise and rocky northeast ridge. Road surfaces are painted into Terrain3D. Open the scene's Terrain3D child in the editor to sculpt/paint; gameplay preserves the authored files. Map files and authoring instructions (`../../prototype3d/maps/hamlet/README.md`; historical artifact no longer present). Height remains visual only.

Left-click a formation, then right-click ground to move it. Wheel zooms; middle drag or WASD pans; **Full battlefield** restores framing. The fog switch lets you inspect all scenery, but does not grant live hostile contact knowledge. Friendly formations show twelve infantry, four technicals and four drone operators under three command identities. Move the technicals or scout toward the hamlet to reveal the hostile rifles, then withdraw to leave a last-seen marker.

Select the four teal drone operators southwest of the technicals. **Launch scout** and **Launch attack** allow one aircraft of each kind concurrently. The dropdown chooses which element receives right-click orders; clicking an airborne aircraft also addresses it. Order the scout forward to reveal hostiles, then choose the attack drone and right-click the visible hostile formation. **Start skirmish** enables impact resolution. A hit consumes the attack drone; **Launch attack** becomes available again three simulation seconds later. Operators cannot launch an attack aircraft while marching, but an existing mission may continue. Recall removes the aircraft immediately; attack recall also starts the replacement timer.

Both aircraft have a 2,000-sheet-unit operating radius from their operators (100m here). Scout observation extends 800 from the aircraft (40m); attack strike range extends 300 from its aircraft (15m). Orders beyond the operating limit are rejected. Lost-link aircraft stop observing/attacking and return toward the operators. Losing the operator team disables both aircraft. Each strike deals one 25-damage hit; four operators share 80 HP, 20 each. Unlimited airframes, 600 ground sight, 300 attack-aircraft local sight and 24m/s flight are provisional. No ammunition, battery, airframe HP or hostile anti-air system is implemented.

**Start skirmish** activates the hostile formation and automatic friendly fire. The hostile acquires only contacts it can observe, approaches until in weapon range, and fires. Losing sight sends it toward the frozen last-observed position; after checking that position it holds. Player movement orders remain available. **Reset trial** starts a fresh field. Remaining HP and surviving figures/vehicles are shown; losses reduce subsequent volley damage.

The 128 x 128m field uses Terrain3D 1.1.0, ambientCG textures, an adapted Open RTS fog compositor/shader and LimboAI 1.8.1. Infantry on both sides use Toolbench's CC0 Low-poly Squad Kit 1.0: an imported 1.8m skeletal soldier with a separate rifle attached to its hand socket. Technicals use 3DAssets.dev's CC0 armed pickup with native wheel animation and a separate gun pivot. Notices and provenance are in `assets/third_party`. These are free model trials rather than final realistic art; the pickup publisher discloses AI-assisted creation. Tree and building meshes remain provisional local geometry. No paid assets have been purchased.

Elevation is visual only: horizontal orders, speed, observation and damage ignore height. Members are drawn at terrain height, and clicks intersect the visible height surface. Trees and buildings remain scenery and do not block shots or movement. Production, armored-target rules, woodland-specific observation and battlefield saves are not implemented in this fixture. The campaign retains its existing systems, units and rules.

The imported soldier uses native idle/run-with-rifle and firing clips. Friendly uniforms are olive, hostiles brown; animation phase offsets keep marching members from moving in perfect lockstep. Playback follows the simulation clock and cannot generate attacks. Firing uses a whole-body clip before returning to locomotion; additive upper-body firing while running and animated corpses are later polish. Current casualties hide the lost member as before.

Each external pickup is 5.44m long, with display spacing wide enough to keep four silhouettes distinct at different facings. Wheels turn according to horizontal travel distance and stop while stationary. The mounted gun aims separately from the hull and flashes only on a new simulation volley. These visual updates never move simulation positions or apply damage. Doors remain closed; turret elevation and crew models are not included. The original compressed GLB needed a documented FLOAT-vertex conversion for this Godot build.

Operators reuse the external soldier's unarmed idle/run clips with a local handheld controller. Scout and attack aircraft reuse 3DAssets.dev's CC0 quadcopter camera model, with native rotor-spin animation, cyan/amber role markers and different display heights. The publisher discloses AI-assisted creation. This is a shared trial model, not final distinct scout/FPV art. Source, conversion, license and hashes are retained under `assets/third_party/quadcopter`.

Combat tuning: infantry use 150 formation HP, 12.5 HP/member and 4 damage/member; technicals use 100 HP, 25 HP/member and 5 damage/member. Each surviving member contributes to one synchronized volley every 0.8 seconds (1.25 per second). This per-member cadence is the trial assumption. Reach is 20m for rifles and 30m for technicals, using 20 sheet-range units per fixture metre. Movement remains the prior prototype's provisional 8/16m per second; this is not a complete conversion of the initial unit sheet. Gunfire is drawn with Kenney Particle Pack CC0 sprites (muzzle flash, tracers, dirt and smoke) from simulation shot events only; the effects are cosmetic and do not decide hits. All targets in this increment are unarmored, and there is no accuracy, terrain cover or armor-bypass calculation yet.

Focused check:

```
godot --headless --path . --script res://tests/test_battlefield3d.gd
godot --path . --script res://tests/test_battlefield3d.gd -- render
godot --headless --path . --script res://tests/test_limbo_combat.gd
godot --path . --script res://tests/test_limbo_combat.gd -- render
godot --headless --path . --script res://tests/test_external_infantry.gd
godot --path . --script res://tests/test_external_infantry.gd -- render
godot --headless --path . --script res://tests/test_external_technical.gd
godot --path . --script res://tests/test_external_technical.gd -- render
godot --headless --path . --script res://tests/test_drone_team.gd
godot --path . --script res://tests/test_drone_team.gd -- render
godot --headless --path . --script res://tests/test_external_buildings.gd
godot --path . --script res://tests/test_external_buildings.gd -- render
godot --headless --path . --script res://tests/test_projectile_visuals.gd
godot --path . --script res://tests/test_projectile_visuals.gd -- render
```

The rendered variant saves overview, active-contact fog and withdrawal screenshots into `planning/media`, and prints a sampled FPS for this small fixture. This is not a full-army performance benchmark. Use a dedicated user-data profile for automated checks so default game saves are isolated.

The combat check exercises the visible Start skirmish control and native behavior tree, hidden-contact exclusion, acquisition, fixed-point investigation, search completion, exact volley/cooldown accounting, equivalence to direct simulation orders, visible casualties and destroyed-revealer removal. Its rendered variant saves `planning/media/battlefield3d-combat.png`.

The external infantry check verifies the actual GLB source instances, 22-bone skeleton, animated hand-socket rifle, 1.8m scale, team colors, changing locomotion pose, firing clips, selection at camera sizes 42 and 144, casualty counts and unchanged simultaneous damage. Rendered evidence: `planning/media/external-infantry-moving.png`, `external-infantry-firing.png` and `external-infantry-overview.png`.

The external technical check verifies four actual GLB instances, converted source bounds, facing, silhouette separation, wheel motion/stopping, independent gun aim/flash, selection at both zoom levels, casualty thinning and unchanged 20-damage volleys. Rendered evidence: `planning/media/external-technical-formation.png` and `external-technical-firing.png`.

The drone-team check uses viewport selection, launch controls and aircraft orders to verify four operators, the external rotor clip, simultaneous scout/attack flight, independent 800-unit scouting, 2,000-unit operation, no hidden operator reveal, a single 25-damage strike inside 300, three-second replacement, no duplicate launches/hits, stationary launch, casualties and loss-of-link/parent cleanup. Rendered evidence: `planning/media/drone-team-scouting.png` and `drone-team-strike.png`.

Hamlet houses are unmodified Kenney City Kit Suburban CC0 GLBs (types C, E, I) with the kit's terracotta palette, levelled on stone foundations by `building_visual.gd`. Render-only; provenance in `assets/third_party/kenney_city_suburban/SOURCE.md`.
