extends SceneTree

const Forces = preload("res://campaign/forces.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _initialize() -> void:
	for kind in Forces.BATTERIES:
		var sim := Forces.new()
		var gun := sim.add_unit(kind,Vector2(120,200))
		var squad := sim.add_unit("rifle",Vector2(245,200))
		var armor := sim.add_unit("armored_car",Vector2(245,200))
		check(not sim.fire_shell(gun,Vector2(120+Forces.BATTERIES[kind]+1,200),"HE"),"maximum range")
		check(sim.fire_shell(gun,Vector2(245,200),"HE"),"high explosive salvo")
		check(is_equal_approx(sim._units[squad].hp,146.0) and is_equal_approx(sim._units[armor].hp,193.52),"Unchanged 54 HE damage and 88% armor protection with doubled 200 HP")
		check(not sim.fire_shell(gun,Vector2(180,200),"smoke"),"shared reload")
		sim.step(6)
		check(sim.fire_shell(gun,Vector2(180,200),"smoke"),"smoke salvo")
		var observer := sim._unit("Observer","technical",Vector2(125,200))
		check(not sim._can_see(observer,sim._units[squad]),"smoke screens sight")
		sim.step(8)
		check(sim._can_see(observer,sim._units[squad]),"smoke clears")
	var game := Forces.new()
	var infantry := game.add_unit("rifle",Vector2(600,250))
	game.raid()
	var raider: Dictionary = game._enemies["E-01"]
	raider.position = Vector2(760,250)
	check(game._can_see(raider,game._units[infantry]),"enemy airborne observation")
	game._units[infantry]["variant"] = "infantry"
	check(game.equip_jammer(infantry) and not game.equip_jammer(infantry),"one infantry upgrade")
	check(game.toggle_jammer(infantry),"fitted jammer switches on")
	check(not game._can_see(raider,game._units[infantry]),"jam hostile reconnaissance")
	raider.position = Vector2(695,250)
	check(game._can_see(raider,game._units[infantry]),"ground observation preserved")
	raider.position = Vector2(760,250)
	game.toggle_jammer(infantry)
	check(game._can_see(raider,game._units[infantry]),"reacquisition after disable")
	if not failures:
		print("PASS: three batteries, HE, smoke, reload and infantry jamming")
	quit(1 if failures else 0)
