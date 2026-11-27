extends "res://tests/test_world_two_site_access.gd"

# Export Hub (playtest item 19): the fixed station on the map's marked ground, and exports hauled to it by the
# player's Cargo Trucks, through the normal two-site world.
const Production = preload("res://campaign/production.gd")
const Rail = preload("res://campaign/rail.gd")
const Hauling = preload("res://campaign/hauling.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")

func hubs() -> Array:
	return game.all_buildings().values().filter(func(b): return b.get("export_hub",false))

func trucks() -> Array:
	return game.forces.controlled_units().values().filter(func(u): return u.get("cargo_truck",false) and u.home_site_id == game.map_site_id)

func haul(on: bool) -> void:
	for truck: Dictionary in trucks(): game.forces.set_hauling(truck.id,on)

func until(ready: Callable, seconds: float) -> bool:
	for i in int(seconds/0.5):
		if ready.call(): return true
		await step(0.5)
	return ready.call()

func order() -> Dictionary:
	var found: Array = game.diplomacy.orders.filter(func(o): return o.get("hub",false))
	return found[0] if not found.is_empty() else {}

# The first truck carrying export cargo, or {}.
func loaded_truck() -> Dictionary:
	var found: Array = trucks().filter(func(u): return not order().is_empty() and order().carried.has(u.id))
	return found[0] if not found.is_empty() else {}

