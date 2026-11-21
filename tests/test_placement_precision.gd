extends "res://tests/test_world_engineer_works.gd"

const Save = preload("res://world/world_save.gd")

func frame_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 220.0
	game._update_camera()
	game._sync_units(0.0)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	var view = game.production_view
	var p = view.production
	f._enemies.clear()
	game.set_fog(false)
	game.economy.gold = 4000.0
	var spot := work_spot(f,"bunker",Vector2(360,350))
	var cell := Field.cell_at(spot)
	var dozer := f.add_product("bulldozer",spot+Vector2(-40,0))
	game.select_unit(dozer)
	frame_at(spot)
	view.begin_placing("bunker")
	var footprint: Vector2 = view.ghost_footprint.mesh.size
	var desired := spot+Vector2(3.6,-4.8)
	var next := desired+Vector2(5.0/World.METRES_PER_UNIT,0)
	view.hover(game.screen_position(desired))
	var first: Vector3 = view.ghost.position
	view.hover(game.screen_position(next))
	check(absf(view.ghost.position.x-first.x-5.0) < 0.01,"Bunker preview moves by 5 m inside the old cell: %s -> %s" % [first,view.ghost.position])
	check(view.ghost_footprint.mesh.size == footprint and footprint.x >= 15.0,"Fine placement preserves full bunker earth pad")
	view.hover(game.screen_position(desired))
	var expected := f.work_position("bunker",game.screen_to_theatre(game.screen_position(desired)))
	mouse(game.screen_position(desired),MOUSE_BUTTON_LEFT)
	check(f.work_sites.has(cell),"Normal map input creates offset bunker site")
	if not f.work_sites.has(cell):
		game.free()
		quit(1)
		return
	check(f.work_sites[cell].position.is_equal_approx(expected) and expected != spot,"Site retains fine position rather than old cell centre")
	check(is_equal_approx(game.economy.gold,3925.0),"Bunker cost unchanged")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and f.work_sites[cell].position == expected,"Active offset site round-trips save/load")
	var old := saved.duplicate(true)
	old.version = 35
	check(Save.restore(game,old) != "","Previous development save is rejected")
	check(f.order_work(dozer,"bunker",next) == "" and f.work_sites[cell].position == expected,"Rejoining does not relocate the paid site")
	for i in 120:
		if not f.work_sites.has(cell): break
		step(1.0)
	check(f.field.structures.get(cell) == "bunker" and f.field.structure_position(cell) == expected,"Bulldozer completes bunker at chosen position")
	check(view.work_nodes[cell].root.position.is_equal_approx(game.ground(expected)),"Finished model matches chosen position")
	var infantry := f.add_product("infantry",spot+Vector2(-35,25))
	game.select_unit(infantry)
	frame_at(expected)
	mouse(game.screen_position(expected),MOUSE_BUTTON_RIGHT)
	check(f._units[infantry].destination == expected,"Normal right click enters the offset bunker at its real position")
	for i in 90:
		if f._units[infantry].destination == null: break
		step(0.5)
	check(f.in_bunker(f._units[infantry]) and f._units[infantry].position.is_equal_approx(expected),"Infantry arrives with bunker protection")
	saved = Save.snapshot(game)
	check(Save.restore(game,saved) == "" and f.field.structure_position(cell) == expected,"Finished position round-trips save/load")
	check(view.work_nodes[cell].root.position.is_equal_approx(game.ground(expected)),"Load reconstructs offset model")
	check(view._works_under("barracks",spot) != "" and f.work_error("bunker",next) != "","Original cell reservation still prevents overlapping construction")
	# Buildings already support continuous placement: verify a fractional position
	# through preview, normal click, builder queue, foundation dimensions and save.
	var at := Vector2(300.37,350.61)
	check(p.placement_error("barracks",at,game.mining) == "" and view._works_under("barracks",at) == "","Fractional building test site is valid")
	game.select_unit(dozer)
	frame_at(at)
	view.begin_placing("barracks")
	view.hover(game.screen_position(at))
	var shown := World.from_metres(Vector2(view.ghost.position.x,view.ghost.position.z))
	check(shown.distance_to(at) < 0.15,"Building preview retains sub-cell cursor precision")
	check(view.ghost_footprint.mesh.size == Vector2(Data.BUILDINGS.barracks.size.x+4.0,Data.BUILDINGS.barracks.size.z+4.0),"Building foundation dimensions unchanged")
	mouse(game.screen_position(at),MOUSE_BUTTON_LEFT)
	var buildings: Array = p.buildings.values().filter(func(b): return b.kind == "barracks")
	check(buildings.size() == 1,"Normal click places fractional building")
	if buildings.size() == 1:
		check(buildings[0].position.distance_to(shown) < 0.01,"Committed building matches precise preview")
		saved = Save.snapshot(game)
		check(Save.restore(game,saved) == "" and p.buildings[buildings[0].id].position == buildings[0].position,"Fractional building position persists")
	f.field.remove_structure(cell)
	check(not f.field.structure_positions.has(cell),"Bunker removal clears saved position")
	game.free()
	if failures == 0: print("PASS: fine bunker and continuous building placement, unchanged pads/reservations, construction, entry and saves")
	quit(1 if failures else 0)
