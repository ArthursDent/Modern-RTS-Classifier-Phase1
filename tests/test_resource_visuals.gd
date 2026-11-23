extends "res://tests/test_production.gd"

# Iron, Rare Earth and oil presentation (user, 2026-11-22): rock outcrops with their own ore, and a crude seep.
func shoot(label: String, at: Vector2, altitude: float) -> void:
	game.focus = World.to_metres(at)
	game.altitude = altitude
	game.tilt = 35.0
	game._update_camera()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-resource-%s.png" % label) == OK,"Rendered "+label)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.set_fog(false)
	var iron: Dictionary = game.mining.deposits.filter(func(d): return d.get("resource","gold") == "iron")[0]
	var ree: Dictionary = game.mining.deposits.filter(func(d): return d.get("resource","gold") == "rare_earth")[0]
	var oil: Dictionary = game.production_view.production.oil.reservoirs[0]
	check(game.get_node("Deposit_"+iron.id).mesh.get_surface_count() == 2 and game.get_node("Deposit_"+ree.id).mesh.get_surface_count() == 2,"Iron and Rare Earth are two-surface outcrops")
	check(game.get_node("Deposit_"+iron.id).mesh != game.get_node("Deposit_"+ree.id).mesh,"Each resource has its own look")
	game.production_view.production.oil.reservoirs[0].known = true
	game.oil_view.sync()
	check(game.oil_view.markers[oil.id].get_child_count() >= 6,"The oil marker has a pool, apron and tar mounds")
	if "render" in OS.get_cmdline_user_args():
		await shoot("iron",iron.position,45.0)
		await shoot("rare-earth",ree.position,60.0)
		await shoot("oil",oil.position,45.0)
	game.free()
	if failures == 0: print("PASS: iron, rare earth and oil have their own presentation")
	quit(1 if failures else 0)
