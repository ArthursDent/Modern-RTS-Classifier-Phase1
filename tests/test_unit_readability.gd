extends SceneTree

const World = preload("res://shared/world.gd")
const BASE := Vector2(300,270)
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func click(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func snap(label: String) -> void:
	if "render" not in OS.get_cmdline_user_args(): return
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/world-unit-%s.png" % label) == OK,"Rendered "+label)

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	f._units.clear()
	f._enemies.clear()
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	var infantry: String = f.add_product("infantry",BASE)
	var technical: String = f.add_product("technical",BASE+Vector2(20,0))
	var armor: String = f.add_product("abrams",BASE+Vector2(0,20))
	f.add_product("artillery_105",BASE+Vector2(20,20))
	var drone: String = f.add_unit("scout",BASE+Vector2(-20,20))
	var enemy: String = f.add_enemy_product("infantry",BASE+Vector2(36,10))
	f._update_observations()
	game.set_fog(false)
	game.focus = World.to_metres(BASE+Vector2(10,10))
	game.altitude = 320.0
	game._update_camera()
	game._sync_units(0.0)
	for id: String in [infantry,technical,armor,drone]:
		var view: Dictionary = game.unit_nodes[id]
		check(view.members[0].scale.x > 1.6 and view.underlay.is_visible_in_tree(),"Larger models and ground underlay for "+id)
	# Pick a formation through the outer portion of its visible underlay.
	var radius: float = game._unit_visual_radius(f._units[infantry])
	var edge: Vector2 = game.camera.unproject_position(game.ground(BASE)+game.camera.global_basis.x*radius*0.85)
	click(edge)
	check(game.selected_id == infantry and game.unit_nodes[infantry].ring.visible,"Normal input selects the outer underlay and shows selection ring")
	await snap("readability-close")
	game.altitude = 650.0
	game._update_camera()
	game._sync_units(0.0)
	click(game.screen_position(BASE)+Vector2(-26,0))
	check(game.selected_id == infantry,"Distant picking accepts the enlarged screen-space click area")
	await snap("readability-battle")
	click(game.screen_position(f._units[drone].position))
	check(game.selected_id == drone,"UAV can be selected through its ground underlay")
	check(game.enemy_nodes[enemy].underlay.is_visible_in_tree(),"Observed enemy gets an underlay")
	f._visible.erase(enemy)
	game._sync_units(0.0)
	check(not game.enemy_nodes[enemy].underlay.is_visible_in_tree(),"Unobserved enemy underlay is hidden with its model")
	game.altitude = 1800.0
	game._update_camera()
	game._sync_units(0.0)
	check(not game.unit_nodes[infantry].underlay.is_visible_in_tree(),"Underlays disappear with models at strategic zoom")
	game.free()
	if failures == 0: print("PASS: enlarged units, terrain underlays, normal click selection, UAV ground selection and enemy visibility")
	quit(1 if failures else 0)
