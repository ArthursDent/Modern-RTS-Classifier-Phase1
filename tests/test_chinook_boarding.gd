extends "res://tests/test_world_engineer_works.gd"

# Infantry right-click a Chinook: refused with a reason while airborne (and no stray move order),
# boarding once it has landed, through the world's normal input.
func frame_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 160.0
	game._update_camera()
	game._sync_units(0.0)

func right_click(at: Vector2) -> void:
	mouse(at,MOUSE_BUTTON_RIGHT)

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
	var chinook: String = f.add_product("chinook",base)
	var squad: String = f.add_product("infantry",open_point(base+Vector2(25,0)))
	check(chinook != "" and f._units.has(chinook) and f.transport_capacity(f._units[chinook]) > 0,"A Chinook with transport capacity exists")
	var heli: Dictionary = f._units[chinook]
	f.land_here(chinook)
	heli["landed"] = false # Airborne.
	frame_at(base)
	game.select_unit(squad)
	var start: Vector2 = f._units[squad].position
	right_click(game.screen_position(heli.position))
	check(f._units.has(squad) and not f._units[squad].has("boarding"),"Airborne Chinook: infantry do not board")
	check(f._units[squad].destination == null and f._units[squad].position == start,"The refused click does not become a move order")

	f.land_here(chinook)
	check(heli.get("landed",false),"Chinook lands")
	game._sync_units(0.0)
	var distance: float = f._units[squad].position.distance_to(heli.position)
	right_click(game.screen_position(heli.position))
	check(not f._units.has(squad) or f._units[squad].get("boarding","") == chinook,"Landed Chinook: right-click orders boarding")
	for i in 60*40:
		if not f._units.has(squad): break
		f.step(1.0/60)
	check(not f._units.has(squad) and f.transport_load(heli) > 0,"Company boards (%.0f units away): load %d/%d" % [distance,f.transport_load(heli),f.transport_capacity(heli)])
	game.free()
	if failures == 0: print("PASS: Chinook boarding through right-click, refused while airborne")
	quit(1 if failures else 0)
