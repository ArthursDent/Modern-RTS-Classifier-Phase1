extends SceneTree

const Battlefield := preload("res://campaign/battlefield.gd")
var failures := 0

func _initialize() -> void:
	var field := Battlefield.new()
	check(Battlefield.terrain_at(Vector2(360,460)) == "River","river polygon")
	check(Battlefield.terrain_at(Vector2(480,33)) == "Mountain","mountain polygon")
	check(Battlefield.in_woods(Vector2(660,302)),"raid approach is woodland")
	check(not Battlefield.in_woods(Vector2(570,45)),"ridge is not woodland")
	for kind: String in ["rifle","technical","armored_car"]:
		check(Battlefield.speed_factor(Vector2(660,302),kind) < 1,"woodland penalty")
		var infantry := kind == "rifle"
		for point in [Vector2(360,460),Vector2(480,33)]:
			check(Battlefield.passable(point,kind) == infantry,"vehicle barrier")
			check((Battlefield.speed_factor(point,kind) > 0) == infantry,"landform speed")
			check(Battlefield.speed_factor(point,kind) < 1,"landform travel penalty")
			check(field.route(Vector2(320,150),point,kind).is_empty() != infantry,"blocked endpoint")
		for pair in [[Vector2(360,421),Vector2(360,484)],
				[Vector2(348,21),Vector2(704,21)],
				[Vector2(244,396),Vector2(243,423)]]:
			var start: Vector2 = pair[0]
			var target: Vector2 = pair[1]
			var path := field.route(start,target,kind)
			check(not path.is_empty() and path[-1] == target,"connected detour ends at exact target")
			check((path.size() == 1) == infantry,"vehicle detours; infantry crosses")
			var previous := start
			for point in path:
				var steps := maxi(1,ceili(previous.distance_to(point)*2))
				for i in range(steps+1):
					if not Battlefield.passable(previous.lerp(point,float(i)/steps),kind):
						check(false,"segment entered prohibited terrain")
						break
				previous = point
	if failures == 0:
		print("PASS: woodland queries, infantry terrain speeds, vehicle river and ridge detours, exact endpoints")
	quit(1 if failures else 0)

func check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL: ",reason)
		failures += 1
