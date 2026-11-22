extends "res://tests/test_right_drag_formation.gd"

# Player Trained formations (Level 3, user's Formations deck, 2026-11-22): arrange a group at an upgraded Training
# Complex, name the layout, and reuse it for any group by role. Up to three; saved with the game.
const Formations = preload("res://campaign/formations.gd")

func _run() -> void:
	var slots := Formations.snapshot_slots([Vector2(0,0),Vector2(20,0),Vector2(0,20)],["infantry","armor","infantry"],Vector2.RIGHT,10.0)
	check(slots.size() == 3 and absf(slots[1][1]-(20.0/10.0-2.0/3.0*1.0)) < 0.05 and slots[1][2] < slots[2][2],"Snapshot is relative to the centre and the facing")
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
	var at := Vector2(300,330)
	var complex_id: String = game.production_view.production.add_building("training_complex",at+Vector2(0,60),true)
	var ids: Array = []
	var spots := [Vector2(0,0),Vector2(30,0),Vector2(0,25),Vector2(40,40)]
	for p in spots: ids.append(f.add_product("infantry",open_point(at+p)))
	var cdr: String = f.add_product("commander",open_point(at+Vector2(-15,0)))
	ids.append(cdr)
	for id in ids: f._units[id].watch_direction = Vector2.RIGHT
	game.select_unit(ids[0])
	for id in ids.slice(1): game.toggle_unit(id)
	check(game.save_trained_formation("Box") != "","Level 3 is needed (complex not upgraded yet)")
	game.production_view.production.buildings[complex_id]["complex_level"] = 2
	check(game.formation_level() == 3,"Level 3 reached")
	game.bind_commander_selection()
	game.select_unit(ids[0])
	for id in ids.slice(1):
		if f._units.has(id): game.toggle_unit(id)
	check(game.save_trained_formation("") == "" and game.trained_formations.size() == 1 and game.trained_formations[0].name == "Trained 1","A named or default layout is saved")
	check(game.save_trained_formation("Box") == "" and game.trained_formations.size() == 2,"A second layout")
	check(game.save_trained_formation("Box") == "" and game.trained_formations.size() == 2,"The same name overwrites")
	check(game.save_trained_formation("Third") == "" and game.save_trained_formation("Fourth") != "" and game.trained_formations.size() == 3,"Only three layouts")

	# The selected-group HUD saves, lists and picks layouts.
	game.delete_trained_formation(2)
	game.delete_trained_formation(1)
	game.delete_trained_formation(0)
	game.select_unit(ids[0])
	for id in ids.slice(1):
		if f._units.has(id): game.toggle_unit(id)
	var roster = game.production_view.selection_roster
	roster.sync()
	roster.train_name.text = "Hook"
	roster.train_save.pressed.emit()
	roster.sync()
	check(game.trained_formations.size() == 1 and roster.trained_buttons[0].text == "Hook" and not roster.trained_buttons[0].disabled and roster.trained_buttons[1].disabled,"HUD: Save layout fills the first slot")
	roster.trained_buttons[0].pressed.emit()
	check(game.formation == "trained_1","HUD: the slot button selects the layout")
	game.formation = "line"
	game.trained_formations.clear()
	game.save_trained_formation("Box")
	game.save_trained_formation("Box2")
	game.save_trained_formation("Third")

	# Reuse: the same facing gives back the arranged shape.
	var units := ids.filter(func(id): return f._units.has(id))
	var offsets: Array = game.formation_slots(units,Vector2.RIGHT,"trained_2")
	check(offsets.size() == units.size() and absf(offsets.map(func(v): return v.x).max()-offsets.map(func(v): return v.x).min()) > 20.0,"A trained layout places every unit and keeps its spread")
	# Away from the complex, saving is refused.
	for id in units: f._units[id].position += Vector2(600,0)
	check(game.save_trained_formation("Far") != "","Training needs the group at the complex")
	for id in units: f._units[id].position -= Vector2(600,0)

	# Right-drag with the shape needs a Commander in the group and uses the trained layout.
	game.set_formation("trained_1")
	check(game.formation == "trained_1" and game.active_formation(units,false) == "trained_1","A trained layout can be chosen")
	# Save/load keeps the layouts; deleting a slot shifts the rest.
	var saved := Save.snapshot(game)
	game.trained_formations.clear()
	check(Save.restore(game,saved) == "" and game.trained_formations.size() == 3 and game.trained_formations[1].name == "Box2","Layouts survive save/load")
	game.delete_trained_formation(0)
	check(game.trained_formations.size() == 2 and game.trained_formations[0].name == "Box2" and game.formation == "line","Deleting a layout closes the slot")
	game.free()
	if failures == 0: print("PASS: Player Trained formations are saved by name at an upgraded complex, reused by role, limited to three and persist")
	quit(1 if failures else 0)
