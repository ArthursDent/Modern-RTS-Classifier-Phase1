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
	check(not field.place("bunker", Vector2(19.9, 19.9)), "occupied cell rejected")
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

	var trapped := Battlefield.new()
	trapped.place("wall", Vector2(20, 0))
	trapped.place("wall", Vector2(0, 20))
	check(trapped.route(Vector2(10, 10), Vector2(30, 30)).is_empty(), "diagonal pinhole is impassable")
	var open := Battlefield.new()
	open.place("bunker", Vector2(50, 50))
	open.place("minefield", Vector2(70, 50))
	check(open.route(a, b) == PackedVector2Array([b]), "bunkers and minefields can be entered")
