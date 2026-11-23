extends "res://tests/test_right_drag_formation.gd"

# Backspace stops the selected units immediately (player feedback 2026-11-22).
func _run() -> void:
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
	for i in 3:
		ids.append(f.add_product("infantry",open_point(base+Vector2(-60,(i-1)*14.0))))
	frame_at(base)
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	for id in ids: f.submit_move(id,open_point(base+Vector2(80,0)))
	for i in 30: f.step(1.0/60)
	check(ids.all(func(id): return f._units[id].destination != null),"Units are moving before Backspace")
	var before: Array = ids.map(func(id): return f._units[id].position)
	var key := InputEventKey.new()
	key.keycode = KEY_BACKSPACE
	key.pressed = true
	root.push_input(key,true)
	check(ids.all(func(id): return f._units[id].destination == null and f._units[id].route.is_empty()),"Backspace clears every selected route")
	for i in 60: f.step(1.0/60)
	var held := true
	for i in ids.size():
		if f._units[ids[i]].position.distance_to(before[i]) > 0.5: held = false
	check(held,"Stopped units stay where they were")
	game.free()
	if failures == 0: print("PASS: Backspace stops the selected units immediately")
	quit(1 if failures else 0)
