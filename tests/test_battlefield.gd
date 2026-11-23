extends SceneTree

const Battlefield := preload("res://campaign/battlefield.gd")
var failures := 0


func _initialize() -> void:
	terrain_checks()
	placement_checks()
	routing_checks()
	if failures == 0:
		print("PASS: terrain factors, construction grid, wall routing and corner clearance")
	quit(1 if failures else 0)


func check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", reason)


func terrain_checks() -> void:
	var on_road: Vector2 = Battlefield.ROAD[2]
	var in_woods: Vector2 = Battlefield.GROVES[1]
	var in_open := Vector2(400, 400)
	check(Battlefield.terrain_at(on_road) == "Road", "road is aligned with map centerline")
	check(Battlefield.terrain_at(in_woods) == "Woods", "grove has woodland speed")
	check(Battlefield.terrain_at(in_open) == "Open", "open ground classification")
	for kind in ["rifle", "technical"]:
		check(Battlefield.speed_factor(on_road, kind) > 1.0, "road accelerates " + kind)
		check(Battlefield.speed_factor(in_open, kind) == 1.0, "open baseline for " + kind)
		check(Battlefield.speed_factor(in_woods, kind) < 1.0, "woods slow " + kind)
	check(Battlefield.speed_factor(in_woods, "technical") < Battlefield.speed_factor(in_woods, "rifle"),
		"technicals suffer larger woodland penalty")


func placement_checks() -> void:
	var field := Battlefield.new()
	check(field.place("wall", Vector2.ZERO), "wall accepted at map origin")
	check(not field.place("wall", Vector2(0.5, 0.5)), "occupied 5 m piece rejected")
	check(field.place("bunker", Vector2(20, 0)), "neighboring cell accepted")
	check(field.place("minefield", Vector2(959, 539)), "last cell accepted")
	for point in [Vector2(-0.1, 0), Vector2(960, 0), Vector2(0, 540), Vector2(INF, 2)]:
		check(not field.place("wall", point), "invalid location rejected " + str(point))
	check(not field.place("unknown", Vector2(40, 40)), "invalid structure rejected")
	check(field.structures.size() == 3, "rejected placements preserve map")


func routing_checks() -> void:
	var field := Battlefield.new()
	var a := Vector2(17, 47)
	var b := Vector2(102, 55)
	check(field.route(a, b) == PackedVector2Array([b]), "free path is direct")
	field.place("wall", Vector2(50, 50))
	check(not field.clear_segment(a, b), "wall blocks direct LOS")
	var detour := field.route(a, b)
	check(detour.size() > 1 and detour[-1] == b, "detour ends at exact target")
	var last := a
	for waypoint in detour:
		check(field.clear_segment(last, waypoint), "detour segments clear wall")
		last = waypoint
	check(field.route(a, Vector2(50, 50)).is_empty(), "target inside wall rejected")
	check(field.route(a, Vector2(-1, 0)).is_empty(), "out-of-bounds target rejected")

	# Two 5 m pieces touching at a corner leave no pinhole: the way across goes round them.
	var pinhole := Battlefield.new()
	pinhole.place("wall", Vector2(50.6, 50.6))
	pinhole.place("wall", Vector2(51.8, 51.8))
	var squeeze_from := Vector2(50.6, 51.8)
	var squeeze_to := Vector2(51.8, 50.6)
	var round_trip := pinhole.route(squeeze_from, squeeze_to)
	check(round_trip.size() > 1 and round_trip[-1] == squeeze_to, "diagonal pinhole is impassable: %s" % [round_trip])
	var last_leg := squeeze_from
	for waypoint in round_trip:
		check(pinhole.clear_segment(last_leg, waypoint), "pinhole detour legs are clear")
		last_leg = waypoint
	# A closed ring of pieces keeps its inside unreachable.
	var ring := Battlefield.new()
	for i in 12:
		for point in [Vector2(50, 50)+Vector2(i, 0)*Battlefield.FINE, Vector2(50, 50)+Vector2(i, 11)*Battlefield.FINE, Vector2(50, 50)+Vector2(0, i)*Battlefield.FINE, Vector2(50, 50)+Vector2(11, i)*Battlefield.FINE]:
			ring.place("wall", point)
	check(ring.route(Vector2(56, 56), Vector2(90, 90)).is_empty(), "a ring of wall pieces seals its inside")
	check(not ring.route(Vector2(45, 45), Vector2(90, 90)).is_empty(), "outside the ring stays open")
	var open := Battlefield.new()
	open.place("bunker", Vector2(50, 50))
	open.place("minefield", Vector2(70, 50))
	check(open.route(a, b) == PackedVector2Array([b]), "bunkers and minefields can be entered")
