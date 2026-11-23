extends SceneTree

# Run via run-theatre-baseline.ps1. No production values or player saves are written.
const World = preload("res://shared/world.gd")
const Balance = preload("res://campaign/balance.gd")
const Data = preload("res://campaign/production_data.gd")
const ProfileWorld = preload("res://tools/theatre_baseline_world.gd")
const ProfileForces = preload("res://tools/theatre_baseline_forces.gd")
const ProfileFog = preload("res://tools/theatre_baseline_fog.gd")
const DT := 1.0/60.0
var failures := []
var report := {}
var output := "res://outputs/theatre-baseline-headless.json"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	if not ok:
		failures.append(label)
		printerr("FAIL: "+label)
	return ok

func stats(values: Array) -> Dictionary:
	if values.is_empty(): return {"count":0}
	var ordered := values.duplicate()
	ordered.sort()
	return {"count":ordered.size(),"median_ms":ordered[ordered.size()/2],
		"p95_ms":ordered[mini(ordered.size()-1,ceili(ordered.size()*0.95)-1)]}

func make_world():
	var started := Time.get_ticks_usec()
	# Replace the scene script before instantiation: set_script afterwards would
	# orphan the Node-valued fields allocated by the original world's initializer.
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene_text := FileAccess.get_file_as_string(scene_path).replace("res://world/world.gd","res://tools/theatre_baseline_world.gd")
	var scene_file := FileAccess.open("res://outputs/theatre-baseline.tscn",FileAccess.WRITE)
	scene_file.store_string(scene_text)
	scene_file.close()
	var game = load("res://outputs/theatre-baseline.tscn").instantiate()
	game.forces = ProfileForces.new()
	game.fog.free()
	game.fog = ProfileFog.new()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	return {"game":game,"load_cpu_ms":(Time.get_ticks_usec()-started)/1000.0}

func lane() -> PackedVector2Array:
	# Verify terrain, not just route endpoints. Stay clear of the starting Center.
	for y in range(60,460,20):
		for x in range(80,800,20):
			var start := Vector2(x,y)
			var clear := true
			for i in 61:
				var at := start+Vector2(i,0)
				if World.terrain_at(at) != "Open" or not World.passable(at,"technical"):
					clear = false
			if clear: return PackedVector2Array([start,start+Vector2(60,0)])
	return PackedVector2Array()

func travel(game) -> void:
	var f = game.forces
	f._units.clear()
	f._enemies.clear()
	f._neutrals.clear()
	game.economy.stockpiles.fuel = 100000
	var points := lane()
	if not check(points.size() == 2,"Open 250 m reference lane exists"): return
	var results := []
	for red: bool in [false,true]:
		var id: String = f.add_enemy_product("technical",points[0]) if red else f.add_product("technical",points[0])
		var roster: Dictionary = f._enemies if red else f._units
		var unit: Dictionary = roster[id]
		var accepted: bool
		if red: accepted = f._assign_route(unit,points[1]) # Same router as structured red orders.
		else:
			game.selected_id = id
			game.selected_group.assign([id])
			accepted = game.order_to_point(points[1]) # Normal right-click/minimap entry point.
		if not check(accepted,"Reference move accepted"): return
		var route_length := 0.0
		var previous: Vector2 = points[0]
		for point: Vector2 in unit.route:
			route_length += previous.distance_to(point)
			previous = point
		check(absf(route_length-60.0)<0.001,"Reference route is straight")
		var ticks := 0
		var first_step := 0.0
		while unit.destination != null and ticks < 3600:
			game._physics_process(DT)
			ticks += 1
			if ticks == 1: first_step = points[0].distance_to(unit.position)*World.METRES_PER_UNIT/DT
		check(unit.destination == null and unit.position.distance_to(points[1])<0.001,"Technical arrives exactly")
		check(not f.fuel_empty and not f.red_fuel_empty and not unit.has("speed_cap") and float(unit.get("suppression",0))==0,"Unrestricted, fuelled movement")
		var metres := route_length*World.METRES_PER_UNIT
		var elapsed := ticks*DT
		check(absf(elapsed-metres/first_step)<=DT+0.001,"Arrival within one fixed tick of measured speed")
		results.append({"faction":"red" if red else "blue","start":str(points[0]),"end":str(points[1]),
			"distance_m":metres,"ticks":ticks,"arrival_sim_seconds":elapsed,"steady_mps":first_step,
			"distance_over_arrival_mps":metres/elapsed,"arrival_tolerance_seconds":DT,
			"unit_speed":unit.speed,"terrain_speed":unit.get("terrain_speed",{}),"move_scale":f.move_scale()})
		roster.erase(id)
	check(results.size()==2 and absf(results[0].steady_mps-results[1].steady_mps)<0.001,"Faction speed parity")
	report.travel = results
	print("TRAVEL: "+JSON.stringify(results))
	if results.size()==2:
		var d: float = 120.0*0.8*results[0].steady_mps
		report.proposed_dimensions = {"slowed_technical_mps":0.8*results[0].steady_mps,"north_south_m":d,
			"map_width_m":8030,"map_height_m":d+2400,"status":"Calculated proposal; slowdown and enlarged terrain are not implemented or verified"}

