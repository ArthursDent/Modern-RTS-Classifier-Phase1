extends SceneTree

# Project 1 slice 2a (planning/three-projects.md): the fronts start gives each side a rear base at its hub
# (Barracks, Logistics Center, Construction Center with a Bulldozer, Gold Mine with a Miner, Vehicle Factory, an
# Oil Well piped to its Refinery). Tab runs hub, north, south; all three share one economy, which accrues once.
const Map = preload("res://shared/two_site_map.gd")
const World = preload("res://shared/world.gd")
const Save = preload("res://world/world_save.gd")
const Mining = preload("res://campaign/mining.gd")
const KINDS := ["barracks","construction_center","gold_mine","logistics_center","oil_well","rail_station","refinery","vehicle_factory"]
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func hub_checks(label: String) -> void:
	var records: Dictionary = game.registry.records
	check(records.keys().slice(0,3) == ["blue_hub","blue_north","blue_south"],label+": the hub is a third location, first (then the enemy outposts, slice 3a): %s" % [records.keys()])
	var hub: Dictionary = records.get("blue_hub",{})
	if hub.is_empty(): return
	var production = hub.production
	var kinds: Array = production.buildings.values().map(func(b): return b.kind)
	kinds.sort()
	check(kinds == KINDS,label+": the rear base has the agreed buildings: %s" % [kinds])
	# The Export Hub stands apart, on the rear edge (2026-11-28).
	check(production.buildings.values().all(func(b): return production.operational(b.id) and (b.get("export_hub",false) or b.position.distance_to(Map.hub_anchor("blue"))*World.METRES_PER_UNIT < 300.0)),label+": every hub building is finished, inside the hub clearing")
	var well: Dictionary = production.buildings.values().filter(func(b): return b.kind == "oil_well")[0]
	check(production.oil.connected(production,well.id),label+": the hub's Oil Well is piped to its Refinery")
	var units: Array = game.forces._units.values().filter(func(u): return u.get("home_site_id","") == "blue_hub").map(func(u): return u.get("variant",u.kind))
	units.sort()
	var trucks := units.count("cargo_truck")
	units = units.filter(func(k): return k != "cargo_truck")
	check(units == ["bulldozer","miner"],label+": the hub starts with one Bulldozer and one Miner: %s" % [units])
	check(trucks == (0 if label == "Start" else 2),label+": the hub's Logistics Center brings its two Cargo Trucks once running (%d)" % trucks)
	check(records.values().all(func(r): return is_same(r.economy,hub.economy)) and game.registry.shared_economy,label+": hub and both fronts share one economy")

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	hub_checks("Start")
	check(game.registry.active == "blue_north","The game opens at the north front")
	# Tab: north, south, hub, north.
	var seen: Array = []
	for i in 3:
		game.switch_site()
		seen.append(game.registry.active)
	check(seen == ["blue_south","blue_hub","blue_north"],"Tab runs north, south, hub, north: %s" % [seen])
	game.switch_site()
	game.switch_site()
	check(game.registry.active == "blue_hub" and game.focus.distance_to(World.to_metres(Map.hub_anchor("blue"))) < 300.0,"Tab brings the camera to the hub")
	# The shared economy accrues once a tick: 60 gold a minute base income gives 1 gold a second, plus each
	# operational Gold Mine's baseline at every location.
	var economy = game.economy
	economy.income_per_minute = 60.0
	var baseline := 0.0
	for record: Dictionary in game.registry.records.values(): baseline += game.mining.baseline_rate(record.production)
	var gold: float = economy.gold
	for i in 20: game._physics_process(0.05)
	var gained: float = economy.gold-gold
	baseline += game.registry.held_outposts()*economy.outpost_gold_rate()/60.0 # Slice 2c: each held outpost pays too.
	check(absf(gained-(1.0+baseline)) < 0.2,"Income accrues once a second, not once per location (gained %.2f, expected %.2f)" % [gained,1.0+baseline])
	# The hub's Miner works the hub's deposit.
	var deposit: Dictionary = game.mining.deposit_by_id("blue_hub:GOLD")
	check(not deposit.is_empty() and deposit.owner == "blue","The hub has its own Blue gold deposit")
	var full := Mining.remaining(deposit)
	for i in 1800:
		game._physics_process(0.05)
		if Mining.remaining(deposit) < full: break
	check(Mining.remaining(deposit) < full,"The hub's Miner works the hub's deposit")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "","A fronts game with its hub restores")
	hub_checks("Restored")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: rear base at the hub, Tab through three locations, one shared economy, save")
	quit(1 if failures > 0 else 0)
