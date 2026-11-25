extends SceneTree

# Drone Infantry: a squad stops to launch, cannot move while its drones are up, flies at most
# one ISR and one explosive drone, and the explosive drone is consumed on impact.
const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func run(f: Forces, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		f.step(0.25)
		t += 0.25

func _run() -> void:
	var f := Forces.new()
	f.theatre = true
	var at := Vector2(300,262)
	var squad := f.add_product("drone_infantry",at)
	var plain := f.add_product("infantry",at+Vector2(10,0))
	check(f._units[squad].has_drone and f._units[squad].drones.is_empty() and not f._units[squad].drone_active,"Drone Infantry carry drones but fly none at first")
	check(f.launch_error(plain,"isr") == "No drones","Other infantry cannot launch drones")

	# The squad has to be stopped to launch.
	f.submit_move(squad,at+Vector2(40,0))
	check(f.launch_error(squad,"isr") == "Stop the squad to launch" and f.launch_drone(squad,"isr") == "","A moving squad cannot launch")
	run(f,30.0)
	check(f._units[squad].destination == null,"The squad reached its position")
	var base: Vector2 = f._units[squad].position

	# One ISR and one explosive drone, never two of a kind.
	var isr := f.launch_drone(squad,"isr")
	var fpv := f.launch_drone(squad,"fpv")
	check(isr != "" and fpv != "" and f._units[isr].drone_role == "isr" and f._units[fpv].drone_role == "fpv","An ISR and an explosive drone launch")
	check(f.launch_drone(squad,"isr") == "" and f.launch_drone(squad,"fpv") == "" and f.launch_error(squad,"isr").contains("already up"),"A second drone of either type is refused")
	check(f.launch_drone(squad,"nonsense") == "","Unknown drone types are refused")

	# The squad holds position while drones are up.
	check(not f.submit_move(squad,base+Vector2(30,0)) and f._units[squad].destination == null,"The squad cannot move while its drones are up")

	# The drone is controllable: send the ISR drone out, and the sight it carries reveals an enemy.
	var far: Vector2 = base+Vector2(240,0)
	f.add_garrison("G",far+Vector2(10,0),60.0)
	check(f._units[squad].get("unarmed",false),"The squad itself has no weapon")
	check(not f._visible.has("G"),"The enemy is not seen from the squad")
	check(f.submit_move(isr,far),"The ISR drone takes a move order")
	run(f,20.0) # The ISR drone flies 12 units a second; its halved sight needs it close.
	check(f._visible.has("G"),"The ISR drone reveals the enemy")

	# The explosive drone strikes an observed enemy: damage, then it is lost.
	check(f.submit_attack(fpv,"G") == "","The explosive drone takes an attack order")
	var before: float = f._enemies.G.hp
	run(f,20.0)
	check(not f._units.has(fpv) and (not f._enemies.has("G") or f._enemies.G.hp < before),"The explosive drone strikes and is consumed")
	check(not f._units[squad].drones.has("fpv"),"The squad's explosive slot frees after the strike")

	# The squad is still held by the ISR drone; recall it and the squad is free.
	var again: String = f._units[squad].drones.get("fpv","")
	if again != "":
		f.recall_drone(again)
	check(not f.submit_move(squad,base+Vector2(30,0)),"Still held while the ISR drone is out")
	f.recall_drone(isr)
	run(f,30.0)
	if f._units[squad].drones.has("fpv"):
		f.recall_drone(f._units[squad].drones.fpv)
		run(f,30.0)
	check(f._units[squad].drones.is_empty() and not f._units.has(isr),"Drones land back at the squad")
	check(f.submit_move(squad,base+Vector2(30,0)),"The squad can move again once its drones are home")

	# Flight time: a drone left alone returns by itself and lands.
	run(f,5.0)
	var timed := Forces.new()
	timed.theatre = true
	var s2 := timed.add_product("drone_infantry",at)
	var d2 := timed.launch_drone(s2,"fpv")
	run(timed,Forces.DRONE_ROLES.fpv.seconds+40.0)
	check(not timed._units.has(d2) and timed._units[s2].drones.is_empty(),"A drone out of flight time returns and lands")

	# A drone crosses district boundaries, turns back at its range limit and lands at the squad.
	var edge := Forces.new()
	edge.theatre = true
	var s4 := edge.add_product("drone_infantry",Vector2(300,520))
	var d4 := edge.launch_drone(s4,"isr")
	check(edge.submit_move(d4,Vector2(300,1000)),"A drone may be ordered into the next district")
	var farthest := 0.0
	var crossed := false
	for i in 400:
		edge.step(0.25)
		if not edge._units.has(d4):
			break
		var dp: Vector2 = edge._units[d4].position
		crossed = crossed or dp.y > 540.0
		farthest = maxf(farthest,dp.distance_to(Vector2(300,520)))
	check(crossed and farthest <= edge._units[s4].fire_range+15.0,"It crossed the boundary and stopped outbound at its range: %.0f" % farthest)
	run(edge,60.0)
	check(not edge._units.has(d4) and edge._units[s4].drones.is_empty(),"It returned and landed at the squad")

	# Losing the squad lands its drones.
	var s3 := timed.add_product("drone_infantry",at+Vector2(20,0))
	var d3 := timed.launch_drone(s3,"isr")
	timed._units.erase(s3)
	timed.step(0.25)
	check(not timed._units.has(d3),"Drones land when their squad is gone")

	var structures := Production.new()
	var building_id := structures.add_building("barracks",at+Vector2(30,0),true)
	var building_forces := Forces.new()
	building_forces.theatre = true
	building_forces.set_world_buildings(structures.buildings)
	var building_squad := building_forces.add_product("drone_infantry",at)
	var building_fpv := building_forces.launch_drone(building_squad,"fpv")
	check(building_forces.submit_attack(building_fpv,building_id) == "",
		"An explosive drone can target a building")
	run(building_forces,2.0)
	check(not building_forces._units.has(building_fpv) and structures.buildings[building_id].hp < structures.buildings[building_id].max_hp,
		"The explosive drone deals medium-armor-adjusted damage to a building")

	if failures == 0:
		print("PASS: Drone Infantry launch, hold, one ISR and one explosive drone, strike and landing")
	quit(1 if failures > 0 else 0)
