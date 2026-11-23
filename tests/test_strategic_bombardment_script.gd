extends "res://tests/test_right_drag_formation.gd"

# Strategic Bombardment (Level 3, user's Formations deck, 2026-11-22): medium/long-range drone teams hunt, an ISR
# drone spots for artillery, and the group's jets are the alternative while no enemy anti-air is visible.
const Formations = preload("res://campaign/formations.gd")

func _run() -> void:
	check(Formations.LEVELS.strategic_bombardment == 3 and Formations.needs_commander("strategic_bombardment") and Formations.SCRIPTS.has("strategic_bombardment"),"Strategic Bombardment is a Level 3 scripted shape")
	check(Formations.role_of({"has_drone":true,"variant":"uas_team_medium"}) == "drone_vehicle" and Formations.role_of({"has_drone":true,"variant":"drone_infantry","kind":"rifle"}) == "infantry","UAS teams are drone vehicles; Drone Infantry stays infantry")
	var offsets := Formations.template_offsets("strategic_bombardment",["artillery","jet","drone_vehicle","isr_drone","infantry"],Vector2.RIGHT,10.0)
	check(offsets[3].x > offsets[2].x and offsets[2].x > offsets[1].x and offsets[1].x > offsets[0].x,"ISR ahead of drone vehicles ahead of jets ahead of artillery")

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
	f.commander_best_kills = 15
	var complex_id: String = game.production_view.production.add_building("training_complex",Vector2(300,430),true)
	game.production_view.production.buildings[complex_id]["complex_level"] = 2
	var at := Vector2(300,330)
	var team: String = f.add_product("uas_team_medium",open_point(at))
	var jet: String = f.add_product("f18",open_point(at+Vector2(-20,-20)))
	var infantry: String = f.add_product("infantry",open_point(at+Vector2(-20,10)))
	f._units[jet].landed = true
	game.economy.stockpiles["uas_medium_isr"] = 2
	game.economy.stockpiles["uas_medium_attack"] = 2
	f.drone_economy = game.economy
	var cdr: String = f.add_product("commander",open_point(at+Vector2(-10,-10)))
	var foe: String = f.add_enemy_product("technical",open_point(at+Vector2(150,0)))
	f._enemies[foe].hp = 1.0e9
	f._enemies[foe].max_hp = 1.0e9
	f._units[infantry].sight = 400.0
	f._update_observations()
	var ids := [team,jet,infantry,cdr]
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	game.bind_commander_selection()
	var host := ""
	for id in ids:
		if f._units.has(id) and f._units[id].has("commander"): host = id
	check(host != "","Commander embedded")
	check(game.available_formations().has("strategic_bombardment"),"Level 3 unlocks Strategic Bombardment")
	game.set_formation("strategic_bombardment")
	frame_at(at)
	var from: Vector2 = game.screen_position(open_point(at+Vector2(10,0)))
	right_drag(from,from+Vector2(0,-90))
	check(f._units[host].commander.get("script","") == "strategic_bombardment","Right-drag starts the script")
	for id in ids:
		if f._units.has(id):
			f._units[id].destination = null
			f._units[id].route = PackedVector2Array()
	f._update_observations()
	var hunted := false
	var scrambled := false
	for i in 300:
		f.step(1.0/30)
		var d: String = f._units[team].drones.get("fpv","")
		if d != "" and f._units.has(d) and f._units[d].get("target","") == foe: hunted = true
		if not f._units[jet].get("landed",true): scrambled = true
	check(hunted,"The medium UAS team launches a medium attack drone at the visible enemy")
	check(scrambled,"With no anti-air visible the group's jet is sent up")

	# An enemy anti-air vehicle in view holds the jet back from calls for fire.
	var aa: String = f.add_enemy_product("s300",open_point(at+Vector2(140,20)))
	f._enemies[aa].hp = 1.0e9
	f._update_observations()
	f._units[jet].landed = false
	f._units[jet].erase("focus")
	f._units[jet].position = f._enemies[foe].position+Vector2(-20,0)
	f._units[jet].weapon_cd.cannon = 0.0
	var spotter: String = f._units[team].drones.get("isr","")
	check(spotter != "","The script itself launched the medium ISR drone that spots for the group")
	if spotter == "": spotter = f.launch_drone(team,"isr","medium")
	f._units[spotter].position = f._enemies[foe].position+Vector2(-45,0)
	f._script_bombard(f._units[host],f._units[host].commander,["medium","large"],true)
	check(f._units[jet].get("focus","") == "","Visible anti-air: the jet is not called")
	f._enemies[aa].hp = 0.0
	f._enemies.erase(aa)
	f._update_observations()
	f._units[spotter].position = f._enemies[foe].position+Vector2(-45,0)
	f._script_bombard(f._units[host],f._units[host].commander,["medium","large"],true)
	check(f._units[jet].get("focus","") == foe,"No anti-air: the jet is called onto the target")
	game.free()
	if failures == 0: print("PASS: Strategic Bombardment hunts with medium drones and uses jets only without visible anti-air")
	quit(1 if failures else 0)
