extends SceneTree

# Focused verification for Gate 1: 4 starting points + 3 difficulties across Original, Two-site and Fronts.
const Balance = preload("res://campaign/balance.gd")
const Original = preload("res://tools/strategy_maps/original.gd")
const TwoSite = preload("res://tools/strategy_maps/two_site.gd")
const StartingPoints = preload("res://campaign/commander/starting_points.gd")
const DifficultyStrategy = preload("res://campaign/commander/difficulty_strategy.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _count_buildings(producer, kind: String) -> int:
	return producer.buildings.values().filter(func(b): return b.kind == kind).size()

func _count_units(roster: Dictionary, variant: String) -> int:
	return roster.values().filter(func(u): return not u.get("structure",false) and u.get("variant","") == variant).size()

func _check_start4_grants(label: String, controller, base_gold_blue: float, base_gold_red: float, game = null) -> void:
	_expect(absf(controller.blue_economy.gold - (base_gold_blue + 2000.0)) < 0.01, label+" blue start_4 gold")
	_expect(absf(controller.red_economy.gold - (base_gold_red + 2000.0)) < 0.01, label+" red start_4 gold")
	for side: String in ["blue","red"]:
		var producer = controller.red_production if side == "red" else controller.production
		var bank = controller.red_economy if side == "red" else controller.blue_economy
		var roster: Dictionary = controller.forces._enemies if side == "red" else controller.forces._units
		for kind: String in ["iron_mine","steel_mill","uav_factory","embassy","rare_earth_mine","chip_factory","munitions_foundry","helo_factory","air_factory","gold_mine"]:
			_expect(_count_buildings(producer,kind) >= 1, "%s %s missing building %s" % [label,side,kind])
		_expect(int(bank.stockpiles.get("steel",0)) >= 50, "%s %s steel stockpile" % [label,side])
		_expect(int(bank.stockpiles.get("advanced_munitions",0)) >= 10, "%s %s advanced_munitions stockpile" % [label,side])
		for uav_key: String in ["uas_small_isr","uas_small_attack","uas_medium_isr","uas_medium_attack","uas_large_isr","uas_large_attack"]:
			_expect(int(bank.stockpiles.get(uav_key,0)) >= 10, "%s %s %s stockpile" % [label,side,uav_key])
		var expected_units := {
			"anti_armor":2,"drone_infantry":2,"artillery_105":3,"bmp2":2,"ew_vehicle":1,
			"abrams":2,"chinook":1,"apache":1,"f18":1,"uas_team_medium":2,"artillery_155":2,
		}
		for variant: String in expected_units:
			_expect(_count_units(roster,variant) >= expected_units[variant], "%s %s %s count >= %d (got %d)" % [label,side,variant,expected_units[variant],_count_units(roster,variant)])
		var jets: Array = roster.values().filter(func(u): return u.get("variant","") == "f18")
		_expect(not jets.is_empty() and jets[0].get("home_pad","") != "", "%s %s f18 homed at air_factory" % [label,side])
		if side == "blue" and game != null and game.get("registry") != null:
			var air_ids: Array = producer.buildings.keys().filter(func(id): return producer.buildings[id].kind == "air_factory")
			_expect(not air_ids.is_empty() and game.registry.buildings.has(air_ids[0]), "%s blue air_factory registered in world registry" % label)

func _run() -> void:
	_expect(Balance.load_workbook(), "balance workbook loads")

	# 1. Original: all 4 starts + Hard vs Medium
	var o1 := Original.new({"red":"armor","blue":"infantry_rush","red_difficulty":"hard","blue_difficulty":"medium","start":"start_1","seed":2711,"time_limit":60.0,"match_id":"t-orig-1"})
	var o1_blue_gold: float = o1.blue_economy.gold
	var o1_red_gold: float = o1.red_economy.gold
	_expect(o1.provider is DifficultyStrategy and o1.provider.difficulty == "hard", "Original red hard provider")
	_expect(o1.blue_provider is DifficultyStrategy and o1.blue_provider.difficulty == "medium", "Original blue medium provider")
	var o1_view: Dictionary = o1.observation("red")
	_expect(o1_view.waypoints.has("gunline:enemy_base") and o1_view.waypoints.has("recon:enemy_base"), "Original Hard waypoints populated")
	_expect(o1.provider._secure(o1_view), "Original Hard secure=true without outposts")

	var o2 := Original.new({"red":"armor","blue":"drone_raid","red_difficulty":"hard","blue_difficulty":"easy","start":"start_2","seed":2711,"time_limit":60.0,"match_id":"t-orig-2"})
	_expect(absf(o2.blue_economy.gold - (o1_blue_gold + 500.0)) < 0.01, "Original start_2 +500g")
	_expect(_count_units(o2.forces._enemies,"artillery_105") >= 1 and _count_units(o2.forces._units,"drone_infantry") >= 2, "Original start_2 units")

	var o3 := Original.new({"red":"armor","blue":"turtle","red_difficulty":"hard","blue_difficulty":"medium","start":"start_3","seed":2711,"time_limit":60.0,"match_id":"t-orig-3"})
	_expect(absf(o3.blue_economy.gold - (o1_blue_gold + 1000.0)) < 0.01, "Original start_3 +1000g")
	_expect(_count_units(o3.forces._enemies,"bmp2") >= 2 and _count_units(o3.forces._enemies,"ew_vehicle") >= 1 and _count_units(o3.forces._enemies,"artillery_105") >= 3, "Original start_3 units")

	var o4 := Original.new({"red":"armor","blue":"air","red_difficulty":"hard","blue_difficulty":"medium","start":"start_4","seed":2711,"time_limit":60.0,"match_id":"t-orig-4"})
	_check_start4_grants("Original",o4,o1_blue_gold,o1_red_gold)
	for _t in 1800:
		o4._step()
		if o4.result != "": break
	_expect(o4.rejected.red.is_empty() and o4.rejected.blue.is_empty(), "Original start_4 Hard vs Medium zero rejected orders: "+str(o4.rejected))

	# 2. Two-site: start_1 baseline + start_4 Hard vs Medium
	var ts_game1 = load("res://tools/two_site_review/world.tscn").instantiate()
	ts_game1.map_options = {"site":"blue_south","template":"prepared"}
	root.add_child(ts_game1)
	current_scene = ts_game1
	ts_game1.set_physics_process(false)
	ts_game1.set_process(false)
	await process_frame
	ts_game1.prepare_opponents()
	ts_game1.review_quiet = true
	ts_game1.sim_only = true
	var ts1 := TwoSite.new(ts_game1,{"red":"armor","blue":"air","red_difficulty":"easy","blue_difficulty":"easy","start":"start_1","seed":2711,"time_limit":60.0,"match_id":"t-ts-1"})
	var ts1_blue_gold: float = ts1.blue_economy.gold
	var ts1_red_gold: float = ts1.red_economy.gold
	ts1.finish_review()
	for site: Dictionary in ts_game1.review_sites.values():
		site.production.neighbours.clear()
		site.production.commander_check = Callable()
	ts_game1.free()
	current_scene = null

	var ts_game4 = load("res://tools/two_site_review/world.tscn").instantiate()
	ts_game4.map_options = {"site":"blue_south","template":"prepared"}
	root.add_child(ts_game4)
	current_scene = ts_game4
	ts_game4.set_physics_process(false)
	ts_game4.set_process(false)
	await process_frame
	ts_game4.prepare_opponents()
	ts_game4.review_quiet = true
	ts_game4.sim_only = true
	var ts4 := TwoSite.new(ts_game4,{"red":"armor","blue":"air","red_difficulty":"hard","blue_difficulty":"medium","start":"start_4","seed":2711,"time_limit":60.0,"match_id":"t-ts-4"})
	_check_start4_grants("TwoSite",ts4,ts1_blue_gold,ts1_red_gold,ts_game4)
	for tick in 1200:
		if tick % 600 == 0: ts4.advance_review()
		ts_game4._physics_process(1.0/60.0)
		ts4.tick += 1
	_expect(ts4.rejected.red.is_empty() and ts4.rejected.blue.is_empty(), "TwoSite start_4 Hard vs Medium zero rejected orders: "+str(ts4.rejected))
	ts4.finish_review()
	for site: Dictionary in ts_game4.review_sites.values():
		site.production.neighbours.clear()
		site.production.commander_check = Callable()
	ts_game4.free()
	current_scene = null

	# 3. Fronts: start_1 baseline + start_4 Hard vs Medium
	var f_game1 = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	f_game1.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"air","red_difficulty":"hard","blue_difficulty":"medium","start":"start_1"}
	root.add_child(f_game1)
	current_scene = f_game1
	f_game1.set_physics_process(false)
	f_game1.set_process(false)
	await process_frame
	var f1_blue_gold: float = f_game1.commander.blue_economy.gold
	var f1_red_gold: float = f_game1.commander.red_economy.gold
	f_game1.free()
	current_scene = null

	var f_game4 = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	f_game4.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"air","red_difficulty":"hard","blue_difficulty":"medium","start":"start_4"}
	root.add_child(f_game4)
	current_scene = f_game4
	f_game4.set_physics_process(false)
	f_game4.set_process(false)
	await process_frame
	f_game4.sim_only = true
	_check_start4_grants("Fronts",f_game4.commander,f1_blue_gold,f1_red_gold,f_game4)
	for _s in 400:
		f_game4._physics_process(0.05)
	_expect(f_game4.commander.rejected.red.is_empty() and f_game4.commander.rejected.blue.is_empty(), "Fronts start_4 Hard vs Medium zero rejected orders: "+str(f_game4.commander.rejected))
	f_game4.free()
	current_scene = null

	if failures == 0:
		print("PASS: 4 starting points and 3 difficulties verified across Original, Two-site and Fronts")
		quit(0)
	else:
		printerr("FAILED with ",failures," failure(s)")
		quit(1)
