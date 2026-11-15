extends SceneTree
const Models = preload("res://world/defensive_models.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _run() -> void:
	for kind in ["wall", "trench", "minefield"]:
		var model := Models.make(kind, 83.333)
		check(model.get_child_count() > 20, kind + " has recognizable mesh details")
		var mines := 0
		var channels := 0
		for child: MeshInstance3D in model.get_children():
			check(child.material_override is StandardMaterial3D, kind + " supports the construction ghost tint")
			var bounds := child.transform * child.get_aabb()
			check(absf(bounds.position.x) <= 41.667 and absf(bounds.end.x) <= 41.667 and absf(bounds.position.z) <= 41.667 and absf(bounds.end.z) <= 41.667, kind + ": mesh stays inside work cell")
			if kind == "wall" and child.get_meta("detail", "") == "ConcretePanel":
				var size: Vector3 = child.mesh.size
				check(minf(size.x, size.z) <= 0.40001, "Concrete wall is thin")
			if child.get_meta("detail", "") == "BuriedMine":
				mines += 1
				check(bounds.end.y <= 0.13, "Mines sit mostly buried at ground level")
			if child.get_meta("detail", "") == "TrenchFloor":
				channels += 1
				check(child.mesh.size.z <= 2.1, "Trench channel stays narrow")
		if kind == "minefield": check(mines == 20, "Minefield has twenty buried discs")
		if kind == "trench": check(channels == 3, "Trench has three dogleg sections")
		model.free()
	var bunker := Models.make("bunker", 83.333)
	check(bunker.get_child_count() == 0, "Helper leaves bunker rendering to existing model")
	bunker.free()
	if OS.get_cmdline_user_args().has("render"):
		await _render()
	if failures == 0: print("PASS: thin defensive models, cell bounds, ground-level mines and trench details")
	quit(1 if failures else 0)

func _render() -> void:
	root.size = Vector2i(1500, 750)
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#667579")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	scene.add_child(sun)
	for i in 3:
		var kind: String = ["trench", "wall", "minefield"][i]
		var model := Models.make(kind, 83.333)
		model.position.x = (i - 1) * 96.0
		scene.add_child(model)
		var ground := MeshInstance3D.new()
		var plane := BoxMesh.new()
		plane.size = Vector3(88, 0.1, 88)
		ground.mesh = plane
		ground.position = Vector3(model.position.x, -0.1, 0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#66734a")
		ground.material_override = material
		scene.add_child(ground)
		var label := Label3D.new()
		label.text = kind.capitalize()
		label.position = Vector3(model.position.x, 0.5, 51)
		label.font_size = 72
		label.pixel_size = 0.13
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		scene.add_child(label)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 210
	camera.position = Vector3(0, 150, 150)
	scene.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://planning/media/defensive-models.png")
