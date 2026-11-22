extends "res://tests/test_production.gd"

const Drone = preload("res://prototype3d/drone_visual.gd")
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")

func capture(label: String, point: Vector2, altitude: float) -> void:
	if "render" not in OS.get_cmdline_user_args(): return
	game.focus = World.to_metres(point)
	game.altitude = altitude
	game._update_camera()
	game._sync_units(0.0)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-art-integrated-"+label+".png") == OK,"Rendered "+label)

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads drone attack specifications")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.forces._enemies.clear()
	game.set_fog(false)
	game.altitude = 150.0
	var f = game.forces
	var infantry: String = f.add_product("infantry",Vector2(310,250))
	game._sync_units(0.0)
	var rifle = game.unit_nodes[infantry].members[0].get_child(0)
	check(rifle.body.scene_file_path == "res://assets/models/infantry/rifleman.glb","World uses authored rifleman")
	check(rifle.weapon.scene_file_path == "res://assets/models/infantry/rifle.glb","World uses authored rifle")
	check(rifle.weapon.get_parent().name == "Socket_Hand_R","Rifle stays in hand socket")
	rifle.update_motion(true,true,0,0.1)
	check(rifle.motion == "run_rifle","New rig plays running clip")
	rifle.update_motion(false,true,1,0.016)
	check(rifle.motion == "fire_rifle" and rifle.fire_remaining > 0,"New rig plays shot clip")
	rifle.update_motion(false,true,1,2.0)
	check(rifle.motion == "idle_rifle","New rig returns to idle")
	await capture("infantry",Vector2(310,250),65.0)
	var ids := []
	for i in 3:
		var size: String = ["small","medium","large"][i]
		var product: String = ["drone_infantry","uas_team_medium","uas_team_large"][i]
		var operator_id: String = f.add_product(product,Vector2(310+i*15,275))
		for role: String in ["isr","fpv"]:
			var spec: Dictionary = f.drone_spec(role,size)
			game.economy.stockpiles[spec.stock] = 2
			var id: String = f.launch_drone(operator_id,role,size)
			check(id != "","Normal stock launch "+size+role)
			if id == "": continue
			f._units[id].position += Vector2(0,8 if role == "fpv" else -8)
			ids.append(id)
	game._sync_units(0.0)
	for id: String in ids:
		var unit: Dictionary = f._units[id]
		var visual = game.unit_nodes[id].members[0].get_child(0)
		var expected: String = unit.drone_size+("_attack" if unit.drone_role == "fpv" else "_isr")
		check(visual.model_key == expected,"World selects "+expected)
		var bounds := Drone._bounds(visual.body,Transform3D.IDENTITY)
		check(is_equal_approx(maxf(bounds.size.x,bounds.size.z),Drone.DISPLAY_SPANS[unit.drone_size]),"Readable display span "+expected)
		var t: float = visual.player.current_animation_position
		visual.animate(0.1,false)
		check(visual.player.current_animation_position != t and visual.label.text.contains("LINK LOST"),"Authored prop animation and link label "+expected)
		for n in 40: visual.animate(0.07,true)
		check(visual.player.is_playing() and not visual.label.text.contains("LINK LOST"),"Looping prop animation "+expected)
		await capture(expected,unit.position+Vector2(0,-6),110.0)
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "","Save/load with all six drone variants")
	for id: String in ids:
		var visual = game.unit_nodes[id].members[0].get_child(0)
		check(visual.model_key.begins_with(f._units[id].drone_size),"Restore rebuilds correct drone size")
	game.free()
	if failures == 0: print("PASS: new infantry rig/rifle and all six normal drone launches, sizing, animation and restore")
	quit(1 if failures else 0)
