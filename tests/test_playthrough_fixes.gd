extends SceneTree

# Playthrough requests (user, 2026-11-26): building pads, the Miner crowding warning, a Refinery that keeps up with
# three Wells, and oil farther from the home bases.
const Fuel = preload("res://campaign/fuel.gd")
const Oil = preload("res://campaign/oil_network.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Match = preload("res://campaign/commander/match.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var production := Production.new()
	check(production.oil.reservoirs.all(func(r): return r.position.distance_to(Match.BASE) > 100.0 and r.position.distance_to(Match.RED_HOME) > 100.0),"No oil starts within 400 m of a home base")

	# Three Wells feed one Refinery at 18 Fuel/min; a fourth adds nothing.
	var at: Vector2 = Oil.centre(Oil.cell(production.oil.reservoirs[0].position))
	var wells: Array = production.oil.reservoirs.slice(0,1)
	for i in 4:
		var id := production.add_building("oil_well",at,true)
		production.buildings[id].workers = 20
	var refinery := production.add_building("refinery",at,true)
	production.buildings[refinery].workers = 20
	production.oil.pipes[Oil.cell(at)] = true
	production.oil.revision += 1
	check(is_equal_approx(Fuel.production_per_minute(production),18.0),"One Refinery caps at three Wells (%.1f)" % Fuel.production_per_minute(production))
	var fuel := Fuel.new()
	var economy := Economy.new()
	for i in 600: fuel.step(0.1,production,economy,0.0)
	check(fuel.fuel_made >= 17 and fuel.fuel_made <= 18,"The simulation makes that much in a minute (%d)" % fuel.fuel_made)

	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	view._sync_pads()
	var before: int = view.pad_nodes.size()
	check(before == view.production.buildings.size() and before > 0,"Every building stands on a pad")
	var extra: String = view.production.add_building("barracks",Vector2(300,300),true)
	view._sync_pads()
	check(view.pad_nodes.size() == before+1,"A new building gets one")
	view.production.buildings.erase(extra)
	view._sync_pads()
	check(view.pad_nodes.size() == before,"and loses it with the building")

	# Hovering a Miner at a crowded deposit says how much less it earns.
	var ids: Array = []
	for i in 5:
		var id: String = game.forces.add_product("miner",Vector2(300+i*6,320))
		game.forces._units[id]["mining"] = {"state":"loading","load":0.0,"goal":Vector2.ZERO,"deposit":"TEST"}
		ids.append(id)
	game.focus = preload("res://shared/world.gd").to_metres(game.forces._units[ids[4]].position)
	game.altitude = 150.0
	game._update_camera()
	game._sync_units(0.0)
	game.hover_probe = game.screen_position(game.forces._units[ids[4]].position)
	game._update_hover()
	check(game.hover_panel.visible and game.hover_label.text.contains("Earning less: 5 Miners") and game.hover_label.text.contains("64%"),"The crowded Miner's tooltip shows the loss: "+game.hover_label.text)
	game.hover_probe = game.screen_position(game.forces._units[ids[0]].position)
	game._update_hover()
	check(not game.hover_label.text.contains("Earning less"),"A full-rate Miner shows no warning")
	game.free()
	if failures == 0: print("PASS: pads, crowding tooltip, three-Well Refinery and oil distance")
	quit(1 if failures else 0)
