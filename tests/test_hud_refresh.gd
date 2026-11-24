extends SceneTree

# The HUD refresh reads the live roster instead of deep snapshots, and the unit visual radius
# is cached per kind and member count. Hover/click picking, the radius and the status unit count
# must match the former snapshot-based code, and picking must leave the roster untouched.
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

# The radius before the cache, kept here as the reference.
func reference_radius(unit: Dictionary) -> float:
	if unit.get("structure",false):
		return 9.0
	var radius := 7.0
	var kind: String = "heavy" if unit.kind == "armored_car" else unit.kind
	var count: int = unit.get("members",game.MEMBERS.get(unit.kind,1))
	for i in count:
		var offset: Vector2 = Vector2.ZERO if count == 1 else game._offset(kind,i)
		radius = maxf(radius,offset.length()+6.0)
	return radius*game.UNIT_VISUAL_SCALE

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f = game.forces
	var base := Vector2(240,280)
	var ids: Array[String] = []
	for entry: Array in [["rifle",Vector2(0,0)],["technical",Vector2(12,4)],["armored_car",Vector2(-10,10)],
			["large_drone",Vector2(20,-8)],["mortar",Vector2(-16,-6)],["rifle",Vector2(30,12)],["technical",Vector2(-24,20)]]:
		var id: String = f.add_unit(entry[0],base+entry[1])
		check(id != "","spawned a %s" % entry[0])
		if id != "": ids.append(id)
	# Same kinds, fewer members, so their own cache entries (one vehicle left changes the radius).
	f._units[ids[5]]["members"] = 3
	f._units[ids[6]]["members"] = 1
	game.focus = World.to_metres(base+Vector2(8,0))
	game.altitude = 300.0
	game._update_camera()
	game._sync_units(0.0)

	for round in 2: # second round answers from the cache
		for id in ids:
			var unit: Dictionary = f._units[id]
			check(is_equal_approx(game._unit_visual_radius(unit),reference_radius(unit)),
				"round %d: %s radius %.3f (want %.3f)" % [round,id,game._unit_visual_radius(unit),reference_radius(unit)])
	check(not is_equal_approx(game._unit_visual_radius(f._units[ids[1]]),game._unit_visual_radius(f._units[ids[6]])),
		"a one-vehicle technical has its own radius, not the full one")

	# Picking at every unit centre, around it and at empty ground matches the snapshot-based pick.
	var before := var_to_str(f._units)
	var points: Array[Vector2] = [game.screen_position(base+Vector2(0,-150)),Vector2(4,4)]
	for id in ids:
		var at: Vector2 = f._units[id].position
		points.append(game.screen_position(at))
		points.append(game.camera.unproject_position(game.ground(at,game.DRONE_HEIGHT)))
		for nudge: Vector2 in [Vector2(14,0),Vector2(0,-22),Vector2(-30,9)]:
			points.append(game.screen_position(at)+nudge)
	var hits := 0
	for point in points:
		var got: String = game.pick_unit(point)
		var want: String = game._pick(point,f.snapshot_for("blue"))
		check(got == want,"pick at %s: %s (want %s)" % [point,got,want])
		if got != "": hits += 1
	check(hits >= ids.size(),"picking finds units (%d hits)" % hits)
	check(game.pick_unit(points[0]) == "","empty ground picks nothing")
	check(var_to_str(f._units) == before,"picking does not change the roster")

	# Hover and the status line through the normal refresh.
	game.hover_probe = game.screen_position(f._units[ids[1]].position)
	game._refresh()
	check(game.hover_id == ids[1],"hover over %s shows it (got %s)" % [ids[1],game.hover_id])
	game.hover_probe = points[0]
	game._refresh()
	check(game.hover_id == "","hover over empty ground shows nothing")
	check(game.status.text.contains("|  %d units" % f.snapshot_for("blue").size()),"status counts %d units: %s" % [f.snapshot_for("blue").size(),game.status.text])
	check(var_to_str(f._units) == before,"the refresh does not change the roster")

	print("PASS: HUD refresh" if failures == 0 else "HUD refresh: %d failures" % failures)
	quit(failures)