func populate_developed(game) -> void:
	var f = game.forces
	f._enemies.clear()
	for i in 80: f.add_product("technical" if i%2 else "infantry",Vector2(220+i%10*15,240+i/10*15))
	for i in 40: f.add_enemy_product("technical",Vector2(850+i%8*10,250+i/8*15))
	for i in 30: game.production_view.production.add_building("barracks",Vector2(190+i%10*22,410+i/10*22),true)
	f.set_world_buildings(game.production_view.production.buildings)
	for unit: Dictionary in f._units.values(): f._assign_route(unit,unit.position+Vector2(60,0))

func profile(game, developed: bool) -> Array:
	var f = game.forces
	game.economy.stockpiles.fuel = 100000
	game.economy.gold = 100000
	if developed:
		# Deterministic population stress fixture, not a balance playthrough.
		populate_developed(game)
	var results := []
	for view: String in ["close","map","away"]:
		game.focus = World.to_metres(Vector2(300,300) if view != "away" else Vector2(300,-300))
		game.altitude = 9000 if view == "map" else 500
		game._update_camera()
		game._sync_units(0)
		game.set_physics_process(true)
		game.set_process(true)
		for i in 10: await process_frame
		for key in game.samples: game.samples[key].clear()
		f.route_ms.clear()
		game.fog.sync_ms.clear()
		game.sampling = true
		f.sampling = true
		game.fog.sampling = true
		var frames := []
		var previous := Time.get_ticks_usec()
		for i in 60:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now-previous)/1000.0)
			previous = now
		game.sampling = false
		f.sampling = false
		game.fog.sampling = false
		game.set_physics_process(false)
		game.set_process(false)
		var row := {"fixture":"developed" if developed else "new_game","view":view,
			"units":f._units.size(),"enemies":f._enemies.size(),"buildings":game.production_view.production.buildings.size(),
			"frame_interval_ms":stats(frames),"physics_cpu_ms":stats(game.samples.physics_cpu_ms),
			"view_cpu_ms":stats(game.samples.view_cpu_ms),"fog_sync_cpu_ms":stats(game.fog.sync_ms),
			"route_request_cpu_ms":stats(f.route_ms),"static_memory_bytes":OS.get_static_memory_usage()}
		var wall_ms := 0.0
		for ms: float in frames: wall_ms += ms
		row.simulated_seconds_per_wall_second = game.samples.physics_cpu_ms.size()*DT/(wall_ms/1000.0)
		# Explicit route probes outside frame samples, so idle scenes still have routing evidence.
		f.sampling = true
		for i in 12:
			var probe: String = f.add_product("technical",Vector2(200,240))
			f.submit_move(probe,Vector2(300+i,260))
			f._units.erase(probe)
		f.sampling = false
		row.route_probe_cpu_ms = stats(f.route_ms)
		check(not game.samples.physics_cpu_ms.is_empty(),"Physics samples captured for "+view)
		results.append(row)
		print(JSON.stringify(row))
	return results

func run() -> void:
	seed(123456)
	Engine.max_fps = 60
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("output="): output = arg.trim_prefix("output=")
	Balance.load_workbook() # Scripted SceneTrees otherwise skip normal workbook startup.
	report = {"schema":1,"godot":Engine.get_version_info(),"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"cpu":OS.get_processor_name(),"viewport":str(root.size),"tick_seconds":DT,"seed":123456,
		"frame_cap":60,"vsync":"disabled","workbook_sha256":FileAccess.get_sha256(Balance.PATH),
		"loaded_technical":Data.PRODUCTS.technical.duplicate(true),"loaded_settings":Data.SETTINGS.duplicate(true),
		"limitations":["Current map only; candidate bounds/site duplication not yet prototyped",
			"Frame intervals are wall time, capped at 60; headless intervals are not rendered FPS",
			"Fog CPU sync excludes GPU compositing; static memory excludes GPU/process working set",
			"Developed fixture is population/routing stress, not a combat balance playthrough",
			"Scene load CPU time excludes first-frame shader warmup; 10 warmup and 60 sampled frames per view",
			"Views run sequentially; moving fixture evolves; physics catch-up is left at the engine default"]}
	var fixture = make_world()
	travel(fixture.game)
	fixture.game.free()
	current_scene = null
	await process_frame
	report.performance = []
	for developed: bool in [false,true]:
		seed(123456)
		fixture = make_world()
		var rows: Array = await profile(fixture.game,developed)
		for row in rows: row.load_cpu_ms = fixture.load_cpu_ms
		report.performance.append_array(rows)
		fixture.game.free()
		current_scene = null
		await process_frame
	report.failures = failures
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS: theatre travel and current-world baseline" if failures.is_empty() else "FAIL: baseline acceptance")
	quit(0 if failures.is_empty() else 1)
