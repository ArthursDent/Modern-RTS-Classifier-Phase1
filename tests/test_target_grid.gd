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

# _building_blocks before the bounding-box skip, kept here as the reference.
static func reference_blocks(f, from: Vector2, to: Vector2, subject: String) -> bool:
	for id: String in f._world_buildings:
		if id == subject:
			continue
		var rect: Rect2 = f._footprint(f._world_buildings[id])
		if rect.has_point(from) or rect.has_point(to):
			continue
		var corners := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(from,to,corners[i],corners[(i+1)%4]) != null:
				return true
	return false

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
	# Blocked nearer targets: the grid checks candidates nearest first and stops at the first it may engage,
	# so it must still match the full scan when smoke, buildings, unengageable drones or unseen special
	# forces block the closest ones.
	var saved_buildings: Dictionary = f._world_buildings
	var saved_theatre: bool = f.theatre
	f.theatre = true
	var blocked_mismatches := 0
	var blocked_searches := 0
	var nearest_blocked := 0
	for round in 30:
		var buildings := {}
		for i in 8:
			buildings["W%d" % i] = {"id":"W%d" % i,"kind":"barracks","position":Vector2(rng.randf_range(0,600),rng.randf_range(0,600)),"hp":100.0}
		f._world_buildings = buildings
		f.shell_effects.clear()
		for i in 3:
			f.shell_effects.append({"type":"smoke","position":Vector2(rng.randf_range(0,600),rng.randf_range(0,600)),"radius":rng.randf_range(10,40)})
		var pool := {}
		for i in 50:
			var id := "C%d" % i
			pool[id] = fake(id,Vector2(rng.randf_range(0,600),rng.randf_range(0,600)))
			if i%9 == 0: pool[id].kind = "large_drone"
			if i%11 == 0: pool[id]["special_forces"] = true
		for s in 10:
			var shooter := fake("S",Vector2(rng.randf_range(0,600),rng.randf_range(0,600)))
			shooter["sight"] = 150.0
			for reach: float in [60.0,128.0,250.0,640.0]:
				f._clear_target_grids()
				var full: String = f._nearest(shooter,pool,reach).get("id","")
				f._use_target_grid(pool)
				var gridded: String = f._nearest(shooter,pool,reach).get("id","")
				f._clear_target_grids()
				blocked_searches += 1
				if full != gridded: blocked_mismatches += 1
				# Count searches whose closest in-reach candidate was refused, so the case is really exercised.
				var closest := {}
				for other: Dictionary in pool.values():
					var d: float = shooter.position.distance_squared_to(other.position)
					if d <= reach*reach and (closest.is_empty() or d < shooter.position.distance_squared_to(closest.position)): closest = other
				if not closest.is_empty() and full != closest.id: nearest_blocked += 1
	# _building_blocks skips footprints clear of the segment's bounding box; it must answer as the full check.
	var block_mismatches := 0
	var pass_mismatches := 0
	var blocks := 0
	for round in 40:
		var buildings := {}
		for i in 10:
			var at := Vector2(rng.randf_range(0,400),rng.randf_range(0,400))
			if i%3 == 0: at = (at/16.0).round()*16.0
			buildings["W%d" % i] = {"id":"W%d" % i,"kind":["barracks","refinery","oil_well","hq"][i%4],"position":at,"hp":100.0}
		f._world_buildings = buildings
		for s in 60:
			var from := Vector2(rng.randf_range(-50,450),rng.randf_range(-50,450))
			var to := Vector2(rng.randf_range(-50,450),rng.randf_range(-50,450))
			if s%4 == 0: to = Vector2(from.x,to.y) # Axis-aligned segments graze footprint edges.
			if s%5 == 0: to = from # A point.
			if s%6 == 0:
				# Ending exactly on a footprint corner or edge.
				var rect: Rect2 = f._footprint(buildings["W%d" % (s%10)])
				to = [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.get_center().y)][s%4]
			var subject: String = "W%d" % rng.randi_range(0,12)
			var got: bool = f._building_blocks(from,to,subject)
			if got: blocks += 1
			if got != reference_blocks(f,from,to,subject): block_mismatches += 1
			# Inside a pass the footprints come from the per-pass list; the answer must not change.
			f._begin_pass_footprints()
			var in_pass: bool = f._building_blocks(from,to,subject)
			f._end_pass_footprints()
			if in_pass != got: pass_mismatches += 1
	check(block_mismatches == 0,"Building blocking matches the full footprint check on 2400 segments (%d mismatches)" % block_mismatches)
	check(blocks > 300,"Buildings block %d of the segments" % blocks)
	check(pass_mismatches == 0,"Per-pass footprints give the same answer on 2400 segments (%d mismatches)" % pass_mismatches)
	check(not f._pass_footprints_ready and f._pass_footprints.is_empty(),"Per-pass footprints are cleared after the pass")
	f.shell_effects.clear()
	f._world_buildings = saved_buildings
	f.theatre = saved_theatre
	check(blocked_mismatches == 0,"Grid and full scan agree with blockers on %d searches (%d mismatches)" % [blocked_searches,blocked_mismatches])
	check(nearest_blocked > 100,"The closest candidate was blocked in %d searches" % nearest_blocked)
	searches += blocked_searches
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
