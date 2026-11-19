extends "res://tests/test_production.gd"

const Save = preload("res://world/world_save.gd")
const BASE := Vector2(280,270)

func snap(label: String) -> void:
	if "render" not in OS.get_cmdline_user_args(): return
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-buildings-%s.png" % label) == OK,"Rendered "+label)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.forces._units.clear()
	game.forces._enemies.clear()
	var view = game.production_view
	var p: Production = view.production
	p.buildings.clear()
	var ids := {}
	var kinds := ["construction_center","barracks","uav_factory","steel_mill","chip_factory","vehicle_factory"]
	for i in kinds.size():
		ids[kinds[i]] = p.add_building(kinds[i],BASE+Vector2((i%3)*20,(i/3)*24),true)
	# Exercise all other procedural building types too, outside the gallery frame.
	for kind: String in Data.BUILDINGS:
		if not ids.has(kind): ids[kind] = p.add_building(kind,BASE+Vector2(-150,ids.size()*20),true)
	game.set_fog(false)
	game.focus = World.to_metres(BASE+Vector2(20,12))
	game.altitude = 310.0
	game._update_camera()
	game._sync_units(0.0)
	for kind: String in ids:
		if kind == "vehicle_factory": continue
		var body: MeshInstance3D = view.nodes[ids[kind]].body
		check(body.has_node("ArchitecturalFinish") and body.material_override.albedo_texture != null,"Architectural finish on "+kind)
	check(view.nodes[ids.steel_mill].body.has_node("SteelMillPlant") and view.nodes[ids.chip_factory].body.has_node("ChipFactoryCleanroom"),"Resource factories have distinct roof equipment")
	check(view.nodes[ids.vehicle_factory].model.name == "FactoryVisual","Existing Vehicle Factory shell retained")
	await snap("base")
	game.focus = World.to_metres(p.buildings[ids.barracks].position)
	game.altitude = 95.0
	game.tilt = 0.5
	game._update_camera()
	await snap("barracks-close")
	game.focus = World.to_metres(p.buildings[ids.chip_factory].position+Vector2(-10,0))
	game.altitude = 180.0
	game._update_camera()
	await snap("industry-close")
	game.tilt = 0.0
	game.focus = World.to_metres(BASE+Vector2(20,12))
	game.altitude = 600.0
	game._update_camera()
	await snap("battle")
	mouse(game.screen_position(p.buildings[ids.barracks].position),MOUSE_BUTTON_LEFT)
	check(view.selected == ids.barracks and view.nodes[ids.barracks].ring.visible,"Normal mouse selection selects the detailed Barracks")
	var site: String = p.add_building("barracks",BASE+Vector2(70,0),false)
	view.sync(0.0)
	check(view.nodes[site].future and not view.nodes[site].body.get_node("ArchitecturalFinish").visible,"Future construction ghost hides solid architectural details")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and view.nodes[ids.chip_factory].body.has_node("ChipFactoryCleanroom"),"Save/load rebuilds the detailed buildings")
	# Red buildings share the same decoration path and existing observation gate.
	var red := Production.new()
	var red_id: String = red.add_building("steel_mill",BASE+Vector2(80,0),true)
	red.buildings[red_id].id = "RED-MILL"
	game.forces.add_enemy_structure(red.buildings[red_id])
	game.forces._visible["RED-MILL"] = red.buildings[red_id]
	game._sync_units(0.0)
	check(game.enemy_nodes["RED-MILL"].group.find_child("SteelMillPlant",true,false) != null,"Red buildings receive the same industrial details")
	game.forces._visible.erase("RED-MILL")
	game._sync_units(0.0)
	check(not game.enemy_nodes["RED-MILL"].group.visible,"Unobserved enemy building details stay hidden")
	game.free()
	if failures == 0: print("PASS: detailed production buildings, distinct industry, normal selection, construction ghosts, save/load and red visibility")
	quit(1 if failures else 0)
