extends SceneTree

const Original = preload("res://tools/strategy_maps/original.gd")
const Layout = preload("res://tools/strategy_maps/original_layout.gd")
const World = preload("res://shared/world.gd")
const Field = preload("res://campaign/battlefield.gd")
const Balance = preload("res://campaign/balance.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	Balance.load_workbook()
	var match_game := Original.new({"red":"air","blue":"helicopter_flank","seed":1,"time_limit":30.0})
	var blue := match_game.observation("blue",match_game.blue_knowledge,match_game.blue_orders)
	var red := match_game.observation()
	check(red.home.is_equal_approx(Layout.mirror(blue.home)),"Homes reflect across the map centre")
	check(red.objectives[0].position.is_equal_approx(blue.home) and blue.objectives[0].position.is_equal_approx(red.home),"Each side attacks the actual opposing base")
	for building: Dictionary in match_game.production.buildings.values():
		check(match_game.red_production.buildings.values().any(func(b): return b.kind == building.kind and b.position.distance_to(Layout.mirror(building.position)) < 0.01),"Mirrored starting "+building.kind)
	for unit: Dictionary in match_game.forces._units.values()+match_game.forces._neutrals.values():
		check(match_game.forces._enemies.values().any(func(u): return u.kind == unit.kind and u.position.distance_to(Layout.mirror(unit.position)) < 0.01),"Mirrored starting unit "+unit.id)
	for deposit: Dictionary in match_game.mining.deposits:
		check(match_game.mining.deposits.any(func(d): return d.get("resource","gold") == deposit.get("resource","gold") and d.position.distance_to(Layout.mirror(deposit.position)) < 0.01),"Mirrored resource "+deposit.id)
	for reservoir: Dictionary in match_game.production.oil.reservoirs:
		check(match_game.red_production.oil.reservoirs.any(func(r): return r.position.distance_to(Layout.mirror(reservoir.position)) < 0.01),"Mirrored oil "+reservoir.id)
	for kind: String in ["iron_mine","rare_earth_mine"]:
		var blue_site: Dictionary = match_game._structure_site(kind,"blue")
		var red_site: Dictionary = match_game._structure_site(kind,"red")
		check(not blue_site.is_empty() and not red_site.is_empty(),"Both sides can place "+kind)
		if not blue_site.is_empty() and not red_site.is_empty():
			check(red_site.position.distance_to(Layout.mirror(blue_site.position)) < 0.01,"Mirrored resource access for "+kind)
	for y in range(-530,1080,13):
		for x in range(3,480,11):
			var point := Vector2(x,y)
			var reflected := Layout.mirror(point)
			check(World.terrain_at(point) == World.terrain_at(reflected),"Mirrored terrain at "+str(point))
			check(World.passable(point,"technical") == World.passable(reflected,"technical"),"Mirrored vehicle access at "+str(point))
	var outcome: Dictionary = match_game.run()
	check(outcome.result == "timeout" and match_game.decision >= 3 and match_game.blue_decision >= 3,"Both commanders step the mirrored fixture")
	check(match_game.rejected.red.is_empty() and match_game.rejected.blue.is_empty(),"Opening orders accepted on both mirrored sides")
	Layout.reset()
	check(Field.ROAD == Field.DEFAULT_ROAD,"Ordinary road restored")
	check(Layout.Landforms.RIVERS == Layout.Landforms.DEFAULT_RIVERS,"Ordinary rivers restored")
	check(Layout.Landforms.MOUNTAINS == Layout.Landforms.DEFAULT_MOUNTAINS,"Ordinary mountains restored")
	if failures == 0: print("PASS: mirrored Original terrain, access, homes, resources, forces and scripted opening; defaults restored")
	quit(0 if failures == 0 else 1)
