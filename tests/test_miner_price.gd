extends SceneTree

# Miner price and Gold Mine rate (user, 2026-11-30, option C): a side's first purchased Miner costs 60g, its second 80g,
# later ones the normal 100g; Miners included with a mine do not count. Gold Mines pay 0.5 g/s. Values come from the
# balance workbook. Acceptance, in a normal Fronts game: the player's Miner button and purchases follow the tiers; a
# cancelled Miner frees its tier; the commander catalogue and order use Blue's tier while Red keeps its own; the tier
# survives save/load.
const WorldSave = preload("res://world/world_save.gd")
const Production = preload("res://campaign/production.gd")
const Mining = preload("res://campaign/mining.gd")
const Data = preload("res://campaign/production_data.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _miner_cost(seen: Dictionary) -> float:
	return seen.own.economy.catalogue.filter(func(c): return c.product == "miner")[0].cost

func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("FAIL: timed out"); quit(2))
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"balanced","blue":"balanced"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	check(is_equal_approx(Mining.BASELINE,0.5),"Gold Mines pay 0.5 g/s from the workbook: %.2f" % Mining.BASELINE)
	check(Data.SETTINGS.miner_first_cost == 60.0 and Data.SETTINGS.miner_second_cost == 80.0,"The workbook sets the Miner tiers")
	while game.registry.active != "blue_hub": # Tab to the rear hub, as the player does.
		game.switch_site()
	var economy = game.economy
	var view = game.production_view
	var mine: Dictionary = view.production.buildings.values().filter(func(b): return b.kind == "gold_mine")[0]
	economy.gold = 1000.0
	check(economy.miners_bought == 0,"No Miner bought at the start (the included ones do not count)")
	# The player buys through the normal panel entry point.
	view.selected = mine.id
	view.refresh()
	var prices := []
	for i in 3:
		var before: float = economy.gold
		view.queue_product("miner")
		prices.append(before-economy.gold)
	check(prices == [60.0,80.0,100.0],"Player Miners cost 60, 80, then 100: %s" % [prices])
	check(economy.miners_bought == 3,"Three Miners counted: %d" % economy.miners_bought)
	var queue: Array = mine.queue
	var before_cancel: float = economy.gold
	view.production.cancel(mine.id,queue.size()-2,economy) # The second (80g) Miner.
	check(is_equal_approx(economy.gold-before_cancel,80.0) and economy.miners_bought == 2,"Cancelling refunds what it cost and frees a tier")
	check(Production.price("miner",economy) == 100.0,"With two still bought, the next costs 100")
	view.production.cancel(mine.id,queue.size()-1,economy)
	check(Production.price("miner",economy) == 80.0,"Cancelling another brings the next price back to 80")
	# The commander observation and order use the same tier; Red counts its own.
	var commander = game.commander
	var seen: Dictionary = commander.blue_observation()
	check(_miner_cost(seen) == 80.0,"Blue's catalogue shows its current Miner price: %s" % _miner_cost(seen))
	check(seen.own.economy.mining.miner_prices == [60.0,80.0,100.0] and seen.own.economy.mining.miners_bought == 1,
		"The mining facts state the tiers and the count: %s" % [seen.own.economy.mining])
	var red_seen: Dictionary = commander._red_economy_view("red")
	check(red_seen.catalogue.filter(func(c): return c.product == "miner")[0].cost == 60.0,"Red's first Miner still costs 60")
	var gold0: float = economy.gold
	var done: Dictionary = commander.blue_orders.execute({"type":"build_unit","product":"miner","count":1},seen,game.forces,0.0,
		{"production":commander.production,"economy":economy,"diplomacy":commander.blue_diplomacy,"mining":commander.mining})
	check(done.status == "accepted" and is_equal_approx(gold0-economy.gold,80.0),"A commander Miner order pays the tier price: %s %.1f" % [done,gold0-economy.gold])
	# The count is saved.
	var saved := WorldSave.snapshot(game)
	economy.miners_bought = 0
	check(WorldSave.restore(game,saved) == "" and game.registry.records.blue_hub.economy.miners_bought == 2,"The Miner count survives save/load: %d" % game.registry.records.blue_hub.economy.miners_bought)
	print("PASS test_miner_price" if failures == 0 else "FAILED test_miner_price (%d)" % failures)
	quit(0 if failures == 0 else 1)
