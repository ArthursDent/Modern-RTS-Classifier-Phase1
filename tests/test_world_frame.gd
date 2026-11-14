extends SceneTree

# Merge stage 1: one shared theatre frame for every produced unit.
const World = preload("res://shared/world.gd")
const Atlas = preload("res://shared/campaign_atlas.gd")
const Forces = preload("res://campaign/forces.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	# Scale: 960 map units span 4 km, so the theatre is 4.0 x 6.75 km.
	check(is_equal_approx(World.to_metres(World.BOUNDS.size).x,4000.0) and is_equal_approx(World.to_metres(World.BOUNDS.size).y,6750.0),"Theatre is 4.0 x 6.75 km")
	# Central local coordinates are the theatre origin, so outpost positions are unchanged.
	for point: Vector2 in Forces.ASSEMBLY_POINTS+[Forces.RAID_GOAL,Vector2(588,195)]:
		check(World.to_theatre("central",point) == point,"Central local %s is unchanged in the theatre" % point)
	check(World.to_metres(Vector2(588,195)).is_equal_approx(Vector2(2450,812.5)),"Stonecross sits at 2450 m, 812.5 m")
	# Every town round-trips through locate() into its own district.
	var towns := {"north":Atlas.towns("north"),"south":Atlas.towns("south")}
	for district: String in towns:
		for town: Dictionary in towns[district]:
			var at := World.to_theatre(district,town.pos)
			var back := World.locate(at)
			check(back.get("district") == district and back.local.is_equal_approx(town.pos),"%s round-trips in %s" % [town.name,district])
			check(World.from_metres(World.to_metres(at)).is_equal_approx(at),"%s round-trips through metres" % town.name)
			check(World.terrain_at(at) == Atlas.terrain_at(district,town.pos),"%s terrain agrees with the atlas" % town.name)
	# Seams: north's bottom edge and central's top edge are adjacent, with no gap or overlap.
	check(World.locate(Vector2(120,-0.001)).district == "north" and World.locate(Vector2(120,0)).district == "central","North/central seam at y = 0")
	check(World.locate(Vector2(120,539.999)).district == "central" and World.locate(Vector2(120,540)).district == "south","Central/south seam at y = 540")
	check(World.locate(Vector2(120,-540)).district == "north" and World.locate(Vector2(120,1080)).is_empty(),"Theatre ends at both outer edges")
	check(World.to_metres(World.to_theatre("north",World.BOTTOM_EDGE)).distance_to(World.to_metres(World.to_theatre("central",World.TOP_EDGE))) < 0.01,"Corridor edges meet within 1 cm")
	# Godot 4.7 point-in-polygon false positive that once stalled a technical.
	check(World.terrain_at(Vector2(160.0552,59.41194)) == "Open" and World.speed_factor(Vector2(160.0552,59.41194),"technical") == 1.0,"Distant polygon false positive is rejected")
	# Routes cross seams in one continuous theatre path.
	var cairn := World.to_theatre("north",Atlas.CAIRN_PASS)
	var reedwater := World.to_theatre("south",Atlas.towns("south")[1].pos)
	for kind in ["rifle","technical"]:
		for target: Vector2 in [cairn,reedwater]:
			var path := World.route(Vector2(291,302),target,kind)
			check(not path.is_empty() and path[path.size()-1].is_equal_approx(target),"%s routes from the outpost to %s" % [kind,World.locate(target).district])
			for point: Vector2 in path:
				check(World.passable(point,kind),"%s route point %s is passable" % [kind,point])
	# Produced units move through the shared frame across districts.
	var forces := Forces.new()
	forces.theatre = true
	var id := forces.add_unit("technical",Vector2(291,302))
	check(id != "","Technical produced at the outpost")
	check(forces.submit_move(id,cairn),"Theatre forces accept an order into the north district")
	check(not forces.submit_move(id,Vector2(100,2000)),"Orders outside the theatre are refused")
	check(forces.submit_move(id,cairn),"Order restored")
	for i in 600:
		forces.step(0.5)
	var unit: Dictionary = forces._units[id]
	check(unit.position.distance_to(cairn) < 0.5 and unit.destination == null,"Technical arrives at Cairn Pass: %s" % unit.position)
	check(World.locate(unit.position).district == "north","Arrival is in the north district")
	var local := Forces.new()
	check(not local.submit_move(local.add_unit("rifle",Vector2(196,257)),cairn),"Encounter-mode forces keep their single-district bounds")
	if failures == 0:
		print("PASS: shared theatre frame, metres, seams, cross-district routes and produced-unit movement")
	quit(1 if failures else 0)
