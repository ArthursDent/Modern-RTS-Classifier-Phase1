extends "res://tools/theatre_baseline.gd"

const PhysicsForces = preload("res://tools/theatre_physics_forces.gd")
const Save = preload("res://world/world_save.gd")

func run() -> void:
	Balance.load_workbook()
	var phases := []
	var reference := {}
	var contacts_reference := {}
	var comparison := "compare_bunker" in OS.get_cmdline_user_args()
	var target_comparison := "compare_target" in OS.get_cmdline_user_args()
	var sight_comparison := "compare_sight" in OS.get_cmdline_user_args()
	var observer_comparison := "compare_observers" in OS.get_cmdline_user_args()
	var building_comparison := "compare_buildings" in OS.get_cmdline_user_args()
	var output_path := "res://outputs/theatre-physics-profile.json"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("output="): output_path = arg.trim_prefix("output=")
	var configurations := []
	for mode: String in ["off","coarse","fine","coarse","off"]:
		configurations.append({"mode":mode,"legacy":false})
	if comparison or target_comparison or sight_comparison or observer_comparison or building_comparison:
		configurations = [{"mode":"off","legacy":true},{"mode":"off","legacy":false},
			{"mode":"coarse","legacy":false},{"mode":"off","legacy":false},{"mode":"off","legacy":true}]
	# Fresh main-scene fixture per phase, identical ticks and RNG; alternating
	# controls expose instrumentation overhead and warm-cache/order effects.
	for configuration: Dictionary in configurations:
		var mode: String = configuration.mode
		seed(123456)
		var fixture = make_world()
		var game = fixture.game
		var f := PhysicsForces.new()
		f.legacy_bunker_check = configuration.legacy and comparison
		f.legacy_target_search = configuration.legacy and target_comparison
		f.legacy_sight_lookup = configuration.legacy and sight_comparison
		f.legacy_observer_scan = configuration.legacy and observer_comparison
		f.legacy_building_sight = configuration.legacy and building_comparison
		# Swap before population, preserving normal new-game state via in-memory snapshot.
		var initial := Save.snapshot(game)
		game.forces = f
		f.theatre = true
		f.set_drone_economy(game.economy)
		check(Save.restore(game,initial)=="","New-game state restored to timing subclass")
		game.set_physics_process(false)
		game.set_process(false)
		f.combat_rng.seed = 123456
		game.economy.stockpiles.fuel = 100000
		game.economy.gold = 100000
		populate_developed(game)
		game.focus = World.to_metres(Vector2(300,300))
		game.altitude = 500
		game._update_camera()
		for i in 10: game._physics_process(DT)
		for key in game.samples: game.samples[key].clear()
		game.sampling = true
		f.profile_level = mode
		var physics_only := []
		var full_tick := []
		for i in 60:
			var before: int = game.samples.view_cpu_ms.size()
			var started := Time.get_ticks_usec()
			game._physics_process(DT)
			game._process(DT) # Flush deferred views when called inside an engine physics frame.
			var elapsed_ms := (Time.get_ticks_usec()-started)/1000.0
			var view_ms := 0.0
			for j in range(before,game.samples.view_cpu_ms.size()): view_ms += game.samples.view_cpu_ms[j]
			full_tick.append(elapsed_ms)
			physics_only.append(elapsed_ms-view_ms)
		game.sampling = false
		f.profile_level = "off"
		var stages := {}
		for key: String in f.totals_us:
			stages[key] = {"mean_ms_per_tick":f.totals_us[key]/60000.0,"calls_per_tick":f.calls[key]/60.0}
		var state := Save.snapshot(game)
		if reference.is_empty(): reference = state
		else:
			var differing := []
			for key in state:
				if state[key] != reference.get(key): differing.append(key)
			check(differing.is_empty(),"Identical complete save state after %s phase; differing: %s" % [mode,str(differing)])
		var contacts := {"visible":f._visible.duplicate(true),"buildings":f._visible_buildings.duplicate(true)}
		if contacts_reference.is_empty(): contacts_reference = contacts
		else: check(contacts==contacts_reference,"Identical live contacts across phases")
		check(f._units.size()==82 and f._enemies.size()==40 and game.production_view.production.buildings.size()==31,"Developed fixture population retained")
		if mode != "off": check(f.calls.get("step",0)==60,"Exactly 60 profiled normal-world forces steps")
		check(game.samples.view_cpu_ms.size()>=60,"Views flushed for each fixed tick")
		var row := {"mode":mode,"bunker_check":"legacy" if configuration.legacy else "direct","physics_excluding_direct_view_ms":stats(physics_only),
			"full_world_tick_ms":stats(full_tick),"view_cpu_ms":stats(game.samples.view_cpu_ms),
			"inclusive_stages":stages}
		row.bunker_check = "legacy" if f.legacy_bunker_check else "direct"
		row.target_search = "legacy" if f.legacy_target_search else "range_first"
		row.sight_lookup = "legacy" if f.legacy_sight_lookup else "conditional"
		row.observer_scan = "legacy" if f.legacy_observer_scan else "shortlist"
		row.building_sight_setup = "per_target" if f.legacy_building_sight else "per_refresh"
		# Count exact sight work outside the CPU sample window, without a simulation tick.
		var calls_before: int = f.calls.get("_can_see",0)
		f.profile_level = "fine"
		f._update_observations()
		f.profile_level = "off"
		row.sight_queries_per_refresh = int(f.calls.get("_can_see",0))-calls_before
		row.prepared_building_sensor_count = 0 if (f.legacy_building_sight or f.legacy_observer_scan) else f._building_sensors().size()
		check(Save.snapshot(game)==state,"Untimed visibility probe leaves saved state unchanged")
		phases.append(row)
		print(JSON.stringify(row))
		game.free()
		current_scene = null
		await process_frame
	var result := {"schema":1,"godot":Engine.get_version_info(),"cpu":OS.get_processor_name(),
		"display":DisplayServer.get_name(),"workbook_sha256":FileAccess.get_sha256(Balance.PATH),
		"ticks_per_phase":60,"warmup_ticks":10,"dt":DT,"phases":phases,"failures":failures,
		"method":"Fixed-tick full-world calls; deferred view runs directly and is subtracted; inclusive timers overlap; controls bracket profiled phases; complete save snapshots must match"}
	var file := FileAccess.open(output_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"  "))
	print("PASS: theatre physics profile and state parity" if failures.is_empty() else "FAIL: physics profile acceptance")
	quit(0 if failures.is_empty() else 1)
