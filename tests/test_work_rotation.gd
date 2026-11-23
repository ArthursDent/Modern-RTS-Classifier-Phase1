extends "res://tests/test_world_engineer_works.gd"

# Wall and trench rotation (player feedback 2026-11-21): R turns the carried work
# between east-west and north-south; the ghost, the site, the finished work and
# the save all keep that facing.
const Save = preload("res://world/world_save.gd")

func frame_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 220.0
	game._update_camera()
	game._sync_units(0.0)

func key_r() -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_R
		event.physical_keycode = KEY_R
		event.pressed = pressed
		root.push_input(event,true)

func rotation_y(node: Node3D) -> float:
	return roundf(absf(node.rotation.y)*100.0)/100.0

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f: Forces = game.forces
	var view = game.production_view
	f._enemies.clear()
	game.set_fog(false)
	game.economy.gold = 4000.0
	var quarter := roundf(PI*50.0)/100.0

	# Trench: ghost turns, site and finished work keep the facing.
	var spot := work_spot(f,"trench",Vector2(360,350))
	var cell := Field.fine_key(spot)
	var eng := f.add_product("engineer",spot+Vector2(-40,0))
	game.select_unit(eng)
	frame_at(spot)
	view.begin_placing("trench")
	view.hover(game.screen_position(spot))
	check(view.work_facing == Vector2i.RIGHT and rotation_y(view.ghost_work) == 0.0,"Trench starts east-west")
	key_r()
	check(view.work_facing == Vector2i.DOWN and rotation_y(view.ghost_work) == quarter,"R turns the carried trench north-south")
	mouse(game.screen_position(spot),MOUSE_BUTTON_LEFT)
	check(f.work_sites.has(cell) and f.work_sites[cell].get("facing") == Vector2i.DOWN,"Trench site keeps its facing")
	game._sync_units(0.0)
	check(view.work_nodes.has(cell) and rotation_y(view.work_nodes[cell].root) == quarter,"Site is drawn turned")
	until_idle(f,eng)
	ticks(f,float(Data.WORKS.trench.seconds)+1.0)
	game._sync_units(0.0)
	check(f.field.structures.get(cell) == "trench" and f.wall_axes.get(cell) == Vector2i.DOWN,"Finished trench keeps facing")
	check(view.work_nodes.has(cell) and rotation_y(view.work_nodes[cell].root) == quarter,"Finished trench is drawn turned")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and f.wall_axes.get(cell) == Vector2i.DOWN,"Facing round-trips save/load")
	game._sync_units(0.0)
	check(view.work_nodes.has(cell) and rotation_y(view.work_nodes[cell].root) == quarter,"Restored trench is drawn turned")

	# Single wall: default east-west, turned north-south on request.
	var wall_spot := work_spot(f,"wall",Vector2(380,330),[cell])
	var wcell := Field.fine_key(wall_spot)
	frame_at(wall_spot)
	game.select_unit(eng)
	view.begin_placing("wall")
	view.hover(game.screen_position(wall_spot))
	var flat_ok: bool = view.wall_preview.size() == 1
	key_r()
	check(flat_ok and view.work_facing == Vector2i.DOWN and rotation_y(view.ghost_work.get_child(0)) == quarter,"R turns a single wall ghost")
	mouse(game.screen_position(wall_spot),MOUSE_BUTTON_LEFT)
	mouse(game.screen_position(wall_spot),MOUSE_BUTTON_LEFT)
	check(f.work_sites.has(wcell) and f.work_sites[wcell].get("axis") == Vector2i.DOWN,"Single wall site faces north-south")
	until_idle(f,eng)
	ticks(f,float(Data.WORKS.wall.seconds)+1.0)
	check(f.wall_axes.get(wcell) == Vector2i.DOWN,"Finished single wall keeps facing")

	# R does nothing when not carrying a wall or trench.
	view.cancel_placing()
	view.begin_placing("bunker")
	var before: Vector2i = view.work_facing
	key_r()
	check(view.work_facing == before,"R is ignored for other works")

	game.free()
	if failures == 0:
		print("PASS: wall and trench rotation through ghost, site, completion, rendering and save")
	quit(1 if failures else 0)
