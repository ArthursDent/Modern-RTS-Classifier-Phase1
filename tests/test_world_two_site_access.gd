extends "res://tests/test_world_two_site_map.gd"

const Field = preload("res://campaign/battlefield.gd")
var access_evidence := []
var builder := ""

func grant_builder(at: Vector2) -> String:
	var id: String = game.forces.add_controlled_product("bulldozer",at)
	check(id != "","Logged development Bulldozer grant on Open ground")
	return id

func aim(at: Vector2, height := 850.0) -> Vector2:
	game.focus = World.to_metres(at)
	game.altitude = height
	game._update_camera()
	return game.screen_position(at)

func place(kind: String, at: Vector2, dozer: String) -> Dictionary:
	var p = game.production_view.production
	var previous: Array = p.buildings.keys()
	game.select_unit(dozer)
	game.production_view.begin_placing(kind)
	var accepted: bool = game.production_view.try_place(aim(at))
	check(accepted,"Normal world places "+kind+" at "+str(at)+": "+game.notice)
	if not accepted: return {}
	var added: Array = p.buildings.keys().filter(func(id): return id not in previous)
	check(added.size() == 1,"Exactly one paid building created")
	if added.is_empty(): return {}
	return p.buildings[added[0]]

func wait_built(building: Dictionary, limit: float) -> void:
	var elapsed := 0.0
	while not game.production_view.production.operational(building.id) and elapsed < limit:
		await step(1.0)
		elapsed += 1.0
	check(game.production_view.production.operational(building.id),"Dozer completes "+building.kind+" through world construction")

func replay_interval(seconds: float, label: String) -> void:
	check(game.save_game("user://two_site_access.dat"),label+" save succeeds")
	await step(seconds)
	var expected := normalized_state()
	check(game.load_game("user://two_site_access.dat"),label+" load succeeds")
	await step(seconds)
	check_replay(expected,label+" exact replay")

func approach(deposit: Dictionary) -> Vector2:
	# The actual definition's nearest passable Open approach, not a paved test road.
	var candidates: Array[Vector2] = []
	for radius: float in [20.0,30.0,40.0,50.0]:
		for k in 16:
			var at: Vector2 = deposit.position+Vector2.from_angle(k*TAU/16)*radius
			if World.terrain_at(at) == "Open" and World.passable(at,"technical"):
				candidates.append(at)
	candidates.sort_custom(func(a,b): return a.distance_squared_to(deposit.position) < b.distance_squared_to(deposit.position))
	check(not candidates.is_empty(),"Real Open approach exists "+deposit.id)
	return candidates[0] if not candidates.is_empty() else Vector2.ZERO

