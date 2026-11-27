extends SceneTree

# Bulldozer-built mountain roads (economy design, 2026-11-14; 5 m pieces since 2026-11-22): a road piece is one 5 m
# fine-grid square that makes mountain ground passable to vehicles. Roads grow outward from open ground or from a
# finished piece, cost 0.06 of the old per-cell 5g/5s per piece, and only a Bulldozer builds them.
const Forces = preload("res://campaign/forces.gd")
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const Data = preload("res://campaign/production_data.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

# A mountain piece that touches open ground, the open ground piece beside it, and the inward direction with the most
# mountain behind it.
func _frontier() -> Dictionary:
	for y in range(1,26):
		for x in range(1,47):
			var cell := Vector2i(x,y)
			if not Field.is_mountain_cell(cell) or Field.is_open_cell(cell): continue
			for fy in range(0,4):
				for fx in range(0,4):
					var key := Field.fine_key(Field.center_of(cell)-Vector2.ONE*Field.CELL_SIZE*0.5+Vector2(fx,fy)*Field.FINE*4.0)
					if Field.road_error(key) != "": continue
					for step: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						var open := key+step
						if Landforms.kind_at(Field.key_center(open)) != "": continue
						var inward := -step
						var run := 0
						while Landforms.kind_at(Field.key_center(key+inward*run)) == "Mountain" and run < 40: run += 1
						if run >= 8:
							return {"key":key,"open":open,"inward":inward,"run":run}
	return {}

func _initialize() -> void:
	var forces := Forces.new()
	forces.theatre = true
	var field: Field = forces.field
	var found := _frontier()
	check(not found.is_empty(),"a mountain piece with 8+ pieces of mountain behind it borders open ground")
	if found.is_empty():
		quit(1)
		return
	var key: Vector2i = found.key
	var open: Vector2i = found.open
	var inward: Vector2i = found.inward
	var center := Field.key_center(key)
	var open_point := Field.key_center(open)
	check(not Field.passable(center,"technical") and Field.passable(center,"rifle"),"mountain: infantry only")
	check(field.route(open_point,center,"technical").is_empty(),"no vehicle route into the mountain yet")

	var dozer := forces.add_product("bulldozer",open_point)
	var squad := forces.add_unit("rifle",open_point)
	check(forces.work_error("road",center) == "","a mountain frontier piece takes a road")
	check(forces.order_work(squad,"road",center) != "","infantry cannot build roads")
	check(forces.work_error("road",open_point) == "","open ground takes a road too")
	check(forces.order_work(dozer,"road",center) == "","bulldozer takes the road order")
	var piece_seconds: float = Data.WORKS.road.seconds*Field.PIECE_FRACTION*3.0 # Mountain: 200% longer.
	check(forces.work_sites.has(key) and is_equal_approx(forces.work_sites[key].remaining,piece_seconds),"road site: one 5 m piece, %.2f s" % piece_seconds)
	check(forces.work_error("road",center) != "","a second road order for the piece is refused")
	for _i in 200:
		forces.step(0.1)
	check(not forces.work_sites.has(key) and Field.road_cells.has(key),"road piece completes")
	check(Field.terrain_at(center) == "Road" and Field.passable(center,"technical"),"finished piece is vehicle road")
	check(not Field.passable(Field.key_center(key+inward),"technical"),"the next piece inward is still mountain")
	var route := field.route(open_point,center,"technical")
	check(not route.is_empty(),"vehicles route onto the road piece")
	var truck := forces.add_unit("technical",open_point)
	check(forces.submit_move(truck,center),"a technical accepts the order")
	for _i in 300:
		forces.step(0.1)
	check(forces._units[truck].position.distance_to(center) < 2.0,"a technical drives onto the mountain road")

	# Growth: the next piece inward needs this one beside it; a distant piece does not qualify.
	check(forces.work_error("road",Field.key_center(key+inward)) == "","the next piece beside the road is allowed")
	check(Field.road_error(key+inward*4) != "","a piece far from the network is refused")
	check(forces.work_error("road",Field.key_center(key+inward*30)) != "","far inland is refused")

	# A straight line of pieces: priced per piece, built in order, and the finished road carries vehicles the whole way.
	var finish := key+inward*7
	var cells := Forces.wall_cells(key+inward,finish)
	check(forces.line_error("road",cells) == "","a line growing from the road is accepted")
	var expected := 7*float(Data.WORKS.road.cost)*Field.PIECE_FRACTION
	check(is_equal_approx(forces.line_cost("road",cells),expected),"line cost is per piece: %.2fg" % forces.line_cost("road",cells))
	var wallet := Wallet.new()
	wallet.gold = 100.0
	check(forces.order_line("road",dozer,key+inward,finish,wallet) == "","the bulldozer takes the line")
	check(is_equal_approx(wallet.gold,100.0-expected),"the line is paid up front: %.2f" % wallet.gold)
	for _i in 600:
		forces.step(0.1)
	check(Field.road_cells.has(finish) and forces.work_sites.is_empty(),"the whole line finishes")
	var far_route := field.route(open_point,Field.key_center(finish),"technical")
	check(not far_route.is_empty(),"vehicles route along the finished road")
	var on_road := true
	var previous := open_point
	for point in far_route:
		if not Field.road_drivable(previous,point): on_road = false
		previous = point
	check(on_road,"the route never leaves open ground or road pieces: %s" % [far_route])
	check(field.route(open_point,Field.key_center(finish+inward),"technical").is_empty(),"one piece beyond the road is still unreachable")

	# A line may also be drawn from the mountain side toward open ground.
	var reversed := Forces.wall_cells(Field.fine_key(Field.key_center(finish+inward*3)),finish+inward)
	check(forces.line_error("road",reversed) == "","a line drawn from inland back to the road is accepted (%s)" % forces.line_error("road",reversed))

	# A new game starts without roads.
	var fresh := Forces.new()
	check(Field.road_cells.is_empty() and fresh.field.route(open_point,center,"technical").is_empty(),"a new game has no built roads")
	if not failures:
		print("PASS: Bulldozer roads grow in 5 m pieces from open ground, open mountain to vehicles along the built line and reset with a new game")
	quit(1 if failures else 0)

class Wallet:
	var gold := 0.0
	func spend(amount: float) -> bool:
		if gold < amount: return false
		gold -= amount
		return true
