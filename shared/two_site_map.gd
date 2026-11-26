extends RefCounted

# This leaf definition deliberately depends on no terrain/World consumer.
const BOUNDS := Rect2(0,0,1440,1440)
const METRES_PER_UNIT := 4000.0/960.0
const TRANSLATION := Vector2(1585,1250)
const REVISION := "two_site_slice_2a_v1"
static var enabled := false
static var generation := 0
static var _definition: Dictionary = {}
static var _mountains: Array = []
static var _hills: Array = []
static var _woods: Array = []
static var _mountain_boxes: Array[Rect2] = []
static var _hill_ellipses: Array = []
static var _wood_ellipses: Array = []

static func configure(value: bool) -> void:
	enabled = value
	generation += 1
	_mountains.clear()
	_hills.clear()
	_woods.clear()
	_mountain_boxes.clear()
	_hill_ellipses.clear()
	_wood_ellipses.clear()

static func definition() -> Dictionary:
	if _definition.is_empty():
		_definition = JSON.parse_string(FileAccess.get_file_as_string("res://shared/two_site_map.json"))
	return _definition

static func point(value: Array) -> Vector2:
	return (Vector2(value[0],value[1])+TRANSLATION)/METRES_PER_UNIT

static func site_anchor(site_id: String) -> Vector2:
	for site: Dictionary in definition().layout.sites:
		if site.id == site_id: return point(site.center)
	return Vector2(INF,INF)

static func _ellipse(shape: Dictionary) -> Array:
	var result: Array = []
	var centre := point(shape.center)
	var radii := Vector2(shape.radii[0],shape.radii[1])/METRES_PER_UNIT
	for i in 48:
		var angle := TAU*i/48.0
		result.append(centre+Vector2(cos(angle),sin(angle))*radii)
	return result

static func _prepare() -> void:
	if not _mountains.is_empty(): return
	var placement: Dictionary = definition().placement
	var outcrops: Array = []
	for node: Dictionary in placement.neutral_nodes:
		if node.kind == "rare_earth": outcrops.append(node)
	for pair: Array in placement.starting_rare_earth_relocation_option.edge_outcrops_by_site.values():
		outcrops.append_array(pair)
	for node: Dictionary in outcrops:
		var extent: Array = node.proposed_mountain_extent_m
		_mountains.append([point([extent[0],extent[1]]),point([extent[2],extent[1]]),point([extent[2],extent[3]]),point([extent[0],extent[3]])])
		_mountain_boxes.append(Rect2(point([extent[0],extent[1]]),point([extent[2],extent[3]])-point([extent[0],extent[1]])))
	for area: Dictionary in definition().layout.capture_area_terrain:
		for hill: Dictionary in area.hilltops:
			_hills.append(_ellipse(hill))
			_hill_ellipses.append([point(hill.center),Vector2(hill.radii[0],hill.radii[1])/METRES_PER_UNIT])
		for wood: Dictionary in area.woodland_patches:
			_woods.append(_ellipse(wood))
			_wood_ellipses.append([point(wood.center),Vector2(wood.radii[0],wood.radii[1])/METRES_PER_UNIT])

static func mountains() -> Array:
	_prepare()
	return _mountains

static func hills() -> Array:
	_prepare()
	return _hills

static func woods() -> Array:
	_prepare()
	return _woods

static func kind_at(at: Vector2) -> String:
	_prepare()
	for box: Rect2 in _mountain_boxes:
		if box.has_point(at): return "Mountain"
	return ""

static func hill_strength(at: Vector2) -> float:
	_prepare()
	var best := 0.0
	for ellipse: Array in _hill_ellipses:
		var offset: Vector2 = (at-ellipse[0])/ellipse[1]
		# Cosine dome: horizontal at crest and edge, at most 11.3 degrees.
		if offset.length_squared() < 1.0: best = maxf(best,(1.0+cos(PI*offset.length()))*0.5)
	return best

static func on_hill(at: Vector2) -> bool:
	return hill_strength(at) > 0.12

# Runtime rendered metres, already translated; output height is metres.
static func height_at(metres: Vector2) -> float:
	var at := metres/METRES_PER_UNIT
	var relief := hill_strength(at)*15.0
	for box: Rect2 in _mountain_boxes:
		if box.has_point(at):
			var edge := minf(minf(at.x-box.position.x,box.end.x-at.x),minf(at.y-box.position.y,box.end.y-at.y))
			relief = maxf(relief,smoothstep(0.0,30.0,edge*METRES_PER_UNIT)*90.0)
	return relief

static func terrain_at(at: Vector2) -> String:
	if not at.is_finite() or not BOUNDS.has_point(at): return ""
	if kind_at(at) == "Mountain": return "Mountain"
	for ellipse: Array in _wood_ellipses:
		var offset: Vector2 = (at-ellipse[0])/ellipse[1]
		if offset.length_squared() <= 1.0: return "Woods"
	return "Hills" if on_hill(at) else "Open"

static func excluded(at: Vector2, radius_m := 0.0) -> bool:
	if not enabled: return false
	for centre: Array in definition().layout.capture_points:
		if at.distance_to(point(centre))*METRES_PER_UNIT <= 50.0+radius_m: return true
	return false

static func excluded_rect(footprint: Rect2) -> bool:
	if not enabled: return false
	for centre: Array in definition().layout.capture_points:
		var flag := point(centre)
		var nearest := flag.clamp(footprint.position,footprint.end)
		# Inclusive boundary; 1mm covers float32 coordinate precision over 6km.
		if flag.distance_to(nearest)*METRES_PER_UNIT <= 50.001: return true
	return false

# True when `at` (map units) lies inside `site_id`'s fixed 1,000 x 1,000 m home territory.
static func in_territory(site_id: String, at: Vector2) -> bool:
	if site_id == "": return false
	var anchor := site_anchor(site_id)
	if not is_finite(anchor.x): return false
	var half_m := float(definition().layout.get("fixed_territory_side",1000.0))*0.5
	var delta_m := (at-anchor)*METRES_PER_UNIT
	return absf(delta_m.x) <= half_m+0.001 and absf(delta_m.y) <= half_m+0.001
