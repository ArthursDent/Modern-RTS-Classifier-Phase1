extends SceneTree

# Project 1 slice 1 (planning/three-projects.md): the map widens on both sides; each side's logistics hub is 3.5 km in
# a straight line from both of its forward sites, with finished roads to them in a V and a rail corridor beside each;
# at least half of each new strip is woods; the "fronts" start puts 2 infantry squads, 2 Technicals, 1 Engineer and
# 1 Engineer Technical at each of the player's forward sites.
const Map = preload("res://shared/two_site_map.gd")
const World = preload("res://shared/world.gd")
const Field = preload("res://campaign/battlefield.gd")
const Forces = preload("res://campaign/forces.gd")
const Save = preload("res://world/world_save.gd")
const SITES := {"blue":["blue_north","blue_south"],"red":["red_north","red_south"]}
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func metres(a: Vector2, b: Vector2) -> float:
	return a.distance_to(b)*World.METRES_PER_UNIT

# Share of a side's new 2 km strip that is woods, leaving out the hub clearing, the roads, rail corridors and links.
func woods_share(side: String) -> float:
	var edit: Dictionary = Map.hub_edit()
	var hub: Dictionary = edit.hubs.filter(func(h): return h.side == side)[0]
	var half := float(hub.clearing_side)*0.5
	var x0 := -3585.0 if side == "blue" else 4415.0
	var woods := 0
	var total := 0
	for i in 50:
		for j in 150:
			var m := Vector2(x0+(i+0.5)*40.0,-1250.0+(j+0.5)*40.0)
			if absf(m.x-hub.center[0]) <= half and absf(m.y-hub.center[1]) <= half: continue
			var at := Map.point([m.x,m.y])
			var lane := false
			for line: Dictionary in edit.clear_lines:
				var a := Map.point(line.line_m[0])
				var b := Map.point(line.line_m[1])
				if metres(at,Geometry2D.get_closest_point_to_segment(at,a,b)) <= float(line.clear_m): lane = true
			if lane: continue
			total += 1
			if Map.terrain_at(at) == "Woods": woods += 1
	return float(woods)/maxf(total,1.0)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	check(Map.BOUNDS.size*World.METRES_PER_UNIT == Vector2(10000,6000),"The map is 10 x 6 km")
	for side: String in SITES:
		var hub := Map.hub_anchor(side)
		check(Map.BOUNDS.grow(-300.0/World.METRES_PER_UNIT).has_point(hub),"The %s hub and its clearing are on the map" % side)
		check(Map.terrain_at(hub) == "Open","The %s hub stands on open ground" % side)
		for site: String in SITES[side]:
			var anchor := Map.site_anchor(site)
			var distance := metres(hub,anchor)
			check(absf(distance-3500.0) <= 175.0,"%s is 3.5 km in a straight line from its hub (%.0f m)" % [site,distance])
			var road := Map.hub_road(site)
			var cells := Forces.wall_cells(Field.fine_key(road[0]),Field.fine_key(road[1]))
			check(cells.all(func(c): return game.forces.field.road_cells.has(c)),"%s's road is built at the start" % site)
			check(metres(road[0],hub) < 450.0 and metres(road[1],anchor) < 450.0,"%s's road runs from the hub clearing to the site clearing" % site)
			var path: PackedVector2Array = game.forces.field.route(road[0],road[1],"technical")
			var length := 0.0
			for k in range(1,path.size()): length += metres(path[k-1],path[k])
			check(not path.is_empty() and length < metres(road[0],road[1])*1.3,"A Technical can drive %s's road (%.0f m)" % [site,length])
			var middle: Vector2 = (road[0]+road[1])*0.5
			check(Map.terrain_at(middle) in ["Open","Road"] and Field.terrain_at(middle) == "Road","%s's road is clear of woods" % site)
		var share := woods_share(side)
		check(share >= 0.5,"Woods cover at least half of the %s strip (%.0f%%)" % [side,share*100.0])
	for site: String in SITES.blue:
		var army: Array = game.forces.controlled_units().values().filter(func(u): return u.get("home_site_id","") == site and u.get("variant","") in ["infantry","technical","engineer","engineer_technical","drone_infantry","anti_armor"])
		var kinds: Array = army.map(func(u): return u.variant)
		kinds.sort()
		check(kinds == ["engineer","engineer_technical","infantry","infantry","technical","technical"],"%s starts with the agreed army: %s" % [site,kinds])
		check(army.all(func(u): return metres(u.position,Map.site_anchor(site)) < 300.0 and Field.passable(u.position,"technical")),"%s's army stands in its clearing" % site)
	check(game.registry != null,"Both forward sites are in play together (Tab moves between them)")
	# Viewing north, a pipeline laid by south's Bulldozer is paid by south (selecting it makes south active).
	var south_dozer: String = ""
	for unit: Dictionary in game.forces.controlled_units().values():
		if unit.get("builder",false) and unit.get("home_site_id","") == "blue_south": south_dozer = unit.id
	var books: Dictionary = game.registry.records
	var north_gold: float = books.blue_north.economy.gold
	var south_gold: float = books.blue_south.economy.gold
	var pipe_at := Map.site_anchor("blue_north")+Vector2(30,30)
	game.select_unit(south_dozer)
	game.production_view.begin_placing("pipeline")
	for at: Vector2 in [pipe_at,pipe_at+Vector2(12,0)]:
		game.focus = World.to_metres(at)
		game.altitude = 850.0
		game._update_camera()
		game.production_view.try_place(game.screen_position(at))
	check(south_dozer != "" and books.blue_south.economy.gold < south_gold and books.blue_north.economy.gold == north_gold,"South's Bulldozer laying pipe at north is paid by south (north %.0f->%.0f, south %.0f->%.0f)" % [north_gold,books.blue_north.economy.gold,south_gold,books.blue_south.economy.gold])
	game.production_view.cancel_placing()
	# A Technical really drives the north road through the normal world, hub to front.
	var road := Map.hub_road("blue_north")
	var driver: String = game.forces.add_product("technical",road[0])
	game.forces.submit_move(driver,road[1])
	for i in 2400:
		game._physics_process(0.05)
		if metres(game.forces._units[driver].position,road[1]) < 15.0: break
	check(metres(game.forces._units[driver].position,road[1]) < 15.0,"A Technical drives from the hub to Blue North")
	# Saves keep the start.
	var saved := Save.snapshot(game)
	var roads: int = game.forces.field.road_cells.size()
	check(Save.restore(game,saved) == "","A fronts game restores")
	check(game.map_template == "fronts" and game.forces.field.road_cells.size() == roads and game.registry != null,"Save keeps the template, the roads and both sites")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: wider map, rear hubs 3.5 km from both fronts, V roads, woods, starting armies")
	quit(1 if failures > 0 else 0)
