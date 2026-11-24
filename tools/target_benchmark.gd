extends SceneTree

# Performance-budget benchmark (planning/M1.md): 150 units in one on-screen fight plus 60 buildings.
# 75 blue Infantry/Technicals advance into 75 red garrisons beside 60 Barracks; camera at 420 m, fog off.
#
#   Rendered fps (real loop; needs a window):
#     godot --path . --script res://tools/target_benchmark.gd
#   Split of the physics tick and the view sync (headless is fine):
#     godot --headless --path . --script res://tools/target_benchmark.gd -- split
#   Add `fog` after `--` to keep fog of war on.
#
# Prints a summary and writes res://outputs/target-benchmark-<mode>.json (outputs/ is ignored by git).
const Forces = preload("res://campaign/forces.gd")
const World = preload("res://shared/world.gd")
const BENCH_WORLD := "res://tools/target_benchmark_world.gd"
var game
var out := {}

func _initialize() -> void:
	call_deferred("_run")

func open_point(near: Vector2) -> Vector2:
	for r in range(0,200,4):
		for a in 16:
			var at := near+Vector2.RIGHT.rotated(a*TAU/16)*r
			if World.passable(at,"rifle"): return at
	return Vector2.INF

func frames(seconds: float) -> float:
	var start := Time.get_ticks_msec()
	var n := 0
	while (Time.get_ticks_msec()-start) < seconds*1000.0:
		await process_frame
		n += 1
	return snappedf(n/((Time.get_ticks_msec()-start)/1000.0),0.1)

func ms(total_us: float, count: int) -> float:
	return snappedf(total_us/1000.0/maxi(count,1),0.01)

func physics_ms(count: int) -> float:
	var start := Time.get_ticks_usec()
	for i in count: game._physics_process(1.0/60.0)
	return ms(Time.get_ticks_usec()-start,count)

func timed(label: String, call: Callable, table: Dictionary, count := 30) -> void:
	var start := Time.get_ticks_usec()
	for i in count: call.call()
	table[label] = ms(Time.get_ticks_usec()-start,count)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := "split" if args.has("split") else "render"
	# The main scene with the counting world script in place of world.gd.
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var text := FileAccess.get_file_as_string(scene_path).replace("res://world/world.gd",BENCH_WORLD)
	var scene_file := FileAccess.open("user://target_benchmark_world.tscn",FileAccess.WRITE)
	scene_file.store_string(text)
	scene_file.close()
	game = load("user://target_benchmark_world.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var f: Forces = game.forces
	f._enemies.clear()
	game.set_fog(args.has("fog"))
	var base := open_point(Vector2(300,330))
	var squads := []
	for i in 75: squads.append(f.add_product("infantry" if i%3 else "technical",open_point(base+Vector2(-160+(i%15)*10,-110+(i/15)*12))))
	for i in 75: f.add_garrison("B%d" % i,open_point(base+Vector2(60+(i%15)*10,-110+(i/15)*12)),1.0e9)
	for i in 60: game.production_view.production.add_building("barracks",open_point(base+Vector2(-200+(i%12)*24,60+(i/12)*24)),true)
	f.set_world_buildings(game.production_view.production.buildings)
	for id in squads:
		f._units[id].hp = 1.0e9
		f._units[id].max_hp = 1.0e9
		f.submit_move(id,base+Vector2(50,-80))
	game.focus = World.to_metres(base)
	# 300 direct ticks (each with a view sync) bring the fight into contact, as in the earlier fps scripts.
	out["setup_ms_per_tick_with_sync"] = physics_ms(300)
	game.altitude = 420.0
	game._update_camera()
	out["mode"] = mode
	out["fog"] = args.has("fog")
	out["units"] = f._units.size()+f._enemies.size()
	out["buildings"] = game.production_view.production.buildings.size()
	if mode == "split":
		await split()
	else:
		await rendered()
	print(JSON.stringify(out,"  "))
	var file := FileAccess.open("res://outputs/target-benchmark-%s.json" % mode,FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(out,"\t"))
		file.close()
	quit(0)

# Real loop: frames per second, physics and view-sync time per frame, renderer counters.
func rendered() -> void:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	await frames(2.0)
	await frames(5.0)
	out["cpu_render_ms"] = snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vp),0.1)
	out["gpu_render_ms"] = snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp),0.1)
	out["draw_calls"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	await frames(1.0)
	game.t_sync = 0; game.t_phys = 0; game.n_sync = 0; game.n_phys = 0; game.n_frames = 0
	await frames(6.0)
	var n: int = game.n_frames
	out["fps"] = snappedf(n/6.0,0.1)
	out["ticks_per_frame"] = snappedf(float(game.n_phys)/n,0.01)
	out["physics_ms_per_tick"] = ms(game.t_phys,game.n_phys)
	out["physics_ms_per_frame"] = ms(game.t_phys,n)
	out["sync_ms_per_frame"] = ms(game.t_sync,n)

# Headless split. The tick is measured inside a physics frame so the view sync stays deferred, as in play.
func split() -> void:
	game.set_physics_process(false)
	await physics_frame
	# Ticks only (the sync is deferred because Engine.is_in_physics_frame() is true here).
	var samples: Array[int] = []
	var syncs_before: int = game.n_sync
	for i in 60:
		var start := Time.get_ticks_usec()
		game._physics_process(1.0/60.0)
		samples.append(Time.get_ticks_usec()-start)
	out["syncs_inside_ticks"] = game.n_sync-syncs_before # 0: the ticks exclude the view sync.
	samples.sort()
	out["tick_ms_median"] = ms(samples[30],1)
	out["tick_ms_p95"] = ms(samples[57],1)
	# The view sync as play runs it: 30 Hz with the HUD/oil panels due every third sync.
	await process_frame
	game.parts.clear()
	game.profiling = true
	var syncs := 30
	for i in syncs: game._sync_units(1.0/30.0)
	game.profiling = false
	var parts := {}
	for key: String in game.parts: parts[key] = ms(game.parts[key],syncs)
	# Child-node syncs, one call each (outside a sync, so revealers() is not shared here).
	var single := {}
	timed("ew_view.sync",func(): game.ew_view.sync(),single)
	timed("forces.snapshot_for blue",func(): game.forces.snapshot_for("blue"),single)
	timed("production_view.sync",func(): game.production_view.sync(1.0/30.0),single)
	if game.range_rings != null: timed("range_rings.sync",func(): game.range_rings.sync(game.ranges_held),single)
	timed("oil_view.sync (10 Hz)",func(): game.oil_view.sync(),single)
	timed("fog.sync",func(): game.fog.sync(game.revealers()),single)
	timed("projectiles.update",func(): game.projectiles.update(game.forces.shots,func(shot): return game._shot_on_screen(shot),
		func(point: Vector2, lift: float): return game.ground(point,lift),game.camera,1.0/30.0),single)
	if game.battlefield_feedback != null: timed("battlefield_feedback.sync",func(): game.battlefield_feedback.sync(),single)
	out["sync_parts_ms_per_sync"] = parts
	out["single_calls_ms"] = single
	out["shots"] = game.forces.shots.size()
	out["blue_views"] = game.unit_nodes.size()
