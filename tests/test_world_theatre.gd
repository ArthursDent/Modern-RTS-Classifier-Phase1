extends SceneTree

# Merge stages 3 and 4 through the main entry point: continuous camera from
# soldiers to the whole theatre, and produced units as the only forces.
const World = preload("res://shared/world.gd")
const Atlas = preload("res://shared/campaign_atlas.gd")
const Production = preload("res://campaign/production.gd")
const ProductionData = preload("res://campaign/production_data.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func mouse(at: Vector2, button: MouseButton) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event,true)

# On screen and not under a HUD control that takes clicks (command bar, minimap).
func clear_of_hud(point: Vector2) -> bool:
	if not root.get_visible_rect().has_point(point):
		return false
	for node in game.hud.find_children("*","Control",true,false):
		var control := node as Control
		if control.is_visible_in_tree() and control.mouse_filter == Control.MOUSE_FILTER_STOP and control.get_global_rect().has_point(point):
			return false
	return true

func wheel(at: Vector2, button: MouseButton, times: int) -> void:
	for i in times:
		mouse(at,button)

func step(seconds: float) -> void:
	for i in roundi(seconds*60):
		game._physics_process(1.0/60)

func snap(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args():
		return
	game._sync_units(0.0)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/"+file) == OK,"Rendered %s" % file)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	# The start is a Construction Center, one rifle squad and a Bulldozer (economy design 2026-11-14); this suite wants the old outpost.
	game.production_view.production.add_building("vehicle_factory",Vector2(222,315),true)
	game.forces.add_product("technical",Vector2(291,302))
	game._sync_units(0.0)
	var view: Vector2 = root.get_visible_rect().size
	var centre := view*0.5
	check(game.name == "World","Main entry point opens the merged world")
	check(game.get("formations") == null,"No battalion roster in the world")
	var roster: Array = game.forces.snapshot_for("blue")
	check(roster.size() == 3 and roster.map(func(u): return u.kind).has("rifle") and roster.map(func(u): return u.kind).has("technical"),"World starts with the produced rifle squad, technical and Bulldozer")
	check(game.unit_nodes.size() == 3,"Each produced unit has a world view")
	var center: Dictionary = game.production_view.production.buildings.values().filter(func(b): return b.kind == "construction_center")[0]
	var center_view: Dictionary = game.production_view.nodes[center.id]
	check(center_view.body.visible and center_view.body.get_child_count() > 0 or center_view.model != null,"Construction Center has a visual (code-built body or imported model)")

	# Picking is exact at close, mid and theatre altitude.
	var stonecross := Vector2(588,195)
	for altitude in [60.0,800.0,game.MAX_ALTITUDE]:
		game.focus = World.to_metres(stonecross)
		game.altitude = altitude
		game._update_camera()
		var hit: Variant = game.screen_to_theatre(game.screen_position(stonecross))
		var error_m: float = World.to_metres(hit).distance_to(World.to_metres(stonecross)) if hit != null else INF
		check(error_m < 0.05*maxf(1.0,altitude/100.0),"Picking at %dm altitude lands within tolerance: %.3f m" % [altitude,error_m])

	# Wheel zoom keeps the ground point under the cursor fixed. Tested on flat ground: beside a hill the
	# point under a cursor can be hidden by the crest as the camera moves in.
	game.focus = World.to_metres(Vector2(330,760))
	game.altitude = 1600.0
	game._update_camera()
	var cursor := centre+Vector2(220,-120)
	var anchor: Vector2 = game.screen_to_ground(cursor)
	wheel(cursor,MOUSE_BUTTON_WHEEL_UP,6)
	check(game.altitude < 1600.0*0.4,"Wheel up zooms in: %.0f m" % game.altitude)
	check((game.screen_to_ground(cursor) as Vector2).distance_to(anchor) < 0.5,"Zoom keeps the ground under the cursor")

	# Whole-theatre zoom: all corners in view, map symbols on, unit models off.
	mouse(game.fit_button.get_global_rect().get_center(),MOUSE_BUTTON_LEFT)
	await process_frame
	check(is_equal_approx(game.altitude,game.MAX_ALTITUDE),"Whole theatre button zooms fully out")
	var screen := Rect2(Vector2.ZERO,view)
	for corner in [World.BOUNDS.position,World.BOUNDS.end,Vector2(World.BOUNDS.position.x,World.BOUNDS.end.y),Vector2(World.BOUNDS.end.x,World.BOUNDS.position.y)]:
		check(screen.has_point(game.screen_position(corner)),"Theatre corner %s is on screen" % corner)
	check(game.symbol_alpha > 0.99 and game.map_symbols.size() >= 3+4+3+4,"Map symbols (districts and towns) shown at theatre scale")
	check(game.unit_nodes.values().all(func(v): return not v.group.visible and v.symbol.modulate.a > 0.99),"Units become symbols at theatre scale")
	await snap("world-theatre.png")

	# Soldier scale: models on, symbols faded.
	var rifle_id: String = roster.filter(func(u): return u.kind == "rifle")[0].id
	game.focus = World.to_metres(game.forces._units[rifle_id].position)
	game.altitude = 60.0
	game._update_camera()
	game._sync_units(0.0)
	check(game.symbol_alpha < 0.01 and game.unit_nodes[rifle_id].group.visible,"Soldier scale shows unit models")
	check(game.unit_nodes[rifle_id].members.filter(func(m): return m.visible).size() == 12,"Full rifle squad shows 12 soldiers")
	await snap("world-close.png")

	# Production through a building: the starting Vehicle Factory builds a technical in the world.
	var before: int = game.forces.snapshot_for("blue").size()
	var factory: Dictionary = game.production_view.production.buildings.values().filter(func(b): return b.kind == "vehicle_factory")[0]
	game.production_view.select(factory.id)
	game.economy.add_stock("steel",1)
	game.production_view.product_buttons.technical.pressed.emit()
	check(factory.queue.size() == 1,"Technical queued at the Vehicle Factory")
	step(30.5)
	var produced: Array = game.forces.snapshot_for("blue").filter(func(u): return u.kind == "technical" and not roster.any(func(r): return r.id == u.id))
	check(game.forces.snapshot_for("blue").size() == before+1 and produced.size() == 1,"Exactly one new technical produced")
	var new_id: String = produced[0].id
	check(game.unit_nodes.has(new_id) and game.unit_nodes[new_id].members.size() == 4,"New technical has a four-vehicle world view")
	var bay: Vector2 = Production.bay_point("vehicle_factory",factory.position)
	check(bay.y > factory.position.y and bay.distance_to(factory.position) < 8.0,"The production bay is just in front (south) of the Vehicle Factory")
	check(game.forces._units[new_id].destination != null or produced[0].position.distance_to(factory.rally) < 40.0,"The new technical heads for the rally point")
	step(20.0)
	check(game.forces._units[new_id].position.distance_to(factory.rally) < 40.0,"It reaches the automatic rally point in front of the factory")
	# Right-click with the factory selected moves its rally point; the marker follows.
	game.production_view.select(factory.id)
	game.focus = World.to_metres(factory.position)
	game.altitude = 400.0
	game._update_camera()
	var flag_at: Vector2 = factory.position+Vector2(-30,30)
	mouse(game.screen_position(flag_at),MOUSE_BUTTON_RIGHT)
	check(factory.rally_set and factory.rally.distance_to(flag_at) < 3.0,"Right-click sets the factory's rally point")
	var marker: Node3D = game.production_view.nodes[factory.id].rally
	check(marker.visible and Vector2(marker.position.x,marker.position.z).distance_to(World.to_metres(flag_at)) < 12.0,"The rally marker shows at the new point")
	game.production_view.select("")
	game._sync_units(0.0)
	check(not marker.visible,"The marker hides when the factory is deselected")

	# A Miner Vehicle appears at its Gold Mine's bay, not at the gold deposit, then goes to work.
	var deposit: Vector2 = game.mining.nearest_deposit(factory.position).position
	var mine_id: String = game.production_view.production.add_building("gold_mine",deposit+Vector2(0,-40),true)
	var mine: Dictionary = game.production_view.production.buildings[mine_id]
	game.economy.gold += 500.0
	check(game.production_view.production.queue(mine_id,"miner",game.economy),"Miner queued at the Gold Mine (no Steel needed)")
	var known: Array = game.forces.snapshot_for("blue").map(func(u): return u.id)
	step(ProductionData.PRODUCTS.miner.seconds+0.1)
	var miners: Array = game.forces.snapshot_for("blue").filter(func(u): return not known.has(u.id))
	check(miners.size() == 1 and miners[0].position.distance_to(Production.bay_point("gold_mine",mine.position)) < 6.0,
		"The Miner Vehicle appears at the Gold Mine's bay (%s, mine %s, deposit %s)" % [miners[0].position if miners.size() == 1 else "none",mine.position,deposit])

	# Select it with a viewport click and order it into the north district.
	var here: Vector2 = game.forces._units[new_id].position
	game.focus = World.to_metres(here)
	game.altitude = 400.0
	game._update_camera()
	game._sync_units(0.0)
	mouse(game.screen_position(here),MOUSE_BUTTON_LEFT)
	check(game.selected_id == new_id,"Viewport click selects the produced technical")
	var cairn := World.to_theatre("north",Atlas.CAIRN_PASS)
	game.fit_theatre()
	mouse(game.screen_position(cairn),MOUSE_BUTTON_RIGHT)
	var unit: Dictionary = game.forces._units[new_id]
	check(unit.destination != null and World.locate(unit.destination).district == "north","Right-click at theatre scale orders it into Cairn Pass district")
	await snap("world-route.png")
	game.forces._enemies.clear() # This test covers movement; garrison combat has its own tests.
	var target: Vector2 = unit.destination
	var seconds := 0.0
	while unit.destination != null and seconds < 600.0:
		step(1.0)
		seconds += 1.0
	check(unit.position.distance_to(target) < 0.5 and World.locate(unit.position).district == "north","Technical crosses the seam and arrives (%.0f s) at %s target %s route %s" % [seconds,unit.position,target,unit.route])
	check(game.unit_nodes[new_id].group.position.distance_to(game.ground(unit.position)) < 0.01,"World view follows the shared position")
	# Deselect by clicking empty ground.
	game.fit_theatre()
	var empty := Vector2.INF # A screen point clear of the command bar and minimap, with no unit or building under it.
	var size: Vector2 = root.get_visible_rect().size
	for gy in range(2,9):
		for gx in range(1,10):
			var point := Vector2(size.x*gx/10.0,size.y*gy/10.0)
			if not empty.is_finite() and clear_of_hud(point) and game.pick_unit(point) == "" and game.production_view.pick(point) == "":
				empty = point
	mouse(empty,MOUSE_BUTTON_LEFT)
	check(game.selected_id == "","Clicking empty ground clears the selection (clicked %s)" % empty)
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: merged world entry, continuous zoom with symbols, exact picking, production and cross-district orders")
	quit(1 if failures else 0)
