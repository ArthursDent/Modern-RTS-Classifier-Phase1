extends SceneTree

const Forces := preload("res://campaign/forces.gd")
const Sector := preload("res://shared/sector.gd")

var failures := 0


func check(passes: bool, description: String) -> void:
	if not passes:
		failures += 1
		printerr("FAIL: ", description)


func _initialize() -> void:
	var forces := Forces.new()
	check(forces.snapshot_for(Sector.PLAYER).is_empty(), "new ground roster is empty")
	for invalid_position in [Vector2(-1, 30), Vector2(NAN, 20), Sector.WORLD_SIZE]:
		check(forces.add_unit("rifle", invalid_position).is_empty(), "invalid spawn rejected")
	check(forces.add_unit("invalid", Vector2.ZERO).is_empty(), "unknown unit rejected")
	var rifle := forces.add_unit("rifle", Vector2(10, 10))
	var truck := forces.add_unit("technical", Vector2(10, 20))
	var reinforcement := forces.add_unit("rifle", Vector2(10, 30))
	check(not rifle.is_empty() and not truck.is_empty() and not reinforcement.is_empty(), "valid spawns")
	check(rifle != reinforcement and rifle != truck and reinforcement != truck, "unique unit IDs")
	check(forces.submit_move(rifle, Vector2(210, 10)), "rifle accepts order")
	check(forces.submit_move(truck, Vector2(210, 20)), "technical accepts order")
	check(not forces.submit_move(truck, Vector2(INF, 0)), "invalid redirect rejected")
	forces.step(1.0)
	var roster := forces.snapshot_for(Sector.PLAYER)
	check(roster.size() == 3, "all successful spawns present")
	if roster.size() == 3:
		check(roster[0].kind == "rifle" and roster[1].kind == "technical", "kind exposed in snapshot")
		check(roster[0].position == Vector2(58, 10), "rifle speed")
		check(roster[1].position == Vector2(102, 20), "technical speed")
		check(roster[2].position == Vector2(10, 30), "reinforcement holds its spawn")
	forces.submit_move(rifle, Vector2(60, 80))
	forces.step(10.0)
	roster = forces.snapshot_for(Sector.PLAYER)
	if roster.size() == 3:
		check(roster[0].position == Vector2(60, 80) and roster[0].destination == null, "rifle redirect arrival")
		check(roster[1].position == Vector2(210, 20) and roster[1].destination == null, "technical arrival")
	check(forces.snapshot_for("red").is_empty(), "other faction cannot access the ground roster")
	if failures == 0:
		print("PASS: ground spawns, stable IDs, rifle and technical movement, and visibility")
	quit(1 if failures else 0)
