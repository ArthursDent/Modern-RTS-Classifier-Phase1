extends SceneTree

# Merge stage 7: one save for the whole world. A save taken mid-game (queues,
# a moving unit, a raid in progress, spent gold) restores exactly, and play
# continues identically to a game that never reloaded.
const WorldSave = preload("res://world/world_save.gd")
const PATH := "user://test_world_save.dat"
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func step(seconds: float) -> void:
	for i in roundi(seconds*60):
		game._physics_process(1.0/60)

func state() -> String:
	var data := WorldSave.snapshot(game)
	data.erase("camera")
	return var_to_str(data)

func _open() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame

func _run() -> void:
	await _open()
	# Build up a busy mid-game state.
	var view = game.production_view
	var barracks_id: String = view.production.add_building("barracks",Vector2(300,333),true)
	var factory_id: String = view.production.add_building("vehicle_factory",Vector2(340,333),true)
	var uav_id: String = view.production.add_building("uav_factory",Vector2(380,333),true)
	view.production.buildings[uav_id].uav_level = 2
	view.production.buildings[uav_id].upgrade_remaining = 17.0
	view.production.buildings[uav_id].uas_small_isr_progress = 0.75
	view.sync(0.0)
	var barracks: Dictionary = view.production.buildings[barracks_id]
	var factory: Dictionary = view.production.buildings[factory_id]
	barracks.hp = 277.0
	game.economy.gold = 900.0
	game.economy.stockpiles.steel = 1
	view.select(barracks.id)
	view.queue_product("infantry")
	view.queue_product("engineer")
	view.select(factory.id)
	view.queue_product("technical")
	game.forces.field.place("bunker",Vector2(300,330))
	var tech: String = game.forces.add_product("technical",Vector2(220,280))
	game._sync_units(0.0)
	game.forces.submit_move(tech,Vector2(330,320))
	game.forces.raid()
	step(12.0)
	view.production.buildings[uav_id].upgrade_remaining = 5.0
	game.economy.stockpiles.uas_small_isr = 9
	game.focus = Vector2(1000,2000)
	game.altitude = 640.0
	game.tilt = 20.0
	game.selected_id = tech
	var enemies_alive: int = game.forces._enemies.size()
	check(game.forces.raiding and enemies_alive >= 3,"A raid is in progress when saving")
	check(game.diplomacy.negotiate("steel",game.economy) == "","Supplier agreements use the saved economy")
	game.economy.stockpiles.steel = 7
	check(game.diplomacy.order_import("steel",10,game.economy,game.forces) == "","A pending import is added before saving")
	view.select(barracks.id)
	check(view.production.queue_javelin_infantry(barracks.id,game.economy),
		"A queued Javelin infantry order is present before saving")
	game.selected_id = tech
	var trainee_id: String = game.forces.add_product("infantry",barracks.position+Vector2(30,0))
	check(view.production.start_javelin_training(trainee_id,game.forces,game.economy) == "",
		"An in-progress Javelin rearm is present before saving")
	var equipped_id: String = game.forces.add_product("infantry",barracks.position+Vector2(-30,0))
	check(game.forces.equip_javelin(equipped_id),"A Javelin-equipped unit is present before saving")
	check(game.save_game(PATH),"Saving writes the file")
	# A folder where the temporary file belongs makes the next write fail.
	var kept := FileAccess.get_file_as_bytes(PATH)
	DirAccess.make_dir_absolute(PATH+".tmp")
	check(not WorldSave.write({"version":0},PATH) and FileAccess.get_file_as_bytes(PATH) == kept,"A failed write keeps the previous save")
	DirAccess.remove_absolute(PATH+".tmp")
	check(WorldSave.write({"version":0},PATH) and FileAccess.get_file_as_bytes(PATH) != kept and not FileAccess.file_exists(PATH+".tmp"),"A good write replaces the save and leaves no temporary file")
	game.forces._units[tech]["move_cohort"] = 7
	check(game.save_game(PATH),"Saving over an existing save works")
	var saved := state()
	var roster_ids: Array = game.forces.snapshot_for("blue").map(func(u): return u.id)

	# Reference future: carry on without reloading.
	step(30.0)
	var future := state()
	check(future != saved,"Play changes the state")

	# Rewind to the save and compare, view by view.
	game.forces._next_cohort = 1 # As in a freshly started game.
	check(game.load_game(PATH),"Loading succeeds")
	check(game.forces.alloc_move_cohort() == 8,"A new group move cannot join a saved group")
	check(state() == saved,"Loaded state equals the saved state")
	check(game.focus == Vector2(1000,2000) and is_equal_approx(game.altitude,640.0) and is_equal_approx(game.tilt,20.0) and game.selected_id == tech,"Camera and selection restored")
	check(game.unit_nodes.keys().size() == roster_ids.size() and roster_ids.all(func(id): return game.unit_nodes.has(id)),"Every unit has a rebuilt view")
	check(view.nodes.size() == view.production.buildings.size(),"Every building has a rebuilt view")
	check(view.production.buildings[barracks.id].queue.size() == 3
		and view.production.buildings[barracks.id].queue[2].get("upgrade","") == "javelin"
		and view.production.buildings[factory.id].queue.size() == 1,"Queues and Javelin order restore with their timers")
	check(view.production.buildings[barracks.id].hp == 277.0 and view.production.buildings[barracks.id].armor == 0.0,
		"Building damage and zero armor restore exactly: %s" % view.production.buildings[barracks.id])
	check(view.production.buildings[uav_id].uav_level == 2
		and is_equal_approx(view.production.buildings[uav_id].upgrade_remaining,5.0)
		and is_equal_approx(game.economy.stockpiles.uas_small_isr,9.0),
		"UAV Factory upgrade progress and drone stock restore exactly: %s, stock %d" % [
			view.production.buildings.get(uav_id,{}),game.economy.stockpiles.uas_small_isr])
	check(is_equal_approx(game.forces._units[trainee_id].javelin_training_remaining,30.0)
		and game.forces._units[trainee_id].javelin_barracks == barracks_id
		and game.forces._units[equipped_id].get("javelin",false)
		and is_equal_approx(game.forces._units[equipped_id].secondary.armor_pen,1.0),
		"Javelin rearm progress, Barracks assignment and equipped weapon restore exactly")
	check(game.forces.field.structures.has(game.forces.field.cell_at(Vector2(300,330))),"Bunker restored")
	check(game.forces.raiding and game.forces._enemies.size() == enemies_alive,"Raid restored")
	check(game.forces._neutrals.size() == 4 and game.economy.stockpiles.steel == 7
		and game.economy.stockpiles.uas_small_isr == 9
		and game.diplomacy.agreements.steel and game.diplomacy.orders.size() == 1,
		"Neutral trucks, stockpiles, supplier agreements and orders are restored: %d / %s / %s" % [
			game.forces._neutrals.size(),game.economy.stockpiles,game.diplomacy.export_state()])
	await process_frame
	step(30.0)
	check(state() == future,"After loading, the next 30 s play out identically to the game that never reloaded")

	# Refusals leave the game untouched.
	var before := state()
	for case in [["missing",null],["garbage text","not a save at all"],["old version",{"version":0}],["incomplete",{"version":WorldSave.VERSION}],["wrong type",[1,2,3]]]:
		var path := "user://test_world_save_bad.dat"
		if case[1] != null:
			var f := FileAccess.open(path,FileAccess.WRITE)
			f.close()
			if case[1] is String:
				var raw := FileAccess.open(path,FileAccess.WRITE)
				raw.store_string(case[1])
			else:
				WorldSave.write(case[1],path)
		else:
			DirAccess.remove_absolute(path)
		check(WorldSave.load_into(game,path) != "","Bad save is refused: %s" % case[0])
	check(state() == before,"Refused loads change nothing")
	check(not game.load_game("user://no_such_save.txt") and game.notice.begins_with("Load failed"),"Missing save is reported to the player")

	# HUD and keys.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(WorldSave.PATH))
	game.save_button.pressed.emit()
	check(FileAccess.file_exists(WorldSave.PATH) and game.notice == "Game saved","Save button writes the default save")
	game.economy.gold = 5.0
	var key := InputEventKey.new()
	key.keycode = KEY_F9
	key.pressed = true
	game._unhandled_input(key)
	check(game.economy.gold != 5.0 and game.notice == "Game loaded","F9 loads the default save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(WorldSave.PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: world save round-trips units, enemies, neutral trucks, stockpiles, diplomacy, buildings, queues, economy and camera; reload plays on identically; bad saves refused")
	quit(1 if failures else 0)
