extends SceneTree

const Map := preload("res://shared/two_site_map.gd")
const World := preload("res://shared/world.gd")
const Field := preload("res://campaign/battlefield.gd")
const Landforms := preload("res://shared/landforms.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL: ",reason)
		failures += 1

func _initialize() -> void:
	Map.configure(true)
	var definition: Dictionary = Map.definition()
	for key: String in ["layout","placement"]:
		var source: String = definition.provenance[key].source
		check(definition[key] == JSON.parse_string(FileAccess.get_file_as_string("res://"+source)),"Complete packaged "+key+" equals approved source")
	check(World.BOUNDS == Map.BOUNDS and Field.BOUNDS == Map.BOUNDS,"Both consumers use continuous 1440 square")
	check(Map.hills().size() == 6 and Map.woods().size() == 24 and Map.mountains().size() == 14,"Six hills, twenty-four woods, fourteen approved outcrops")
	var field := Field.new()
	for area: Dictionary in definition.layout.capture_area_terrain:
		check(World.terrain_at(Map.point(area.center)) == "Open","Flag area stays Open")
		check(Map.excluded(Map.point(area.center)),"Flag excludes construction")
		check(not Map.excluded(Map.point(area.center)+Vector2(0,51.0/Map.METRES_PER_UNIT)),"Construction allowed beyond 50m")
		for hill: Dictionary in area.hilltops:
			var at := Map.point(hill.center)
			check(is_equal_approx(Map.height_at(at*Map.METRES_PER_UNIT),15.0) and World.on_hill(at),"15m crest uses matching simulation high ground")
			var size := Vector2(hill.radii[0],hill.radii[1])/Map.METRES_PER_UNIT
			check(field.route(at-Vector2(size.x*1.1,0),at+Vector2(size.x*1.1,0),"technical") == PackedVector2Array([at+Vector2(size.x*1.1,0)]),"Vehicles cross hill slopes directly")
	for faction: String in ["blue","red"]:
		var a := Map.site_anchor(faction+"_north")
		var b := Map.site_anchor(faction+"_south")
		check(is_equal_approx(a.distance_to(b)*Map.METRES_PER_UNIT,3500.0),"Friendly spacing 3500m")
		check(World.route(a,b,"technical",field) == PackedVector2Array([b]),"Friendly corridor has no seam detour")
		for x_offset in [-149.0,0.0,149.0]:
			for i in 121:
				check(World.terrain_at(a.lerp(b,i/120.0)+Vector2(x_offset/Map.METRES_PER_UNIT,0)) == "Open","300m corridor remains Open")
	for x in [-1500.0,500.0,2300.0,4300.0]:
		var a := Map.point([x,-1000])
		var b := Map.point([x,4500])
		check(not World.route(a,b,"technical",field).is_empty(),"Full-square route through rear reserve/former seams")
	var outcrops: Array = []
	for node: Dictionary in definition.placement.neutral_nodes:
		if node.kind == "rare_earth": outcrops.append(node)
	for pair: Array in definition.placement.starting_rare_earth_relocation_option.edge_outcrops_by_site.values(): outcrops.append_array(pair)
	for node: Dictionary in outcrops:
		var deposit := Map.point(node.position_m)
		var approach := Map.point(node.open_approach_m)
		check(World.terrain_at(deposit) == "Mountain" and World.terrain_at(approach) == "Open","REE mountain edge / Open approach")
		Field.road_cells.clear()
		Field.pave_pad(deposit)
		var pads := Field.road_cells.duplicate()
		check(not World.route(approach,deposit,"miner",field).is_empty(),"Real Field route enters REE foundation without an approach road")
		check(not World.route(deposit,approach,"miner",field).is_empty(),"Real Field route exits REE foundation")
		check(Field.road_cells == pads,"Routing never adds approach road pieces")
	Field.road_cells[Vector2i(1,1)] = true
	Map.configure(false)
	check(Field.terrain_at(Vector2(40,40)) != "" and Field.road_cells.is_empty(),"Switching definitions drops scenario roads")
	check(World.BOUNDS == Rect2(0,-540,960,1620) and Field.BOUNDS.size == Vector2(960,540),"Legacy bounds restored")
	check(Landforms.hill_strength(Vector2(210,170)) > 0.9,"Legacy hills restored")
	if failures == 0: print("PASS: two-site provenance, continuous terrain/routes, all fourteen REE approaches and legacy lifecycle")
	quit(0 if failures == 0 else 1)
