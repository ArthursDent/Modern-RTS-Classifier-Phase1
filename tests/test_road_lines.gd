extends "res://tests/test_multi_build.gd"

const Landforms = preload("res://shared/landforms.gd")
# Ctrl-drag lays a straight line of 5 m road pieces from open ground across a mountain (user, 2026-11-22), through the
# normal HUD input: ghost, cost, queued build, and the finished road carries vehicles.
func _frontier() -> Dictionary:
	for y in range(1,26):
		for x in range(1,47):
			var cell := Vector2i(x,y)
			if not Field.is_mountain_cell(cell) or Field.is_open_cell(cell): continue
			for fy in range(0,4):
				for fx in range(0,4):
					var key := Field.fine_key(Vector2(cell*Field.CELL_SIZE)+Vector2(fx,fy)*Field.FINE*4.0)
					if Field.road_error(key) != "": continue
					for step: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						if Landforms.kind_at(Field.key_center(key+step)) != "": continue
						var run := 0
						while Landforms.kind_at(Field.key_center(key-step*run)) == "Mountain" and run < 40: run += 1
						if run >= 10: return {"key":key,"open":key+step,"inward":-step}
	return {}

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
	game.economy.gold = 100.0
	var found := _frontier()
	check(not found.is_empty(),"A mountain frontier with room for a line exists")
	var key: Vector2i = found.key
	var inward: Vector2i = found.inward
	var finish := key+inward*9
	var dozer := f.add_product("bulldozer",Field.key_center(found.open)+Vector2(inward*-1)*Field.FINE*4.0)
	game.select_unit(dozer)
	game.focus = World.to_metres(Field.key_center(key+inward*4))
	game.altitude = 200.0
	game._update_camera()
	game._sync_units(0.0)
	view.begin_placing("road")
	var gold: float = game.economy.gold
	ctrl_drag(screen(key),screen(finish))
	var cost := 10*5.0*Field.PIECE_FRACTION
	check(is_equal_approx(gold-game.economy.gold,cost),"Ctrl-drag queues a 10-piece road and charges %.2fg (charged %.2f)" % [cost,gold-game.economy.gold])
	check(f.work_sites.size() == 10 and view.placing == "road","Ten road sites queued and the road stays in hand")
	view.cancel_placing()
	for i in 1200:
		f.step(0.1)
	check(f.work_sites.is_empty() and Field.road_cells.has(finish) and Field.road_cells.has(key),"The Bulldozer builds the whole line")
	check(not f.field.route(Field.key_center(found.open),Field.key_center(finish),"technical").is_empty(),"Vehicles drive the finished road")
	view.sync(0.0)
	check(view.work_nodes.has(finish) and view.work_nodes.has(key),"Finished pieces are drawn")
	# The road is cut into the slope: across the line the ground is level on a piece, though it was not before.
	var cut = view.road_cut
	check(cut != null and cut.pieces.size() == f.field.road_cells.size(),"Every finished piece is cut into the terrain")
	var lateral := Vector2(-inward.y,inward.x)
	var level_pieces := 0
	var steep_pieces := 0
	for step in range(1,9):
		var centre := World.to_metres(Field.key_center(key+inward*step))
		var left := centre+lateral*1.5
		var right := centre-lateral*1.5
		var before: float = absf(cut.original_at(left)-cut.original_at(right))
		var after: float = absf(game.height_at(left)-game.height_at(right))
		if before > 0.5:
			steep_pieces += 1
			if after < before*0.5: level_pieces += 1
	check(steep_pieces == 0 or level_pieces >= steep_pieces-1,"Across-the-road slope is levelled (%d of %d cross-sloped pieces)" % [level_pieces,steep_pieces])
	var probe := World.to_metres(Field.key_center(key+inward*4))
	var cut_height: float = game.height_at(probe)
	var slope_height: float = cut.original_at(probe)
	if "render" in OS.get_cmdline_user_args():
		game.focus = World.to_metres(Field.key_center(key+inward*4))
		game.altitude = 55.0
		game._update_camera()
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://planning/media/world-road-line.png") == OK,"Rendered world-road-line.png")
	var terrain = game.terrain
	var remembered: Dictionary = cut.original.duplicate()
	var spacing: float = terrain.vertex_spacing
	var moved := 0
	for vertex: Vector2i in remembered:
		if absf(terrain.data.get_height(Vector3(vertex.x*spacing,0,vertex.y*spacing))-remembered[vertex]) > 0.05: moved += 1
	check(moved > 0,"The cut really changed vertex heights (%d of %d)" % [moved,remembered.size()])
	view._exit_tree() # What closing the world does: the shared terrain resource gets its slope back.
	var still_moved := 0
	for vertex: Vector2i in remembered:
		if absf(terrain.data.get_height(Vector3(vertex.x*spacing,0,vertex.y*spacing))-remembered[vertex]) > 0.05: still_moved += 1
	check(still_moved == 0,"Closing the world gives the slope back (%d vertices still moved)" % still_moved)
	game.free()
	if failures == 0: print("PASS: Ctrl-drag lays a 5 m mountain road line that vehicles can drive")
	quit(1 if failures else 0)
