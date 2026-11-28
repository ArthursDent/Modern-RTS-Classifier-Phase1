extends SceneTree

const Map = preload("res://shared/two_site_map.gd")
const World = preload("res://shared/world.gd")
const Balance = preload("res://campaign/balance.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0
var game
var evidence := []
var native_templates := {}

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func open(site: String, template: String) -> void:
	print("CHECK: opening ",site," / ",template)
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":site,"template":template}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	print("CHECK: opened ",site," / ",template)

func step(seconds: float) -> void:
	# Physics-frame batches run the actual normal-world tick. Cosmetic frames are
	# omitted between fixed ticks, as when normal physics catches up with rendering.
	await physics_frame
	for i in roundi(seconds*60): game._physics_process(1.0/60.0)

func normalized_state() -> Dictionary:
	var snapshot := Save.snapshot(game)
	snapshot.erase("camera")
	return snapshot

func state_differences(a: Variant, b: Variant, path := "", result: Array = []) -> Array:
	if result.size() >= 20: return result
	if a is Dictionary and b is Dictionary:
		for key: Variant in a:
			if not b.has(key): result.append(path+" missing "+str(key))
			elif a[key] != b[key]: state_differences(a[key],b[key],path+"/"+str(key),result)
		for key: Variant in b:
			if not a.has(key): result.append(path+" unexpected "+str(key))
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			if a[i] != b[i]: state_differences(a[i],b[i],path+"/"+str(i),result)
	elif a != b:
		result.append(path+": expected "+var_to_str(a)+" actual "+var_to_str(b))
	return result

func check_replay(expected: Dictionary, label: String) -> void:
	var actual := normalized_state()
	if actual != expected:
		printerr("REPLAY DIFFERENCES: ",state_differences(expected,actual,"",[]))
	check(actual == expected,label)

func source_check(site: String, template: String) -> void:
	var source: Dictionary = game.map_source_snapshot
	var buildings: Dictionary = game.production_view.production.buildings
	var mobile: Array = game.player_units().values().filter(func(u): return u.kind != "delivery_truck")
	check(buildings.size() == (2 if template == "normal" else 10),site+" building count") # Including its Export Hub.
	check(buildings.values().filter(func(b): return b.get("export_hub",false)).size() == 1,site+" Export Hub")
	check(mobile.size() == (2 if template == "normal" else (4 if site.begins_with("red") else 5)),site+" formation count")
	check(game.economy.gold == source.gold and game.economy.stockpiles == source.stocks,site+" complete stocks preserved")
	check(game.economy.population == source.population and game.economy.working_age == source.working_age,site+" population preserved")
	var offset: Vector2 = Map.site_anchor(site)-source.anchor
	for old: Dictionary in source.buildings.values():
		var id: String = site+"_"+old.id
		check(buildings.has(id),site+" stable building identity")
		if not buildings.has(id): continue
		var new: Dictionary = buildings[id]
		for key: String in old:
			if key in ["id","position","rally"]: continue
			check(new.get(key) == old[key],site+" preserves building "+key)
		if old.kind not in ["refinery","oil_well"]:
			check(new.position.is_equal_approx(old.position+offset),site+" translated building")
	for old: Dictionary in source.units.values():
		if old.kind == "delivery_truck": continue
		var id: String = site+"_"+old.id
		check(game.player_units().has(id),site+" stable mobile identity")
		if not game.player_units().has(id): continue
		var new: Dictionary = game.player_units()[id]
		for key: String in old:
			if key in ["id","position","home_position"]: continue
			check(new.get(key) == old[key],site+" preserves unit "+key)
		check(new.position.is_equal_approx(old.position+offset),site+" translated mobile")
		check(new.home_site_id == site,site+" permanent home")
	if site.begins_with("red"):
		check(game.forces._units.is_empty(),"Red remains in native Red roster")
		var refinery: Array = buildings.values().filter(func(b): return b.kind == "refinery")
		check(refinery.size() == 1 and refinery[0].position.is_equal_approx(Map.site_anchor(site)+Vector2(-208.3333333333,125)/World.METRES_PER_UNIT),"Red refinery compacted")
	if template == "prepared":
		check(buildings.values().any(func(b): return b.kind == "refinery" and game.production_view.production.oil.connected(game.production_view.production,b.id)),site+" prepared oil connection")
	check(game.commander == null and game.map_view != null,site+" gated scene with rendering")
	check(game.mining.deposits.size() == 42,"24 starting + 18 neutral mineral nodes")
	check(game.production_view.production.oil.reservoirs.size() == 30,"24 starting + six neutral oil reservoirs")
	check(game.fog.size_px == Vector2i(2500,1500),"Fog covers the complete map")
	check(World.BOUNDS == Rect2(0,0,2400,1440),"Continuous bounds")
	check(game.terrain.visible == false,"Legacy heightfield hidden")
	check(game.commander_label.text.contains("Map development scenario: one active site"),"Development gate is visible in HUD")
	game._sync_deposits()
	for deposit: Dictionary in game.mining.deposits:
		if deposit.resource == "rare_earth": check(not game.deposit_labels[deposit.id].text.contains("road in"),"No obsolete road prerequisite in new-map labels")
	var key: String = "normal_blue" if template == "normal" else "prepared_"+game.player_side()
	if native_templates.has(key):
		var native: Dictionary = native_templates[key]
		check(source.gold == native.gold and source.stocks == native.stocks and source.population == native.population and source.working_age == native.working_age,"Independent native start economy "+key)
		for old: Dictionary in native.buildings.values():
			var matches: Array = buildings.values().filter(func(b): return b.kind == old.kind)
			check(matches.size() == 1,"Native building present "+old.kind)
			if matches.is_empty(): continue
			for field: String in old:
				if field in ["id","rally","position","attended","repairing"]: continue
				check(matches[0].get(field) == old[field],"Independent native building "+old.kind+" "+field)
		for old: Dictionary in native.units.values():
			if old.get("structure",false) or old.kind == "delivery_truck": continue
			var matches: Array = source.units.values().filter(func(u): return u.get("variant","") == old.get("variant","") and u.kind != "delivery_truck")
			check(matches.size() == 1,"Native formation present "+str(old.get("variant","")))
			if matches.is_empty(): continue
			for field: String in old:
				if field in ["id","position","home_position","cover"]: continue
				check(matches[0].get(field) == old[field],"Independent native unit "+str(old.get("variant",""))+" "+field)

func capture_native_templates() -> void:
	Map.configure(false)
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	native_templates.normal_blue = native_template(game.production_view.production,game.forces._units,game.economy,Vector2(212,333))
	game.start_commander_test({},false)
	native_templates.prepared_blue = native_template(game.production_view.production,game.forces._units,game.economy,Vector2(212,333))
	native_templates.prepared_red = native_template(game.commander.red_production,game.forces._enemies,game.commander.red_economy,Vector2(940,290))
	game.free()
	current_scene = null
	await process_frame

func native_template(production, roster: Dictionary, economy, anchor: Vector2) -> Dictionary:
	return {"buildings":production.buildings.duplicate(true),"units":roster.duplicate(true),"gold":economy.gold,
		"stocks":economy.stockpiles.duplicate(true),"population":economy.population,"working_age":economy.working_age,"anchor":anchor}

func drive(site: String) -> void:
	var faction: String = game.player_side()
	var north: Vector2 = Map.site_anchor(faction+"_north")
	var south: Vector2 = Map.site_anchor(faction+"_south")
	# Offset 100m inside the approved 300m corridor, clear of starting buildings.
	north.x += 100.0/World.METRES_PER_UNIT
	south.x = north.x
	var id: String = game.forces.add_controlled_product("technical",north)
	check(id != "","Technical uses catalogue constructor")
	if id == "": return
	game.economy.stockpiles.fuel = 100
	game.focus = World.to_metres(south)
	game.altitude = 1800
	game._update_camera()
	game.select_unit(id)
	check(game.order_to_screen(game.screen_position(south)),"Normal world move handler accepts corridor drive")
	var unit: Dictionary = game.player_units()[id]
	var time := 0.0
	await physics_frame
	while unit.destination != null and time < 130:
		game._physics_process(1.0/60.0)
		time += 1.0/60.0
	# The movement integrator reaches the exact destination (zero arrival radius).
	# One fixed tick plus float/picking error bounds the arrival measurement.
	check(time < 130,site+" drives the open 3500m corridor in about 120 s: "+str(time))
	check(unit.position.distance_to(south) < 0.01,site+" corridor endpoint")
	check(unit.home_site_id == site,"Crossing territories keeps permanent home")
	evidence.append({"site":site,"drive_seconds":time,"distance_m":3500,"fixed_tick":1.0/60})

func replay(site: String) -> void:
	var home: Vector2 = Map.site_anchor(site)
	var id: String = game.forces.add_controlled_product("technical",home+Vector2(30,0))
	check(id != "","Replay Technical exists")
	if id == "": return
	check(game.forces.submit_move(id,home+Vector2(30,100)),"Replay move accepted")
	await step(0.75)
	var saved := Save.snapshot(game)
	check(game.save_game("user://two_site.dat"),"Native world save succeeds")
	await step(2.0)
	var expected := normalized_state()
	check(game.load_game("user://two_site.dat"),"Native world load succeeds")
	await step(2.0)
	check_replay(expected,site+" exact authoritative mid-move replay")
	var before := normalized_state()
	var invalid := saved.duplicate(true)
	invalid.scenario.revision = -1
	check(Save.restore(game,invalid) != "" and normalized_state() == before,"Unknown scenario revision rejected atomically")
	invalid = saved.duplicate(true)
	invalid.version = 55
	check(Save.restore(game,invalid) != "" and normalized_state() == before,"Save55 rejected atomically")

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	await capture_native_templates()
	var development_save := {}
	for site: String in ["blue_north","blue_south","red_north","red_south"]:
		for template: String in (["normal","prepared"] if site.begins_with("blue") else ["prepared"]):
			await open(site,template)
			source_check(site,template)
			# Picking uses the same analytic ground, including rear corners and hills.
			for point: Vector2 in [Vector2(15,15),Vector2(1425,1425),Map.point([1215,1750]),Map.site_anchor(site)]:
				game.focus = World.to_metres(point)
				game._update_camera()
				var picked: Variant = game.screen_to_theatre(game.screen_position(point))
				check(picked != null and picked.distance_to(point) < 0.1,"Analytic ground picking "+site)
			if site in ["blue_north","red_north"] and template == "prepared": await drive(site)
			await replay(site)
			development_save = Save.snapshot(game)
			game.free()
			current_scene = null
			await process_frame
	# Start an ordinary world after a development scene, then load in both
	# directions. Saved scenario metadata, rather than launch arguments, wins.
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	check(not Map.enabled and game.player_units().size() == 2 and game.production_view.production.buildings.size() == 1,"Fresh normal world resets previous development definition")
	var legacy_save := Save.snapshot(game)
	check(Save.restore(game,development_save) == "","Load development save into a legacy launch")
	check(Map.enabled and game.map_site_id == "red_south" and game.player_side() == "red" and game.mining.deposits.size() == 42,"Saved Red development scenario overrides legacy launch")
	check(game.fog.size_px == Vector2i(2500,1500) and game.map_view != null,"Loaded map rebuilds fog and geography")
	check(game.oil_view.markers.size() == game.production_view.production.oil.reservoirs.size(),"Loading map removes legacy oil markers")
	check(Save.restore(game,legacy_save) == "","Load legacy scenario into development world")
	check(not Map.enabled and game.map_view == null and game.terrain.visible,"Legacy terrain and controls restore")
	check(World.BOUNDS == Rect2(Vector2(0,-540),Vector2(960,1620)),"Legacy theatre bounds restore")
	check(game.oil_view.markers.size() == game.production_view.production.oil.reservoirs.size(),"Loading legacy removes development oil markers")
	game.free()
	current_scene = null
	await process_frame
	Map.configure(false)
	DirAccess.make_dir_recursive_absolute("res://outputs/two-site-map")
	var file := FileAccess.open("res://outputs/two-site-map/world-map-evidence.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"failures":failures,"drives":evidence},"  "))
	file.close()
	if failures == 0: print("PASS: six live-main-scene templates, continuous terrain/picking, both-faction 120s drives and exact scenario save replay")
	quit(0 if failures == 0 else 1)
