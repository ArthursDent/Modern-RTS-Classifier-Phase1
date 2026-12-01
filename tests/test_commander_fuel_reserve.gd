extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"armor","red_difficulty":"hard","blue_difficulty":"hard"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.sim_only = true
	for side: String in ["red","blue"]:
		var c = game.commander
		var seen: Dictionary = c.observation() if side == "red" else c.blue_observation()
		var provider = c.provider if side == "red" else c.blue_provider
		# Keep the normal world's supplier schema; arrange surplus without waiting for production.
		provider.personality.trade = {}
		provider._fuel_needed = false
		seen.own.economy.mining.miners_bought = 2
		seen.own.economy.catalogue = []
		var trade: Dictionary = seen.own.economy.trade
		trade.embassy = true
		trade.idle_trucks = 1
		var fuel := {}
		var steel := {}
		for supplier: Dictionary in trade.suppliers:
			supplier.free_stock = 0
			if supplier.supplier == "fuel": fuel = supplier
			if supplier.supplier == "steel": steel = supplier
		check(fuel.get("resource","") == "Fuel","Normal observation exposes Fuel label for "+side)
		check(not fuel.get("export_prices",[]).is_empty(),"Fuel export is otherwise available for "+side)
		fuel.free_stock = provider._fuel_reserve(seen)
		for agreed: bool in [false,true]:
			fuel.export_agreed = agreed
			provider.personality.export_next = 0.0
			var budget := [1000.0]
			check(provider._trade(seen,budget,[]).is_empty(),"Hard protects military fuel minimum, agreed=%s, %s" % [agreed,side])
			check(budget[0] == 1000.0,"Fuel exclusion spends no gold for "+side)
		steel.free_stock = 100
		steel.export_agreed = true
		provider.personality.export_next = 0.0
		var exports: Array = provider._trade(seen,[1000.0],[])
		check(exports.size() == 1 and exports[0].action == "export" and exports[0].supplier == "steel","Hard still exports other surplus for "+side)
		provider._fuel_needed = true
		fuel.agreed = true
		fuel.in_transit = 0
		seen.own.economy.stockpiles.fuel = 0
		var imports: Array = provider._trade(seen,[1000.0],[])
		check(imports.size() == 1 and imports[0].action == "import" and imports[0].supplier == "fuel" and imports[0].quantity == 20,"Fuel replenishment retains priority for "+side)
	game.queue_free()
	await process_frame
	print("PASS test_commander_fuel_reserve" if failures == 0 else "FAILED test_commander_fuel_reserve: %d" % failures)
	quit(0 if failures == 0 else 1)
