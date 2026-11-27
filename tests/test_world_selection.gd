extends SceneTree

# Group selection (user request, 2026-11-13): left-click and drag draws a box that
# selects every friendly unit inside it. Group orders: right-click ground moves the
# group to a grid around the point; right-click an enemy makes it every armed
# unit's target. A plain click still selects one unit.
const Forces = preload("res://campaign/forces.gd")
const WorldSave = preload("res://world/world_save.gd")
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func open_point(near: Vector2) -> Vector2:
	for r in range(0,200,4):
		for a in 16:
			var at := near+Vector2.RIGHT.rotated(a*TAU/16)*r
			if World.passable(at,"technical") and World.passable(at,"rifle"):
				return at
	return Vector2.INF

func button(at: Vector2, index: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = index
	event.pressed = pressed
	root.push_input(event,true)

func move_mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	root.push_input(event,true)

func click(at: Vector2, index: MouseButton) -> void:
	button(at,index,true)
	button(at,index,false)

func drag(from: Vector2, to: Vector2) -> void:
	button(from,MOUSE_BUTTON_LEFT,true)
	move_mouse(from.lerp(to,0.5))
	check(game.select_box.visible,"Selection box drawn while dragging")
	move_mouse(to)
	button(to,MOUSE_BUTTON_LEFT,false)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var forces: Forces = game.forces
	var base := open_point(Vector2(240,280))
	var ids: Array[String] = []
	for offset: Vector2 in [Vector2(0,0),Vector2(14,6),Vector2(-10,12)]:
		ids.append(forces.add_product("technical",open_point(base+offset)))
	var outsider: String = forces.add_product("technical",open_point(base+Vector2(120,0)))
	game.focus = World.to_metres(base+Vector2(30,0))
	game.altitude = 500.0
	game._update_camera()
	game._sync_units(0.0)
	var corners := ids.map(func(id): return game.screen_position(forces._units[id].position))
	var low: Vector2 = corners[0]
	var high: Vector2 = corners[0]
	for corner: Vector2 in corners:
		low = low.min(corner)
		high = high.max(corner)
	check(not Rect2(low,high-low).grow(20).has_point(game.screen_position(forces._units[outsider].position)),"Outsider lies outside the drag box")

	drag(low-Vector2(20,20),high+Vector2(20,20))
	var chosen: Array[String] = game.selected_units()
	chosen.sort()
	var expected := ids.duplicate()
	expected.sort()
	check(chosen == expected and not game.select_box.visible,"Drag selects the three units in the box: %s" % [chosen])
	check(ids.all(func(id): return game.unit_nodes[id].ring.visible) and not game.unit_nodes[outsider].ring.visible,"Every selected unit shows its ring")
	check(game.status.text.begins_with("3 units selected"),"Status counts the group: %s" % game.status.text)

	# Group move: everyone goes, to separate spots around the point.
	var goal := open_point(base+Vector2(0,90))
	click(game.screen_position(goal),MOUSE_BUTTON_RIGHT)
	var ends := ids.map(func(id): return forces._units[id].destination)
	check(ends.all(func(e): return e != null and (e as Vector2).distance_to(goal) < 30.0),"Every selected unit moves to the point: %s" % [ends])
	check(ends[0] != ends[1] and ends[1] != ends[2] and ends[0] != ends[2],"Group members get separate spots")
	check(forces._units[outsider].destination == null,"Unselected units stay")

	# Group attack.
	var enemy_at := open_point(base+Vector2(30,-30)) # Within a technical's 62.5 sight.
	forces.add_garrison("T",enemy_at,1000000.0)
	forces._update_observations()
	game._sync_units(0.0)
	click(game.screen_position(enemy_at),MOUSE_BUTTON_RIGHT)
	check(ids.all(func(id): return forces._units[id].get("focus","") == "T"),"Right-click on an enemy targets it with the whole group")

	# A short drag is a click; a click selects one unit. Centre the view between the group and
	# the outsider first so the outsider is not under the minimap (top right).
	game.focus = World.to_metres(base+Vector2(60,0))
	game._update_camera()
	game._sync_units(0.0)
	var single: Vector2 = game.screen_position(forces._units[outsider].position)
	button(single,MOUSE_BUTTON_LEFT,true)
	move_mouse(single+Vector2(3,2))
	button(single+Vector2(3,2),MOUSE_BUTTON_LEFT,false)
	check(game.selected_units() == [outsider] and not game.unit_nodes[ids[0]].ring.visible,"A click selects one unit and drops the group: %s at %s, bar %s" % [game.selected_units(),single,game.production_view.panel.get_global_rect()])

	# A box over empty ground clears the selection.
	var empty: Vector2 = game.screen_position(base+Vector2(0,-150))
	drag(empty,empty+Vector2(30,30))
	check(game.selected_units().is_empty(),"An empty box clears the selection")

	# Camera tilt lowers the view angle at ground level, fades out at overview height, and resets.
	var altitude_before: float = game.altitude
	game.altitude = 180.0
	game.tilt = 0.0
	var flat: float = game.pitch()
	game.tilt_camera(30.0)
	check(game.pitch() < flat-deg_to_rad(25.0) and game.pitch() >= deg_to_rad(game.MIN_PITCH_DEGREES),"Tilt lowers the view angle")
	check(game.screen_to_ground(get_root().get_visible_rect().size/2.0) != null,"The screen centre still hits the ground when tilted")
	game.altitude = 6000.0
	check(is_equal_approx(game.pitch(),deg_to_rad(82.0)),"Tilt has no effect at theatre overview height")
	game.altitude = 180.0
	game.tilt_camera(-100.0)
	check(is_equal_approx(game.tilt,0.0) and is_equal_approx(game.pitch(),flat),"Tilt resets and never goes below zero")
	game.altitude = altitude_before
	game._update_camera()

	# Shift adds to and toggles the selection; control groups store and recall it.
	game.select_unit(ids[0])
	game.toggle_unit(outsider)
	check(game.selected_units().size() == 2 and game.selected_units()[0] == ids[0] and game.is_selected(outsider),"Shift-click adds a unit and keeps the lead")
	game.toggle_unit(outsider)
	check(game.selected_units() == [ids[0]],"Shift-click on a selected unit removes it")
	game.select_unit(outsider)
	game.box_select(Rect2(Vector2.ZERO,get_root().get_visible_rect().size),true)
	check(game.selected_units().size() == forces.snapshot_for("blue").size() and game.selected_units()[0] == outsider,"Shift-box adds to the selection without duplicates: %s of %s" % [game.selected_units(),forces.snapshot_for("blue").map(func(u): return [u.id,game.screen_position(u.position)])])
	game.select_unit(ids[0])
	game.toggle_unit(outsider)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_2
	key.ctrl_pressed = true
	game._unhandled_input(key)
	check(game.control_groups.get(2,[]).size() == 2,"Ctrl+2 stores the selection")
	game.select_unit("")
	var recall := InputEventKey.new()
	recall.pressed = true
	recall.keycode = KEY_2
	game._unhandled_input(recall)
	check(game.selected_units().size() == 2 and game.selected_id == ids[0],"Pressing 2 recalls the group")
	check(not game.recall_control_group(5),"An empty group recalls nothing")
	var saved: Dictionary = WorldSave.snapshot(game)
	game.control_groups.clear()
	check(WorldSave.restore(game,saved) == "" and game.control_groups.get(2,[]).size() == 2,"Control groups survive save and load")
	# A press whose release was lost (window focus change, or a building picked up) must not box-select later.
	for lose: Callable in [func(): game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT), func(): game.production_view.begin_placing("barracks")]:
		game.select_unit("")
		button(Vector2(5,200),MOUSE_BUTTON_LEFT,true)
		lose.call()
		button(get_root().get_visible_rect().size*0.6,MOUSE_BUTTON_LEFT,false)
		game.production_view.cancel_placing()
		check(game.selected_units().is_empty(),"A lost press selects nothing: %s" % [game.selected_units()])
	# Ctrl+click or Ctrl+drag with nothing in hand (a building just dropped) selects nothing.
	game.select_unit("")
	var held := InputEventMouseButton.new()
	held.button_index = MOUSE_BUTTON_LEFT
	held.ctrl_pressed = true
	held.pressed = true
	held.position = Vector2(5,200)
	root.push_input(held,true)
	move_mouse(get_root().get_visible_rect().size*0.6)
	var up: InputEventMouseButton = held.duplicate()
	up.pressed = false
	up.position = get_root().get_visible_rect().size*0.6
	root.push_input(up,true)
	check(game.selected_units().is_empty() and game.notice.contains("Nothing to place"),"A Ctrl drag with nothing in hand selects nothing: %s" % [game.selected_units()])
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: drag box selection, group rings and status, group moves to separate spots, group targeting, click still selects one, shift-add and control groups")
	quit(1 if failures else 0)
