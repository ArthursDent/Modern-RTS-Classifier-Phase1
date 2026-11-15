extends SceneTree

# Bulldozer-built mountain roads (economy design, 2026-11-14): a road cell is one 20-unit battlefield
# cell that makes a mountain cell passable to vehicles. Roads grow outward from open ground or from a
# finished road, take 5g and 5s a cell (charged by the caller), and only a Bulldozer builds them.
const Forces = preload("res://campaign/forces.gd")
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

# A mountain cell that touches open ground, and the open cell it touches (orthogonally).
func _frontier() -> Array:
	for y in range(1,26):
		for x in range(1,47):
			var cell := Vector2i(x,y)
			if Field.road_error(cell) != "" or Landforms.kind_at(Field.center_of(cell)) != "Mountain":
				continue
			for step: Vector2i in [Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,-1)]:
				if Field.is_open_cell(cell+step) and Field.is_mountain_cell(cell):
					return [cell,cell+step]
	return []

func _initialize() -> void:
	var forces := Forces.new()
	forces.theatre = true
	var field: Field = forces.field
	var found := _frontier()
	check(not found.is_empty(),"a mountain cell borders open ground")
	var cell: Vector2i = found[0]
	var open: Vector2i = found[1]
	var center := field.center_of(cell)
	check(not Field.passable(center,"technical") and Field.passable(center,"rifle"),"mountain: infantry only")
	check(field.route(field.center_of(open),center,"technical").is_empty(),"no vehicle route into the mountain yet")

	var dozer := forces.add_product("bulldozer",field.center_of(open))
	var squad := forces.add_unit("rifle",field.center_of(open))
	check(forces.work_error("road",center) == "","a mountain frontier cell takes a road")
	check(forces.order_work(squad,"road",center) != "","infantry cannot build roads")
	check(forces.order_work(dozer,"road",field.center_of(open)) != "","open ground takes no road")
	check(forces.order_work(dozer,"road",center) == "","bulldozer takes the road order")
	check(forces.work_sites.has(cell) and is_equal_approx(forces.work_sites[cell].remaining,5.0),"road site: 5 s")
	check(forces.work_error("road",center) != "","a second road order for the cell is refused")
	forces.step(2.0)
	check(forces.work_sites.has(cell) and forces.work_sites[cell].remaining > 2.5,"work advances only while the bulldozer is in reach")
	for _i in 200:
		forces.step(0.1)
	check(not forces.work_sites.has(cell) and Field.road_cells.has(cell),"road cell completes")
	check(Field.terrain_at(center) == "Road" and Field.passable(center,"technical"),"finished cell is vehicle road")
	var route := field.route(field.center_of(open),center,"technical")
	check(not route.is_empty(),"vehicles route into the road cell")
	var truck := forces.add_unit("technical",field.center_of(open))
	check(forces.submit_move(truck,center),"a technical accepts the order")
	for _i in 300:
		forces.step(0.1)
	check(forces._units[truck].position.distance_to(center) < 6.0,"a technical drives onto the mountain road")

	# Growth: the next cell outward needs this one (or open ground) beside it.
	var next := Vector2i(-1,-1)
	for y in range(0,27):
		for x in range(0,48):
			var candidate := Vector2i(x,y)
			if Field.road_error(candidate) == "" and abs(candidate.x-cell.x)+abs(candidate.y-cell.y) == 1 and not Field.is_open_cell(candidate) and next.x < 0:
				next = candidate
	if next.x >= 0:
		check(forces.work_error("road",field.center_of(next)) == "","the next cell beside the road is allowed")
	var far := Vector2i(cell.x,cell.y-8)
	check(Field.road_error(far) != "","a cell far from the network is refused")
	check(Field.road_error(Vector2i(0,0)) != "" or not Field.is_mountain_cell(Vector2i(0,0)),"corner without mountain")

	# A new game starts without roads.
	var fresh := Forces.new()
	check(Field.road_cells.is_empty() and fresh.field.route(field.center_of(open),center,"technical").is_empty(),"a new game has no built roads")
	if not failures:
		print("PASS: Bulldozer roads grow from open ground, open mountain cells to vehicles and reset with a new game")
	quit(1 if failures else 0)
