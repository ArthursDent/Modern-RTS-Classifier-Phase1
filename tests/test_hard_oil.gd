extends SceneTree
const HardOil = preload("res://campaign/commander/hard_oil.gd")
const Fuel = preload("res://campaign/fuel.gd")
const Save = preload("res://world/world_save.gd")
const Production = preload("res://campaign/production.gd")
const Oil = preload("res://campaign/oil_network.gd")
const Balance = preload("res://campaign/balance.gd")
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
var game
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)
func _initialize() -> void: call_deferred("_run")
func advance(seconds: float) -> void:
	for i in ceili(seconds/0.5): game._physics_process(0.5)
func bootstrap_rules() -> void:
	var probe := Match.new({"scenario":"economy","seed":1,"provider":Scripted.new({"name":"balanced","air":true}),"record":false})
	probe.red_economy.gold = 10000.0
	probe.red_economy.working_age = 1000.0
	probe.forces.add_enemy_product("bulldozer",Match.RED_HOME)
	var seen: Dictionary = probe.observation()
	var offers: Array = seen.own.economy.structures.filter(func(s): return s.kind == "oil_well")
	check(seen.own.economy.hard_oil.capacity == 0 and not HardOil.supported(probe.red_production,probe.forces),"Bare Original Red has no refinery or active shared pipeline network")
	check(offers.size() == 1 and offers[0].error == "" and not offers[0].sites.is_empty(),"Legacy first-well offer survives zero refinery capacity and unsupported expansion network")
	if offers.is_empty() or offers[0].sites.is_empty(): return
	var dozers: Array = seen.own.units.filter(func(u): return u.role == "builder")
	if dozers.is_empty():
		check(false,"Bare-start test has a real Bulldozer")
		return
	var before: float = probe.red_economy.gold
	var result: Dictionary = probe.orders.execute({"type":"build_structure","units":[dozers[0].id],"kind":"oil_well","site":offers[0].sites[0].id},seen,probe.forces,0.0,{"production":probe.red_production,"economy":probe.red_economy})
	check(result.status == "accepted" and is_equal_approx(before-probe.red_economy.gold,float(offers[0].cost)),"Bare Original Red pays for first well through shared Orders")
	seen = probe.observation()
	check(seen.own.economy.structures.filter(func(s): return s.kind == "oil_well")[0].sites.is_empty(),"Unsupported expansion network refuses a second well")
func capacity_rules() -> void:
	var production := Production.new()
	production.oil.pipes.clear()
	production.oil.reservoirs.clear()
	var first: String = production.add_building("refinery",Vector2(100,100),true)
	var spare: String = production.add_building("refinery",Vector2(400,100),true)
	for i in 3:
		var at := Vector2(120+i*20,100)
		production.oil.reservoirs.append({"id":"capacity-%d" % i,"known":true,"position":at})
		production.add_building("oil_well",at,true)
	for x in range(Oil.cell(Vector2(100,100)).x,Oil.cell(Vector2(160,100)).x+1): production.oil.pipes[Vector2i(x,Oil.cell(Vector2(100,100)).y)] = true
	production.oil.revision += 1
	check(HardOil.refinery_room(production,production.buildings[first]) == 0,"Full three-well component offers no fourth connection")
	check(HardOil.refinery_room(production,production.buildings[spare]) == 3,"Disconnected spare refinery has its own capacity")
	var fourth: String = production.add_building("oil_well",Vector2(180,100),true)
	production.oil.reservoirs.append({"id":"capacity-4","known":true,"position":Vector2(180,100)})
	var path: Array = production.oil.route(Oil.cell(Vector2(100,100)),Oil.cell(Vector2(180,100)))
	check(not HardOil.route_has_capacity(production,path),"An unrelated refinery cannot fund a fourth well in the saturated network")
	production.buildings.erase(fourth)
