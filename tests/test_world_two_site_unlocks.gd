extends "res://tests/test_world_two_site_services.gd"

# Decision 4 (user, 2026-11-25): unlock gates are team-wide. Formations use the team's best Training
# Complex and the shared advisors whichever site is viewed, a trained layout may be saved at either site's
# upgraded Complex, and kills count once for the team. Complex upgrades are still bought per site.

func unlocks_case(faction: String) -> void:
	var north := faction+"_north"
	var south := faction+"_south"
	await open(north,"prepared_pair")
	var N: Dictionary = records()[north]
	var S: Dictionary = records()[south]
	var center: Dictionary = building(north,"construction_center")
	var complex_id: String = N.production.add_building("training_complex",spot_near(north,"training_complex",center.position),true)
	game.registry.refresh_buildings()
	game.forces.commander_best_kills = 15
	N.diplomacy.advisor_level = 2 # Shared with south (decision 2).
	check(S.production.complex_level() == 0,faction+" south has no Complex of its own")
	check(game.formation_level() == 2,faction+" north view: Level 2 at a Level 1 Complex")
	press_tab()
	check(game.registry.active == south and game.formation_level() == 2,faction+" south view: the north Complex and advisors count")
	N.production.buildings[complex_id]["complex_level"] = 2
	check(game.formation_level() == 3,faction+" upgrading the north Complex unlocks Level 3 for the south view")
	check(S.production.complex_upgrade_error(complex_id,1000.0) == "Not a Military Training Complex",faction+" the Complex upgrade stays its own site's purchase")

	# South units standing at the north upgraded Complex save a trained layout while south pays/views.
	var complex: Dictionary = N.production.buildings[complex_id]
	var a := make(south,"infantry",complex.position+Vector2(40,0))
	var b := make(south,"infantry",complex.position+Vector2(40,30))
	game.select_unit(a.id)
	game.toggle_unit(b.id)
	check(game.registry.active == south,faction+" the south group makes south active")
	check(game.save_trained_formation("Pair") == "",faction+" a trained layout is saved at the other site's Complex")
	game.free()
	current_scene = null
	await process_frame

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for faction: String in ["blue","red"]:
		await unlocks_case(faction)
	Map.configure(false)
	if failures == 0: print("PASS: formation unlocks and trained layouts use the team's best Complex and advisors from either site's view")
	quit(0 if failures == 0 else 1)
