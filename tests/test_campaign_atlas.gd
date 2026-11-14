extends SceneTree

const Atlas := preload("res://shared/campaign_atlas.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",reason)

func _initialize() -> void:
	for i in Atlas.DISTRICTS.size():
		var id: String = Atlas.DISTRICTS[i]
		var line := Atlas.border(id)
		check(line[0].y == 0 and line[-1].y == 540,"Border spans " + id)
		if i:
			check(line[0].x == Atlas.border(Atlas.DISTRICTS[i-1])[-1].x,"Border seams join")
		for gate in [Vector2(120,12),Vector2(120,528)]:
			check(Atlas.passable(id,gate,"armored_car"),"Dry transfer area in " + id)
		for town in Atlas.towns(id):
			check(Atlas.passable(id,town.pos,"armored_car"),"Settlement on dry land: " + town.name)
		check(Atlas.terrain_at(id,Atlas.woods(id)[0]) == "Woods","Wood symbol corresponds to terrain")
	check(Atlas.terrain_at("north",Vector2(420,110)) == "Mountain","Cairn ridge")
	check(Atlas.terrain_at("south",Vector2(500,139)) == "River","Reedwater channel")
	check(Atlas.route("north",Vector2(420,110),Vector2(100,40),"armored_car").is_empty(),"Vehicle rejects ridge spawn")
	check(Atlas.speed_factor("south",Vector2(500,139),"rifle") < 1,"Infantry slowed in estuary")
	check_detour("north",Vector2(206,156),Vector2(589,116))
	check_detour("south",Vector2(455,65),Vector2(695,331))
	check(Atlas.route("south",Vector2(100,50),Vector2(905,100),"armored_car").is_empty(),"Separate river banks unreachable")
	check(Atlas.route("invalid",Vector2.ZERO,Vector2.ONE,"rifle").is_empty(),"Unknown district rejected")
	if failures == 0:
		print("PASS: national boundary seams, district geometry, transfer gates and safe vehicle detours")
	quit(1 if failures else 0)

func check_detour(id:String, start:Vector2, target:Vector2) -> void:
	var infantry := Atlas.route(id,start,target,"rifle")
	check(infantry == PackedVector2Array([target]),"Infantry can traverse terrain in " + id)
	var route := Atlas.route(id,start,target,"armored_car")
	check(route.size() > 1 and route[-1] == target,"Armor takes connected detour in " + id)
	var previous := start
	for point in route:
		var samples := maxi(1,ceili(previous.distance_to(point)*2))
		for j in range(samples+1):
			if not Atlas.passable(id,previous.lerp(point,float(j)/samples),"armored_car"):
				check(false,"Route penetrated barrier in " + id)
				break
		previous = point
