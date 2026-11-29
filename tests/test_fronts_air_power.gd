extends SceneTree

# Execute both attack-aircraft types through the fronts commander, independent of a ground wave.
const Balance = preload("res://campaign/balance.gd")
const Map = preload("res://shared/two_site_map.gd")
const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(Balance.load_workbook(),"Aircraft fixture uses the live workbook")
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"template":"fronts","site":"blue_north","red":"air","blue":"air"}
	game.sim_only = true
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var commander = game.commander
	var craft := {}
	var victims := {}
	for side: String in ["red","blue"]:
		var roster: Dictionary = game.forces._enemies if side == "red" else game.forces._units
		for id: String in roster.keys():
			if not roster[id].get("structure",false) and roster[id].kind != "delivery_truck": roster.erase(id)
	for side: String in ["red","blue"]:
		var producer = commander.red_production if side == "red" else commander.production
		var bank = commander.red_economy if side == "red" else game.economy
		bank.gold = 10000.0
		bank.population = 10000.0
		bank.working_age = 10000.0
		bank.stockpiles.fuel = 1000
		bank.stockpiles.steel = 100
		for kind: String in ["helo_factory","air_factory"]:
			var building: String = producer.add_building(kind,Map.hub_anchor(side)+Vector2(0,80 if kind == "helo_factory" else 130),true)
			if side == "red": game.forces.add_enemy_structure(producer.buildings[building])
		craft[side] = []
		victims[side] = []
		for product: String in ["apache","f18"]:
			var at: Vector2 = commander.staging(side)+Vector2(0,120 if product == "apache" else -120)
			var plane: String = game.forces.add_enemy_product(product,at) if side == "red" else game.forces.add_product(product,at)
			craft[side].append(plane)
			var victim: String = game.forces.add_product("miner",at+Vector2(40,0)) if side == "red" else game.forces.add_enemy_product("miner",at+Vector2(-40,0))
			var enemy: Dictionary = game.forces._units[victim] if side == "red" else game.forces._enemies[victim]
			enemy.hp = 10000.0
			enemy.max_hp = 10000.0
			enemy.speed = 0.0
			enemy.erase("mining")
			victims[side].append(victim)
	var used_ammo := {}
	for index in 600: # Thirty simulated seconds; no ground wave is available.
		game._physics_process(0.05)
		for side: String in ["red","blue"]:
			var roster: Dictionary = game.forces._enemies if side == "red" else game.forces._units
			for id: String in craft[side]:
				if not roster.has(id): continue
				var unit: Dictionary = roster[id]
				if unit.get("variant","") == "f18" and int(unit.ammo.bombs) < 2: used_ammo[id] = true
				if unit.get("variant","") == "apache" and int(unit.ammo.hellfire) < 8: used_ammo[id] = true
	for side: String in ["red","blue"]:
		var enemies: Dictionary = game.forces._units if side == "red" else game.forces._enemies
		for id: String in craft[side]: check(used_ammo.has(id),side+" aircraft sorties and expends its weapon ammunition: "+id)
		check(victims[side].all(func(id): return not enemies.has(id) or enemies[id].hp < 10000.0),side+" Apache and jet damage observed targets")
		check(commander.rejected[side].is_empty(),side+" air orders accepted: %s" % [commander.rejected[side]])
		# A low-fuel air wing pays for imports through the same Embassy orders as a player.
		var producer = commander.red_production if side == "red" else commander.production
		var bank = commander.red_economy if side == "red" else game.economy
		var office = commander.red_diplomacy if side == "red" else commander.blue_diplomacy
		var provider = commander.provider if side == "red" else commander.blue_provider
		var issued = commander.orders if side == "red" else commander.blue_orders
		if not producer.buildings.values().any(func(b): return b.kind == "embassy"):
			var building: String = producer.add_building("embassy",Map.hub_anchor(side)+Vector2(0,-80),true)
			if side == "red": game.forces.add_enemy_structure(producer.buildings[building])
		bank.stockpiles.fuel = 0
		for action: String in ["negotiate","import"]:
			var view: Dictionary = commander.observation() if side == "red" else commander.blue_observation()
			var choice: Dictionary = provider.decide(view,Orders.available(view),{"events":[]})
			var fuel_orders: Array = choice.orders.filter(func(o): return o.type == "trade" and o.supplier == "fuel" and o.action == action)
			check(not fuel_orders.is_empty(),side+" low-fuel wing requests "+action)
			if fuel_orders.is_empty(): continue
			var gold: float = bank.gold
			var result: Dictionary = issued.execute(fuel_orders[0],view,game.forces,commander.time(),{"production":producer,"economy":bank,"diplomacy":office,"mining":game.mining})
			check(result.status == "accepted" and bank.gold < gold,side+" pays for fuel "+action)
		check(office.orders.any(func(o): return o.supplier == "fuel" and o.quantity == 20),side+" fuel shipment is in transit")
	game.free()
	print("PASS test_fronts_air_power" if failures == 0 else "FAILED test_fronts_air_power")
	quit(0 if failures == 0 else 1)
