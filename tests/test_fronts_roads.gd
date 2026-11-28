extends SceneTree

# Fronts roads (user, 2026-11-28): 24 m wide, an export road to the rear edge, vehicles route along them, and
# they come back after a load.

const World = preload("res://world/world.gd")
const Field = preload("res://campaign/battlefield.gd")
const Map = preload("res://shared/two_site_map.gd")

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _init() -> void:
	call_deferred("_run")

func _on_road(point: Vector2) -> bool:
	return Field.main_roads.any(func(road: Array) -> bool:
		return point.distance_to(Geometry2D.get_closest_point_to_segment(point,road[0],road[1])) < 2.0)

func _run() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	world.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(world)
	await process_frame
	var forces = world.forces
	check(Field.main_roads.size() == 6,"Two V roads and an export road on each side")
	var road: Array = Field.main_roads[0]
	var middle: Vector2 = road[0].lerp(road[1],0.5)
	var across: Vector2 = (road[1]-road[0]).normalized().orthogonal()
	var metre: float = 960.0/4000.0
	check(Field.road_cells.has(Field.fine_key(middle+across*9.0*metre)) and not Field.road_cells.has(Field.fine_key(middle+across*20.0*metre)),
		"The road is 24 m wide")

	var hub: Vector2 = Map.hub_anchor("blue")
	var site: Vector2 = road[1]
	var unit := {"id":"probe","kind":"technical","position":hub+Vector2(0,-30),"move_kind":"technical"}
	var started := Time.get_ticks_usec()
	var route: PackedVector2Array = forces._compute_route(unit,unit.position,site)
	var cost_ms := (Time.get_ticks_usec()-started)/1000.0
	var riding := 0
	for point: Vector2 in route:
		if _on_road(point): riding += 1
	check(riding >= 2,"A vehicle routes along the road from the hub to a forward site (%d road points, %.1f ms)" % [riding,cost_ms])
	check(cost_ms < 50.0,"Road routing is cheap (%.1f ms)" % cost_ms)

	var trucks: Array = forces._neutrals.values().filter(func(u): return u.kind == "delivery_truck" and u.position.x < hub.x)
	check(not trucks.is_empty(),"Blue's trade trucks wait on the rear edge")
	if not trucks.is_empty():
		var truck: Dictionary = trucks[0]
		var trip: PackedVector2Array = forces._compute_route(truck,truck.position,hub+Vector2(40,0))
		check(Array(trip).any(_on_road),"A trade truck comes in along the export road")

	var infantry := {"id":"foot","kind":"rifle","position":unit.position}
	var walk: PackedVector2Array = forces._compute_route(infantry,infantry.position,site)
	check(Array(walk).filter(_on_road).size() < riding,"Infantry does not detour to the road")

	check(world.save_game("user://test_fronts_roads.dat"),"Saved")
	Field.main_roads.clear()
	Field.paved_cells.clear()
	check(world.load_game("user://test_fronts_roads.dat"),"Loaded")
	await process_frame
	check(Field.main_roads.size() == 6 and not Field.paved_cells.is_empty(),"The wide roads come back after a load")
	world.production_view._sync_works()
	check(world.production_view.main_road_node.get_child_count() == 6,"Each wide road is drawn as one ribbon")
	check(not world.production_view.work_nodes.keys().any(func(cell): return Field.paved_cells.has(cell)),"No per-piece models on the wide roads")
	DirAccess.remove_absolute("user://test_fronts_roads.dat")

	print("fronts roads: %d failures" % failures)
	quit(1 if failures else 0)
