extends "res://tests/test_right_drag_formation.gd"

# Starting formation set (user, 2026-11-22): Line and Column, chosen in the selected-group HUD;
# mixed groups put heavy units in the front slots. Doctrine unlocks are a later slice.
func _run() -> void:
	var col := Forces.formation_offsets(4,Vector2.RIGHT,12.0,8,"column")
	check(col.size() == 4 and col.all(func(o): return is_equal_approx(o.y,0.0)) and is_equal_approx(col[0].x,18.0) and is_equal_approx(col[3].x,-18.0),"Column is one file along the facing, front slot first")
	check(Forces.FORMATIONS == ["line","column"],"Starting set is Line and Column")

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
	for i in 3: ids.append(f.add_product("infantry",open_point(base+Vector2(-60,(i-1)*14.0))))
	var tank := f.add_product("abrams",open_point(base+Vector2(-80,30)))
	ids.append(tank)
	frame_at(base)
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	await process_frame
	await process_frame
	var roster = game.production_view.selection_roster
	check(roster.visible and roster.formation_buttons.size() == 11 and roster.formation_buttons.wedge.disabled and roster.formation_buttons.armor_front.disabled and roster.formation_buttons.early_balanced.disabled and not roster.formation_buttons.column.disabled,"Selected-group HUD lists eleven formations; the three Level 1 shapes start locked")
	check(roster.formation_buttons["line"].button_pressed and game.formation == "line","Line is the default")
	roster.formation_buttons["column"].pressed.emit()
	check(game.formation == "column","Column button sets the formation")
	game.set_formation("wedge")
	check(game.formation == "column","A locked formation cannot be chosen")

	var target := open_point(base+Vector2(60,0))
	var from: Vector2 = game.screen_position(target)
	var to: Vector2 = from+Vector2(0,-90)
	var direction: Vector2 = (game.screen_to_theatre(to)-game.screen_to_theatre(from)).normalized()
	right_drag(from,to)
	var dests := ids.map(func(id): return f._units[id].destination)
	check(dests.all(func(d): return d != null),"Every unit received a destination")
	var centre: Vector2 = dests.reduce(func(a,b): return a+b)/dests.size()
	var along := ids.map(func(id): return (f._units[id].destination-centre).dot(direction))
	var across := ids.map(func(id): return absf((f._units[id].destination-centre).dot(Vector2(-direction.y,direction.x))))
	check(across.all(func(a): return a < 1.0),"Column: all destinations on one file")
	check(is_equal_approx(along[3],along.max()),"Heavy unit (tank) takes the front slot")
	game.set_formation("line")
	right_drag(from,to)
	dests = ids.map(func(id): return f._units[id].destination)
	centre = dests.reduce(func(a,b): return a+b)/dests.size()
	along = ids.map(func(id): return (f._units[id].destination-centre).dot(direction))
	check(is_equal_approx(along[3],along.max()),"Line: tank is in the front rank")
	game.free()
	if failures == 0: print("PASS: Line and Column formations selectable in the group HUD; heavy units lead")
	quit(1 if failures else 0)
