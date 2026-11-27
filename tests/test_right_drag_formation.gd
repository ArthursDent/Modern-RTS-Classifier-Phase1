extends "res://tests/test_world_engineer_works.gd"

# Right-drag (player feedback 2026-11-21): lines the selected units up across the drag and faces them
# along it on arrival; a plain right-click keeps the ordinary grid move.
const Save = preload("res://world/world_save.gd")

func frame_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 260.0
	game._update_camera()
	game._sync_units(0.0)

func right_drag(from: Vector2, to: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = from if pressed else to
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = pressed
		root.push_input(event,true)

func settle(f: Forces, ids: Array) -> void:
	for i in 60*60:
		if ids.all(func(id): return f._units[id].destination == null): return
		f.step(1.0/60)

func _run() -> void:
	# Rules: offsets form a centred line across the facing, ranks behind.
	var offsets := Forces.formation_offsets(4,Vector2.RIGHT,12.0)
	check(offsets.size() == 4 and offsets.all(func(o): return is_equal_approx(o.x,0.0)) and is_equal_approx(offsets[0].y,-18.0) and is_equal_approx(offsets[3].y,18.0),"Four units form one line across an eastward facing: %s" % [offsets])
	var two_ranks := Forces.formation_offsets(10,Vector2.UP,10.0,8)
	check(two_ranks.size() == 10 and absf(two_ranks[0].y-two_ranks[8].y) > 9.0 and two_ranks.slice(0,8).all(func(o): return is_equal_approx(o.y,two_ranks[0].y)),"Ten units use two ranks of eight and two")
	check(Forces.formation_offsets(1,Vector2.ZERO,12.0)[0] == Vector2.ZERO,"One unit sits on the order point")

	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	f._enemies.clear()
	game.set_fog(false)
	var base := open_point(Vector2(300,330))
	var ids: Array = []
	for i in 4:
		ids.append(f.add_product("infantry",open_point(base+Vector2(-60,(i-1.5)*14.0))))
	frame_at(base)
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	check(game.selected_units().size() >= 4,"The group is selected: %d" % game.selected_units().size())
	var target := open_point(base+Vector2(60,0))
	var from: Vector2 = game.screen_position(target)
	var to: Vector2 = from+Vector2(0,-90) # Drag up the screen.
	var direction: Vector2 = (game.screen_to_theatre(to)-game.screen_to_theatre(from)).normalized()
	# Preview: appears while dragging (arrow plus one marker per unit), hidden on release, never for a click.
	var press := InputEventMouseButton.new()
	press.position = from
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	root.push_input(press,true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	root.push_input(motion,true)
	check(game.drag_preview != null and game.drag_preview.visible and game.drag_preview.mesh.get_surface_count() == 1,"A right-drag shows the formation preview")
	var vertices: int = game.drag_preview.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	check(vertices == 6+ids.size()*8,"Preview draws the arrow and %d slot markers (%d vertices)" % [ids.size(),vertices])
	motion = InputEventMouseMotion.new()
	motion.position = from+Vector2(2,1)
	root.push_input(motion,true)
	check(not game.drag_preview.visible,"A tiny movement is a click: no preview")
	motion = InputEventMouseMotion.new()
	motion.position = to
	root.push_input(motion,true)
	check(game.drag_preview.visible,"Dragging again shows it")
	var release := InputEventMouseButton.new()
	release.position = to
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	root.push_input(release,true)
	check(not game.drag_preview.visible,"The preview hides on release")
	var destinations: Array = ids.map(func(id): return f._units[id].destination)
	check(destinations.all(func(d): return d != null),"The drag orders every unit to move")
	var points: Array = []
	for id in ids: points.append(f._units[id].route[-1] if not f._units[id].route.is_empty() else f._units[id].destination)
	var spread: Vector2 = points[0]-points[ids.size()-1]
	var across := absf(spread.normalized().dot(direction))
	check(across < 0.25,"Destinations line up across the drag (alignment with the drag %.2f)" % across)
	# Step halfway and check that the Line maintains its spacing during movement instead of collapsing.
	var max_dist := 0.0
	for id in ids: max_dist = maxf(max_dist, f._units[id].position.distance_to(points[ids.find(id)]))
	for s in 30:
		f.step(1.0/60.0)
	var mid_span: float = f._units[ids[0]].position.distance_to(f._units[ids[ids.size()-1]].position)
	check(mid_span >= spread.length() * 0.65,"Line formation keeps at least 65%% of its spacing mid-move (%.1f vs %.1f)" % [mid_span, spread.length()])
	settle(f,ids)
	check(ids.all(func(id): return f._units[id].watch_direction.dot(direction) > 0.99),"Every unit faces along the drag on arrival: %s vs %s" % [f._units[ids[0]].watch_direction,direction])

	# A plain right-click still moves as an ordinary grid and keeps the units' own facing.
	var click_target := open_point(base+Vector2(-20,-40))
	var click_at: Vector2 = game.screen_position(click_target)
	right_drag(click_at,click_at)
	check(ids.all(func(id): return not f._units[id].has("arrive_facing")) and ids.all(func(id): return f._units[id].destination != null),"A plain click moves without a fixed facing")
	var spread2: Vector2 = f._units[ids[0]].destination-f._units[ids[3]].destination
	check(spread2.length() > 1.0,"Plain click keeps the old grid spread")
	# Leave the original formation positions before ordering that formation again;
	# units already in their slots turn immediately rather than storing a pending facing.
	settle(f,ids)

	# A new order replaces a pending facing.
	right_drag(from,to)
	var pending: String = ids[0]
	check(f._units[pending].has("arrive_facing"),"A drag order leaves a pending facing")
	f.submit_move(pending,base+Vector2(10,10))
	check(not f._units[pending].has("arrive_facing"),"A later move order replaces it")

	# Save/load mid-move keeps the pending facing.
	right_drag(from,to)
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and f._units[ids[1]].has("arrive_facing") and f._units[ids[1]].arrive_facing.is_equal_approx(direction),"Pending facing survives save/load")
	game.free()
	if failures == 0: print("PASS: right-drag lines units up across the drag and faces them on arrival; click unchanged")
	quit(1 if failures else 0)