func snap(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args(): return
	game.set_fog(false)
	for i in 8:
		game._sync_units(0.0)
		game._refresh()
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://outputs/overnight")
	check(root.get_texture().get_image().save_png("res://outputs/overnight/"+file) == OK,"Rendered "+file)

func run() -> void:
	await open("blue_north","prepared_pair")
	await step(0.5)
	var f = game.forces
	var view = game.production_view
	var production = view.production
	check(hubs().size() == 2,"Each site of the pair has an Export Hub (%d)" % hubs().size())
	var found: Array = hubs().filter(func(b): return b.home_site_id == "blue_north")
	if found.is_empty():
		quit(1)
		return
	var hub: Dictionary = found[0]
	var inside := false
	for marked: Dictionary in Map.definition().placement.map_edit_20261126.export_hubs:
		if marked.site == "blue_north":
			inside = Rect2(Map.point([marked.extent_m[0],marked.extent_m[1]]),Vector2.ZERO).expand(Map.point([marked.extent_m[2],marked.extent_m[3]])).has_point(hub.position)
	check(inside and hub.kind == "rail_station" and f.rail.stations.has(hub.id),"The hub is a rail station on the marked ground")
	check(hub.workers == 0 and production.decommission_error(hub.id) != "","It needs no staff and cannot be decommissioned")
	f._remove_world_building(hub.id)
	hub.hp = 0.0
	f._remove_world_building(hub.id)
	check(production.buildings.has(hub.id) and hub.hp == hub.max_hp,"Damage cannot destroy it")
	production.refill_workers(game.economy)
	check(hub.workers == 0,"Surplus workers never staff the hub")
	check(f.freight_endpoint("station:"+hub.id).get("label","") == "North Export Hub","Cargo Trucks can address it")

	# Only the haulers move gold from here on.
	for unit: Dictionary in f._units.values():
		if unit.get("miner",false): f._units.erase(unit.id)
	game.economy.income_per_minute = 0.0
	for record: Dictionary in game.registry.records.values(): # No Gold Mine baseline income either.
		for id: String in record.production.buildings.keys():
			if record.production.buildings[id].kind == "gold_mine": record.production.buildings.erase(id)
	game.registry.refresh_buildings()
	f.set_world_buildings(game.registry.buildings)
	check(trucks().size() == 2,"The prepared site has two Cargo Trucks")
	# Factories would otherwise draw the Steel these checks count; the UAV Factory is switched back on later.
	var busy_uavs := ""
	for building: Dictionary in production.buildings.values():
		if not Hauling.materials(building.kind).is_empty() or Hauling.PRODUCERS.has(building.kind) or building.kind == "uav_factory":
			building["haul_priority"] = 0
			if building.kind == "uav_factory": busy_uavs = building.id
	haul(false)
	game.economy.gold = 3000.0
	game.economy.stockpiles.steel = 40
	check(game.diplomacy.negotiate_export("steel",game.economy) == "","Export agreement")
	var embassy: Dictionary = production.buildings.values().filter(func(b): return b.kind == "embassy")[0]
	view.select(embassy.id)
	game._refresh()
	await process_frame
	var control: Dictionary = view.diplomacy_controls.steel
	control.export_quantity.value = 20
	game._refresh()
	var gold: float = game.economy.gold
	control.export_button.pressed.emit()
	check(not order().is_empty() and order().quantity == 20 and game.economy.gold == gold,"The Embassy orders a hauled export, unpaid until it arrives: "+game.notice)
	await step(2.0)
	game._refresh()
	check(order().truck == "" and f._neutrals.values().all(func(t): return t.get("order_id","") == ""),"No delivery truck is sent")
	check(view.detail.text.contains("Export waiting: needs a Cargo Truck with hauling on"),"The Embassy says why it waits: "+view.detail.text)
	check(control.stock.text.contains("Pickup 20") and game.diplomacy.available_export_stock("steel",game.economy) == 20,"The order reserves its stock: "+control.stock.text)

	haul(true)
	check(await until(func(): return not loaded_truck().is_empty(),400.0),"An idle Cargo Truck loads it at the Logistics Center")
	var truck: Dictionary = loaded_truck()
	var amount: int = order().carried.get(truck.get("id",""),0)
	check(amount > 0 and int(truck.freight.get("steel",0)) == amount and game.economy.stockpiles.steel == 40-Diplomacy.carried(order()) and game.economy.gold == gold,
		"Stock leaves at loading, still unpaid (%d aboard this truck, %d in all)" % [amount,Diplomacy.carried(order())])

	# A save mid-run keeps the order and its load.
	check(game.save_game("user://export_hub.dat") and game.load_game("user://export_hub.dat"),"Save and load mid-run")
	f = game.forces
	view = game.production_view
	production = view.production
	check(not order().is_empty() and order().carried.get(truck.id,0) == amount and hubs().size() == 2,"Orders, loads and hubs survive the load")
	gold = game.economy.gold
	var price: float = order().unit_price
	game.focus = World.to_metres(f.controlled_units()[truck.id].position)
	game.altitude = 350.0
	game._update_camera()
	check(await until(func(): return order().is_empty(),600.0),"Every load reaches the hub")
	check(is_equal_approx(game.economy.gold-gold,20.0*price) and game.economy.stockpiles.steel == 20,"The whole order is paid on arrival (%.0f)" % (game.economy.gold-gold))
	hub = hubs().filter(func(b): return b.home_site_id == "blue_north")[0]
	check(int(f.rail.stations[hub.id].inventory.get("steel",0)) == 0,"Sold goods do not pile up at the hub")

	# A destroyed truck loses its load; the rest of the order still goes.
	check(await until(func(): return trucks().all(func(t): return not t.has("freight_order") and t.destination == null),600.0),"Trucks finish")
	game.economy.stockpiles.steel = 20
	check(game.diplomacy.order_export("steel",20,game.economy,f) == "","A second order")
	check(await until(func(): return not loaded_truck().is_empty(),600.0),"Loaded again")
	truck = loaded_truck()
	amount = order().carried[truck.id]
	gold = game.economy.gold
	var wanted: int = order().quantity
	f._units.erase(truck.id)
	await step(0.5)
	check((order().is_empty() and wanted == amount) or order().quantity == wanted-amount,"The lost load leaves the order")
	check(game.economy.gold == gold,"Nothing is paid for it")

	# A truck given another order keeps its goods; the amount waits again. Cancel drops what is not loaded.
	game.diplomacy.orders.clear()
	for other: Dictionary in trucks():
		other.freight = {}
		f.set_hauling(other.id,true)
	game.economy.stockpiles.steel = 20
	check(game.diplomacy.order_export("steel",20,game.economy,f) == "","A third order")
	check(await until(func(): return not loaded_truck().is_empty(),900.0),"Loaded")
	truck = loaded_truck()
	amount = order().carried[truck.id]
	haul(false)
	await step(0.5)
	check(order().carried.is_empty() and order().quantity == 20 and int(truck.freight.get("steel",0)) == amount,"A redirected truck keeps its load and the order waits for it again")
	check(game.diplomacy.cancel_export_pickups("steel",f) == 1 and order().is_empty(),"Cancelling drops what no truck carries")

	# Fuel exports are hauled too, and an export is not starved by the UAV Factory's small pickups.
	production = game.production_view.production
	if busy_uavs != "": production.buildings[busy_uavs]["haul_priority"] = Hauling.NORMAL
	for other: Dictionary in trucks(): other.freight = {}
	haul(true)
	game.economy.stockpiles.fuel = 100
	check(game.diplomacy.negotiate_export("fuel",game.economy) == "" and game.diplomacy.order_export("fuel",10,game.economy,f) == "","Fuel export ordered")
	gold = game.economy.gold
	check(await until(func(): return order().is_empty(),900.0) and game.economy.gold > gold,"Fuel reaches the hub and is paid")

	view.select(hub.id)
	game._refresh()
	await process_frame
	check(view.title.text.begins_with("Export Hub") and not view.decommission_button.visible,"The hub's panel names it and offers no Decommission: "+view.title.text)
	game.focus = World.to_metres(hub.position)
	game.altitude = 300.0
	game._update_camera()
	await snap("export-hub.png")
	game.free()
	current_scene = null
	await process_frame
	# The same for a Red pair: its own hub to the east, its own trucks.
	await open("red_north","prepared_pair")
	await step(0.5)
	check(hubs().size() == 2 and hubs().all(func(b): return b.side == "red" and b.position.x > Map.site_anchor(b.home_site_id).x),"Red hubs stand east of their bases")
	game.economy.stockpiles.steel = 10
	for building: Dictionary in game.production_view.production.buildings.values():
		if not Hauling.materials(building.kind).is_empty() or Hauling.PRODUCERS.has(building.kind) or building.kind == "uav_factory":
			building["haul_priority"] = 0
	check(game.diplomacy.negotiate_export("steel",game.economy) == "" and game.diplomacy.order_export("steel",10,game.economy,game.forces) == "","Red export ordered")
	gold = game.economy.gold
	check(await until(func(): return order().is_empty(),600.0) and game.economy.gold-gold >= 10*game.diplomacy.export_price("steel"),"Red trucks haul it and are paid: "+str(game.diplomacy.orders))
	if failures == 0: print("PASS: Export Hub station, hauled exports, payment on arrival, loss, redirect, cancel, fuel and save")
	game.free()
	quit(1 if failures else 0)
