extends SceneTree

const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	var near := {"id":"near","position":Vector2(60,0)}
	var far := {"id":"far","position":Vector2(550,0)}
	var old := {"id":"old","position":Vector2(70,0)}
	var friendly := {"id":"friendly","position":Vector2(20,0)}
	var gun := {"id":"gun-a","role":"artillery","position":Vector2.ZERO,"fire_range":100.0,
		"blast_radius":10.0,"gun_deployment":1.0,"hp":100.0}
	var other := gun.duplicate(true)
	other.id = "gun-b"
	other.position = Vector2(500,0)
	var operator := {"id":"operator","role":"support","position":Vector2(0,20),"hp":100.0,
		"has_drone":true,"uav_launch_errors":{"isr":"","fpv":""}}
	var obs := {"home":Vector2.ZERO,"objectives":[{"id":"enemy_base","position":Vector2(1000,0)}],
		"reports":[near,far,old,friendly],"contacts":["near","far","friendly"],
		"own":{"units":[gun,other,operator,{"id":"friend","role":"combat","hp":100.0,"position":Vector2(20,0)}],"economy":{}}}
	var legal: Dictionary = Orders.available(obs)
	var fire: Array = legal.orders.filter(func(o): return o.type == "fire_mission")
	check(fire.size() >= 2,"Ready batteries receive individual ammunition/target offers")
	for entry: Dictionary in fire:
		var battery: Dictionary = gun if entry.units[0] == gun.id else other
		for target: String in entry.targets:
			check(battery.position.distance_to(Orders.resolve(target,obs)) <= 100.0,"Every offered fire target is in that battery's range")
			if entry.ammunition[0] == "HE":
				check(target.begins_with("contact:") and target != "contact:friendly","HE excludes non-contacts and friendly blast space")
	check(fire.any(func(o): return o.units == [gun.id] and o.ammunition == ["HE"] and "contact:old" in o.targets),"Stale known contacts remain legal HE choices")
	check(not fire.any(func(o): return o.units == [gun.id] and "contact:far" in o.targets),"A target offered to another battery is not offered to this one")
	var fpv: Array = legal.orders.filter(func(o): return o.type == "launch_uav" and o.roles == ["fpv"])
	check(fpv.size() == 1 and "contact:near" in fpv[0].targets and "contact:old" not in fpv[0].targets and "contact:far" not in fpv[0].targets,"FPV offers only current in-range contacts")
	gun.reload_s = 5.0
	other.gun_deployment = 0.0
	operator.uav_launch_errors = {"isr":"ISR drone already up","fpv":"No Small FPV UAV in stock"}
	legal = Orders.available(obs)
	check(not legal.orders.any(func(o): return o.type == "fire_mission"),"Packed/reloading batteries have no fire mission offers")
	check(not legal.orders.any(func(o): return o.type == "launch_uav"),"Unavailable UAV roles have no launch offers")
	check(legal.unavailable.filter(func(o): return o.type == "launch_uav").size() == 2,"Launch availability reasons remain visible")
	if failures == 0: print("PASS: per-battery ammunition/range/friendly safety, stale HE, current in-range FPV, and unavailable launch/readiness offers")
	quit(0 if failures == 0 else 1)
