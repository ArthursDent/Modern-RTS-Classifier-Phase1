extends SceneTree

# Balance updates (user, 2026-11-26): finite deposits, building costs, 155 mm behind Advanced Munitions,
# Commander pace and badge, and a Bulldozer right-click that resumes an unfinished building.
const Data = preload("res://campaign/production_data.gd")
const Balance = preload("res://campaign/balance.gd")
const Mining = preload("res://campaign/mining.gd")
const Oil = preload("res://campaign/oil_network.gd")
const Fuel = preload("res://campaign/fuel.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads")
	check(Mining.AMOUNTS == {"gold":10000.0,"iron":2500.0,"rare_earth":2500.0} and Data.SETTINGS.oil_reservoir_amount == 2500.0,"Deposit amounts come from the workbook")
	var costs := {"barracks":100.0,"vehicle_factory":400.0,"oil_well":150.0,"refinery":350.0}
	for kind: String in costs:
		check(Data.BUILDINGS[kind].cost == costs[kind],"%s costs %d" % [kind,costs[kind]])
	check(Diplomacy.production_inputs("artillery_factory","artillery_155").get("advanced_munitions",0) == 1,"A 155 mm needs an Advanced Munition")
	check(not Diplomacy.production_inputs("artillery_factory","artillery_105").has("advanced_munitions"),"A 105 mm does not")
	var factory := Production.new()
	var gun_shop := factory.add_building("artillery_factory",Vector2(300,300),true)
	check(factory.queue_error(gun_shop,"artillery_155",9999.0,{"steel":5},999.0).contains("Advanced Munitions"),"155 mm is locked without one")
	check(factory.queue_error(gun_shop,"artillery_155",9999.0,{"steel":5,"advanced_munitions":1},999.0) == "","and unlocked with one")

	# An oil reservoir pumps until it is dry.
	var production := Production.new()
	var reservoir: Dictionary = production.oil.reservoirs[0]
	var at: Vector2 = Oil.centre(Oil.cell(reservoir.position))
	for kind: String in ["oil_well","refinery"]:
		var id := production.add_building(kind,at,true)
		production.buildings[id].workers = 20
	production.oil.pipes[Oil.cell(at)] = true
	production.oil.revision += 1
	reservoir["amount"] = 10.0
	var fuel := Fuel.new()
	var economy := Economy.new()
	for i in 600: fuel.step(0.1,production,economy,0.0)
	check(reservoir.amount == 0.0 and fuel.fuel_made == 2 and is_equal_approx(fuel.crude_pumped,10.0),"Ten crude gives two Fuel, then the Well is dry (%d, %.2f)" % [fuel.fuel_made,fuel.crude_pumped])
	check(Fuel.production_per_minute(production) == 0.0,"A dry Well produces nothing")

	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	f._units.clear()
	f._enemies.clear()

	# Commander pace and badge.
	var rifles: String = f.add_product("infantry",Vector2(250,320))
	var officer: String = f.add_product("commander",Vector2(256,320))
	check(f._units[officer].speed == f._units[rifles].speed and f._units[officer].get("terrain_speed") == f._units[rifles].get("terrain_speed"),"The Commander marches at infantry pace")
	game._sync_units(0.0)
	check(game.unit_nodes[officer].has("badge") and game.unit_nodes[officer].badge.visible and not game.unit_nodes[rifles].has("badge"),"Only the Commander wears the badge")

	# A gold deposit empties: the Miner takes the last of it home and moves to the next deposit.
	var mining = game.mining
	var p = game.production_view.production
	p.buildings.clear()
	var owned: Array = mining.deposits.filter(func(d): return d.resource == "gold" and d.owner == "blue")
	var first: Dictionary = owned[0]
	var mine: String = p.add_building("gold_mine",first.position+Vector2(20,0),true)
	first["amount"] = 5.0
	var id: String = f.add_product("miner",first.position)
	f._units[id]["mining"] = {"state":"loading","load":0.0,"goal":first.position,"site":first.id,"deposit":first.id}
	for i in 100:
		mining.step(0.1,f,p,game.economy)
		if first.amount == 0.0: break
	check(first.amount == 0.0 and is_equal_approx(f._units[id].mining.load,5.0) and f._units[id].mining.state == "to_mine","The last 5 Gold are hauled home")
	check(mining.mined_out == [first.id] and not f._units[id].mining.has("deposit"),"It is reported mined out and the assignment is dropped")
	check(mining.assignment_error(f._units[id],first,f,p) == "This deposit is mined out","No Miner can be sent back")
	f._units[id].position = p.buildings[mine].position
	f._units[id].destination = null
	for i in 3: mining.step(0.1,f,p,game.economy)
	check(Mining.site_of(f._units[id].mining) != first.id and Mining.site_of(f._units[id].mining) != "","It goes on to another deposit")
	game._sync_deposits()
	check(game.deposit_labels[first.id].text.contains("mined out") and game.deposit_labels[owned[1].id].text.contains("10000 left"),"Labels show what is left")
	var saved := Save.snapshot(game)
	first.amount = 99.0
	check(Save.restore(game,saved) == "" and game.mining.deposit_by_id(first.id).amount == 0.0,"Amounts survive save/load")

	# Right-click on an unfinished building with a Bulldozer resumes it.
	f = game.forces
	f._units.clear()
	p = game.production_view.production
	p.buildings.clear()
	var site: String = p.add_building("barracks",Vector2(270,300),false)
	var dozer: String = f.add_product("bulldozer",Vector2(240,300))
	game.production_view.sync(0.0)
	game.focus = preload("res://shared/world.gd").to_metres(p.buildings[site].position)
	game.altitude = 150.0
	game._update_camera()
	game.select_unit(dozer)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = game.screen_position(p.buildings[site].position)
	game._unhandled_input(click)
	check(f._units[dozer].get("build_queue",[]) == [site] and f._units[dozer].destination != null,"Right-click sends the Bulldozer to finish it")
	# Ordered away and sent back again.
	f.submit_move(dozer,Vector2(220,300))
	game._unhandled_input(click)
	check(f._units[dozer].destination != null and f._units[dozer].destination.distance_to(p.buildings[site].position) <= Production.BUILD_REACH,"It resumes after being ordered away")
	game.free()
	if failures == 0: print("PASS: finite deposits, costs, 155 mm gate, Commander pace and badge, resume building")
	quit(1 if failures else 0)
