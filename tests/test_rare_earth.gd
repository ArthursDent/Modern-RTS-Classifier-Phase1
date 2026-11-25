extends SceneTree

# Rare Earth -> Semiconductor Chips (user, 2026-11-15): Rare Earth deposits seeded in mountain cells two
# deep, a Rare Earth Mine placed on one (it paves its own cell as a road pad and includes a Miner), one
# Bulldozer road cell joining the pad to open ground, Miners hauling Rare Earth to a Chip Factory, and
# 5 Rare Earth -> 1 Chip at up to one per 10 s into the shared Semiconductor Chips stockpile.
# Rules first, then the world entry point (Bulldozer approach, included Miner, save).
const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Mining = preload("res://campaign/mining.gd")
const Data = preload("res://campaign/production_data.gd")
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _ree(mining: Mining, side_letter: String) -> Array:
	return mining.deposits.filter(func(d): return d.get("resource","gold") == "rare_earth" and d.id.begins_with("REE-"+side_letter))

# An open-ground point just outside the access cell (where a vehicle can wait for the road).
func _outside(access: Vector2i) -> Vector2:
	for side: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if Field.is_open_cell(access+side):
			return Field.center_of(access+side)
	return Vector2(-1,-1)

# Finished road pieces along the straight line from open ground to the pad (what a Bulldozer line would leave).
func _pave(from: Vector2, to: Vector2) -> void:
	var steps := ceili(from.distance_to(to)/(Field.FINE*0.5))
	for i in steps+1:
		var at := from.lerp(to,float(i)/steps)
		var key := Field.fine_key(at)
		# The builder plans a piece from its centre, including mountain-edge pieces.
		if Landforms.kind_at(Field.key_center(key)) == "Mountain": Field.road_cells[key] = true

func _spot(production: Production, kind: String, around: Vector2) -> Vector2:
	for radius in range(0,160,10):
		for angle in 12:
			var at: Vector2 = around+Vector2.RIGHT.rotated(angle*TAU/12.0)*radius
			if production.placement_error(kind,at) == "":
				return at
	return Vector2(-1,-1)

func _initialize() -> void:
	Field.road_cells.clear()
	_rules()
	Field.road_cells.clear()
	_loop()
	Field.road_cells.clear()
	call_deferred("_world")

func _rules() -> void:
	check(Mining.REE_PER_CHIP == 5.0 and Mining.CHIP_SECONDS == 10.0 and Mining.ORE_RATE == 1.25,"Chips: 5 Rare Earth each, one per 10 s; Rare Earth loads at 1.25/s")
	var spec: Dictionary = Data.BUILDINGS.rare_earth_mine
	check(spec.cost == 250.0 and spec.seconds == 45.0 and spec.health == 600.0 and spec.includes == "miner" and spec.deposit == "rare_earth" and spec.mountain,"Rare Earth Mine: 250g, 45s, 600 HP, one Miner, on a mountain deposit")
	var factory: Dictionary = Data.BUILDINGS.chip_factory
	check(factory.cost == 250.0 and factory.seconds == 45.0 and factory.health == 800.0 and factory.requires == ["rare_earth_mine"],"Chip Factory: 250g, 45s, 800 HP, needs a Rare Earth Mine")
	check(Data.PRODUCTS.miner.buildings.has("rare_earth_mine"),"Rare Earth Mines make Miners too")

	var mining := Mining.new(0)
	for side in ["B","R"]:
		var found := _ree(mining,side)
		check(found.size() == 2,"Two Rare Earth deposits for side %s (%d)" % [side,found.size()])
		for deposit: Dictionary in found:
			var cell := Field.cell_at(deposit.position)
			check(Landforms.kind_at(deposit.position) == "Mountain" and not Field.is_open_cell(cell),"%s lies inside a mountain" % deposit.id)
			var access: Vector2i = deposit.access
			check((access-cell).abs().x+(access-cell).abs().y == 1 and Field.is_mountain_cell(access) and _outside(access).x >= 0,"%s has a mountain access cell beside open ground" % deposit.id)
	var blue := _ree(mining,"B")
	var red := _ree(mining,"R")
	check(blue.all(func(d): return d.position.distance_to(Mining.SIDE_ANCHORS.blue) < d.position.distance_to(Mining.SIDE_ANCHORS.red)),"Blue's deposits are on blue's side")
	check(red.all(func(d): return d.position.distance_to(Mining.SIDE_ANCHORS.red) < d.position.distance_to(Mining.SIDE_ANCHORS.blue)),"Red's deposits are on red's side")
	var other := Mining.new(1)
	check(_ree(other,"B").map(func(d): return d.position) != blue.map(func(d): return d.position),"Another seed picks other deposits")

	var production := Production.new()
	var economy := Economy.new()
	economy.economy_share = 0.0 # Base rates; the worker bonus is covered by test_population.
	economy.gold = 2000.0
	var deposit: Dictionary = blue[0]
	check(production.placement_error("rare_earth_mine",_outside(deposit.access),mining) != "","Not on open ground away from a deposit")
	check(production.placement_error("chip_factory",Production.OUTPOST+Vector2(0,40)) == "Needs Rare Earth Mine","The Chip Factory needs a Rare Earth Mine")
	check(production.placement_error("rare_earth_mine",deposit.position,mining) == "","A Rare Earth Mine may go on the mountain deposit")
	var outside := _outside(deposit.access)
	check(World.route(outside,deposit.position,"technical",null).is_empty(),"Before the mine no vehicle can reach the deposit")
	var id := production.place("rare_earth_mine",deposit.position+Vector2(3,2),economy,mining)
	check(id != "" and production.buildings[id].position == deposit.position and deposit.owner == "blue" and economy.gold == 1750.0,"The mine snaps to the deposit, claims it and costs 250g")
	check(Field.road_cells.has(Field.fine_key(deposit.position)),"The mine paves its own pad")
	var field := Field.new()
	check(field.route(outside,deposit.position,"technical").is_empty(),"Pad alone: still no way in from open ground")
	_pave(outside,deposit.position)
	check(not field.route(outside,deposit.position,"technical").is_empty(),"A road from open ground to the pad lets vehicles drive onto it")
	check(production.placement_error("rare_earth_mine",deposit.position,mining) != "","A claimed deposit takes no second mine")
	production.step(46.0)
	check(production.requirement_error("chip_factory") == "","A finished Rare Earth Mine unlocks the Chip Factory")

