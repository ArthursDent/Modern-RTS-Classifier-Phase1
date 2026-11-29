extends SceneTree

const Forces = preload("res://campaign/forces.gd")
const Data = preload("res://campaign/production_data.gd")
const Balance = preload("res://campaign/balance.gd")
const AA = preload("res://campaign/anti_air.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(Balance.load_workbook(),"Conditional workbook loads")
	for red: bool in [false,true]:
		for helicopter: String in ["chinook","apache"]:
			var f := Forces.new()
			f.theatre = true
			var at := Vector2(400,260)
			var shooter := f.add_enemy_product("s300",at) if red else f.add_product("s300",at)
			var target := f.add_product(helicopter,at+Vector2(20,0)) if red else f.add_enemy_product(helicopter,at+Vector2(20,0))
			var targets: Dictionary = f._units if red else f._enemies
			check(targets[target].hp == 300.0,"Helicopter begins with 300 HP")
			f._update_observations()
			AA.step(0.01,f)
			check(targets.has(target) and targets[target].hp == 200.0,"Full-health S300 first volley deals 100, red=%s %s" % [red,helicopter])
			AA.step(3.99,f)
			check(targets.has(target) and targets[target].hp == 200.0,"Four-second reload prevents early second volley")
			AA.step(0.01,f)
			check(targets.has(target) and targets[target].hp == 100.0,"Helicopter survives second volley")
			AA.step(4.0,f)
			check(not targets.has(target),"Third volley shoots down helicopter")
			var operator := f.add_product("drone_infantry",at+Vector2(20,0)) if red else f.add_enemy_product("drone_infantry",at+Vector2(20,0))
			var uav := f.launch_drone(operator,"isr","small")
			check(uav != "","Small UAV launches")
			if uav != "":
				var drone_health: float = targets[uav].hp
				f._update_observations()
				AA.step(4.0,f)
				check(not targets.has(uav) or is_equal_approx(targets[uav].hp,drone_health-100.0),"S300 damages a UAV for 100 per volley, red=%s" % red)
				for volley in ceili(drone_health/100.0):
					if not targets.has(uav): break
					AA.step(4.0,f)
				check(not targets.has(uav),"S300 still intercepts UAV after helicopter, red=%s" % red)
			var shooters: Dictionary = f._enemies if red else f._units
			check(shooters[shooter].hp == shooters[shooter].max_hp,"S300 stays full health for timing check")
	Data.reset()
	if failures == 0: print("PASS: workbook S300 100-damage volleys, four-second reload, third-volley helicopter kills and UAV interception on both sides")
	quit(0 if failures == 0 else 1)
