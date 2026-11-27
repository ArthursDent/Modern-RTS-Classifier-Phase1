extends "res://tests/test_world_engineer_works.gd"

const Save = preload("res://world/world_save.gd")

func parity(f: Forces, unit: Dictionary, label: String) -> void:
	check(f.in_bunker(unit) == (f.cover_of(unit) == "Bunker"),label+": legacy cover parity")

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f: Forces = game.forces
	f._enemies.clear()
	var at := work_spot(f,"bunker",Vector2(360,350))
	check(at.is_finite() and f.field.place("bunker",at),"Fixture has a completed bunker")
	var cell := Field.cell_at(at)
	var id := f.add_product("infantry",open_point(at+Vector2(-35,25)))
	var unit: Dictionary = f._units[id]
	game.select_unit(id)
	check(game.order_to_point(at),"Normal world order enters bunker")
	for i in 300:
		game._physics_process(0.1)
		game._process(0.1)
		parity(f,unit,"Entering")
		if unit.destination == null: break
	check(f.in_bunker(unit) and unit.position.is_equal_approx(at),"Arrival grants bunker membership")
	check(f.armor_of(unit)==Forces.BUNKER_ARMOR and f.bunker_range_bonus(unit)>0,"Bunker armor and range retained")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved)=="","Occupied bunker restores through world save")
	unit = f._units[id]
	parity(f,unit,"Occupied save")
	check(f.in_bunker(unit),"Loaded occupant keeps membership")
	check(game.order_to_point(open_point(at+Vector2(-40,25))),"Normal move leaves bunker")
	game._physics_process(0.1)
	parity(f,unit,"Leaving")
	check(not f.in_bunker(unit) and f.armor_of(unit)==0 and f.bunker_range_bonus(unit)==0,"Moving ends protection and range bonus")
	check(Save.restore(game,saved)=="","Restore occupied state for destruction")
	unit = f._units[id]
	f.field.remove_structure(cell)
	parity(f,unit,"Removed before occupancy refresh")
	game._physics_process(0.1)
	parity(f,unit,"Removed after occupancy refresh")
	check(not f.in_bunker(unit) and f.armor_of(unit)==0 and f.bunker_range_bonus(unit)==0,"Destroyed bunker removes bonuses on normal tick")
	# Garrison fallback and non-bunker cover are distinct from player occupancy.
	for structure: String in ["","bunker","trench","wall"]:
		f.field.structures.clear()
		if structure != "": f.field.structures[Field.work_key(structure,at)] = structure
		for garrison: bool in [false,true]:
			for cover: String in ["Open","Bunker","Dug in","Trench"]:
				var probe := unit.duplicate(true)
				probe.position = at
				probe.cover = cover
				probe.garrison = garrison
				parity(f,probe,"%s/%s/%s" % [structure,garrison,cover])
	f.field.structures.clear()
	var destroyed_save := Save.snapshot(game)
	check(Save.restore(game,destroyed_save)=="","Destroyed state restores")
	parity(f,f._units[id],"Destroyed save")
	check(not f.in_bunker(f._units[id]),"Load does not restore destroyed bunker protection")
	# SA-7 infantry enters a bunker even when the building engineer stands outside the pad in the same cell.
	var at_sa7 := work_spot(f,"bunker",Vector2(440,350))
	check(at_sa7.is_finite() and f.field.place("bunker",at_sa7),"Placed second bunker for SA-7 check")
	var eng_id := f.add_product("engineer",open_point(at_sa7+Vector2(3.0,0.0)))
	var sa7_id := f.add_product("infantry",open_point(at_sa7+Vector2(-20,15)))
	check(eng_id != "" and sa7_id != "" and f.equip_sa7(sa7_id),"Spawned engineer beside bunker and SA-7 infantry")
	game.select_unit(sa7_id)
	check(game.order_to_point(at_sa7),"SA-7 infantry ordered into bunker")
	for i in 240:
		game._physics_process(0.1)
		game._process(0.1)
		if f._units[sa7_id].destination == null: break
	var sa7_unit: Dictionary = f._units[sa7_id]
	check(f.in_bunker(sa7_unit) and sa7_unit.position.is_equal_approx(at_sa7) and game.production_view.bunker_of(sa7_unit) == Field.cell_at(at_sa7),"SA-7 infantry enters bunker despite engineer in same cell")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0: print("PASS: direct bunker membership, normal entry/leave, armor/range, destruction, garrisons and saves match legacy cover")
	quit(0 if failures == 0 else 1)
