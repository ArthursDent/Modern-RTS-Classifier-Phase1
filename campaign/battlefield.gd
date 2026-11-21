extends RefCounted

const Sector := preload("res://shared/sector.gd")
const Landforms := preload("res://shared/landforms.gd")
const CELL_SIZE := 20
const WOODS_RADIUS := 38.0
const ROAD_HALF_WIDTH := 5.0
const ROAD := [Vector2(-10, 305), Vector2(184, 260), Vector2(403, 274),
	Vector2(550, 208), Vector2(685, 216), Vector2(980, 90)]
# The first six are the original groves (tests and the Woodland picket rely on them); the rest chain
# them into connected forests (user request, 2026-11-14). Overlapping circles form one wood.
const DEFAULT_GROVES := [Vector2(35, 82), Vector2(335, 110), Vector2(480, 147),
	Vector2(761, 381), Vector2(90, 470), Vector2(660, 302),
	# North: a long wood from the north-west ridge across to the north mountain's foot.
	Vector2(290, 95), Vector2(245, 85), Vector2(205, 95), Vector2(385, 125), Vector2(430, 132),
	Vector2(525, 160), Vector2(565, 150), Vector2(160, 102), Vector2(105, 85), Vector2(65, 82),
	# Picket wood, running south-east to the south-eastern grove.
	Vector2(700, 320), Vector2(735, 345), Vector2(625, 285), Vector2(595, 300),
	# West: a wood along the edge from the road down to the river.
	Vector2(60, 435), Vector2(45, 395), Vector2(40, 350), Vector2(125, 440),
	# East, below Eastgate.
	Vector2(790, 225), Vector2(830, 255), Vector2(750, 200)]
# The woods in use: the drawn map, or a seeded layout for one headless match (shared/terrain_seed.gd).
static var GROVES: Array = DEFAULT_GROVES.duplicate()
const BOUNDS := Rect2(Vector2.ZERO, Sector.WORLD_SIZE)

var structures: Dictionary = {}
var structure_positions: Dictionary = {} # Bunker cell -> chosen position inside its reserved cell.
var _vehicle_solids: Array[Vector2i] = []
# Road cells built by Bulldozers across mountain cells (economy design, 2026-11-14). Each completed
# cell is vehicle-passable Road. Global like the terrain it edits; Forces clears it for a new game.
static var road_cells: Dictionary = {} # Vector2i -> true


static func terrain_at(point: Vector2) -> String:
	var landform := Landforms.kind_at(point)
	if not landform.is_empty():
		return "Road" if landform == "Mountain" and road_cells.has(cell_at(point)) else landform
	for i in range(1, ROAD.size()):
		var closest := Geometry2D.get_closest_point_to_segment(point, ROAD[i - 1], ROAD[i])
		if point.distance_squared_to(closest) <= ROAD_HALF_WIDTH * ROAD_HALF_WIDTH:
			return "Road"
	for grove: Vector2 in GROVES:
		if point.distance_squared_to(grove) <= WOODS_RADIUS * WOODS_RADIUS:
			return "Woods"
	if Landforms.on_hill(point):
		return "Hills"
	return "Open"


static func speed_factor(point: Vector2, kind: String) -> float:
	match terrain_at(point):
		"River":
			return 0.42 if kind == "rifle" else 0.0
		"Mountain":
			return 0.55 if kind == "rifle" else 0.0
		"Road":
			return 1.12 if kind == "rifle" else 1.35
		"Woods":
			return 0.80 if kind == "rifle" else 0.55
		"Hills":
			return 0.85 if kind == "rifle" else 0.70
	return 1.0


static func in_woods(point: Vector2) -> bool:
	return terrain_at(point) == "Woods"


static func passable(point: Vector2, kind: String) -> bool:
	if not point.is_finite() or not BOUNDS.has_point(point) or kind == "rifle":
		return point.is_finite() and BOUNDS.has_point(point)
	var landform := Landforms.kind_at(point)
	return landform.is_empty() or (landform == "Mountain" and road_cells.has(cell_at(point)))


# True when the cell holds mountain (its edge or centre touches a mountain polygon). Rivers do not count.
static func is_mountain_cell(cell: Vector2i) -> bool:
	var rect := Rect2(Vector2(cell*CELL_SIZE),Vector2.ONE*CELL_SIZE)
	return Landforms.MOUNTAINS.any(func(polygon): return _cell_touches_polygon(rect,polygon))


# True when a vehicle can drive across the whole cell: no river or mountain edge touches it.
static func is_open_cell(cell: Vector2i) -> bool:
	if not BOUNDS.has_point(center_of(cell)):
		return false
	var rect := Rect2(Vector2(cell*CELL_SIZE),Vector2.ONE*CELL_SIZE)
	return not (Landforms.RIVERS+Landforms.MOUNTAINS).any(func(polygon): return _cell_touches_polygon(rect,polygon))


# Empty string when a Bulldozer may build a road in `cell`: a mountain cell beside open ground or
# beside a road already built, so roads grow outward from the network.
static func road_error(cell: Vector2i) -> String:
	if not BOUNDS.has_point(center_of(cell)):
		return "Outside the Stonecross district"
	if road_cells.has(cell):
		return "Already a road"
	if not is_mountain_cell(cell):
		return "Roads are built across mountains"
	for dy in range(-1,2):
		for dx in range(-1,2):
			var other := cell+Vector2i(dx,dy)
			if other != cell and (road_cells.has(other) or is_open_cell(other)):
				return ""
	return "A road must start beside open ground or another road"


