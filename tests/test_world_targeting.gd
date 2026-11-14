extends SceneTree

# Targeting (user rule, 2026-11-13): units shoot the nearest enemy, or the enemy
# the player chose by right-clicking it. The choice holds while the unit can
# engage it, falls back to the nearest enemy otherwise, and lapses when the
# target dies or the unit is given a move order.
const Forces = preload("res://campaign/forces.gd")
const World = preload("res://shared/world.gd")
const VOLLEY_TICKS := 48 # 0.8 s at 60 Hz
const P := Vector2(300,600) # Open ground in the south-west of the central district.
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func ticks(f: Forces, n: int) -> void:
	for i in n:
		f.step(1.0/60)

func theatre() -> Forces:
	var f := Forces.new()
	f.theatre = true
	return f

func open_point(f: Forces, near: Vector2) -> Vector2:
	for r in range(0,200,4):
		for a in 16:
			var at := near+Vector2.RIGHT.rotated(a*TAU/16)*r
			if World.passable(at,"technical") and World.passable(at,"rifle"):
				return at
	return Vector2.INF

func _rules() -> void:
	var f := theatre()
	var at := open_point(f,P)
	var tank := f.add_product("abrams",at) # Main gun to 250 map units.
	f._units[tank].sight = 400.0
	f.add_garrison("N",at+Vector2(180,0),10000.0)
	f.add_garrison("F",at+Vector2(0,230),10000.0)
	f.add_garrison("X",at+Vector2(2500,0),10000.0) # Far beyond sight.
	f._update_observations()
	check(f.contacts().size() == 2,"Two garrisons observed: %d" % f.contacts().size())
	ticks(f,1)
	check(f._enemies.N.hp < 10000.0 and f._enemies.F.hp == 10000.0,"Without an order the nearest enemy is shot")

	check(f.submit_attack(tank,"X") == "Target not observed","An unobserved enemy cannot be chosen")
	check(f.submit_attack(tank,"F") == "","Chosen target accepted")
	var near_hp: float = f._enemies.N.hp
	ticks(f,VOLLEY_TICKS)
	check(f._enemies.F.hp < 10000.0 and f._enemies.N.hp == near_hp,"The chosen target is shot instead of the nearest")

	# Out of reach: fall back to the nearest, then resume once it is back in range.
	f._enemies.F.position = at+Vector2(0,300)
	var far_hp: float = f._enemies.F.hp
	ticks(f,VOLLEY_TICKS)
	check(f._enemies.N.hp < near_hp and f._enemies.F.hp == far_hp and f._units[tank].focus == "F","Out of range: fires at the nearest and keeps the order")
	f._enemies.F.position = at+Vector2(0,230)
	near_hp = f._enemies.N.hp
	ticks(f,VOLLEY_TICKS)
	check(f._enemies.F.hp < far_hp and f._enemies.N.hp == near_hp,"Back in range: the chosen target again")

	f._enemies.erase("F")
	ticks(f,VOLLEY_TICKS)
	check(not f._units[tank].has("focus") and f._enemies.N.hp < near_hp,"The order lapses when the target is gone")
	f.add_garrison("F",at+Vector2(0,230),10000.0)
	f.submit_attack(tank,"F")
	f.submit_move(tank,at+Vector2(-40,0))
	check(not f._units[tank].has("focus"),"A move order cancels the chosen target")

	var dozer := f.add_product("bulldozer",at+Vector2(-20,20))
	check(f.submit_attack(dozer,"N").ends_with("has no weapon"),"Unarmed units cannot be given a target")

	# Artillery shells the chosen observed target instead of the nearest one.
	var a := theatre()
	var gun := a.add_product("artillery_105",at)
	a._units[gun].sight = 900.0
	var near_at := open_point(a,at+Vector2(500,0))
	var far_at := open_point(a,at+Vector2(0,-700))
	a.add_garrison("N",near_at,10000.0)
	a.add_garrison("F",far_at,10000.0)
	a._update_observations()
	if a.contacts().size() != 2:
		check(false,"Battery observes both garrisons: %d" % a.contacts().size())
		return
	check(a.submit_attack(gun,"F") == "","Battery accepts a chosen target")
	ticks(a,1)
	check(a._enemies.F.hp < 10000.0 and a._enemies.N.hp == 10000.0,"HE falls on the chosen target, not the nearest")

func mouse(at: Vector2, button: MouseButton) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event,true)

func _world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var forces: Forces = game.forces
	var at := open_point(forces,Vector2(240,280))
	var tank: String = forces.add_product("abrams",at)
	var enemy_at := open_point(forces,at+Vector2(70,-40))
	forces.add_garrison("T",enemy_at,1000000.0)
	forces._update_observations()
	check(forces._visible.has("T"),"Test garrison observed in the world")
	game.selected_id = tank
	game.focus = World.to_metres(at+Vector2(35,-20))
	game.altitude = 500.0
	game._update_camera()
	game._sync_units(0.0)
	mouse(game.screen_position(enemy_at),MOUSE_BUTTON_RIGHT)
	check(forces._units[tank].get("focus","") == "T" and forces._units[tank].destination == null,"Right-click on an enemy targets it instead of moving")
	check(game.status.text.contains("target T"),"Status shows the chosen target: %s" % game.status.text)
	var neutral_at := open_point(forces,at+Vector2(70,50))
	forces.add_neutral_truck("TEST-TRUCK",neutral_at,25.0)
	forces._update_observations()
	game._sync_units(0.0)
	mouse(game.screen_position(neutral_at),MOUSE_BUTTON_RIGHT)
	check(forces._units[tank].get("focus","") == "TEST-TRUCK" and game.status.text.contains("target TEST-TRUCK"),
		"Right-click on an observed neutral truck targets it")
	mouse(game.screen_position(at+Vector2(-30,30)),MOUSE_BUTTON_RIGHT)
	check(not forces._units[tank].has("focus") and forces._units[tank].destination != null,"Right-click on ground moves and clears the target")
	game.free()
	current_scene = null
	await process_frame

func _run() -> void:
	_rules()
	await _world()
	if failures == 0:
		print("PASS: nearest-enemy fire, chosen targets with fallback and lapse, artillery chosen targets, right-click targeting in the world")
	quit(1 if failures else 0)
