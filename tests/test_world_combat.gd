extends SceneTree

# Merge stage 5: combat and fog in the shared world. Garrisons and raids are
# forces enemies, volleys are exact, hidden enemies stay hidden, and the world
# draws only observed fire.
const World = preload("res://shared/world.gd")
const Forces = preload("res://campaign/forces.gd")
const STONE := Vector2(588,195)
const TICK := 1.0/60
const VOLLEY_TICKS := 48 # 0.8 s at 60 Hz
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func ticks(forces, count: int) -> void:
	for i in count:
		forces.step(TICK)

func sides(forces) -> Dictionary:
	var count := {"blue":0,"red":0}
	for id in forces._units:
		count.blue += forces._units[id].get("volleys",0)
	for id in forces._enemies:
		count.red += forces._enemies[id].get("volleys",0)
	return count

func theatre_forces() -> Forces:
	var forces := Forces.new()
	forces.theatre = true
	return forces

func _simulation() -> void:
	# Infantry squad (sheet: 12 x 4 x 1.25 = 60 dps, 150 HP) against the bunkered Stonecross garrison.
	var f := theatre_forces()
	f.field.place("bunker",STONE)
	check(f.add_garrison("G",STONE,150.0),"Garrison posted at Stonecross")
	var rifle := f.add_product("infantry",STONE+Vector2(-80,0))
	var guard: Dictionary = f._enemies.G
	var squad: Dictionary = f._units[rifle]
	check(is_equal_approx(squad.dps,60.0) and is_equal_approx(squad.fire_range,100.0),"Infantry dps and range come from the sheet")
	var guard_hp := 150.0
	var squad_hp := 150.0
	ticks(f,1)
	check(guard.volleys == 1 and squad.volleys == 1 and f.shots.size() == 2,"Both sides open fire on the first tick")
	# Volleys are simultaneous; casualties thin the squad's next volley.
	var enemy_volley: float = Forces.ENEMY_DAMAGE*0.8
	guard_hp -= 60.0*(squad_hp/150.0)*0.8*0.25
	squad_hp -= enemy_volley
	check(absf(guard.hp-guard_hp) < 0.0001,"Bunker quarters the infantry volley: %.3f" % guard.hp)
	check(absf(squad.hp-squad_hp) < 0.0001,"Garrison volley: %.3f" % squad.hp)
	for k in range(2,4):
		ticks(f,VOLLEY_TICKS-1)
		check(squad.volleys == k-1,"No volley before the 0.8 s reload (volley %d)" % k)
		ticks(f,1)
		check(squad.volleys == k and guard.volleys == k,"Volley %d lands exactly on the interval" % k)
		guard_hp -= 60.0*(squad_hp/150.0)*0.8*0.25
		squad_hp -= enemy_volley
		check(absf(guard.hp-guard_hp) < 0.0001 and absf(squad.hp-squad_hp) < 0.0001,"Exact damage after %d volleys" % k)
	ticks(f,VOLLEY_TICKS)
	check(not f._units.has(rifle),"Infantry squad destroyed by the fourth garrison volley")
	check(f._enemies.has("G") and guard.hp > 100.0,"Garrison survives with %.2f HP" % guard.hp)
	check(f.shots.size() <= 2,"Shot events expire")
	ticks(f,VOLLEY_TICKS*3)
	check(guard.volleys == 4,"Garrison holds fire with nothing in reach")
	check(guard.position == STONE,"Garrison holds its post")

	# A technical outranges the garrison (sheet range 600 -> 150 vs reach 95): 25 dps, 5 HP per volley into a bunker.
	f = theatre_forces()
	f.field.place("bunker",STONE)
	f.add_garrison("G",STONE,34.0)
	var technical := f.add_product("technical",STONE+Vector2(-130,0))
	ticks(f,1+VOLLEY_TICKS*5)
	check(f._enemies.has("G") and f._units[technical].volleys == 6,"Garrison survives six technical volleys")
	ticks(f,VOLLEY_TICKS)
	check(not f._enemies.has("G"),"Seventh volley destroys it (5 HP per volley in a bunker)")
	check(f._units[technical].hp == 100.0,"Technical beyond the garrison's 95-unit reach takes no fire")
	check(f.contacts().is_empty() and f.contacts_last_seen().is_empty(),"Destroyed garrison leaves no contact or stale report")

	# Hidden enemies stay hidden; observation leaves a frozen last-seen report.
	f = theatre_forces()
	var picket := Vector2(660,302)
	f.add_garrison("P",picket,55.0)
	var scout := f.add_unit("rifle",Vector2(196,257))
	check(f.contacts().is_empty(),"Distant picket is not observed")
	f._units[scout].position = picket+Vector2(-115,0)
	f._update_observations()
	check(f.contacts().size() == 1 and f.contacts()[0].id == "P","Picket observed within rifle sight")
	f._units[scout].position = Vector2(196,257)
	f._update_observations()
	check(f.contacts().is_empty() and f.contacts_last_seen().size() == 1 and f.contacts_last_seen()[0].position == picket,"Out of sight: only the last-seen report remains")

	# A raid ends without removing garrisons.
	f = theatre_forces()
	f.add_garrison("G",STONE,34.0)
	check(f.raid() and f._enemies.size() == 3,"Raid adds two raiders beside the garrison")
	var seconds := 0
	while f.raiding and seconds < 120:
		ticks(f,60)
		seconds += 1
	check(not f.raiding and f.raid_status == "Outpost breached","Undefended outpost is breached (%d s)" % seconds)
	check(f._enemies.keys() == ["G"],"Raid cleanup keeps the garrison: %s" % [f._enemies.keys()])

