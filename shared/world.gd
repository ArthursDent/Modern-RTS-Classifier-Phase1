extends RefCounted

# One theatre frame for every produced unit. Simulation coordinates stay in map
# units so existing tuning carries over; the central district's local frame is
# the origin, north sits above it (y -540..0) and south below (y 540..1080).
# The 3D world is the same frame scaled to metres (about 10x compressed geography).
const Atlas := preload("res://shared/campaign_atlas.gd")
const Field := preload("res://campaign/battlefield.gd")
const Landforms := preload("res://shared/landforms.gd")
const Map := preload("res://shared/two_site_map.gd")
const DISTRICT := Vector2(960,540)
const METRES_PER_UNIT := 4000.0/960.0
static var BOUNDS: Rect2:
	get: return Map.BOUNDS if Map.enabled else Rect2(Vector2(0,-540),Vector2(960,1620))
# Districts connect through the shared western corridor at x = 120.
const TOP_EDGE := Vector2(120,0)
const BOTTOM_EDGE := Vector2(120,539.999)

static func district_index(district: String) -> int:
	return Atlas.DISTRICTS.find(district)

static func origin(district: String) -> Vector2:
	if Map.enabled: return Vector2.ZERO
	return Vector2(0,(district_index(district)-1)*DISTRICT.y)

static func to_theatre(district: String, local: Vector2) -> Vector2:
	return origin(district)+local

# Returns {"district","local"}, or an empty dictionary outside the theatre.
static func locate(point: Vector2) -> Dictionary:
	if not point.is_finite() or not BOUNDS.has_point(point):
		return {}
	if Map.enabled: return {"district":"central","local":point}
	var index := clampi(floori(point.y/DISTRICT.y)+1,0,Atlas.DISTRICTS.size()-1)
	var district: String = Atlas.DISTRICTS[index]
	return {"district":district,"local":point-origin(district)}

static func to_metres(point: Vector2) -> Vector2:
	return point*METRES_PER_UNIT

static func from_metres(metres: Vector2) -> Vector2:
	return metres/METRES_PER_UNIT

static func to_world3(point: Vector2, height := 0.0) -> Vector3:
	var m := to_metres(point)
	return Vector3(m.x,height,m.y)

static func terrain_at(point: Vector2) -> String:
	if Map.enabled: return Field.terrain_at(point)
	var at := locate(point)
	return "" if at.is_empty() else Atlas.terrain_at(at.district,at.local)

# High ground in the central district (hill polygons are in central coordinates, whose origin is 0).
static func on_hill(point: Vector2) -> bool:
	if Map.enabled: return Map.on_hill(point)
	var at := locate(point)
	return not at.is_empty() and at.district == "central" and Landforms.on_hill(at.local)

static func speed_factor(point: Vector2, kind: String) -> float:
	if Map.enabled: return Field.speed_factor(point,kind) if Map.BOUNDS.has_point(point) else 0.0
	var at := locate(point)
	return 0.0 if at.is_empty() else Atlas.speed_factor(at.district,at.local,kind)

static func passable(point: Vector2, kind: String) -> bool:
	if Map.enabled: return Field.passable(point,kind)
	var at := locate(point)
	return not at.is_empty() and Atlas.passable(at.district,at.local,kind)

# Route in theatre coordinates. The central leg uses the outpost field so built
# walls still block; other districts use the atlas router. Cross-district orders
# run through the corridor edges, matching the old battalion transfers.
static func route(start: Vector2, target: Vector2, kind: String, field: Field = null) -> PackedVector2Array:
	if Map.enabled:
		return (field if field != null else Field.new()).route(start,target,kind)
	var a := locate(start)
	var b := locate(target)
	var result := PackedVector2Array()
	if a.is_empty() or b.is_empty():
		return result
	var index := district_index(a.district)
	var end := district_index(b.district)
	var direction := signi(end-index)
	var position: Vector2 = a.local
	while true:
		var district: String = Atlas.DISTRICTS[index]
		var destination: Vector2 = b.local if index == end else (TOP_EDGE if direction < 0 else BOTTOM_EDGE)
		var leg := PackedVector2Array()
		if position.is_equal_approx(destination):
			leg = PackedVector2Array([destination])
		elif district == "central" and field != null:
			leg = field.route(position,destination,kind)
		else:
			leg = Atlas.route(district,position,destination,kind)
		if leg.is_empty():
			return PackedVector2Array()
		for point: Vector2 in leg:
			result.append(origin(district)+point)
		if index == end:
			break
		index += direction
		position = BOTTOM_EDGE if direction < 0 else TOP_EDGE
		# Step across the seam into the neighbouring district's edge point.
		result.append(origin(Atlas.DISTRICTS[index])+position)
	return result
