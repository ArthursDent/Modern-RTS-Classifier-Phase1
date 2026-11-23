extends "res://tests/test_world_selection.gd"

func ctrl(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SHIFT
	event.physical_keycode = KEY_SHIFT
	event.pressed = pressed
	root.push_input(event,true)

func capture(name: String) -> void:
	if not "render" in OS.get_cmdline_user_args(): return
	for i in 8: await process_frame
	# A desktop focus notification during startup correctly releases Control.
	# Re-press after settling so the screenshot depicts a held key.
	ctrl(true)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-range-"+name+".png") == OK,"Range screenshot saved")

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	var p = game.production_view.production
	var at := open_point(Vector2(270,280))
	var infantry: String = f.add_product("infantry",at)
	f.equip_sa7(infantry)
	var s300: String = f.add_product("s300",open_point(at+Vector2(35,0)))
	var builder: String = f.add_product("bulldozer",open_point(at+Vector2(-35,0)))
	game.focus = World.to_metres(at)
	game.altitude = 850.0
	game._update_camera()
	game._sync_units(0.0)
	click(game.screen_position(at),MOUSE_BUTTON_LEFT)
	check(game.selected_units() == [infantry],"Normal map click selects SA-7 infantry")
	var rings = game.range_rings
	check(not rings.root.visible,"Ranges hidden before Control")
	ctrl(true)
	check(game.ranges_held and rings.root.visible,"Normal Control press shows rings immediately")
	var specs: Dictionary = rings.collect()
	check(specs.size() == 2 and specs.has(infantry+":ground") and specs.has(infantry+":air"),"SA-7 has separate rifle and air ranges")
	check(is_equal_approx(specs[infantry+":ground"].radius,f.direct_reach(f._units[infantry])),"Ground ring follows combat reach")
	check(is_equal_approx(specs[infantry+":air"].radius,75.0),"SA-7 range uses current sheet scale")
	var count: int = rings.rebuilds
	game._sync_units(0.0)
	check(rings.rebuilds == count,"Stationary held rings reuse geometry")
	var view: Dictionary = rings.nodes[infantry+":air"]
	var vertices: PackedVector3Array = view.ring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for vertex: Vector3 in vertices:
		var actual: Vector3 = vertex+view.root.position
		check(absf(actual.y-game.height_at(Vector2(actual.x,actual.z))-1.5) < 0.01,"Ring follows terrain")
	check(absf(Vector2(vertices[0].x,vertices[0].z).length()-75.0*World.METRES_PER_UNIT) < 3.0,"Ring radius rendered in world metres")
	await capture("sa7")
	f._units[infantry].training = 0.2
	f._units[infantry].cover = "Bunker"
	game._sync_units(0.0)
	check(is_equal_approx(rings.collect()[infantry+":air"].radius,90.0),"Training changes anti-air reach")
	check(is_equal_approx(rings.collect()[infantry+":ground"].radius,f.direct_reach(f._units[infantry])),"Bunker reach matches combat")
	game.toggle_unit(s300)
	game._sync_units(0.0)
	check(rings.collect().size() == 3 and rings.collect().has(s300+":air") and not rings.collect().has(s300+":ground"),"Group adds S300 air-only ring")
	game.altitude = 1600.0
	game._update_camera()
	check(rings.root.visible,"Ranges remain available at strategic zoom")
	await capture("strategic")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.ctrl_pressed = true
	key.pressed = true
	root.push_input(key,true)
	check(game.control_groups.get(1,[]).size() == 2,"Held Control still stores control groups")
	var tilt_before: float = game.tilt
	button(Vector2(600,400),MOUSE_BUTTON_MIDDLE,true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(600,380)
	motion.relative = Vector2(0,-20)
	motion.ctrl_pressed = true
	root.push_input(motion,true)
	button(motion.position,MOUSE_BUTTON_MIDDLE,false)
	check(game.tilt > tilt_before,"Held Control preserves middle-drag tilt")
	game.save_button.grab_focus()
	ctrl(false)
	check(not game.ranges_held and not rings.root.visible,"Release over focused HUD hides immediately")
	game.save_button.release_focus()
	count = rings.rebuilds
	f._units[infantry].position += Vector2(1,0)
	game._sync_units(0.0)
	check(count == rings.rebuilds,"Released overlays perform no mesh updates")
	game.select_unit(builder)
	ctrl(true)
	check(not rings.root.visible and rings.collect().is_empty(),"Unarmed builder has no weapon ring")
	game.select_unit(s300)
	check(rings.root.visible,"Selection changes while Control is held refresh immediately")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not game.ranges_held and not rings.root.visible,"Losing window focus clears held overlay")
	var battery: String = p.add_building("antiair_battery",at+Vector2(0,-40),true)
	game.production_view.select(battery)
	ctrl(true)
	check(rings.collect().size() == 1 and is_equal_approx(rings.collect()[battery+":air"].radius,100.0),"Operational selected battery shows correct air reach")
	p.buildings[battery].build_remaining = 1.0
	game._sync_units(0.0)
	check(not rings.root.visible,"Unfinished battery has no active weapon range")
	p.buildings[battery].build_remaining = 0.0
	game._sync_units(0.0)
	await capture("battery")
	var ew: String = f.add_product("ew_vehicle",at)
	game.select_unit(ew)
	check(rings.collect().size() == 1 and rings.collect()[ew+":air"].radius == f._units[ew].fire_range,"EW ring uses interception reach")
	var artillery: String = f.add_product("artillery_105",at)
	check(artillery != "","Artillery fixture exists")
	if artillery != "":
		game.select_unit(artillery)
		check(rings.collect().size() == 1 and rings.collect()[artillery+":ground"].radius == f._units[artillery].fire_range,"Artillery uses salvo reach without direct-fire bonuses")
	var operator: String = f.add_product("uas_team_medium",at)
	game.select_unit(operator)
	check(rings.collect().values()[0].radius == f._units[operator].fire_range,"Idle team shows launch capacity")
	game.economy.stockpiles[f.drone_spec("isr","medium").stock] = 1
	var drone: String = f.launch_drone(operator,"isr","medium")
	check(drone != "","UAS launch succeeds")
	if drone != "":
		f._units[drone].position += Vector2(20,0)
		game.select_unit(drone)
		var air: Dictionary = rings.collect().values()[0]
		check(air.kind == "control" and air.center == f._units[operator].position and air.radius == f._units[drone].mission_range,"Selected UAV shows actual leash around operator")
		game.toggle_unit(operator)
		game._sync_units(0.0)
		check(rings.collect().size() == 1,"Operator plus UAV selection deduplicates shared range")
		game.altitude = 9000.0
		game._update_camera()
		await capture("uas")
	var saved: Dictionary = WorldSave.snapshot(game)
	check(WorldSave.restore(game,saved) == "","Save restores with transient overlay active")
	ctrl(false)
	check(not rings.root.visible,"Overlay releases normally after load")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0: print("PASS: held-Control ranges, live reach, terrain geometry/cache, selection, AA battery, UAV control, group shortcut, HUD release, focus and saves")
	quit(1 if failures else 0)
