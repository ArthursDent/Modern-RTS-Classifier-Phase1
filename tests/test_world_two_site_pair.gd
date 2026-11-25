extends "res://tests/test_world_two_site_access.gd"

# Two prepared same-team sites run at once in the main scene: independent stock and queues while the
# other site is viewed, builder-home payment and credit, per-site Fuel and exact save replay.

func records() -> Dictionary:
	return game.registry.records

func building(site: String, kind: String) -> Dictionary:
	for b: Dictionary in records()[site].production.buildings.values():
		if b.kind == kind: return b
	check(false,site+" has no "+kind)
	return {}

func press_tab() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_TAB
	event.pressed = true
	game._input(event)

func state() -> Dictionary:
	var snapshot := Save.snapshot(game)
	snapshot.erase("camera")
	return snapshot

func pair_case(faction: String) -> void:
	var north := faction+"_north"
	var south := faction+"_south"
	await open(north,"prepared_pair")
	check(game.registry != null and game.registry.active == north,faction+" pair starts at the requested site")
	if game.registry == null: return
	for site: String in [north,south]:
		check(records()[site].production.buildings.size() == 8,site+" has its eight prepared buildings")
		check(records()[site].economy.gold == 600,site+" has its own 600 gold")
		var p = records()[site].production
		check(p.oil.connected(p,building(site,"refinery").id),site+" prepared oil connection")
	check(records()[north].production.oil == records()[south].production.oil,"One shared pipe network")
	var north_center := building(north,"construction_center")
	var south_center := building(south,"construction_center")

	# Queue at north, Tab, queue at south: each pays alone and both deploy.
	var south_gold: float = records()[south].economy.gold
	game.production_view.select(north_center.id)
	game.production_view.queue_product("bulldozer")
	check(north_center.queue.size() == 1,faction+" north queue accepted")
	check(records()[south].economy.gold == south_gold,"North order leaves south gold alone")
	var north_gold: float = records()[north].economy.gold
	check(north_gold < 600,"North paid")
	press_tab()
	check(game.registry.active == south and game.focus.is_equal_approx(World.to_metres(south_center.position)),"Tab views the other Center")
	check(game.economy == records()[south].economy,"HUD stock follows the viewed site")
	game.production_view.select(south_center.id)
	game.production_view.queue_product("bulldozer")
	check(south_center.queue.size() == 1 and records()[north].economy.gold == north_gold,"South order pays and queues alone")
	var before: Array = game.player_units().keys()

	# Save mid-queue and replay exactly.
	await step(3)
	check(game.save_game("user://two_site_pair.dat"),"Pair save succeeds")
	var saved := Save.snapshot(game)
	await step(5)
	var expected := state()
	check(game.load_game("user://two_site_pair.dat"),"Pair load succeeds")
	await step(5)
	check(state() == expected,faction+" exact mid-queue replay of both sites")
	if state() != expected:
		for key: String in expected:
			if state().get(key) != expected[key]: printerr("DIFF ",key)
	var invalid := saved.duplicate(true)
	invalid.sites = {}
	var held := state()
	check(Save.restore(game,invalid) != "" and state() == held,"Missing site registry rejected atomically")
	invalid = saved.duplicate(true)
	invalid.version = 56
	check(Save.restore(game,invalid) != "" and state() == held,"Save 56 rejected atomically")

	north_center = building(north,"construction_center")
	south_center = building(south,"construction_center")
	await step(90)
	var made: Array = game.player_units().keys().filter(func(id): return not before.has(id))
	var homes: Array = made.map(func(id): return game.player_units()[id].home_site_id)
	check(north_center.queue.is_empty() and south_center.queue.is_empty(),"Both queues finished while one site was viewed")
	check(homes.count(north) == 1 and homes.count(south) == 1,faction+" each new unit belongs to its producing site: "+str(homes))

	# A south Bulldozer taken to the north pays from south and credits south.
	game.production_view.select(north_center.id)
	var dozers: Array = game.player_units().values().filter(func(u): return u.get("builder",false) and u.home_site_id == south)
	check(not dozers.is_empty(),"South Bulldozer exists")
	var dozer: Dictionary = dozers[0]
	var spot := Vector2(INF,INF)
	for radius in range(40,200,10):
		for k in 24:
			var at: Vector2 = north_center.position+Vector2.from_angle(k*TAU/24.0)*radius
			if spot.x == INF and records()[south].production.placement_error("barracks",at) == "":
				spot = at
	check(spot.x != INF,"Legal north-area spot")
	dozer.position = spot+Vector2(0,12)
	dozer.destination = null
	dozer.route = PackedVector2Array()
	records()[south].economy.gold = 1000
	records()[north].economy.gold = 1000
	game.select_unit(dozer.id)
	check(game.registry.active == south,"Selecting a south Bulldozer makes south pay")
	game.focus = World.to_metres(spot)
	game.altitude = 300
	game._update_camera()
	var count: int = records()[south].production.buildings.size()
	game.production_view.begin_placing("barracks")
	check(game.production_view.try_place(game.screen_position(spot)),"Normal placement handler accepts the remote build")
	check(records()[south].production.buildings.size() == count+1,"Remote building joins south")
	var cost: float = game.ProductionView.Data.BUILDINGS.barracks.cost
	check(records()[south].economy.gold == 1000-cost and records()[north].economy.gold == 1000,"Builder home paid; north untouched")
	var placed: Dictionary = records()[south].production.buildings.values()[-1]
	check(placed.credited_site_id == south,"Remote building credited to the builder's home")
	check(records()[north].production.placement_error("barracks",placed.position) != "","The other site cannot build on top of it")
	press_tab()
	check(game.registry.active == north,"View back north during construction")
	await step(90)
	check(records()[south].production.operational(placed.id),"South construction finishes while north is viewed")

	# Fuel is charged to, and runs out at, the driver's home site.
	for site: String in [north,south]: records()[site].economy.stockpiles.fuel = 50
	records()[south].economy.stockpiles.fuel = 0
	await step(1)
	var drivers := {}
	for unit: Dictionary in game.player_units().values():
		if game.forces.burns_fuel(unit): drivers[unit.home_site_id] = unit
	check(drivers.has(north) and drivers.has(south),"A vehicle at each site")
	if drivers.size() == 2:
		check(game.forces.out_of_fuel(drivers[south]) and not game.forces.out_of_fuel(drivers[north]),"Only the dry site's vehicles run out")

	var pair := Save.snapshot(game)
	game.free()
	current_scene = null
	await process_frame
	# A pair save restores into a single-site launch, and a single-site save into a pair.
	await open(north,"prepared")
	var single := Save.snapshot(game)
	check(Save.restore(game,pair) == "" and game.registry != null and game.registry.records.size() == 2,"Pair save loads into a single-site launch")
	await step(1)
	check(Save.restore(game,single) == "" and game.registry == null and game.forces.site_fuel.is_empty(),"Single-site save clears the pair")
	await step(1)
	check(game.production_view.production.buildings.size() == 8,"Single site restored")
	game.free()
	current_scene = null
	await process_frame

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for faction: String in ["blue","red"]:
		await pair_case(faction)
	Map.configure(false)
	if failures == 0: print("PASS: simultaneous prepared pairs keep separate stock, queues, builder-home credit, Fuel and exact save replay")
	quit(0 if failures == 0 else 1)
