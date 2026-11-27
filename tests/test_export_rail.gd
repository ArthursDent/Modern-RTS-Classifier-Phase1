extends "res://tests/test_world_two_site_access.gd"

# Train trade through the Export Hub (playtest item 12, 2026-11-27): with a Rail Station joined to the hub by track,
# the Embassy ships by Train. Trucks bring exports to the station, an idle train runs them to the hub where they are
# paid, and comes back; imports arrive at the hub and a train brings them in.
const Rail = preload("res://campaign/rail.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Hauling = preload("res://campaign/hauling.gd")

func until(ready: Callable, seconds: float) -> bool:
	for i in int(seconds/0.5):
		if ready.call(): return true
		await step(0.5)
	return ready.call()

func export_order() -> Dictionary:
	var found: Array = game.diplomacy.orders.filter(func(o): return o.get("train",false))
	return found[0] if not found.is_empty() else {}

func run() -> void:
	await open("blue_north","prepared_pair")
	await step(0.5)
	var f = game.forces
	var view = game.production_view
	var production = view.production
	var hub: Dictionary = f.export_hub("blue","blue_north")
	check(not hub.is_empty(),"The site has its Export Hub")
	if hub.is_empty():
		quit(1)
		return
	# No miners, no factories drawing Steel: only the trade moves it.
	for unit: Dictionary in f._units.values():
		if unit.get("miner",false): f._units.erase(unit.id)
	game.economy.income_per_minute = 0.0
	for record: Dictionary in game.registry.records.values(): # No Gold Mine baseline income either.
		for id: String in record.production.buildings.keys():
			if record.production.buildings[id].kind == "gold_mine": record.production.buildings.erase(id)
	game.registry.refresh_buildings()
	f.set_world_buildings(game.registry.buildings)
	for building: Dictionary in production.buildings.values():
		if not Hauling.materials(building.kind).is_empty() or Hauling.PRODUCERS.has(building.kind) or building.kind == "uav_factory":
			building["haul_priority"] = 0
	game.economy.gold = 5000.0
	game.economy.stockpiles.steel = 60
	var embassy: Dictionary = production.buildings.values().filter(func(b): return b.kind == "embassy")[0]
	view.select(embassy.id)
	game._refresh()
	await process_frame
	check(view.ship_button.visible and view.ship_button.text == "Ship by: Truck","The Embassy offers a Ship by choice, Truck to start")
	view.ship_button.pressed.emit()
	check(not game.diplomacy.by_train and game.notice.contains("Rail Station"),"Train needs a station joined to the hub: "+game.notice)

	# A station near the Logistics Center, joined to the hub by track.
	var center: Dictionary = production.buildings.values().filter(func(b): return b.kind == "logistics_center")[0]
	var spot := Vector2.INF
	for r in range(20,120,4):
		for a in 16:
			var at: Vector2 = center.position+Vector2.from_angle(TAU*a/16.0)*r
			if production.placement_error("rail_station",at,null,INF,Vector2i.RIGHT,game.height_at) == "":
				spot = at
				break
		if spot != Vector2.INF: break
	check(spot != Vector2.INF,"A station fits near the Logistics Center")
	var link: String = production.add_building("rail_station",spot,true,Vector2i.RIGHT)
	game.registry.refresh_buildings()
	f.set_world_buildings(game.all_buildings())
	f.rail.sync_stations(game.all_buildings())
	var west: String = f.rail.stations[hub.id].node_b
	var east: String = f.rail.stations[link].node_a
	var p0: Vector2 = f.rail.nodes[west].position
	var p1: Vector2 = f.rail.nodes[east].position
	f.rail._new_section(west,east,PackedVector2Array([p0,p0.lerp(p1,0.5),p1]),"operational","blue","blue_north","",0.0)
	check(f.rail_link("blue","blue_north") == link,"The station is joined to the hub")
	view.ship_button.pressed.emit()
	check(game.diplomacy.by_train and view.ship_button.text == "Ship by: Train","The Embassy now ships by Train")

	# A train at the station.
	check(f.order_buy_train(link) == "","A train is bought at the station")
	check(await until(func(): return f.rail.trains.size() == 1,60.0),"It deploys")
	var tid: String = f.rail.trains.keys()[0]
	var train: Dictionary = f.rail.trains[tid]

	# Export: trucks to the station, the train to the hub, paid on arrival, back to the station.
	game.economy.stockpiles.steel = 40
	check(game.diplomacy.negotiate_export("steel",game.economy) == "","Export agreement")
	var gold: float = game.economy.gold
	check(game.diplomacy.order_export("steel",20,game.economy,f) == "" and not export_order().is_empty(),"A Train-mode export is ordered")
	var price: float = export_order().unit_price
	check(await until(func(): return int(export_order().get("staged",0)) > 0 or train.get("order",{}).has("export"),600.0),
		"Cargo Trucks bring the export to the station: staged %d" % int(export_order().get("staged",0)))
	check(game.economy.gold == gold,"Unpaid while it waits at the station")
	check(await until(func(): return train.get("order",{}).has("export") and String(train.order.get("phase","")) in ["move_unload","unload"],300.0),
		"The idle train loads it and runs to the hub: %s" % str(train.get("order",{}).get("phase","")))
	check(export_order().carried.has(tid),"The order counts the train's load")
	var saved: bool = game.save_game("user://export_rail.dat") and game.load_game("user://export_rail.dat")
	check(saved and game.diplomacy.by_train and not export_order().is_empty(),"Ship by and the order survive a save")
	f = game.forces
	train = f.rail.trains[tid]
	check(await until(func(): return export_order().is_empty(),600.0),"Every load reaches the hub by train")
	check(is_equal_approx(game.economy.gold-gold,20.0*price),"The export is paid in full (%.0f)" % (game.economy.gold-gold))
	check(int(f.rail.stations[hub.id].inventory.get("steel",0)) == 0,"Sold goods do not pile up at the hub")
	check(await until(func(): return train.get("order",{}).is_empty() and train.get("station_id","") == link,120.0),"The train comes back to the station")

	# Import: it lands at the hub and the train brings it in.
	game.diplomacy.agreements["steel"] = true
	var before := int(f.rail.stations[link].inventory.get("steel",0))
	check(game.diplomacy.order_import("steel",10,game.economy,f) == "","A Train-mode import is ordered")
	check(int(f.rail.stations[hub.id].inventory.get("steel",0)) == 10 and game.diplomacy.rail_imports.get("steel",0) == 10,"It arrives at the hub")
	check(await until(func(): return int(f.rail.stations[link].inventory.get("steel",0)) >= before+10,300.0),"The train brings it to the station")
	check(game.diplomacy.rail_imports.is_empty() and int(f.rail.stations[hub.id].inventory.get("steel",0)) == 0,"Nothing is left waiting at the hub")

	# Cutting the track: new exports go by truck straight to the hub again.
	game.diplomacy.by_train = true
	for sid: String in f.rail.sections.keys():
		if f.rail.sections[sid].station_id == "": f.rail.sections[sid].state = "destroyed"
	check(f.rail_link("blue","blue_north") == "","With the track cut the station is no longer joined")
	check(game.diplomacy.order_export("steel",10,game.economy,f) == "" and export_order().is_empty(),"A new export falls back to Cargo Trucks")
	if failures == 0: print("PASS: Ship by Train exports (trucks to the station, train to the hub, paid on arrival, back), imports at the hub brought in, save, fallback")
	quit(1 if failures else 0)
