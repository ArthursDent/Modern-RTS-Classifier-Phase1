extends SceneTree

# Project 1 slice 2c (planning/three-projects.md): the fronts start's shared economy has a 10 gold a minute base income;
# each held forward outpost (not taken by the enemy) adds a flat 10 gold and
# 10 population a minute. Fall Back smoke refills at any Logistics Center; infantry kits are trained at a Barracks only.
const Map = preload("res://shared/two_site_map.gd")
const Save = preload("res://world/world_save.gd")
const Economy = preload("res://campaign/economy.gd")
const Balance = preload("res://campaign/balance.gd")
const Data = preload("res://campaign/production_data.gd")
const MapStart = preload("res://world/two_site_start.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func tick(seconds: float) -> void:
	for i in roundi(seconds/0.05): game._physics_process(0.05)

# Gold and population gained over one second, less the hub's own baseline (mining, growth) measured the same way.
func gained() -> Vector2:
	var economy = game.economy
	var before := Vector2(economy.gold,economy.population)
	tick(1.0)
	return Vector2(economy.gold,economy.population)-before

func logistics_center(site: String) -> Dictionary:
	return game.registry.records[site].production.buildings.values().filter(func(b): return b.kind == "logistics_center")[0]

func _run() -> void:
	check(Balance.load_workbook(),"The workbook loads")
	check(Data.SETTINGS.fronts_base_income == 10.0 and Data.SETTINGS.outpost_gold == 10.0 and Data.SETTINGS.outpost_population == 10.0,"The workbook supplies the outpost income settings")
	var rule := Economy.new()
	rule.income_per_minute = 250.0
	check(is_equal_approx(rule.outpost_gold_rate(),10.0),"An outpost adds a flat 10 g/min whatever the base rate")
	var gold := rule.gold
	rule.step_outposts(60.0,2)
	check(is_equal_approx(rule.gold-gold,20.0),"Two outposts add twice that (%.1f)" % (rule.gold-gold))

	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.auto_haul = false
	var economy = game.economy
	check(is_equal_approx(economy.income_per_minute,10.0),"The fronts start's base income is 10 g/min (%.1f)" % economy.income_per_minute)
	check(game.registry.held_outposts() == 2,"Both forward outposts are held at the start")
	var both := gained()
	# Lose the north outpost (slice 3a: held means not taken): it no longer pays.
	game.registry.outposts.blue_north.owner = "red"
	MapStart.flip_outpost(game,"blue_north")
	check(game.registry.held_outposts() == 1,"A lost outpost is not held")
	var one := gained()
	check(absf((both.x-one.x)-10.0/60.0) < 0.02,"Each held outpost adds 10 gold a minute (difference %.3f a second)" % (both.x-one.x))
	check(absf((both.y-one.y)-10.0/60.0) < 0.02,"Each held outpost adds 10 population a minute (difference %.3f a second)" % (both.y-one.y))
	var expected: float = (10.0+10.0)/60.0 # Base income plus one outpost.
	for record: Dictionary in game.registry.records.values(): expected += game.mining.baseline_rate(record.production)
	check(absf(one.x-expected) < 0.05,"With one outpost: base 10 + 10 g/min plus mining (%.3f, expected %.3f)" % [one.x,expected])

	# Rearmament at the south outpost's Logistics Center: a Javelin fitted there and spent smoke refilled.
	var centre: Dictionary = logistics_center("blue_south")
	var squads: Array = game.forces._units.values().filter(func(u): return u.get("home_site_id","") == "blue_south" and u.get("variant","") == "infantry")
	var squad: Dictionary = squads[0]
	squad.position = centre.position+Vector2(0.0,30.0)
	squad.destination = null
	squad["smoke_used"] = 1
	economy.gold = 1000.0
	game.registry.activate(game,"blue_south")
	var production = game.registry.records.blue_south.production
	var error: String = production.start_javelin_training(squad.id,game.forces,economy)
	check(error.begins_with("Needs an operational Barracks within"),"An outpost's Logistics Center does not train Javelins: "+error)
	tick(1.0)
	check(not squad.has("smoke_used"),"Its spent smoke is refilled at the Logistics Center")
	var barracks: Dictionary = game.registry.records.blue_hub.production.buildings.values().filter(func(b): return b.kind == "barracks")[0]
	squad.position = barracks.position+Vector2(0.0,30.0)
	squad.destination = null
	squad.route = PackedVector2Array()
	error = production.start_javelin_training(squad.id,game.forces,economy)
	check(error == "","The squad can be fitted near the hub's Barracks: "+error)
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "","The game restores mid-fit")
	check(is_equal_approx(game.economy.income_per_minute,10.0) and game.registry.held_outposts() == 1,"Base income and the lost outpost survive the save")
	squad = game.forces._units[squad.id]
	for i in 1200:
		game._physics_process(0.05)
		if game.forces.has_kit(squad,"javelin"): break
	check(game.forces.has_kit(squad,"javelin"),"The Javelin fit finishes at the Barracks")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: fronts income (10 g/min base, +10 gold and +10 population per held outpost), smoke at any Logistics Center, kits at a Barracks")
	quit(1 if failures > 0 else 0)
