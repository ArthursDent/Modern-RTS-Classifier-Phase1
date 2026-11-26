extends "res://tests/test_production.gd"

func snap(label: String) -> void:
	if "render" not in OS.get_cmdline_user_args(): return
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-gold-deposit-%s.png" % label) == OK,"Rendered "+label)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.set_fog(false)
	var mesh: Mesh
	var meshes := {}
	for site: Dictionary in game.mining.deposits:
		var visual: MeshInstance3D = game.get_node("Deposit_"+site.id)
		check(not (visual.mesh is BoxMesh),"%s shows a rock outcrop, not a box" % site.id)
		check(visual.position == game.ground(site.position),"Ore bed rests at the normal terrain height")
		check(visual.mesh.get_surface_count() == 2,"Rock and gold share one two-surface mesh")
		var shared: Mesh = meshes.get(site.resource)
		if shared != null: check(visual.mesh == shared,"%s deposits share mesh/material resources" % site.resource)
		meshes[site.resource] = visual.mesh
		mesh = visual.mesh
		for surface in mesh.get_surface_count():
			for normal: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL]:
				check(normal.y > 0.0,"Exposed rock and ore faces point upward")
		var bounds: AABB = mesh.get_aabb()
		check(bounds.position.x >= -14 and bounds.end.x <= 14 and bounds.position.z >= -11 and bounds.end.z <= 11,"Outcrop stays inside interaction footprint")
	var site: Dictionary = game.mining.deposit_by_id("CEN-2")
	var old := site.duplicate(true)
	for owner: String in ["blue","red",""]:
		site.owner = owner
		site.capture = 0.0
		game._sync_deposits()
		var expected: String = {"blue":"yours","red":"enemy","":"neutral"}[owner]
		check(game.deposit_labels[site.id].text.contains("· %s ·" % expected),"Ownership label: "+expected)
	site.capture = game.mining.CAPTURE_SECONDS*0.5
	game._sync_deposits()
	check(game.deposit_labels[site.id].text.contains("50%"),"Capture progress remains readable")
	site.merge(old,true)
	game._sync_deposits()
	game.focus = World.to_metres(site.position)
	game.altitude = 40.0
	game.tilt = 25.0
	game._update_camera()
	await snap("close")
	game.altitude = 300.0
	game.tilt = 0.0
	game._update_camera()
	await snap("battle")
	game.altitude = 1800.0
	game._update_camera()
	game._sync_units(0.0)
	check(not game.deposit_labels[site.id].visible,"Deposit labels show only on hover")
	game.hover_probe = game.camera.unproject_position(game.ground(site.position))
	game._update_hover()
	check(game.deposit_labels[site.id].visible,"Hovering a deposit shows its label")
	await snap("map")
	game.free()
	if failures == 0: print("PASS: normal-world gold outcrops, shared resources, footprint and ownership/capture labels")
	quit(1 if failures else 0)