func test_deposit(deposit: Dictionary, index: int) -> void:
	deposit = game.mining.deposit_by_id(deposit.id)
	print("CHECK: world hauling ",deposit.id," from ",game.map_site_id)
	var p = game.production_view.production
	var open_at := approach(deposit)
	var dozer := grant_builder(open_at)
	if dozer == "": return
	var roads_before: Dictionary = Field.road_cells.duplicate()
	var mine := place("rare_earth_mine",deposit.position,dozer)
	if mine.is_empty(): return
	check(deposit.owner == game.player_side(),"Mine claimed by active faction")
	check(mine.credited_site_id == game.map_site_id,"Remote mine keeps builder home credit")
	if index == 0:
		await replay_interval(0.5,"Unfinished mine construction")
		mine = p.buildings[mine.id]
		deposit = game.mining.deposit_by_id(deposit.id)
	await wait_built(mine,120.0)
	# A 25-map-unit (~104m) Open approach leaves legal spacing for a processor.
	var sink_at: Vector2 = open_at
	var sink := place("chip_factory",sink_at,dozer)
	if sink.is_empty(): return
	await wait_built(sink,150.0)
	var miners: Array = game.player_units().values().filter(func(u): return u.get("miner",false) and u.get("resource","") == "rare_earth" and not u.has("tested_node"))
	check(not miners.is_empty(),"Mine includes its normal free Miner")
	if miners.is_empty(): return
	var miner: Dictionary = miners[-1]
	miner["tested_node"] = deposit.id
	game.select_unit(miner.id)
	check(game.mine_at_screen(aim(deposit.position)),"Normal world Miner assignment "+deposit.id)
	var before: float = game.mining.ree_delivered
	var saw_load := false
	var did_replay := false
	var seconds := 0.0
	# Include route travel, full load and processing, with generous tick overhead.
	var route: PackedVector2Array = World.route(miner.position,deposit.position,"technical",game.forces.field)
	var distance: float = miner.position.distance_to(deposit.position)+deposit.position.distance_to(sink.position)
	var limit: float = 200.0+distance/maxf(0.1,miner.speed*game.forces.move_scale())*2.0
	await physics_frame
	while game.mining.ree_delivered <= before and seconds < limit:
		game._physics_process(1.0/60.0)
		seconds += 1.0/60.0
		var job: Dictionary = miner.get("mining",{})
		if float(job.get("load",0)) > 0.0: saw_load = true
		if index == 0 and not did_replay and job.get("state","") == "to_mine" and float(job.get("load",0)) > 0:
			did_replay = true
			await replay_interval(0.5,"Miner returning with cargo")
			miner = game.player_units()[miner.id]
	check(saw_load and game.mining.ree_delivered > before,"Actual loading + return delivery "+deposit.id)
	# Only the normal free mine foundation may add passability cells.
	var pad_origin := Field.fine_key(deposit.position)
	var pad_count := 0
	for key: Vector2i in Field.road_cells:
		if roads_before.has(key): continue
		var offset: Vector2i = key-pad_origin
		check(offset.x >= -2 and offset.x < 2 and offset.y >= -2 and offset.y < 2,"No constructed approach road "+deposit.id)
		pad_count += 1
	check(game.forces.work_sites.values().all(func(w): return w.kind != "road"),"No road construction orders")
	var chips_before: int = game.mining.chips_made # The factory holds its output for collection.
	await step(15)
	check(game.mining.chips_made > chips_before,"Returned ore becomes Chips")
	access_evidence.append({"deposit":deposit.id,"site":game.map_site_id,"seconds_to_delivery":seconds,
		"free_foundation_pieces":pad_count,"constructed_approach_pieces":0,"road_orders":0,
		"delivered":game.mining.ree_delivered-before,"catalogue_gold_paid":game.ProductionView.Data.BUILDINGS.rare_earth_mine.cost+game.ProductionView.Data.BUILDINGS.chip_factory.cost,
		"initial_route_points":route.size(),"chip_stock":game.economy.stockpiles.semiconductor_chips})
	# Stop this Miner's further trips so each deposit's observation is independent.
	game.player_units()[miner.id].erase("mining")
	game.forces.controlled_units().erase(miner.id)

func flag_exclusions() -> void:
	for centre: Array in Map.definition().layout.capture_points:
		var point: Vector2 = Map.point(centre)
		check(game.production_view.production.placement_error("barracks",point,game.mining) != "","Flag excludes normal buildings")
		for kind: String in ["wall","trench","bunker","minefield"]:
			check(game.forces.work_error(kind,point,game.player_side()) != "","Flag excludes "+kind)

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for run_index in 2:
		var site := "blue_north" if run_index == 0 else "red_south"
		await open(site,"prepared")
		source_check(site,"prepared")
		# Explicit supplemental development funds; starting-state check precedes grants.
		game.economy.gold = 1000000
		game.economy.stockpiles.fuel = 100000
		flag_exclusions()
		var refineries: Array = game.production_view.production.buildings.values().filter(func(b): return b.kind == "refinery")
		await step(3.5)
		await replay_interval(2.0,"Refinery fractional processing "+site)
		var fuel_before: int = game.fuel.fuel_made
		await step(25.0)
		check(game.fuel.fuel_made > fuel_before,"Prepared live pipes pump/refine Fuel "+site)
		var deposits: Array = game.mining.deposits.filter(func(d): return d.get("resource","") == "rare_earth")
		check(deposits.size() == 14,"Four starting pairs and six neutral REE")
		for index in deposits.size():
			if index % 2 == run_index: await test_deposit(deposits[index],index)
		game.free()
		current_scene = null
		await process_frame
	Map.configure(false)
	DirAccess.make_dir_recursive_absolute("res://outputs/two-site-map")
	var file := FileAccess.open("res://outputs/two-site-map/world-access-evidence.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"failures":failures,"development_grants":{"gold_per_run":1000000,"fuel_per_run":100000,"dozers":"one at each tested Open approach"},"rare_earth":access_evidence},"  "))
	file.close()
	check(access_evidence.size() == 14,"All fourteen deposits exercised through world commands")
	if failures == 0: print("PASS: all fourteen no-road world mine construction/load/return/Chip chains; both-faction Fuel, exclusions and construction/cargo/refinery save replay")
	quit(0 if failures == 0 else 1)
