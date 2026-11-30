extends SceneTree

# Interface v7 (2026-11-29): the model's normal Fronts Blue observation states what each offered building makes,
# unlocks and does, per-unit materials, and the income/Miner rates, all from the live rules. Acceptance: at the start of
# a normal Fronts game the structures carry these facts, the legal build_structure offer repeats them, the catalogue
# lists Steel for Steel products only, and the income figures match the live economy and Mining constants.
const Data = preload("res://campaign/production_data.gd")
const Mining = preload("res://campaign/mining.gd")
const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("FAIL: timed out"); quit(2))
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"balanced","blue":"balanced"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var commander = game.commander
	var seen: Dictionary = commander.blue_observation()
	var economy: Dictionary = seen.own.economy
	var by_kind := {}
	for item: Dictionary in economy.structures:
		by_kind[item.kind] = item
	check(by_kind.has("iron_mine") and by_kind.has("steel_mill"),"Fronts Blue is offered the resource chain")
	check(by_kind.iron_mine.unlocks == ["steel_mill"],"Iron Mine unlocks the Steel Mill: %s" % [by_kind.iron_mine.unlocks])
	check(by_kind.iron_mine.effect.contains("Miner"),"Iron Mine states its included Miner: %s" % by_kind.iron_mine.effect)
	check(by_kind.steel_mill.effect.contains("%d Iron Ore into 1 Steel every %d s" % [Mining.ORE_PER_STEEL,Mining.STEEL_SECONDS]),
		"Steel Mill states its live refining rate: %s" % by_kind.steel_mill.effect)
	check("helo_factory" in by_kind.steel_mill.unlocks and "air_factory" in by_kind.steel_mill.unlocks,"Steel Mill unlocks the aircraft factories")
	check(by_kind.uav_factory.unlocks_products.has("drone_infantry"),"UAV Factory unlocks Drone Infantry")
	check(by_kind.vehicle_factory.makes.has("abrams"),"Vehicle Factory lists what it makes")
	check(by_kind.gold_mine.effect.contains("%.2f gold/s" % Mining.BASELINE),"Gold Mine states its baseline: %s" % by_kind.gold_mine.effect)
	var materials := {}
	for item: Dictionary in economy.catalogue:
		materials[item.product] = item.get("materials",{})
	check(materials.abrams.get("steel",0) == 1 and materials.bradley.get("steel",0) == 1,"Steel products list 1 Steel per unit")
	check(materials.technical.is_empty() and materials.infantry.is_empty() and materials.miner.is_empty(),"Gold-only products list no materials")
	check(is_equal_approx(economy.base_income_per_second,game.economy.income_per_minute/60.0),"Base income matches the live economy")
	check(is_equal_approx(economy.mining.miner_load_per_second,Mining.LOAD_RATE) and is_equal_approx(economy.mining.miner_trip_capacity,Mining.CAPACITY),
		"Miner rates match the live Mining rules")
	check(economy.outpost_income.held == 2 and is_equal_approx(economy.outpost_income.gold_per_second_each,game.economy.outpost_gold_rate()/60.0),
		"Blue's two held outposts and their live gold rate are stated: %s" % [economy.outpost_income])
	var offer: Array = Orders.available(seen).orders.filter(func(o): return o.type == "build_structure")
	check(offer.size() == 1,"build_structure is offered at the start")
	if offer.size() == 1:
		var iron: Array = offer[0].structures.filter(func(s): return s.kind == "iron_mine")
		check(iron.size() == 1 and iron[0].unlocks == ["steel_mill"] and iron[0].has("effect"),"The legal offer repeats the facts: %s" % [iron])
	# The stated rates account for income: a Fronts game where Blue issues no orders, 30 s, Miner deliveries counted apart.
	var rate: float = economy.base_income_per_second+economy.baseline_per_second+economy.outpost_income.held*economy.outpost_income.gold_per_second_each
	game.queue_free()
	await process_frame
	var idle = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	idle.map_options = {"site":"blue_north","template":"fronts","red":"balanced"}
	root.add_child(idle)
	current_scene = idle
	idle.set_physics_process(false)
	idle.set_process(false)
	await process_frame
	var miner_ids: Array = idle.forces._units.values().filter(func(u): return u.get("miner",false)).map(func(u): return u.id)
	var gold0: float = idle.economy.gold
	var blue_delivered := 0.0
	for i in 600:
		var loads := {}
		for id: String in miner_ids:
			loads[id] = float(idle.forces._units[id].get("mining",{}).get("load",0.0))
		var before: float = idle.economy.gold
		idle._physics_process(0.05)
		for id: String in miner_ids:
			if loads[id] > 0.0 and float(idle.forces._units[id].get("mining",{}).get("load",0.0)) == 0.0:
				blue_delivered += loads[id]
	var gained: float = idle.economy.gold-gold0-blue_delivered
	print("Blue gold %.2f in 30 s besides %.0f delivered by Miners; stated rates give %.2f" % [gained,blue_delivered,rate*30.0])
	check(absf(gained-rate*30.0) < 0.5,"The stated base, Gold Mine and outpost rates account for non-Miner income")
	print("PASS test_economy_facts" if failures == 0 else "FAILED test_economy_facts (%d)" % failures)
	quit(0 if failures == 0 else 1)
