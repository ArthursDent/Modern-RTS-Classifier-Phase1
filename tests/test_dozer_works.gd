extends "res://tests/test_world_engineer_works.gd"

# Bulldozers build every engineer work (user, 2026-11-18): Defense tab cards for Wall, Trench, Bunker and Minefield
# through the normal map, charging, attended construction, and unchanged road/infantry rules.
func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	var view = game.production_view
	f._enemies.clear()
	var spot := work_spot(f,"trench",Vector2(360,350))
	var cell := Field.fine_key(spot)
	var dozer := f.add_product("bulldozer",open_point(spot+Vector2(-40,0)))
	game.focus = World.to_metres(spot+Vector2(-10,0))
	game.altitude = 420.0
	game.set_fog(false)
	game._update_camera()
	game._sync_units(0.0)
	mouse(game.screen_position(f._units[dozer].position),MOUSE_BUTTON_LEFT)
	check(game.selected_id == dozer and view.mode() == "dozer","Normal map selection opens the Bulldozer bar")
	for kind: String in ["wall","trench","bunker","minefield"]:
		check(view.work_buttons.has(kind) and view.BUILD_CATEGORIES.defense.has(kind),"Bulldozer has a %s card on the Defense tab" % kind)
	check(f.builds_works(f._units[dozer]) and view.work_buttons.trench.icon != null,"The Bulldozer counts as a works builder")
	view.category_tabs.defense.pressed.emit()
	check(view.work_buttons.trench.visible and view.work_buttons.wall.visible and view.work_buttons.bunker.visible and view.work_buttons.minefield.visible and view.build_buttons.antiair_battery.visible and not view.work_buttons.road.visible,"Defense tab shows Anti-Air Battery and the four works")
	view.refresh()
	check(view.work_buttons.trench.text.begins_with("Trench\n1.5g") and view.work_buttons.bunker.text.begins_with("Bunker\n100g"),"Work cards show the engineer prices")

	# Trench by card and map click.
	game.economy.gold = 1000.0
	view.work_buttons.trench.pressed.emit()
	check(view.placing == "trench","The Trench card arms placement for a Bulldozer")
	mouse(game.screen_position(spot),MOUSE_BUTTON_LEFT)
	check(f.work_sites.has(cell) and is_equal_approx(game.economy.gold,998.5) and view.placing == "","Map click starts the trench and charges 25g")
	var elapsed := 0
	while f.work_sites.has(cell) and elapsed < 120:
		step(1)
		elapsed += 1
	check(not f.work_sites.has(cell) and f.field.structures.get(cell,"") == "trench","The Bulldozer builds the trench while attending it (%ds)" % elapsed)

	# Bunker and minefield through the same rules.
	var spot2 := work_spot(f,"bunker",spot+Vector2(60,0))
	check(f.order_work(dozer,"bunker",spot2) == "","order_work accepts a Bulldozer for a bunker")
	elapsed = 0
	while not f.work_sites.is_empty() and elapsed < 120:
		step(1)
		elapsed += 1
	check(f.field.structures.get(Field.cell_at(spot2),"") == "bunker","The Bulldozer builds the bunker (%ds)" % elapsed)
	var spot3 := work_spot(f,"minefield",spot+Vector2(-60,40))
	check(f.order_work(dozer,"minefield",spot3) == "","order_work accepts a Bulldozer for a minefield")
	elapsed = 0
	while not f.work_sites.is_empty() and elapsed < 120:
		step(1)
		elapsed += 1
	check(f.field.structures.get(Field.fine_key(spot3),"") == "minefield","The Bulldozer builds the minefield (%ds)" % elapsed)

	# Wall line by cards: two clicks.
	view.work_buttons.wall.pressed.emit()
	check(view.placing == "wall","The Wall card arms a wall line for a Bulldozer")
	var a := work_spot(f,"wall",spot+Vector2(0,60))
	game.focus = World.to_metres(a)
	game._update_camera()
	game._sync_units(0.0)
	mouse(game.screen_position(a),MOUSE_BUTTON_LEFT)
	mouse(game.screen_position(a),MOUSE_BUTTON_LEFT)
	check(f.work_sites.has(Field.fine_key(a)),"Two clicks start a one-cell wall from the Bulldozer")
	elapsed = 0
	while not f.work_sites.is_empty() and elapsed < 120:
		step(1)
		elapsed += 1
	check(f.field.structures.get(Field.fine_key(a),"") == "wall","The Bulldozer finishes the wall")

	# Unchanged restrictions.
	var infantry := f.add_product("infantry",open_point(spot+Vector2(0,-40)))
	check(f.order_work(infantry,"trench",spot) != "","Ordinary infantry still cannot build works")
	var engineer := f.add_product("engineer",open_point(spot+Vector2(20,-40)))
	check(f.order_work(engineer,"road",spot) == "Only Bulldozers build roads","Engineers still cannot build roads")
	check(f.order_line("wall",infantry,Field.fine_key(a),Field.fine_key(a),game.economy).contains("engineer"),"Infantry cannot order wall lines")
	view.set_build_category("military")
	game.free()
	if failures == 0: print("PASS: Bulldozer Defense tab builds walls, trenches, bunkers and minefields; roads and infantry rules unchanged")
	quit(1 if failures else 0)
