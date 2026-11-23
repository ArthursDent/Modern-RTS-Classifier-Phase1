extends "res://tests/test_right_drag_formation.gd"

# Level 2 formations (user's Formations deck, 2026-11-22): role-slot layouts that need a Commander in the group.
const Formations = preload("res://campaign/formations.gd")

func _run() -> void:
	check(Formations.LEVELS.tactical_bombardment == 2 and Formations.LEVELS.armor_open == 2 and Formations.LEVELS.balanced_open == 2 and Formations.needs_commander("armor_open") and not Formations.needs_commander("wedge"),"Three Level 2 shapes; only Level 2-3 need a Commander")
	check(Formations.role_of({"drone_role":"fpv"}) == "attack_drone" and Formations.role_of({"drone_role":"isr"}) == "isr_drone" and Formations.role_of({"variant":"apache"}) == "apache","Drone and Apache roles")

	# Tactical Bombardment: ISR drones furthest forward, then attack drones, infantry block, artillery at the rear.
	var roles := ["artillery","infantry","infantry","isr_drone","attack_drone","infantry","infantry","isr_drone","artillery","attack_drone"]
	var tb := Formations.template_offsets("tactical_bombardment",roles,Vector2.RIGHT,10.0)
	var ahead := func(i: int) -> float: return tb[i].x
	check(tb.size() == 10 and ahead.call(3) > ahead.call(4) and ahead.call(4) > ahead.call(1) and ahead.call(1) > ahead.call(0),"Bombardment: ISR ahead of attack drones ahead of infantry ahead of artillery")
	check(tb[3].y < 0.0 and tb[7].y > 0.0 and tb[0].y < 0.0 and tb[8].y > 0.0,"Pairs sit left and right")

	# Roles absent from a layout collapse; a lone role centres on its slots; leftovers go behind.
	var armor := Formations.template_offsets("armor_open",["armor","cavalry","jet","jet"],Vector2.RIGHT,10.0)
	check(armor.size() == 4 and armor[1].x > armor[0].x and armor[2].x < armor[0].x and armor[3].x < armor[0].x,"Cavalry ahead of armor; units without a slot (jets) go to the rear")
	var full := Formations.template_offsets("balanced_open",["infantry","infantry","armor","artillery"],Vector2.RIGHT,10.0)
	var open := Formations.template_offsets("armor_open",["infantry","infantry","armor","artillery"],Vector2.RIGHT,10.0)
	check(full[0].x < full[2].x and full[0].x > open[0].x-30.0,"Balanced Open Terrain gives infantry a rear row; Armor Open does not")

	# World: the shape is unlocked at Level 2, but a group without a Commander forms a Line.
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	f._enemies.clear()
	game.set_fog(false)
	game.diplomacy.advisor_level = 2
	f.commander_best_kills = 5
	game.production_view.production.add_building("training_complex",Vector2(300,400),true)
	check(game.formation_level() == 2 and game.available_formations().has("armor_open"),"Advisors L2 + complex + 5 kills unlock Level 2")
	var base := open_point(Vector2(300,330))
	var ids: Array = []
	for i in 3: ids.append(f.add_product("infantry",open_point(base+Vector2(-60,(i-1)*14.0))))
	var tank := f.add_product("abrams",open_point(base+Vector2(-80,30)))
	var truck := f.add_product("technical",open_point(base+Vector2(-80,-30)))
	ids.append_array([tank,truck])
	frame_at(base)
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	await process_frame
	game.set_formation("armor_open")
	check(game.formation == "armor_open" and game.active_formation(ids,false) == "line","Without a Commander in the group it falls back to a Line")
	await process_frame
	var roster = game.production_view.selection_roster
	check(roster.formation_label.text.begins_with("No Commander") and roster.formation_buttons["armor_open"].modulate != Color.WHITE,"The group panel warns, persistently, that the shape needs a Commander")
	var target := open_point(base+Vector2(60,0))
	var from: Vector2 = game.screen_position(target)
	var to: Vector2 = from+Vector2(0,-90)
	var direction: Vector2 = (game.screen_to_theatre(to)-game.screen_to_theatre(from)).normalized()
	right_drag(from,to)
	check(ids.all(func(id): return f._units[id].destination != null),"The group still moves (as a Line)")

	# With a Commander embedded in one of them the role layout is used: cavalry (technical) ahead of the tank.
	var cdr := f.add_product("commander",open_point(base+Vector2(-70,0)))
	game.select_unit(ids[0])
	for id in ids.slice(1) + [cdr]: game.toggle_unit(id)
	game.bind_commander_selection()
	check(game.active_formation(ids,false) == "armor_open","With a Commander embedded the Level 2 shape is used")
	await process_frame
	check(roster.formation_label.text == "Formation" and roster.formation_buttons["armor_open"].modulate == Color.WHITE,"The warning clears once a Commander rides in the group")
	right_drag(from,to)
	var ahead_of := func(id: String) -> float: return f._units[id].destination.dot(direction)
	check(ahead_of.call(truck) > ahead_of.call(tank) and ahead_of.call(tank) > ahead_of.call(ids[0]),"Cavalry ahead of armor ahead of infantry on the ground")
	game.free()
	if failures == 0: print("PASS: Level 2 role-slot formations need a Commander in the group and fall back to a Line without one")
	quit(1 if failures else 0)
