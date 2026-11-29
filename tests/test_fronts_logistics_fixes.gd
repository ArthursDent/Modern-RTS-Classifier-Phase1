extends SceneTree

# Playtest 2026-11-28 third batch: hub roads survive a Red commander, the Export Hub is on the rear edge with the import
# trucks beside it, trucks pick up from a producer by hand, and a Logistics Center finds its Cargo Trucks.

const Field = preload("res://campaign/battlefield.gd")
const Map = preload("res://shared/two_site_map.gd")

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	world.map_options = {"site":"blue_north","template":"fronts","red":"balanced"}
	root.add_child(world)
	await process_frame
	var forces = world.forces
	var paved := Field.paved_cells.size()
	var covered := func() -> bool: return Field.paved_cells.keys().all(func(cell): return Field.road_cells.has(cell))
	check(Field.main_roads.size() == 4 and paved > 0 and covered.call(),"The hub roads are there with a Red commander")
	check(world.save_game("user://test_fronts_logistics.dat") and world.load_game("user://test_fronts_logistics.dat"),"Saved and loaded")
	await process_frame
	forces = world.forces
	check(Field.main_roads.size() == 4 and Field.paved_cells.size() == paved and covered.call(),"And after a load")

	var production = world.registry.records.blue_hub.production
	var yard: Dictionary = production.buildings.values().filter(func(b): return b.get("export_hub",false))[0]
	check(yard.position.x - Map.BOUNDS.position.x < 15.0,"The Export Hub is on the rear edge (x %.1f)" % yard.position.x)
	var imports: Array = forces._neutrals.values().filter(func(t): return t.kind == "delivery_truck" and t.get("home_site_id","") == "blue_hub")
	check(not imports.is_empty() and imports.all(func(t): return t.position.distance_to(yard.position) < 25.0 and t.home_position == t.position),"The import trucks wait beside it")

	var centre: Dictionary = production.buildings.values().filter(func(b): return b.kind == "logistics_center")[0]
	var mill_id: String = production.add_building("steel_mill",centre.position+Vector2(25,25),true)
	var mill: Dictionary = production.buildings[mill_id]
	mill["home_site_id"] = "blue_hub"
	mill["output"] = 5
	world.registry.refresh_buildings()
	forces.set_world_buildings(world.registry.buildings)
	var truck: String = forces.add_product("cargo_truck",mill.position+Vector2(14,0))
	forces._units[truck]["home_site_id"] = "blue_hub"
	forces.hauling = false
	var ep: Dictionary = forces.pickup_building_at(mill.position)
	check(ep.get("building_id","") == mill_id,"A click on the Steel Mill finds it for pickup")
	check(forces.order_freight_pickup(truck,ep.get("id","")) == "","The truck takes the pickup order")
	for i in 900:
		forces.step(0.1)
		if not forces._units[truck].has("freight_order"): break
	check(int(forces._units[truck].get("freight",{}).get("steel",0)) > 0,"And loads the steel")

	var embassy_id: String = production.add_building("embassy",centre.position+Vector2(-25,0),true)
	var embassy: Dictionary = production.buildings[embassy_id]
	embassy["home_site_id"] = "blue_hub"
	world.registry.refresh_buildings()
	forces.set_world_buildings(world.registry.buildings)
	var book = world.registry.records.blue_hub.diplomacy
	var bank = world.registry.records.blue_hub.economy
	bank.gold += 500.0
	book.agreements["steel"] = true
	check(book.order_import("steel",10,bank,forces,"",production) == "","Steel is ordered")
	for i in 1200:
		book.step(0.1,forces,bank,production)
		if book.orders.is_empty(): break
	check(int(embassy.get("held",{}).get("steel",0)) == 10,"An import truck drives from the Export Hub yard to the Embassy")

	world.production_view.selected = centre.id
	world.production_view.refresh()
	var button: Button = world.production_view.find_trucks_button
	check(button.visible and not button.disabled,"The Logistics Center offers Find Cargo Trucks: "+button.text)
	world.production_view.find_cargo_trucks()
	check(truck in world.selected_group,"It selects the site's trucks")
	print("%d failures" % failures)
	quit(1 if failures else 0)
