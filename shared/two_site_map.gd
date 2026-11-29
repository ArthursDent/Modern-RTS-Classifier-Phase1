extends RefCounted

# This leaf definition deliberately depends on no terrain/World consumer.
const BOUNDS := Rect2(0,0,2400,1440) # 10 x 6 km: a 2 km rear strip with a hub added to each side (2026-11-27).
const METRES_PER_UNIT := 4000.0/960.0
const TRANSLATION := Vector2(3585,1250)
const REVISION := "two_site_hub_resources_v1"
static var enabled := false
static var fronts := false # The fronts start: no deposits or rock outcrops round the forward outposts.
static var generation := 0
static var _definition: Dictionary = {}
static var _mountains: Array = []
static var _hills: Array = []
static var _woods: Array = []
static var _mountain_boxes: Array[Rect2] = []
static var _hill_ellipses: Array = []
static var _wood_ellipses: Array = []
static var _wood_shapes: Array = [] # [bounding box, outline] for the drawn woods.
static var _clear_rects: Array[Rect2] = [] # No drawn woods in build clearings or on Export Hub sites,
static var _clear_points: Array[Vector2] = [] # nor within CLEAR_M of a mineral, well or mine entrance,
static var _clear_lines: Array = [] # nor along the hub roads, rail corridors and Export Hub links: [from, to, radius] in map units.
const CLEAR_M := 100.0
static var _terrain_cache: Dictionary = {} # Point -> terrain: the geography is static and units ask every tick.
const TERRAIN_CACHE_MAX := 50000

static func configure(value: bool, fronts_start := false) -> void:
	enabled = value
	fronts = fronts_start
	generation += 1
	_mountains.clear()
	_hills.clear()
	_woods.clear()
	_mountain_boxes.clear()
	_hill_ellipses.clear()
	_wood_ellipses.clear()
	_wood_shapes.clear()
	_clear_rects.clear()
	_clear_points.clear()
	_clear_lines.clear()
	_terrain_cache.clear()

static func definition() -> Dictionary:
	if _definition.is_empty():
		_definition = JSON.parse_string(FileAccess.get_file_as_string("res://shared/two_site_map.json"))
	return _definition

static func point(value: Array) -> Vector2:
	return (Vector2(value[0],value[1])+TRANSLATION)/METRES_PER_UNIT

# A deposit of the old map's forward sites (playtest 2026-11-28 second batch #5: the fronts start drops them).
static func forward_resource(id: String) -> bool:
	return id.begins_with("neutral_west_") or id.begins_with("neutral_east_") or (id.get_slice("_",0) in ["blue","red"] and (id.contains("_north:") or id.contains("_south:")))

# Project 1's rear hubs, V roads, rail corridors and rear-strip woods (shared/two_site_map.json).
static func hub_edit() -> Dictionary:
	return definition().placement.map_edit_20261127

# A side's logistics hub centre, map units.
static func hub_anchor(side: String) -> Vector2:
	for hub: Dictionary in hub_edit().hubs:
		if hub.side == side: return point(hub.center)
	return Vector2(INF,INF)

# The road from a side's hub to one forward site, map units: [hub end, site end].
static func hub_road(site_id: String) -> Array:
	for road: Dictionary in hub_edit().roads_m:
		if road.site == site_id: return [point(road.line_m[0]),point(road.line_m[1])]
	return []

static func site_anchor(site_id: String) -> Vector2:
	if site_id.ends_with("_hub"): return hub_anchor(site_id.get_slice("_",0))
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
		if node.kind == "rare_earth" and not (fronts and forward_resource(node.id)): outcrops.append(node)
	if not fronts:
		for pair: Array in placement.starting_rare_earth_relocation_option.edge_outcrops_by_site.values():
			outcrops.append_array(pair)
	outcrops.append_array(placement.map_edit_20261126.mountains)
	outcrops.append_array(hub_edit().resources.filter(func(r): return r.kind == "rare_earth"))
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
	_prepare_drawn_woods(placement)

static func _rect(extent: Array) -> Rect2:
	var from := point([extent[0],extent[1]])
	return Rect2(from,point([extent[2],extent[3]])-from)