func _run() -> void:
	check(Balance.load_workbook(),"Balance workbook loads")
	bootstrap_rules()
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"balanced","blue":"balanced"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	capacity_rules()
	game.sim_only = true
	game.auto_haul = false
	var match_game = game.commander
	match_game._next_scheduled_tick = 2147483647
	match_game._last_decision_tick = 2147483647
	match_game._blue_last_decision = 2147483647
	advance(0.5)
	for reservoir: Dictionary in match_game.production.oil.reservoirs: reservoir.known = true
	for side: String in ["red","blue"]:
		print("Oil paid world check: "+side)
		var production = match_game.red_production if side == "red" else match_game.production
		var economy = match_game.red_economy if side == "red" else match_game.blue_economy
		var issued = match_game.orders if side == "red" else match_game.blue_orders
		var roster: Dictionary = game.forces._enemies if side == "red" else game.forces._units
		economy.gold = 100000.0
		economy.working_age = 1000.0
		var seen: Dictionary = match_game.observation() if side == "red" else match_game.blue_observation()
		var state: Dictionary = seen.own.economy.hard_oil
		check(state.well_count == 1 and state.capacity == 3 and not state.wells.is_empty(),side+" has real discovered expansion and three-well refinery capacity")
		if state.wells.is_empty(): continue
		var initial_rate := Fuel.production_per_minute(production)
		var budget := [100000.0]
		var plan := HardOil.orders(seen,budget,[])
		check(plan.size() == 1 and plan[0].type == "build_structure",side+" plans paid additional well")
		if plan.is_empty(): continue
		var gold: float = economy.gold
		var context := {"production":production,"economy":economy,"mining":match_game.mining}
		var result: Dictionary = issued.execute(plan[0],seen,game.forces,match_game.time(),context)
		check(result.status == "accepted" and is_equal_approx(gold-economy.gold,float(preload("res://campaign/production_data.gd").BUILDINGS.oil_well.cost)),side+" pays exact well cost: "+str(result))
		var second: Array = production.buildings.values().filter(func(b): return b.kind == "oil_well" and b.build_remaining > 0.0)
		check(second.size() == 1,side+" places distinct unfinished well")
		if second.is_empty(): continue
		var well_id: String = second[0].id
		for i in 2400:
			if production.operational(well_id) and issued.orders[result.order].status == "completed": break
			advance(0.5)
		check(production.operational(well_id) and issued.orders[result.order].status == "completed",side+" dozer travels and completes well order")
		seen = match_game.observation() if side == "red" else match_game.blue_observation()
		check(not seen.own.economy.hard_oil.pipes.is_empty(),side+" completed disconnected well exposes a capacity-valid pipe quote")
		plan = HardOil.orders(seen,budget,[])
		check(plan.size() == 1 and plan[0].type == "build_pipeline",side+" plans quoted paid connection")
		if plan.is_empty(): continue
		var quote: float = seen.own.economy.hard_oil.pipes[0].cost
		var saving_goal := HardOil.goal(seen)
		var changed: Dictionary = seen.duplicate(true)
		changed.own.economy.hard_oil.pipes[0].id += ":new-revision"
		check(HardOil.goal(changed).key == saving_goal.key and saving_goal.cost == quote,side+" savings key survives shared pipe revision changes")
		gold = economy.gold
		result = issued.execute(plan[0],seen,game.forces,match_game.time(),context)
		check(result.status == "accepted" and quote > 0 and is_equal_approx(gold-economy.gold,quote),side+" pays exact route quote")
		check(not production.oil.connected(production,well_id),side+" paid sections carry no fuel before construction")
		var stale: Dictionary = issued.execute(plan[0],seen,game.forces,match_game.time(),context)
		check(stale.status == "rejected" and economy.gold == gold-quote,side+" rejects stale quoted route without payment")
		var unknown: Dictionary = plan[0].duplicate(true)
		unknown.site = "pipe:enemy:unknown"
		check(issued.validate(unknown,seen) != "",side+" rejects unknown or hostile pipe site")
		var saved := Save.snapshot(game)
		var waiting: int = production.oil.sites.size()
		var dozer: String = plan[0].units[0]
		check(waiting > 0 and not roster[dozer].get("pipe_queue",[]).is_empty(),side+" paid builder queue exists before save")
		check(Save.restore(game,saved) == "",side+" saves and restores mid-pipeline")
		match_game = game.commander
		production = match_game.red_production if side == "red" else match_game.production
		economy = match_game.red_economy if side == "red" else match_game.blue_economy
		issued = match_game.orders if side == "red" else match_game.blue_orders
		roster = game.forces._enemies if side == "red" else game.forces._units
		match_game._next_scheduled_tick = 2147483647
		match_game._last_decision_tick = 2147483647
		match_game._blue_last_decision = 2147483647
		check(production.oil.sites.size() == waiting and not roster[dozer].get("pipe_queue",[]).is_empty(),side+" reload preserves paid sections and builder task")
		for i in 6000:
			if production.oil.connected(production,well_id): break
			advance(0.5)
		check(production.oil.connected(production,well_id),side+" travelling dozer completes real paid pipe queue")
		check(Fuel.production_per_minute(production) > initial_rate+5.0,side+" connected second well increases refined output rate")
		var fuel := Fuel.new()
		for i in 120: fuel.step(0.5,production,economy,0.0)
		check(fuel.fuel_made >= 11,side+" second well actually refines at least 11 fuel in a minute")
		var detached := Production.new()
		var before: float = economy.gold
		check(game.forces.order_pipeline(dozer,detached.oil,[],economy,side) != "" and economy.gold == before,side+" unsupported producer network is rejected without spending")
	print("PASS test_hard_oil" if failures == 0 else "FAILED test_hard_oil (%d)" % failures)
	quit(0 if failures == 0 else 1)
