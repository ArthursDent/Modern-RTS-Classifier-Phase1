extends RefCounted

# Original theatre: retain the western geography, reflect it into the eastern half.
# Used only by the prepared scripted fixture; ordinary starts keep their defaults.
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const Atlas = preload("res://shared/campaign_atlas.gd")
const WIDTH := 960.0
const REVISION := "original_mirrored_west_v1"

static func mirror(point: Vector2) -> Vector2:
	return Vector2(WIDTH-point.x,point.y)

static func polygons(shapes: Array) -> Array:
	var out := []
	var west := PackedVector2Array([Vector2(-100,-100),Vector2(WIDTH*0.5,-100),Vector2(WIDTH*0.5,640),Vector2(-100,640)])
	for shape: Array in shapes:
		for clipped: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array(shape),west):
			out.append(Array(clipped))
			var reflected: Array = Array(clipped).map(mirror)
			reflected.reverse()
			out.append(reflected)
	return out

static func lines(paths: Array) -> Array:
	var out := []
	for path: Array in paths:
		var piece := []
		for i in path.size():
			var point: Vector2 = path[i]
			if i > 0 and (point.x > WIDTH*0.5) != (path[i-1].x > WIDTH*0.5):
				var before: Vector2 = path[i-1]
				piece.append(before.lerp(point,(WIDTH*0.5-before.x)/(point.x-before.x)))
				if point.x > WIDTH*0.5:
					out.append(piece)
					piece = []
			if point.x <= WIDTH*0.5: piece.append(point)
		if piece.size() > 1: out.append(piece)
	var reflected := []
	for path: Array in out: reflected.append(path.map(mirror))
	return out+reflected

static func points(source: Array) -> Array:
	var west: Array = source.filter(func(p): return p.x <= WIDTH*0.5)
	return west+west.filter(func(p): return p.x < WIDTH*0.5).map(mirror)

static func apply() -> void:
	Landforms.set_obstacles(polygons(Landforms.DEFAULT_RIVERS),polygons(Landforms.DEFAULT_MOUNTAINS))
	Landforms.set_hills(polygons(Landforms.DEFAULT_HILLS))
	Field.GROVES = points(Field.DEFAULT_GROVES)
	var road: Array = lines([Field.DEFAULT_ROAD])
	# The original central road crosses the centre once; join the two reflected halves.
	var east: Array = road[1].duplicate()
	east.reverse()
	east.remove_at(0)
	Field.ROAD = road[0]+east
	for id: String in ["north","south"]:
		Atlas.RIDGES[id] = polygons(Atlas.DEFAULT_RIDGES.get(id,[]))
		Atlas.WATER[id] = polygons(Atlas.DEFAULT_WATER.get(id,[]))
		Atlas.ROADS[id] = lines(Atlas.DEFAULT_ROADS.get(id,[]))
		Atlas.WOODS[id] = points(Atlas.DEFAULT_WOODS.get(id,[]))
		var towns: Array = Atlas.DEFAULT_TOWNS.get(id,[]).filter(func(t): return t.pos.x < WIDTH*0.5).duplicate(true)
		Atlas.TOWNS[id] = towns.duplicate(true)
		for town: Dictionary in towns:
			var reflected := town.duplicate(true)
			reflected.pos = mirror(town.pos)
			reflected.name += " East"
			Atlas.TOWNS[id].append(reflected)
	Atlas._graphs.clear()

static func reset() -> void:
	Landforms.set_obstacles(Landforms.DEFAULT_RIVERS.duplicate(true),Landforms.DEFAULT_MOUNTAINS.duplicate(true))
	Landforms.set_hills(Landforms.DEFAULT_HILLS.duplicate(true))
	Field.ROAD = Field.DEFAULT_ROAD.duplicate()
	Field.GROVES = Field.DEFAULT_GROVES.duplicate()
	Atlas.RIDGES = Atlas.DEFAULT_RIDGES.duplicate(true)
	Atlas.WATER = Atlas.DEFAULT_WATER.duplicate(true)
	Atlas.ROADS = Atlas.DEFAULT_ROADS.duplicate(true)
	Atlas.WOODS = Atlas.DEFAULT_WOODS.duplicate(true)
	Atlas.TOWNS = Atlas.DEFAULT_TOWNS.duplicate(true)
	Atlas._graphs.clear()
