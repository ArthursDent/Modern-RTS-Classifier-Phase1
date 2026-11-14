extends RefCounted

const DEPOT := Vector2(876,134)
const DEPOT_PICK := Rect2(856,116,40,36)
const WORKSHOP := Vector2(260,299)
const POINTS := [DEPOT, Vector2(685,216), Vector2(550,208), Vector2(403,274),
	Vector2(271,265), WORKSHOP]

static func at_fraction(progress: float) -> Vector2:
	var length := 0.0
	for i in range(1,POINTS.size()):
		length += POINTS[i-1].distance_to(POINTS[i])
	var left := clampf(progress,0,1) * length
	for i in range(1,POINTS.size()):
		var segment: float = POINTS[i-1].distance_to(POINTS[i])
		if left <= segment:
			return POINTS[i-1].lerp(POINTS[i], left/segment)
		left -= segment
	return WORKSHOP
