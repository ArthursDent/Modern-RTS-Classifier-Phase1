extends SceneTree

# The per-pass spatial grid must choose exactly the target the full scan chooses, including ties,
# cell boundaries, negative coordinates and reaches that span several cells.
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func fake(id: String, at: Vector2) -> Dictionary:
	return {"id":id,"kind":"rifle","position":at,"hp":10.0,"max_hp":10.0}

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f = game.forces
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var mismatches := 0
	var searches := 0
	for round in 40:
		var pool := {}
		for i in rng.randi_range(5,60):
			# Snap some candidates to a coarse lattice so equal distances and cell edges occur.
			var at := Vector2(rng.randf_range(-300,900),rng.randf_range(-300,900))
			if i%3 == 0: at = (at/32.0).round()*32.0
			if i%7 == 0: at = Vector2(128*rng.randi_range(-2,6),128*rng.randi_range(-2,6))
			var id := "C%d" % i
			pool[id] = fake(id,at)
		var shooters: Array[Vector2] = []
		for i in 12:
			var at := Vector2(rng.randf_range(-300,900),rng.randf_range(-300,900))
			if i%2 == 0: at = (at/32.0).round()*32.0
			shooters.append(at)
		for at: Vector2 in shooters:
			var shooter := fake("S",at)
			for reach: float in [20.0,95.0,100.0,127.9,128.0,136.0,300.0,640.0,700.0]:
				f._clear_target_grids()
				var full: String = f._nearest(shooter,pool,reach).get("id","")
				f._use_target_grid(pool)
				var gridded: String = f._nearest(shooter,pool,reach).get("id","")
				f._clear_target_grids()
				searches += 1
				if full != gridded: mismatches += 1
	check(mismatches == 0,"Grid and full scan agree on %d searches (%d mismatches)" % [searches,mismatches])
	# Identity matching: a different roster is never answered from another roster's grid.
	var a := {"A":fake("A",Vector2(10,10))}
	var b := {"B":fake("B",Vector2(12,10))}
	f._use_target_grid(a)
	check(f._nearest(fake("S",Vector2(11,10)),b,50.0).get("id","") == "B","A roster without a grid falls back to the full scan")
	f._clear_target_grids()
	check(f._grids.is_empty() and f._grid_sources.is_empty(),"Grids are cleared after the pass")
	# Invalid positions disable the grid instead of failing.
	var bad := {"X":fake("X",Vector2(INF,0)),"Y":fake("Y",Vector2(5,5))}
	f._use_target_grid(bad)
	check(f._grids.is_empty(),"Non-finite positions leave the roster on the full scan")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0: print("PASS: target grid matches the full scan on %d randomized searches, identity matching and cleanup" % searches)
	quit(0 if failures == 0 else 1)
