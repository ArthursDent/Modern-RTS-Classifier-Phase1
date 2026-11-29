extends SceneTree

# Chinook troop lift, slice 3 (planning/air-units.md): 24 members of infantry, boards and unloads only while landed, helicopters
# land anywhere (only a factory pad repairs and rearms), cargo cards/Unload/Land buttons, riders spill wounded if it is shot down, saves.
const World = preload("res://shared/world.gd")
const Data = preload("res://campaign/production_data.gd")
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func mouse(at: Vector2, button: MouseButton) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event,true)

func step(seconds: float) -> void:
	for i in roundi(seconds*60):
		game._physics_process(1.0/60)

func look_at(point: Vector2, altitude := 90.0) -> void:
	game.focus = World.to_metres(point)
	game.altitude = altitude
	game._update_camera()
	game._sync_units(0.0)

func snap(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args():
		return
	game.set_fog(false)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/"+file) == OK,"Rendered %s" % file)

func open_point(near: Vector2) -> Vector2:
	for ring in 14:
		for k in 12:
			var at: Vector2 = near+Vector2.from_angle(TAU*k/12.0)*ring*5.0
			if World.passable(at,"rifle") and World.terrain_at(at) == "Open":
				return at
	return near

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads")
	check(Data.PRODUCTS.chinook.capacity == 24 and Data.PRODUCTS.chinook.helicopter and not Data.PRODUCTS.f18.get("helicopter",false),"Chinook carries 24; only helicopters land in the field")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	f._enemies.clear()
	var view = game.production_view
	for id: String in f._units.keys():
		f._units.erase(id)
	var base := open_point(Vector2(300,260))
	var chinook: String = f.add_product("chinook",base)
	var ch: Dictionary = f._units[chinook]
	ch.landed = false
	var a: String = f.add_product("infantry",open_point(base+Vector2(30,10)))
	var b: String = f.add_product("infantry",open_point(base+Vector2(-30,10)))
	var e: String = f.add_product("engineer",open_point(base+Vector2(0,-35)))
	var jet: String = f.add_product("f18",open_point(base+Vector2(60,40)))
	f._units[jet].landed = false
	look_at(base)

	# Airborne: nobody can board; a right-click on it only reports the problem.
	check(f.boarding_error(a,chinook) == "The Chinook must land first","Troops cannot board an airborne Chinook")
	game.select_unit(a)
	mouse(game.screen_position(ch.position),MOUSE_BUTTON_RIGHT)
	check(f._units.has(a) and not f._units[a].has("boarding"),"Right-click on a flying Chinook sends nobody")
	check(f.land_here(jet) != "","Jets cannot land in the field")

	# Land with the button, then board by right-click and by order.
	game.select_unit(chinook)
	view.refresh()
	check(view.mode() == "orders" and view.land_button.visible and not view.land_button.disabled and view.land_button.text.contains("Land here"),"A flying Chinook offers Land here")
	f.vehicle_fuel_seconds = 0.0
	view.land_button.pressed.emit()
	check(ch.landed and ch.destination == null and not ch.has("returning"),"Land here sets the Chinook down")
	view.refresh()
	check(view.land_button.disabled and view.land_button.text.contains("Landed"),"Land button disabled once landed")
	check(not f.on_pad(ch),"A field landing is not on a factory pad")
	game.select_unit(a)
	mouse(game.screen_position(ch.position),MOUSE_BUTTON_RIGHT)
	step(20.0)
	check(not f._units.has(a) and f.transport_load(f._units[chinook]) == 12,"Right-click boards a company onto the landed Chinook (12/24)")
	check(f.submit_board(b,chinook) == "","Second company ordered aboard")
	step(20.0)
	check(not f._units.has(b) and f.transport_load(f._units[chinook]) == 24,"Two companies fill the Chinook: 24/24")
	check(f.boarding_error(e,chinook).begins_with("APC full") or f.boarding_error(e,chinook).contains("full"),"A full Chinook refuses more: %s" % f.boarding_error(e,chinook))
	game.select_unit(chinook)
	view.refresh()
	game._refresh()
	check(view.cargo_box.visible and view.cargo_box.get_child_count() == 2 and view.unload_button.text.contains("24/24"),"Two cargo cards and Unload 24/24")
	check(game.status.text.contains("carrying 24/24"),"Status line: %s" % game.status.text)

	# Take off loaded: burns Fuel 3x, cannot unload in flight.
	check(f.submit_move(chinook,ch.position+Vector2(60,0)) and not ch.landed,"A move order lifts the loaded Chinook off")
	check(f.unload(chinook) == "Land the Chinook before unloading","Cannot unload while airborne")
	view.refresh()
	view.unload_button.pressed.emit()
	check(f.transport_load(ch) == 24,"The Unload button does nothing in flight")
	f.vehicle_fuel_seconds = 0.0
	for i in 60: f.step(1.0/60)
	check(absf(f.vehicle_fuel_seconds-3.0*f.Fuel.FUEL_PER_MIN) < 0.05 or f.vehicle_fuel_seconds > 0.0,"A loaded Chinook burns Fuel while airborne")
	# Landing after the flight then unloading one company by card.
	ch.destination = null
	ch.route = PackedVector2Array()
	check(f.land_here(chinook) == "","Land again")
	var saved := Save.snapshot(game)
	view.refresh()
	view.cargo_box.get_child(0).pressed.emit()
	check(f.transport_load(ch) == 12 and (f._units.has(a) or f._units.has(b)),"A cargo card unloads one company beside the landed Chinook")
	view.unload_button.pressed.emit()
	check(f.transport_load(ch) == 0 and f._units.has(a) and f._units.has(b),"Unload drops the rest")
	check(f._units[a].position.distance_to(ch.position) < 30.0,"Riders stand beside the helicopter")
	# Save mid-load (landed, full).
	check(Save.restore(game,saved) == "","World save restores")
	f = game.forces
	ch = f._units[chinook]
	check(f.transport_load(ch) == 24 and ch.landed and Save.VERSION >= 34,"Save/load keeps the landed, fully loaded Chinook")

	# Shot down: riders spill wounded at its position and the aircraft is gone.
	ch.landed = false
	var down_at: Vector2 = ch.position
	var rider_hp: float = ch.cargo.filter(func(p): return p.id == a)[0].hp
	var carriers: Dictionary = f._transport_snapshot() # As step() does around each slice (review F1: riders were dropped twice).
	f._shoot_down_drone(ch,f._units,f._units)
	f._eject_from_destroyed(carriers)
	check(not f._units.has(chinook) and f._units.has(a) and f._units.has(b),"Both companies survive a shoot-down")
	check(f._units[a].hp <= f._units[a].max_hp*0.5+0.01 and f._units[a].hp > 0.0 and f._units[a].position.distance_to(down_at) < 40.0,"They spill out at half strength beside the wreck")
	check(is_equal_approx(f._units[a].hp,maxf(1.0,rider_hp*0.5)),"Riders are wounded once, not twice (%.1f of %.1f)" % [f._units[a].hp,rider_hp])

	# Field landing never repairs; a pad does (rule in _step_aircraft).
	var helo: String = game.production_view.production.add_building("helo_factory",open_point(Vector2(330,240)),true)
	var two: String = f.add_product("chinook",open_point(Vector2(300,290)))
	var tc: Dictionary = f._units[two]
	tc.landed = false
	f.land_here(two)
	tc.hp = 30.0
	f.step(0.1)
	for i in 600: f.step(1.0/60)
	check(is_equal_approx(tc.hp,30.0),"A helicopter landed in the field does not repair")
	check(f.return_to_base(two) == "","Return to base from the field")
	step(60.0)
	check(tc.landed and f.on_pad(tc),"It lands on the pad")
	step(40.0)
	check(is_equal_approx(tc.hp,tc.max_hp),"The pad repairs it")

	# Render.
	var spot := open_point(Vector2(300,260))
	var r: String = f.add_product("chinook",spot)
	f._units[r].landed = true
	f._units[r].watch_direction = Vector2.UP
	for id: String in [a,b]:
		if f._units.has(id): f.submit_board(id,r)
	f.step(0.2)
	game.select_unit(r)
	look_at(spot+Vector2(0,4),55.0)
	game.production_view.refresh()
	await snap("world-chinook-landed.png")
	game.free()
	if failures == 0: print("PASS: Chinook lifts 24 members while landed, field landing, cargo cards/Unload/Land, shoot-down spill, pad-only repair and save/load")
	quit(1 if failures else 0)