static func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL_SIZE).floor())


static func center_of(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


func structure_position(cell: Vector2i) -> Vector2:
	return structure_positions.get(cell,center_of(cell)) if structures.get(cell) == "bunker" else center_of(cell)


func remove_structure(cell: Vector2i) -> void:
	structures.erase(cell)
	structure_positions.erase(cell)


func place(kind: String, point: Vector2) -> bool:
	if kind not in ["wall", "bunker", "minefield"] or not point.is_finite() or not BOUNDS.has_point(point):
		return false
	var cell := cell_at(point)
	if structures.has(cell):
		return false
	structures[cell] = kind
	structure_positions.erase(cell)
	return true


func route(start: Vector2, target: Vector2, kind: String = "rifle") -> PackedVector2Array:
	if not passable(start, kind) or not passable(target, kind):
		return PackedVector2Array()
	var start_cell := cell_at(start)
	var target_cell := cell_at(target)
	if structures.get(start_cell) == "wall" or structures.get(target_cell) == "wall":
		return PackedVector2Array()
	var vehicle := kind != "rifle"
	if _travel_clear(start, target, vehicle):
		return PackedVector2Array([target])

	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(Sector.WORLD_SIZE / CELL_SIZE))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	if vehicle:
		if _vehicle_solids.is_empty():
			_cache_landform_cells()
		for cell in _vehicle_solids:
			if not road_cells.has(cell):
				grid.set_point_solid(cell)
	for cell: Vector2i in structures:
		if structures[cell] == "wall":
			grid.set_point_solid(cell)
	if vehicle:
		start_cell = _anchor(grid, start)
		target_cell = _anchor(grid, target)
		if start_cell.x < 0 or target_cell.x < 0:
			return PackedVector2Array()
	var cells := grid.get_id_path(start_cell, target_cell)
	if cells.is_empty():
		return PackedVector2Array()

	# Anchor both off-center endpoints inside their own cells before turning.
	var path := PackedVector2Array()
	var previous := start
	for cell: Vector2i in cells:
		var center := center_of(cell)
		if center != previous:
			path.append(center)
			previous = center
	if previous != target:
		path.append(target)
	return path


func _anchor(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var origin := cell_at(point)
	if not grid.is_point_solid(origin) and _travel_clear(point, center_of(origin), true):
		return origin
	# A shoreline cell can contain both land and water. Connect the exact
	# endpoint to a nearby dry center without crossing a bank or wall.
	var nearest := Vector2i(-1,-1)
	var best := INF
	for y in range(origin.y-2,origin.y+3):
		for x in range(origin.x-2,origin.x+3):
			var cell := Vector2i(x,y)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell):
				continue
			var center := center_of(cell)
			var distance := point.distance_squared_to(center)
			if distance < best and _travel_clear(point, center, true):
				best = distance
				nearest = cell
	return nearest


func _cache_landform_cells() -> void:
	for y in range(int(Sector.WORLD_SIZE.y / CELL_SIZE)):
		for x in range(int(Sector.WORLD_SIZE.x / CELL_SIZE)):
			var cell := Vector2i(x,y)
			var corner := Vector2(cell * CELL_SIZE)
			var rect := Rect2(corner, Vector2.ONE * CELL_SIZE)
			for polygon: Array in Landforms.RIVERS + Landforms.MOUNTAINS:
				if _cell_touches_polygon(rect, polygon):
					_vehicle_solids.append(cell)
					break


static func _cell_touches_polygon(rect: Rect2, polygon: Array) -> bool:
	if Geometry2D.is_point_in_polygon(rect.get_center(), polygon):
		return true
	for i in polygon.size():
		if _segment_touches_cell(polygon[i], polygon[(i+1)%polygon.size()], rect.get_center()):
			return true
	return false


func _travel_clear(start: Vector2, end: Vector2, vehicle: bool) -> bool:
	if not clear_segment(start, end):
		return false
	if vehicle:
		for polygon: Array in Landforms.RIVERS + Landforms.MOUNTAINS:
			for i in polygon.size():
				if Geometry2D.segment_intersects_segment(start, end, polygon[i], polygon[(i+1)%polygon.size()]) != null:
					return false
	return true


func clear_segment(start: Vector2, target: Vector2) -> bool:
	if Landforms.hill_blocks(start,target):
		return false
	for cell: Vector2i in structures:
		if structures[cell] == "wall" and _segment_touches_cell(start,target,center_of(cell)):
			return false
	return true


static func _segment_touches_cell(start: Vector2, end: Vector2, center: Vector2) -> bool:
	# Separating-axis check includes corner grazes.
	var direction := end - start
	var half_cell := CELL_SIZE * 0.5
	var offset := center - (start + end) * 0.5
	return absf(offset.x) <= half_cell + absf(direction.x) * 0.5 \
		and absf(offset.y) <= half_cell + absf(direction.y) * 0.5 \
		and absf(direction.cross(offset)) <= half_cell * (absf(direction.x) + absf(direction.y))
