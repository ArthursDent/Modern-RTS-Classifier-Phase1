extends RefCounted

const World = preload("res://shared/world.gd")
const Combat = preload("res://campaign/combat.gd")
const GRID := 20.0
const MARGIN := 120.0

static func sheltered(at: Vector2) -> bool:
	if World.terrain_at(at) != "Woods": return false
	var depth: float = Combat.WOODS_EDGE_SIGHT_M/World.METRES_PER_UNIT+0.1
	for i in 8:
		if World.terrain_at(at+Vector2.from_angle(TAU*i/8.0)*depth) != "Woods": return false
	return true

static func metrics(path: PackedVector2Array) -> Dictionary:
	var length := 0.0
	var hidden := 0.0
	for i in range(1,path.size()):
		var span: float = path[i-1].distance_to(path[i])
		var steps := maxi(1,ceili(span/5.0))
		length += span
		for k in steps:
			if sheltered(path[i-1].lerp(path[i],(k+0.5)/steps)): hidden += span/steps
	return {"length":length,"hidden":hidden,"exposed":length-hidden}

# Prefer real woodland interiors, with a bounded detour; the ordinary route is the fallback.
static func route(from: Vector2, goal: Vector2, field) -> PackedVector2Array:
	if from.distance_to(goal) < 80.0: return PackedVector2Array()
	var ordinary: PackedVector2Array = World.route(from,goal,"rifle",field)
	if ordinary.is_empty(): return PackedVector2Array()
	var direct := PackedVector2Array([from])
	direct.append_array(ordinary)
	var low: Vector2 = (from.min(goal)-Vector2.ONE*MARGIN).max(World.BOUNDS.position)
	var high: Vector2 = (from.max(goal)+Vector2.ONE*MARGIN).min(World.BOUNDS.end-Vector2.ONE)
	var first := Vector2i((low/GRID).floor())
	var last := Vector2i((high/GRID).ceil())
	var region := Rect2i(first,last-first+Vector2i.ONE)
	if region.get_area() > 16000: return PackedVector2Array()
	var grid := AStarGrid2D.new()
	grid.region = region
	grid.cell_size = Vector2.ONE*GRID
	grid.offset = Vector2.ONE*GRID*0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var cell := Vector2i(x,y)
			var point: Vector2 = (Vector2(cell)+Vector2.ONE*0.5)*GRID
			if not World.BOUNDS.has_point(point) or not World.passable(point,"rifle"):
				grid.set_point_solid(cell)
			else:
				grid.set_point_weight_scale(cell,1.0 if sheltered(point) else 3.0)
	var start := Vector2i((from/GRID).floor())
	var finish := Vector2i((goal/GRID).floor())
	grid.set_point_solid(start,false)
	grid.set_point_solid(finish,false)
	var rough: PackedVector2Array = grid.get_point_path(start,finish)
	if rough.is_empty(): return PackedVector2Array()
	rough[0] = from
	rough[rough.size()-1] = goal
	var candidate := PackedVector2Array([from])
	for i in range(1,rough.size()):
		var leg: PackedVector2Array = World.route(candidate[-1],rough[i],"rifle",field)
		if leg.is_empty(): return PackedVector2Array()
		for point: Vector2 in leg:
			if candidate[-1].distance_to(point) > 0.1: candidate.append(point)
	var base := metrics(direct)
	var covered := metrics(candidate)
	if covered.length > base.length*1.5+40.0 or covered.exposed >= base.exposed*0.9 or covered.hidden <= base.hidden+20.0:
		return PackedVector2Array()
	return candidate
