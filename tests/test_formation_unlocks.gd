extends "res://tests/test_right_drag_formation.gd"

# Formation unlocks and Level 1 shapes (user's Formations deck, 2026-11-22).
const Formations = preload("res://campaign/formations.gd")

func _run() -> void:
	# Unlock rule: (advisors, complex level, best commander kills) -> level.
	check(Formations.unlocked_level(0,0,0) == 0 and Formations.unlocked_level(1,1,0) == 0 and Formations.unlocked_level(0,1,1) == 0 and Formations.unlocked_level(1,0,1) == 0,"Level 1 needs advisors, the complex and a commander kill together")
	check(Formations.unlocked_level(1,1,1) == 1 and Formations.unlocked_level(1,1,5) == 1 and Formations.unlocked_level(2,1,4) == 1,"Level 2 needs advisors L2 and 5 kills")
	check(Formations.unlocked_level(2,1,5) == 2 and Formations.unlocked_level(2,1,15) == 2 and Formations.unlocked_level(2,2,14) == 2,"Level 3 needs the upgraded complex and 15 kills")
	check(Formations.unlocked_level(2,2,15) == 3 and Formations.available(1) == ["line","column","wedge","armor_front","early_balanced"] and Formations.available(2).size() == 8 and Formations.available(0) == ["line","column"],"Level 3 unlocks everything; Level 0 only Line and Column")
	check(Formations.requirement("wedge",0,0,0).contains("Embassy advisors L1") and Formations.requirement("wedge",1,1,0).contains("Commander with 1 kill") and Formations.requirement("wedge",1,1,1) == "","Requirement text names what is missing")

	# Geometry. Wedge: apex first, then pairs spreading back (left then right).
	var wedge := Forces.formation_offsets(5,Vector2.RIGHT,10.0,8,"wedge")
	check(wedge.size() == 5 and wedge[0].is_equal_approx(Vector2(2*10.0,0)) or wedge[0].x > wedge[1].x,"Wedge apex is furthest forward")
	check(wedge[1].x == wedge[2].x and wedge[1].y == -wedge[2].y and absf(wedge[3].y) > absf(wedge[1].y) and wedge[3].x < wedge[1].x,"Pairs sit left/right and widen further back")
	# Armor Front: three heavy units form the front rank; four infantry line up behind.
	var front := Forces.formation_offsets(7,Vector2.RIGHT,10.0,8,"armor_front",[0,0,0,1,1,1,1])
	check(front.slice(0,3).all(func(o): return is_equal_approx(o.x,front[0].x)) and front.slice(3).all(func(o): return o.x < front[0].x-1.0),"Armor Front: heavy rank ahead, the rest behind")
	check(Forces.formation_offsets(4,Vector2.RIGHT,10.0,8,"armor_front",[1,1,1,1]).size() == 4,"Armor Front with no armor is still a line")

	# Roles (user, 2026-11-22): technicals/armored cars/APCs/fighting vehicles are cavalry, Abrams is armor.
	check(Formations.role_of({"variant":"technical"}) == "cavalry" and Formations.role_of({"variant":"apc"}) == "cavalry" and Formations.role_of({"kind":"armored_car"}) == "cavalry" and Formations.role_of({"variant":"abrams"}) == "armor" and Formations.role_of({"kind":"rifle","variant":"infantry"}) == "infantry" and Formations.role_of({"kind":"105mm"}) == "artillery","Roles follow the deck")
	check([{"variant":"abrams"},{"variant":"technical"},{"kind":"rifle"},{"kind":"105mm"},{"variant":"ew_vehicle","kind":"technical","electronic_warfare":true}].map(func(u): return Forces.formation_weight(u)).slice(0,4) == [0,0,1,2],"Weights: armor/cavalry 0, infantry 1, artillery 2")
	# Early Balanced: a wide cavalry screen ahead of closer infantry.
	var early := Forces.formation_offsets(7,Vector2.RIGHT,10.0,8,"early_balanced",[0,0,0,1,1,1,1])
	var line := Forces.formation_offsets(7,Vector2.RIGHT,10.0,8,"armor_front",[0,0,0,1,1,1,1])
	check(absf(early[0].y-early[2].y) > absf(line[0].y-line[2].y)+5.0 and early.slice(3).all(func(o): return o.x < early[0].x-1.0),"Early Balanced: cavalry spread wider than Armor Front, infantry behind")

	# World: locked until the three inputs are met; then selectable; then used by right-drag with armor in front.
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	f._enemies.clear()
	game.set_fog(false)
	check(game.formation_level() == 0 and not game.available_formations().has("wedge"),"A new game has only Line and Column")
	game.set_formation("wedge")
	check(game.formation == "line","A locked formation is refused")
	game.diplomacy.advisor_level = 1
	f.commander_best_kills = 1
	var production = game.production_view.production
	var complex_id: String = production.add_building("training_complex",Vector2(300,400),true)
	check(game.formation_level() == 1 and game.available_formations().has("armor_front"),"Advisors + complex + a kill unlock Level 1")
	var base := open_point(Vector2(300,330))
	var ids: Array = []
	for i in 4: ids.append(f.add_product("infantry",open_point(base+Vector2(-60,(i-1.5)*14.0))))
	var tank := f.add_product("abrams",open_point(base+Vector2(-80,30)))
	ids.append(tank)
	frame_at(base)
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	await process_frame
	await process_frame
	var roster = game.production_view.selection_roster
	check(not roster.formation_buttons.wedge.disabled and roster.formation_buttons.wedge.tooltip_text.contains("Wedge"),"The HUD enables Wedge with a tooltip")
	roster.formation_buttons.wedge.pressed.emit()
	check(game.formation == "wedge","Pressing Wedge selects it")
	var target := open_point(base+Vector2(60,0))
	var from: Vector2 = game.screen_position(target)
	var to: Vector2 = from+Vector2(0,-90)
	var direction: Vector2 = (game.screen_to_theatre(to)-game.screen_to_theatre(from)).normalized()
	right_drag(from,to)
	var dests := ids.map(func(id): return f._units[id].destination)
	var along := ids.map(func(id): return f._units[id].destination.dot(direction))
	check(dests.all(func(d): return d != null) and is_equal_approx(along[4],along.max()),"Wedge: the tank takes the point")
	game.set_formation("armor_front")
	right_drag(from,to)
	along = ids.map(func(id): return f._units[id].destination.dot(direction))
	check(along[4] > along[0]+1.0 and along[4] > along[3]+1.0,"Armor Front: the tank is ahead of every infantry company")
	game.free()
	if failures == 0: print("PASS: formation unlock levels, Wedge and Armor Front geometry, HUD locks and right-drag use")
	quit(1 if failures else 0)
