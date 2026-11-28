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
	check(World.BOUNDS == Map.BOUNDS and Field.BOUNDS == Map.BOUNDS,"Both consumers use the continuous map bounds")
	check(Map.hills().size() == 6 and Map.woods().size() == 32+Map.hub_edit().woods_m.size() and Map.mountains().size() == 22,"Six hills, thirty-two woods plus the rear-hub strips' woods, eighteen mountains plus four hub outcrops")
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
		check(not World.route(a,b,"technical",field).is_empty(),"Vehicles route between friendly sites")
		var enemy := Map.site_anchor("red_north" if faction == "blue" else "blue_north")
		check(not World.route(a,enemy,"technical",field).is_empty(),"Vehicles route to the other side")
	for x in [-1500.0,500.0,2300.0,4300.0]:
		var a := Map.point([x,-1000])
		var b := Map.point([x,4500])
		check(not World.route(a,b,"technical",field).is_empty(),"Full-square route through rear reserve/former seams")
	var outcrops: Array = []
	for node: Dictionary in definition.placement.neutral_nodes:
		if node.kind == "rare_earth": outcrops.append(node)
	for pair: Array in definition.placement.starting_rare_earth_relocation_option.edge_outcrops_by_site.values(): outcrops.append_array(pair)
	# The six large mountains are the same reflected left-right and top-bottom.
	var axis := Map.point([1415,1750])
	for y in [-446.0,697.0,1247.0,2253.0,2803.0,3946.0]:
		for x in [925.0,1415.0,1905.0]:
			var at := Map.point([x,y])
			check(World.terrain_at(at) == "Mountain" and World.terrain_at(Vector2(2*axis.x-at.x,at.y)) == "Mountain"
				and World.terrain_at(Vector2(at.x,2*axis.y-at.y)) == "Mountain","Mirrored mountain at %d,%d" % [x,y])
	# Every quarter is a mirror image: ground, minerals and wells.
	var centre := Map.point([1415,1750])
	var reflect := func(at: Vector2): return [Vector2(2*centre.x-at.x,at.y),Vector2(at.x,2*centre.y-at.y)]
	var unlike := 0
	var old_edge := Map.point([-1585,0]).x # The original 6 km square; the rear-hub strips lie outside it.
	for i in 6000:
		var at := Vector2(old_edge+fposmod(i*97.137,centre.x-old_edge),fposmod(i*53.771,centre.y))
		for other: Vector2 in reflect.call(at):
			if World.terrain_at(other) != World.terrain_at(at): unlike += 1
	check(unlike <= 6,"Ground mirrors across both axes (%d of 12000 samples differ)" % unlike)
	# The rear-hub strips are drawn for Blue and mirrored left to right for Red.
	unlike = 0
	for i in 6000:
		var at := Vector2(fposmod(i*97.137,old_edge),fposmod(i*53.771,Map.BOUNDS.size.y))
		if World.terrain_at(Vector2(2*centre.x-at.x,at.y)) != World.terrain_at(at): unlike += 1
	check(unlike <= 6,"The rear-hub strips mirror left to right (%d of 6000 samples differ)" % unlike)
	var things: Array = []
	for deposit: Dictionary in preload("res://campaign/mining.gd").new().deposits: things.append([deposit.resource,deposit.position])
	for well: Dictionary in preload("res://campaign/oil_network.gd").new().reservoirs: things.append(["oil",well.position])
	var lonely := 0
	for thing: Array in things:
		for other: Vector2 in reflect.call(thing[1]):
			if not things.any(func(t): return t[0] == thing[0] and t[1].distance_to(other) < 0.1):
				lonely += 1
	check(lonely == 0,"Minerals and wells mirror across both axes (%d without a twin)" % lonely)
	for node: Dictionary in definition.placement.neutral_nodes:
		if node.kind != "rare_earth": check(World.terrain_at(Map.point(node.position_m)) in ["Open","Hills"],"Resource left buildable "+node.id)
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
	if failures == 0: print("PASS: two-site provenance, continuous terrain/routes, all REE approaches and legacy lifecycle")
	quit(0 if failures == 0 else 1)
