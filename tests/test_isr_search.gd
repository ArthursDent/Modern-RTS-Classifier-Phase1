extends "res://tests/test_production.gd"

# ISR area search and resume (playtest item 18), through the normal world: card, left-drag and keys.
const Save = preload("res://world/world_save.gd")

func drag(from: Vector2, to: Vector2) -> void:
	var press_event := InputEventMouseButton.new()
	press_event.position = from
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.pressed = true
	root.push_input(press_event,true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.relative = to-from
	root.push_input(motion,true)
	var release := InputEventMouseButton.new()
	release.position = to
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	root.push_input(release,true)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event,true)

# Flies the world until `done` is true or the limit passes; returns whether it became true.
func fly(done: Callable, limit: float) -> bool:
	var elapsed := 0.0
	while not done.call() and elapsed < limit:
		game._physics_process(0.5)
		elapsed += 0.5
	return done.call()

func shot(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args(): return
	game.set_fog(false)
	for i in 8:
		game._sync_units(0.0)
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://outputs/overnight")
	check(root.get_texture().get_image().save_png("res://outputs/overnight/"+file) == OK,"Rendered "+file)

func rules() -> void:
	var area := Rect2(0,0,200,100)
	var points := Forces.search_points(area,25.0,Vector2(100,50),1000.0)
	check(points.size() == 6 and points[0].y < points[2].y and points[2].y < points[4].y,"A wide area is swept in passes along its long side: %s" % [points])
	check(points[0].x < points[1].x and points[2].x > points[3].x,"Passes alternate direction")
	check(points.all(func(p): return area.has_point(p)),"Every waypoint is inside the area")
	check(Forces.search_points(area,25.0,Vector2.ZERO,60.0).all(func(p): return p.length() <= 60.0),"Waypoints stay inside the drone's range")

func _run() -> void:
	rules()
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	var view = game.production_view
	f._units.clear()
	f._enemies.clear()
	var home := Vector2(300,250)
	var squad: String = f.add_product("drone_infantry",home)
	game.economy.stockpiles[Forces.drone_spec("isr","small").stock] = 2
	var drone: String = f.launch_drone(squad,"isr","small")
	check(drone != "","An ISR drone launches from stock")
	game.focus = World.to_metres(home)
	game.altitude = 900.0
	game._update_camera()
	game.select_unit(drone)
	view.refresh()
	check(view.drone_buttons.has("search") and not view.drone_buttons.resume_search.visible,"The ISR drone offers Search area; nothing to resume yet")
	await press(view.drone_buttons.search)
	check(game.pending_order == "search","The card arms the search order")
	key(KEY_ESCAPE)
	check(game.pending_order == "","Esc cancels it")
	key(KEY_P)
	check(game.pending_order == "search","P arms it too")
	await process_frame
	var a := home+Vector2(30,-40)
	var b := home+Vector2(150,40)
	mouse(game.screen_position(a),MOUSE_BUTTON_LEFT)
	check(game.pending_order == "search" and not f._units[drone].has("search"),"A plain click starts no search and keeps the order armed")
	drag(game.screen_position(a),game.screen_position(b))
	var unit: Dictionary = f._units[drone]
	check(unit.has("search") and game.pending_order == "" and game.selected_id == drone,"A left drag gives the drone its search and keeps it selected")
	if not unit.has("search"):
		game.free()
		quit(1)
		return
	var area: Rect2 = unit.search.area
	check(area.position.distance_to(a) < 3.0 and area.end.distance_to(b) < 3.0,"The rectangle matches the drag: %s" % area)
	view.refresh()
	game._sync_units(0.0)
	check(game.battlefield_feedback.areas == [area],"The search rectangle is outlined while the drone is selected")
	var points: Array = unit.search.points
	var visits := []
	var seen := func() -> bool:
		var next: int = unit.search.next
		if visits.is_empty() or visits[-1] != next: visits.append(next)
		return visits.size() > points.size()+1
	check(fly(seen,80.0),"The drone works along the passes and back again: %s of %d points" % [visits,points.size()])
	check(visits[0] == 0 and visits[points.size()-1] == points.size()-1 and visits[points.size()] == points.size()-2,"It reverses at the far end")
	await shot("isr-search.png")

	# A move order replaces the search; Resume brings the same rectangle back.
	view.refresh()
	game.order_to_point(home+Vector2(-60,0))
	check(not unit.has("search"),"A move order ends the search")
	view.refresh()
	check(view.drone_buttons.resume_search.visible and not view.drone_buttons.resume_search.disabled,"Resume search appears")
	await press(view.drone_buttons.resume_search)
	check(unit.has("search") and unit.search.area == area,"Resume returns the drone to the same rectangle")

	# Recall (boomerang) then resume while it is still flying home.
	view.refresh()
	await press(view.drone_buttons["return"])
	check(unit.mode == "returning" and not unit.has("search"),"Recall ends the search and the drone turns home")
	view.refresh()
	await press(view.drone_buttons.resume_search)
	check(unit.mode == "out" and unit.has("search"),"A returning drone turns back")

	var saved := Save.snapshot(game)
	f._units[drone].erase("search")
	check(Save.restore(game,saved) == "" and f._units[drone].has("search") and f._units[squad].search_area.area == area,"A save keeps the search and the squad's rectangle")
	unit = f._units[drone]

	# Battery: it comes home on its own, and the squad can relaunch into the same area.
	unit.time_left = 1.0
	check(fly(func(): return not f._units.has(drone),60.0),"With its battery spent the drone returns and lands")
	game.select_unit(squad)
	view.refresh()
	check(view.drone_buttons.resume_search.visible and not view.drone_buttons.resume_search.disabled,"The squad offers Resume search after the drone has landed")
	var stock_key: String = Forces.drone_spec("isr","small").stock
	var stock: int = game.economy.stockpiles[stock_key]
	if view.production.uav_level() < 1: view.production.add_building("uav_factory",home+Vector2(-120,60),true) # Launching needs one, as the launch cards do.
	await press(view.drone_buttons.resume_search)
	var again: String = f._units[squad].drones.get("isr","")
	check(again != "" and f._units[again].search.area == area and game.economy.stockpiles[stock_key] == stock-1,"Resume launches a fresh drone from stock into the same rectangle: "+game.notice)
	check(f.start_search(again,Rect2(home+Vector2(900,0),Vector2(50,50))) != "","An area beyond the drone's range is refused")

	# Auto search: the card launches, a landed drone is replaced, and a recall by hand switches it off.
	f.recall_drone(again)
	check(fly(func(): return not f._units.has(again),60.0),"The searching drone is back")
	game.economy.stockpiles[stock_key] = 2
	game.select_unit(squad)
	view.refresh()
	check(view.drone_buttons.auto_search.text.contains("off"),"Auto search starts off")
	await press(view.drone_buttons.auto_search)
	check(f._units[squad].get("isr_auto",false) and view.drone_buttons.auto_search.text.contains("on"),"The card turns auto search on: "+game.notice)
	check(fly(func(): return f._units[squad].drones.has("isr"),5.0),"An ISR drone launches by itself")
	var auto_id: String = f._units[squad].drones.get("isr","")
	check(auto_id != "" and f._units[auto_id].has("search") and f._units[auto_id].search.area == area,"It sweeps the last search rectangle")
	f._units[auto_id].time_left = 0.5
	check(fly(func(): return f._units[squad].drones.get("isr",auto_id) != auto_id,60.0),"A fresh drone replaces the one that landed")
	var kept := Save.snapshot(game)
	f._units[squad].erase("isr_auto")
	check(Save.restore(game,kept) == "" and f._units[squad].get("isr_auto",false),"A save keeps auto search")
	game.select_unit(squad)
	view.refresh()
	view.recall_drone()
	game.select_unit(f._units[squad].drones.isr)
	view.refresh()
	await press(view.drone_buttons["return"])
	check(not f._units[squad].get("isr_auto",false),"Recalling by hand turns auto search off")
	check(fly(func(): return f._units[squad].drones.is_empty(),60.0),"The drone lands")
	game._physics_process(0.5)
	check(f._units[squad].drones.is_empty(),"Nothing relaunches")

	# With no rectangle in memory it sweeps the whole operating range, and does not remember that square.
	f._units[squad].erase("search_area")
	game.economy.stockpiles[stock_key] = 1
	check(f.set_auto_search(squad,true) == "","Auto search on again")
	game._physics_process(0.5)
	var wide: String = f._units[squad].drones.get("isr","")
	check(wide != "" and f._units[wide].has("search") and f._units[wide].search.area.size.x > f._units[wide].mission_range and not f._units[squad].has("search_area"),"It sweeps the operating range")
	game.free()
	if failures == 0: print("PASS: ISR area search by card, key and drag; sweep, recall, resume, relaunch and save")
	quit(1 if failures else 0)
