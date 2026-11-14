extends RefCounted

# World polygons are shared by rendering, terrain queries and vehicle routing.
const RIVERS := [
	[Vector2(153,388),Vector2(174,382),Vector2(247,404),Vector2(302,438),
	Vector2(360,451),Vector2(425,437),Vector2(492,447),Vector2(559,472),
	Vector2(626,473),Vector2(701,447),Vector2(768,445),Vector2(849,469),
	Vector2(914,462),Vector2(960,438),Vector2(960,461),Vector2(920,482),
	Vector2(847,490),Vector2(763,466),Vector2(708,467),Vector2(633,496),
	Vector2(552,495),Vector2(488,466),Vector2(429,458),Vector2(358,470),
	Vector2(293,454),Vector2(239,418),Vector2(173,396)],
	[Vector2(490,539.9),Vector2(504,515),Vector2(536,499),Vector2(553,475),
	Vector2(565,483),Vector2(545,508),Vector2(517,527),Vector2(513,539.9)]
]
const MOUNTAINS := [
	[Vector2(365,0),Vector2(690,0),Vector2(678,22),Vector2(650,32),
	Vector2(638,59),Vector2(620,71),Vector2(598,63),Vector2(580,91),
	Vector2(550,110),Vector2(529,97),Vector2(498,114),Vector2(473,98),
	Vector2(461,73),Vector2(430,65),Vector2(416,41),Vector2(385,35)],
	[Vector2(748,539.9),Vector2(769,519),Vector2(805,513),Vector2(826,501),
	Vector2(855,506),Vector2(886,495),Vector2(921,500),Vector2(947,481),
	Vector2(960,478),Vector2(960,539.9)]
]

static var _bounds: Array[Rect2] = []

# Bounding boxes reject distant points first. Godot 4.7's is_point_in_polygon
# reports isolated false positives far outside a polygon (e.g. (160.0552,59.41194)
# inside the small southern river), which stalled vehicles at zero speed.
static func _box(polygon: Array) -> Rect2:
	var box := Rect2(polygon[0],Vector2.ZERO)
	for vertex: Vector2 in polygon:
		box = box.expand(vertex)
	return box

static func _inside(point: Vector2, polygon: Array, index: int) -> bool:
	if _bounds.is_empty():
		for shape: Array in RIVERS+MOUNTAINS:
			_bounds.append(_box(shape))
	return _bounds[index].has_point(point) and Geometry2D.is_point_in_polygon(point,polygon)

static func kind_at(point: Vector2) -> String:
	for i in RIVERS.size():
		if _inside(point,RIVERS[i],i):
			return "River"
	for i in MOUNTAINS.size():
		if _inside(point,MOUNTAINS[i],RIVERS.size()+i):
			return "Mountain"
	return ""
