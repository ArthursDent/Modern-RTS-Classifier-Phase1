extends "res://tests/test_production.gd"

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var production: Production = view.production
	game.economy.gold = 1000.0
	look_at_outpost(260.0)
	var dozer: Dictionary = game.forces._units.values().filter(func(u): return u.get("builder",false))[0]
	mouse(game.screen_position(dozer.position),MOUSE_BUTTON_LEFT)
	await process_frame
	await process_frame
	await press(view.build_buttons.vehicle_factory)
	check(view.placing == "vehicle_factory","Factory card enters normal placement")
	var spot := Vector2.INF
	for dy in range(-80,81,20):
		for dx in range(-100,101,20):
			var at := Production.OUTPOST+Vector2(dx,dy)
			if production.placement_error("vehicle_factory",at) == "" and not on_hud(game.screen_position(at)):
				spot = at
				break
		if spot.is_finite(): break
	check(spot.is_finite(),"Valid visible factory site exists")
	var gold: float = game.economy.gold
	mouse(game.screen_position(spot),MOUSE_BUTTON_LEFT)
	var sites: Array = production.buildings.values().filter(func(b): return b.kind == "vehicle_factory")
	check(sites.size() == 1 and game.economy.gold == gold-500.0,"Normal placement charges the unchanged 500g once")
	if sites.is_empty():
		game.free()
		quit(1)
		return
	var factory: Dictionary = sites[0]
	var elapsed := 0.0
	while not production.operational(factory.id) and elapsed < 300.0:
		step(1.0)
		elapsed += 1.0
	check(production.operational(factory.id),"Builder completes factory through normal simulation")
	var visual: Dictionary = view.nodes[factory.id]
	check(visual.model != null and visual.model.name == "FactoryVisual" and not visual.body.visible,"Imported industrial shell replaces operational placeholder")
	check(Data.BUILDINGS.vehicle_factory.size == Vector3(32,10,20) and Data.BUILDINGS.vehicle_factory.seconds == 60.0,"Factory footprint and build duration unchanged")
	game.focus = World.to_metres(factory.position)
	game.altitude = 170.0
	game._update_camera()
	var builder_member: Node3D = game.unit_nodes[dozer.id].members[0]
	check(Vector2(builder_member.position.x,builder_member.position.z).is_zero_approx(),"Single builder model is centred on its own underlay")
	var factory_click := Vector2.INF
	# Enlarged formation underlays can overlap the original four click samples.
	# Find an exposed point on the factory using the normal world hit tests.
	for dy in range(-100,101,10):
		for dx in range(-100,101,10):
			var candidate: Vector2 = game.screen_position(factory.position)+Vector2(dx,dy)
			if game.pick_unit(candidate) == "" and view.pick(candidate) == factory.id and not on_hud(candidate):
				factory_click = candidate
				break
		if factory_click.is_finite(): break
	check(factory_click.is_finite(),"Factory has an exposed selectable point beside the larger builder")
	if not factory_click.is_finite():
		game.free()
		quit(1)
		return
	mouse(factory_click,MOUSE_BUTTON_LEFT)
	check(view.selected == factory.id and visual.ring.visible,"Normal world click selects imported factory and its ring")
	game.economy.gold = 500.0
	view.refresh()
	gold = game.economy.gold
	await press(view.product_buttons.technical)
	check(game.economy.gold == gold-100.0 and factory.queue.size() == 1 and is_equal_approx(factory.queue[0].remaining,30.0),"Technical queues once for unchanged 100g and 30 seconds")
	var count_before: int = game.forces._units.values().filter(func(u): return u.kind == "technical").size()
	step(29.8)
	check(game.forces._units.values().filter(func(u): return u.kind == "technical").size() == count_before,"Technical does not finish early")
	step(0.3)
	check(factory.queue.is_empty() and game.forces._units.values().filter(func(u): return u.kind == "technical").size() == count_before+1,"Exactly one Technical deploys after 30 seconds")
	step(1.0)
	check(game.forces._units.values().filter(func(u): return u.kind == "technical").size() == count_before+1,"Completed order does not deploy twice")
	game.altitude = 85.0
	game._update_camera()
	await snap("world-factory-art-close.png")
	if "render" in OS.get_cmdline_user_args():
		game.set_fog(true)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://planning/media/world-factory-art-fog.png") == OK,"Rendered factory with fog enabled")
	game.altitude = 450.0
	game._update_camera()
	await snap("world-factory-art-distant.png")
	game.free()
	current_scene = null
	if failures == 0: print("PASS: factory art, normal placement/selection and unchanged Technical production")
	quit(1 if failures else 0)
