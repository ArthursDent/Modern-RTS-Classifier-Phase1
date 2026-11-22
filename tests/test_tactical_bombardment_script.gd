extends "res://tests/test_right_drag_formation.gd"

# Tactical Bombardment script (user's Formations deck, 2026-11-22): drone infantry hunt and kill with attack drones;
# artillery fires on what the group's ISR drone sees; only while the Commander-led group holds the formation.
func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	f._units.clear()
	f._enemies.clear()
	game.set_fog(false)
	game.diplomacy.advisor_level = 2
	f.commander_best_kills = 5
	game.production_view.production.add_building("training_complex",Vector2(300,430),true)
	var at := Vector2(300,330)
	var squad: String = f.add_product("drone_infantry",open_point(at))
	var infantry: String = f.add_product("infantry",open_point(at+Vector2(-20,10)))
	var gun: String = f.add_product("artillery_105",open_point(at+Vector2(-60,0)))
	f._units[gun].gun_deployment = 1.0 # Fixture: guns already laid.
	game.economy.stockpiles["uas_small_isr"] = 2
	game.economy.stockpiles["uas_small_attack"] = 2
	f.drone_economy = game.economy
	var cdr: String = f.add_product("commander",open_point(at+Vector2(-10,-10)))
	var foe: String = f.add_enemy_product("infantry",open_point(at+Vector2(100,0)))
	f._enemies[foe].hp = 1.0e9
	f._enemies[foe].max_hp = 1.0e9
	f._units[infantry].sight = 400.0
	f._update_observations()
	var spotter: String = f.launch_drone(squad,"isr")
	check(spotter != "","Fixture: an ISR drone is up")
	var ids := [squad,infantry,gun,cdr]
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	game.bind_commander_selection()
	var host := ""
	for id in ids:
		if f._units.has(id) and f._units[id].has("commander"): host = id
	check(host != "","Commander embedded")

	# Without the script nothing hunts or is told to fire (artillery still engages on its own).
	var told := false
	for i in 90:
		f.step(1.0/30)
		if f._units[gun].get("focus","") == foe: told = true
	check(f._units[squad].drones.get("fpv","") == "" and not told,"No script: no hunting and no call for fire")

	# Right-drag in Tactical Bombardment starts the script and shows it on the host.
	game.set_formation("tactical_bombardment")
	frame_at(at)
	var target := open_point(at+Vector2(10,0))
	var from: Vector2 = game.screen_position(target)
	right_drag(from,from+Vector2(0,-90))
	check(f._units[host].commander.get("script","") == "tactical_bombardment","Right-drag in the formation starts its script")
	f._units[squad].erase("destination")
	f._units[squad].destination = null
	for id in ids:
		if f._units.has(id): f._units[id].destination = null
	f._enemies[foe].position = f._units[squad].position+Vector2(60,0)
	f._units[gun].gun_deployment = 1.0 # The drag moved the guns; lay them again.
	f._units[gun].gun_action = ""
	f._units[gun].erase("focus")
	f._update_observations()
	told = false
	var hunted := false
	for i in 600:
		if f._units.has(spotter):
			f._units[spotter].position = f._enemies[foe].position+Vector2(-45,0)
			f._units[spotter].destination = null
		f.step(1.0/30)
		if f._units[gun].get("focus","") == foe: told = true
		var d: String = f._units[squad].drones.get("fpv","")
		if d != "" and f._units.has(d) and f._units[d].get("target","") == foe: hunted = true
	check(hunted,"Drone infantry launches an attack drone at the visible enemy")
	# Artillery also fires on its own when it sees a target, so run the script's call for fire on a ready gun directly.
	f._units[gun].reload = 0.0
	f._units[gun].erase("focus")
	f._units[spotter].position = f._enemies[foe].position+Vector2(-45,0)
	f._script_tactical_bombardment(f._units[host],f._units[host].commander)
	told = f._units[gun].get("focus","") == foe
	check(told,"The script calls fire on the visible enemy through the group's ISR drone")

	# Save/load keeps the script; a plain click-move ends it.
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and game.forces._units[host].commander.get("script","") == "tactical_bombardment","Script survives save/load")
	f = game.forces
	game.select_unit(host)
	var spot: Vector2 = game.screen_position(open_point(at+Vector2(0,30)))
	game.order_to_screen(spot)
	check(f._units[host].commander.get("script","") == "","A plain click-move ends the script")
	game.free()
	if failures == 0: print("PASS: Tactical Bombardment script hunts with attack drones and calls fire through the group's ISR drone")
	quit(1 if failures else 0)