func mouse(at: Vector2, button: MouseButton) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event,true)

func snap(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args():
		return
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/"+file) == OK,"Rendered %s" % file)

func fps(frames: int) -> float:
	var start := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	return frames/((Time.get_ticks_usec()-start)/1000000.0)

func _world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	check(f._enemies.size() == 3 and f._enemies.values().all(func(e): return e.garrison),"World posts three garrisons as forces enemies")
	check(f.contacts().filter(func(c): return c.kind != "delivery_truck").is_empty(),"No garrison is observed at the start (neutral trucks may be)")
	check(game.enemy_nodes.values().all(func(v): return not v.group.visible and not v.symbol.visible),"Unobserved garrisons are not drawn")
	check(game.fog.circles.size() == f.snapshot_for("blue").size()+game.production_view.production.buildings.size(),
		"Every produced unit and building reveals fog")
	var technical: String = f.snapshot_for("blue").filter(func(u): return u.kind == "technical")[0].id
	# Order the technical, through the viewport, to a firing point outside garrison reach.
	game.focus = World.to_metres(f._units[technical].position)
	game.altitude = 400.0
	game._update_camera()
	mouse(game.screen_position(f._units[technical].position),MOUSE_BUTTON_LEFT)
	check(game.selected_id == technical,"Technical selected")
	game.fit_theatre()
	var firing_point := STONE+Vector2(-110,0)
	mouse(game.screen_position(firing_point),MOUSE_BUTTON_RIGHT)
	check(f._units[technical].destination != null,"Ordered toward Stonecross")
	var seen := false
	var drawn := false
	var shot_frame := false
	var seconds := 0.0
	while f._enemies.has("Stonecross garrison") and seconds < 120.0:
		game._physics_process(TICK)
		seconds += TICK
		var observed: bool = f._visible.has("Stonecross garrison")
		seen = seen or observed
		if observed and game.enemy_nodes.has("Stonecross garrison"):
			drawn = drawn or (game.enemy_nodes["Stonecross garrison"].symbol.visible)
		if not shot_frame and game.projectiles.count("tracer") > 0 and "render" in OS.get_cmdline_user_args():
			shot_frame = true
			game.set_fog(true)
			# Frame both sides of the exchange: the technical ~125 units out and the garrison.
			game.focus = World.to_metres((f._units[technical].position+STONE)*0.5)
			game.altitude = 330.0
			game._update_camera()
			for i in 12:
				game._physics_process(TICK)
			await snap("world-combat.png")
	check(seen and drawn,"Garrison drawn once observed")
	check(not f._enemies.has("Stonecross garrison"),"Technical destroys the Stonecross garrison (%.1f s)" % seconds)
	check(f._units[technical].hp == 100.0,"Out-ranged garrison never hits the technical")
	check(game.projectiles.spawned_volleys == sides(f).blue,"Every friendly volley drawn once: %d vs %d" % [game.projectiles.spawned_volleys,sides(f).blue])
	game._physics_process(TICK)
	check(not game.enemy_nodes.has("Stonecross garrison") and not game.stale_symbols.has("Stonecross garrison"),"Destroyed garrison removed from the world")
	check(f._enemies.has("Woodland picket") and f._enemies.has("Cairn Pass garrison"),"Other garrisons hold")
	# An unobserved hostile volley is not drawn.
	var before: int = game.projectiles.spawned_volleys
	f.shots.append({"id":"Cairn Pass garrison","from":World.to_theatre("north",Vector2(498,211)),"to":Vector2(196,257),"side":"red","remaining":0.16})
	game._sync_units(0.0)
	check(game.projectiles.spawned_volleys == before,"Hidden garrison fire shows no effects")
	if "render" in OS.get_cmdline_user_args():
		game.fit_theatre()
		await snap("world-fog-theatre.png")
		var theatre_fps := await fps(120)
		game.set_fog(false)
		var theatre_clear := await fps(120)
		game.set_fog(true)
		game.focus = World.to_metres(Vector2(250,280))
		game.altitude = 120.0
		game._update_camera()
		var close_fps := await fps(120)
		# Absolute FPS depends on power state (NVIDIA Battery Boost caps at 30),
		# so the check compares fog on against fog off in the same run.
		print("FPS: theatre fog %.0f, theatre no fog %.0f, close fog %.0f" % [theatre_fps,theatre_clear,close_fps])
		check(theatre_fps >= 0.9*theatre_clear and close_fps >= 0.9*theatre_clear,"Theatre fog costs under 10% of frame rate")
	game.free()
	current_scene = null
	await process_frame

func _run() -> void:
	_simulation()
	await _world()
	if failures == 0:
		print("PASS: theatre volleys, garrisons, raids, observation, observed-only effects and fog")
	quit(1 if failures else 0)