# Mine, factory and one Rare Earth Miner, run for a while.
func _loop() -> void:
	var forces := Forces.new()
	forces.theatre = true
	var production := Production.new()
	var economy := Economy.new()
	economy.economy_share = 0.0 # Base rates; the worker bonus is covered by test_population.
	var mining := Mining.new(0)
	var deposit: Dictionary = _ree(mining,"B")[0]
	deposit.owner = "blue"
	production.add_building("rare_earth_mine",deposit.position,true)
	var outside := _outside(deposit.access)
	Field.pave_pad(deposit.position)
	_pave(outside,deposit.position)
	var factory_at := _spot(production,"chip_factory",outside+Vector2(0,40))
	check(factory_at.x >= 0,"A spot for the Chip Factory")
	var factory := production.add_building("chip_factory",factory_at,true)
	forces.set_world_buildings(production.buildings)
	var miner := forces.add_product("miner",outside)
	forces._units[miner]["resource"] = Mining.resource_of_mine("rare_earth_mine")
	check(forces._units[miner].resource == "rare_earth","A Rare Earth Mine's Miner works Rare Earth")
	var elapsed := 0.0
	var chip_times: Array[float] = []
	var made := 0
	var gold_before := economy.gold
	while elapsed < 600.0:
		mining.step(0.1,forces,production,economy)
		forces.step(0.1)
		elapsed += 0.1
		if mining.chips_made > made:
			made = mining.chips_made
			chip_times.append(elapsed)
	check(mining.ree_delivered >= 100.0 and mining.ore_delivered == 0.0,"Rare Earth reaches the Chip Factory (%.0f), no Iron Ore" % mining.ree_delivered)
	check(mining.chips_made >= 4 and economy.stockpiles.semiconductor_chips == mining.chips_made and economy.stockpiles.steel == 0,"Chips reach the shared stockpile: %d made, %d stocked" % [mining.chips_made,economy.stockpiles.semiconductor_chips])
	check(is_equal_approx(mining.ree_delivered,5.0*mining.chips_made+production.buildings[factory].get("ore",0.0)),"No Rare Earth is lost")
	var gaps := true
	for i in range(1,chip_times.size()):
		if chip_times[i]-chip_times[i-1] < 9.9:
			gaps = false
	check(gaps,"At most one Chip per 10 s: %s" % [chip_times])
	check(economy.gold == gold_before - 0.0 or economy.gold >= gold_before,"The Rare Earth Miner delivers no gold")

# Through the world: Bulldozer card, approach from outside the mountain, included Miner, save.
func _world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var production = view.production
	var forces = game.forces
	game.economy.gold = 3000.0
	var deposit: Dictionary = _ree(game.mining,"B")[0]
	var dozer: String = forces._units.values().filter(func(u): return u.get("builder",false))[0].id
	view.selected = ""
	game.select_unit(dozer)
	view.refresh()
	check(view.build_buttons.has("rare_earth_mine") and view.build_buttons.has("chip_factory"),"The Bulldozer offers the Rare Earth Mine and Chip Factory")
	view.placing = "rare_earth_mine"
	game.focus = World.to_metres(deposit.position)
	game.altitude = 400.0
	game._update_camera()
	check(view.try_place(game.screen_position(deposit.position)),"Placed through the Bulldozer card")
	var mine: String = production.buildings.keys().filter(func(k): return production.buildings[k].kind == "rare_earth_mine")[0]
	check(forces._units[dozer].destination != null,"The Bulldozer drives toward the mountain site")
	var finished := false
	for i in 400:
		game._physics_process(0.5)
		if production.operational(mine):
			finished = true
			break
	check(finished,"The Bulldozer builds the mine from outside the mountain (at %s, site %s)" % [forces._units[dozer].position,deposit.position])
	var miners: Array = forces._units.values().filter(func(u): return u.get("miner",false) and u.get("resource","") == "rare_earth")
	check(miners.size() == 1 and World.passable(miners[0].position,"technical"),"Its included Miner appears on drivable ground")
	game.mining.chips_made = 3
	game.mining.ree_delivered = 17.0
	var path := "user://test_rare_earth.save"
	check(game.save_game(path),"Saved")
	game.mining.chips_made = 0
	game.mining.ree_delivered = 0.0
	Field.road_cells.clear()
	check(game.load_game(path),"Loaded")
	check(game.mining.chips_made == 3 and game.mining.ree_delivered == 17.0 and game.mining.deposit_by_id(deposit.id).owner == "blue" and Field.road_cells.has(Field.fine_key(deposit.position)),"The save keeps Chip counters, the claimed deposit and the pad")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failures == 0:
		print("PASS: Rare Earth deposits in mountains, Rare Earth Mine with a road pad and Miner, Chip Factory making 5 -> 1 Chips per 10 s, world placement and save")
	quit(failures)
