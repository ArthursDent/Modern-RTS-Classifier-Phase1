extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load("res://tools/two_site_review/world.tscn").instantiate()
	game.map_options = {"site":"blue_south","template":"prepared"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.prepare_opponents()
	game.review_quiet = true
	game.sim_only = true
	var factories := {}
	for site: String in ["blue_south","red_south"]:
		var book: Dictionary = game.review_sites[site]
		book.economy.stockpiles.steel = 10
		var factory: Dictionary = book.production.buildings.values().filter(func(b): return b.kind == "vehicle_factory")[0]
		factory.stores = {"steel":0}
		factories[site] = factory
	var red_factory: String = factories.red_south.id
	if not game.forces.route_buildings("red").has(red_factory) or game.forces.route_buildings().has(red_factory) or game.forces._world_buildings.has(red_factory):
		failures += 1
		printerr("FAIL: opposing freight resolves Red's own buildings without adding them to Blue's combat/sensor building dictionary")
	for tick in 18000:
		game._physics_process(1.0/60.0)
		if factories.values().all(func(b): return int(b.get("stores",{}).get("steel",0)) > 0): break
		if tick % 3600 == 0: await process_frame
	for site: String in factories:
		if int(factories[site].get("stores",{}).get("steel",0)) <= 0:
			failures += 1
			printerr("FAIL: ",site," automatic Cargo Trucks deliver real Steel from the site's stock to its factory through normal world ticks")
	if game.review_steps.blue_south != game.review_steps.red_south:
		failures += 1
		printerr("FAIL: hauling must not add extra economy steps")
	for site: Dictionary in game.review_sites.values():
		site.production.neighbours.clear()
		site.production.commander_check = Callable()
	game.free()
	current_scene = null
	print("PASS test_two_site_review_hauling" if failures == 0 else "FAILED test_two_site_review_hauling")
	quit(0 if failures == 0 else 1)
