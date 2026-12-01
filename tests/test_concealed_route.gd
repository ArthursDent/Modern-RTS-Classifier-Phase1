extends SceneTree

const Covered = preload("res://campaign/commander/concealed_route.gd")
const World = preload("res://shared/world.gd")
const Map = preload("res://shared/two_site_map.gd")
const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"balanced","blue":"balanced","red_difficulty":"hard","blue_difficulty":"hard"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.sim_only = true
	var chosen := {}
	# Use the actual approved woodland geometry; no fabricated concealment or terrain.
	var polygons: Array = Map.definition().placement.map_edit_20261127.woods_m+Map.definition().placement.map_edit_20261126.woods_m
	for polygon: Array in polygons:
		var centre := Vector2.ZERO
		var low := Vector2.INF
		var high := -Vector2.INF
		for raw: Array in polygon: centre += Map.point(raw)
		for raw: Array in polygon:
			low = low.min(Map.point(raw))
			high = high.max(Map.point(raw))
		centre /= polygon.size()
		for edge: float in [low.y-20.0,high.y+20.0,low.y+10.0,high.y-10.0]:
			var from := Vector2(low.x-30.0,edge)
			var goal := Vector2(high.x+30.0,edge)
			if not World.BOUNDS.has_point(from) or not World.BOUNDS.has_point(goal) or not World.passable(from,"rifle") or not World.passable(goal,"rifle"): continue
			var path := Covered.route(from,goal,game.forces.field)
			if path.is_empty(): continue
			var ordinary := PackedVector2Array([from])
			ordinary.append_array(World.route(from,goal,"rifle",game.forces.field))
			chosen = {"from":from,"goal":goal,"path":path,"ordinary":ordinary}
			break
		if not chosen.is_empty(): break
	check(not chosen.is_empty(),"Actual map offers a useful concealed infantry detour")
	if not chosen.is_empty():
		var covered := Covered.metrics(chosen.path)
		var direct := Covered.metrics(chosen.ordinary)
		check(covered.exposed < direct.exposed*0.9 and covered.hidden > direct.hidden+20.0,"Concealed route materially reduces exposed travel")
		check(covered.length <= direct.length*1.5+40.0,"Concealed route limits detour length")
		var unit: Dictionary = game.forces._units.values().filter(func(u): return u.get("variant","") == "infantry")[0]
		unit.position = chosen.from
		var seen: Dictionary = game.commander.blue_observation()
		seen.waypoints["wood-test"] = chosen.goal
		var record: Dictionary = game.commander.blue_orders.execute({"type":"attack_objective","units":[unit.id],"target":"wood-test","route":"woods"},seen,game.forces,0.0)
		check(record.status == "accepted","Shared normal Orders accepts the woods route")
		var traversed := false
		var concealed := false
		for tick in 2400:
			game.forces.step(0.05)
			if not Covered.sheltered(unit.position): continue
			traversed = true
			for i in 8:
				var outside: Vector2 = unit.position+Vector2.from_angle(TAU*i/8.0)*70.0
				if World.BOUNDS.has_point(outside) and World.terrain_at(outside) != "Woods" and game.forces._woods_blocks_ground_sight(outside,unit):
					concealed = true
					break
			if concealed: break
		check(traversed and concealed,"Moving infantry actually enters woods hidden by existing ground-sight rules")
		print("COVERED ROUTE ",covered," ordinary=",direct)
	check(Covered.route(Vector2(500,500),Vector2(510,500),game.forces.field).is_empty(),"Short movement uses ordinary route")
	game.queue_free()
	await process_frame
	print("PASS test_concealed_route" if failures == 0 else "FAILED test_concealed_route: %d" % failures)
	quit(0 if failures == 0 else 1)