static func _prepare_drawn_woods(placement: Dictionary) -> void:
	var edit: Dictionary = placement.map_edit_20261126
	for outline: Array in edit.woods_m+hub_edit().woods_m:
		var polygon := PackedVector2Array()
		for vertex: Array in outline: polygon.append(point(vertex))
		var box := Rect2(polygon[0],Vector2.ZERO)
		for vertex: Vector2 in polygon: box = box.expand(vertex)
		_woods.append(Array(polygon))
		_wood_shapes.append([box,polygon])
	for hub: Dictionary in edit.export_hubs: _clear_rects.append(_rect(hub.extent_m))
	for hub: Dictionary in hub_edit().hubs:
		var side := float(hub.clearing_side)*0.5
		_clear_rects.append(_rect([hub.center[0]-side,hub.center[1]-side,hub.center[0]+side,hub.center[1]+side]))
		# The Export Hub's yard on the rear edge, behind the hub (user, 2026-11-28).
		var yard: Array = [-3585.0,-3200.0] if hub.side == "blue" else [6030.0,6415.0]
		_clear_rects.append(_rect([yard[0],hub.center[1]-150.0,yard[1],hub.center[1]+150.0]))
	for line: Dictionary in hub_edit().clear_lines:
		_clear_lines.append([point(line.line_m[0]),point(line.line_m[1]),float(line.clear_m)/METRES_PER_UNIT])
	var layout: Dictionary = definition().layout
	var half := float(layout.build_area_side)*0.5
	# The approved friendly corridor between each side's two bases stays drivable (user, 2026-11-26).
	var lane := float(layout.open_corridor_width)*0.5
	var centres := {}
	for site: Dictionary in layout.sites: centres[site.id] = site.center
	for faction: String in ["blue","red"]:
		var north: Array = centres[faction+"_north"]
		var south: Array = centres[faction+"_south"]
		_clear_rects.append(_rect([north[0]-lane,north[1],south[0]+lane,south[1]]))
	var minerals: Array = placement.neutral_nodes.duplicate()
	for pair: Array in placement.starting_rare_earth_relocation_option.edge_outcrops_by_site.values(): minerals.append_array(pair)
	minerals.append_array(hub_edit().resources)
	for node: Dictionary in minerals:
		_clear_points.append(point(node.position_m))
		if node.has("open_approach_m"): _clear_points.append(point(node.open_approach_m))
	for site: Dictionary in layout.sites:
		_clear_rects.append(_rect([site.center[0]-half,site.center[1]-half,site.center[0]+half,site.center[1]+half]))
		var relatives: Array = edit.added_base_oil_m[site.id].map(func(r): return Vector2(r[0],r[1]))
		for id: String in ["CEN-1","CEN-2","CEN-3","IRN-B1","OIL-7"]: relatives.append(base_relative(id,site.id))
		for relative: Vector2 in relatives:
			_clear_points.append(site_anchor(site.id)+relative/METRES_PER_UNIT)

static func _in_drawn_woods(at: Vector2) -> bool:
	for shape: Array in _wood_shapes:
		if not shape[0].has_point(at) or not Geometry2D.is_point_in_polygon(at,shape[1]): continue
		for rect: Rect2 in _clear_rects:
			if rect.has_point(at): return false
		for clear: Vector2 in _clear_points:
			if at.distance_to(clear)*METRES_PER_UNIT < CLEAR_M: return false
		for line: Array in _clear_lines:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at,line[0],line[1])) <= line[2]: return false
		return true
	return false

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
			# The large mountains rise gently (under 45 degrees), so a mine on a north face is not hidden
			# from the camera, which always looks north.
			var ramp := 150.0 if box.size.x*METRES_PER_UNIT > 500.0 else 30.0
			relief = maxf(relief,smoothstep(0.0,ramp,edge*METRES_PER_UNIT)*90.0)
	return relief

static func terrain_at(at: Vector2) -> String:
	var known: Variant = _terrain_cache.get(at)
	if known != null: return known
	if _terrain_cache.size() >= TERRAIN_CACHE_MAX: _terrain_cache.clear()
	var found := _find_terrain(at)
	_terrain_cache[at] = found
	return found

static func _find_terrain(at: Vector2) -> String:
	if not at.is_finite() or not BOUNDS.has_point(at): return ""
	if kind_at(at) == "Mountain": return "Mountain"
	for ellipse: Array in _wood_ellipses:
		var offset: Vector2 = (at-ellipse[0])/ellipse[1]
		if offset.length_squared() <= 1.0: return "Woods"
	if _in_drawn_woods(at): return "Woods"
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

# A base mineral or well, metres from `site_id`'s centre: Blue South's layout, mirrored into each quarter.
static func base_relative(source_id: String, site_id: String) -> Vector2:
	var master: String = definition().placement.map_edit_20261126.base_mirror_pairs.get(source_id,source_id)
	for source: Dictionary in definition().source_audit.deposits+definition().source_audit.oil:
		if source.id != master: continue
		var relative: Array = source.relative_blue_m
		return Vector2(-relative[0] if site_id.begins_with("red") else relative[0],
			-relative[1] if site_id.ends_with("_north") else relative[1])
	push_error("Unknown base resource "+source_id)
	return Vector2.ZERO

# True when `at` (map units) lies inside `site_id`'s fixed 1,000 x 1,000 m home territory.
static func in_territory(site_id: String, at: Vector2) -> bool:
	if site_id == "": return false
	var anchor := site_anchor(site_id)
	if not is_finite(anchor.x): return false
	var half_m := float(definition().layout.get("fixed_territory_side",1000.0))*0.5
	var delta_m := (at-anchor)*METRES_PER_UNIT
	return absf(delta_m.x) <= half_m+0.001 and absf(delta_m.y) <= half_m+0.001
