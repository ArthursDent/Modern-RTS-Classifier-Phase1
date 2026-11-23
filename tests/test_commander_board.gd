extends "res://tests/test_right_drag_formation.gd"

# Commander boarding (player feedback 2026-11-22): right-click a unit with a Commander selected to board it,
# and a button on any carrying unit to leave it.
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
	var base := open_point(Vector2(300,330))
	var host := f.add_product("infantry",open_point(base+Vector2(60,0)))
	var other := f.add_product("infantry",open_point(base+Vector2(60,40)))
	var officer := f.add_product("commander",open_point(base))
	frame_at(base)
	game.select_unit(officer)
	right_drag(game.screen_position(f._units[host].position),game.screen_position(f._units[host].position))
	check(f._units[officer].has("embark") and not f._units[host].has("commander"),"Right-click sends the Commander to the unit; he is not aboard yet")
	for i in 60*30:
		f.step(1.0/60)
		if f._units[host].has("commander"): break
	check(f._units[host].has("commander") and not f._units.has(officer),"On arrival he rides in the unit")
	game.select_unit(host)
	view.refresh()
	check(view.leave_button.visible,"The bar offers a leave button for a carrying unit")
	view.leave_button.pressed.emit()
	check(not f._units[host].has("commander") and f._units.values().any(func(u): return u.get("commander_officer",false)),"Leave puts the Commander back on the map")
	check(f.submit_board_commander(f._units.values().filter(func(u): return u.get("commander_officer",false))[0].id,other,[other]) == "","A Commander in reach boards at once or walks over")
	game.free()
	if failures == 0: print("PASS: Commander boards by right-click and leaves by button")
	quit(1 if failures else 0)
