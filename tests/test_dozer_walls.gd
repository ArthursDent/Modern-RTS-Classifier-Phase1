extends "res://tests/test_world_engineer_works.gd"

# Walls built by a Bulldozer through normal input (player feedback 2026-11-21).
func frame_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 420.0
	game._update_camera()
	game._sync_units(0.0)

func click(at: Vector2) -> void:
	mouse(at,MOUSE_BUTTON_LEFT)

func fk(x: int, y: int) -> Vector2i:
	return Field.fine_key(Field.center_of(Vector2i(x,y)))

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	var view = game.production_view
	f._enemies.clear()
	game.set_fog(false)
	game.economy.gold = 1000.0
	var start := Vector2i(-1,-1)
	for x in range(8,16):
		for y in range(6,14):
			var base := fk(x,y)
			var cells: Array[Vector2i] = [base,base+Vector2i(1,0),base+Vector2i(2,0)]
			if start.x < 0 and cells.all(func(c): return f.work_error("wall",Field.key_center(c)) == ""):
				start = base
	check(start.x >= 0,"A wall line fits")
	var dozer := f.add_product("bulldozer",Field.key_center(start)+Vector2(-60,0))
	game.select_unit(dozer)
	frame_at(Field.key_center(start+Vector2i(1,0)))
	view.begin_placing("wall")
	check(view.placing == "wall","Bulldozer can carry a wall: placing=%s" % view.placing)
	click(game.screen_position(Field.key_center(start)))
	click(game.screen_position(Field.key_center(start+Vector2i(2,0))))
	var sites := f.work_sites.keys().size()
	check(sites == 3,"Three wall sites placed: %d" % sites)
	var travel := 0.0
	while f.work_sites.size() > 0 and travel < 400.0:
		game._physics_process(1.0/60)
		travel += 1.0/60
	check(f.work_sites.is_empty(),"Bulldozer finishes the line (%d sites left after %.0f s, queue %s, dozer work_cell %s)" % [f.work_sites.size(),travel,f._units[dozer].get("work_queue"),f._units[dozer].get("work_cell")])
	for i in 3:
		check(f.field.structures.get(start+Vector2i(i,0)) == "wall","Wall %d built" % i)
	# A move order abandons a half-built line; the sections must still finish when a
	# builder (an Engineer or a different Bulldozer) simply stands beside them.
	var line2 := Vector2i(-1,-1)
	for x in range(8,16):
		for y in range(6,14):
			var cs: Array[Vector2i] = [fk(x,y),fk(x,y)+Vector2i(1,0)]
			if line2.x < 0 and absi(fk(x,y).y-start.y) > 20 and cs.all(func(c): return f.work_error("wall",Field.key_center(c)) == ""):
				line2 = fk(x,y)
	check(line2.x >= 0,"A second wall line fits")
	var first := f.add_product("bulldozer",Field.key_center(line2)+Vector2(-60,0))
	game.select_unit(first)
	frame_at(Field.key_center(line2))
	view.begin_placing("wall")
	click(game.screen_position(Field.key_center(line2)))
	click(game.screen_position(Field.key_center(line2+Vector2i(1,0))))
	check(f.work_sites.size() == 2,"Second line placed")
	check(f.submit_move(first,open_point(Field.key_center(line2)+Vector2(-120,0))),"Redirect accepted") # Player redirects the builder.
	check(not f._units[first].has("work_cell") and not f._units[first].has("work_queue"),"Move order drops the builder's assignment")
	var helper := f.add_product("bulldozer",Field.key_center(line2)+Vector2(-60,0))
	game.select_unit(helper)
	game.economy.gold = 1000.0
	view.begin_placing("wall")
	click(game.screen_position(Field.key_center(line2)))
	click(game.screen_position(Field.key_center(line2+Vector2i(1,0))))
	travel = 0.0
	while f.work_sites.size() > 0 and travel < 400.0:
		game._physics_process(1.0/60)
		travel += 1.0/60
	check(f.work_sites.is_empty(),"Stranded line finishes once another builder resumes it (%d left)" % f.work_sites.size())

	# Stranded wall sections finish for any builder standing beside them, with no new order.
	var third := Vector2i(-1,-1)
	for x in range(8,16):
		for y in range(6,14):
			if third.x < 0 and absi(fk(x,y).y-start.y) > 20 and absi(fk(x,y).y-line2.y) > 20 and f.work_error("wall",Field.key_center(fk(x,y))) == "":
				third = fk(x,y)
	var orphan := f.add_product("bulldozer",Field.key_center(third)+Vector2(-60,0))
	game.select_unit(orphan)
	frame_at(Field.key_center(third))
	view.begin_placing("wall")
	click(game.screen_position(Field.key_center(third)))
	click(game.screen_position(Field.key_center(third)))
	check(f.work_sites.has(third),"Single wall placed")
	check(f.submit_move(orphan,open_point(Field.key_center(third)+Vector2(-120,0))),"Redirect accepted")
	var stand := Field.key_center(third)+Vector2(-(Field.CELL_SIZE*0.5+3.0),0)
	f._units[orphan].position = stand
	f._units[orphan].destination = null
	f._units[orphan].route = PackedVector2Array()
	for i in roundi(float(Data.WORKS.wall.seconds)*Field.PIECE_FRACTION*60+120): f.step(1.0/60)
	check(f.field.structures.get(third) == "wall","A builder standing by an abandoned wall site finishes it")

	game.free()
	if failures == 0: print("PASS: Bulldozer builds a wall line through normal input")
	quit(1 if failures else 0)
