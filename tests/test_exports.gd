extends "res://tests/test_production.gd"

const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")

func rules(side: String) -> void:
	var economy := Economy.new()
	economy.gold = 5000
	economy.stockpiles.steel = 100
	var p := Production.new()
	p.add_building("construction_center",Vector2(900,300) if side == "red" else Vector2(214,336),true)
	var f := Forces.new()
	f.theatre = true
	var trade := Diplomacy.new()
	trade.side = side
	trade.initialize_trucks(f)
	var technical := f.add_product("technical",Vector2(200,200))
	for truck: Dictionary in trade.trucks(f).values():
		check(is_equal_approx(truck.speed,f._units[technical].speed*0.5),"%s trucks run at half Technical speed on open ground" % side)
		if f._units[technical].has("terrain_speed"):
			check(is_equal_approx(truck.terrain_speed.Road,f._units[technical].terrain_speed.Road*0.5),"%s trucks run at half Technical speed on roads" % side)
	check(trade.order_export("steel",10,economy,f) != "","Exports require a separate agreement")
	check(trade.negotiate_export("steel",economy) == "" and economy.gold == 4800,"Export startup costs 200g")
	check(trade.negotiate_export("steel",economy) != "" and economy.gold == 4800,"Export agreement charged once")
	check(trade.order_export("steel",9,economy,f) != "" and trade.order_import("steel",9,economy,f) != "","Commodity minimum is ten")
	check(trade.select_export_price("steel",9) != "" and trade.select_export_price("steel",8) == "","Only offered prices accepted")
	check(trade.order_export("steel",10,economy,f) == "" and economy.gold == 4800 and economy.stockpiles.steel == 100,"Order reserves cargo without early stock removal/payment")
	check(trade.available_export_stock("steel",economy) == 90 and trade.order_export("steel",91,economy,f) != "","Queued exports cannot double-reserve stock")
	trade.select_export_price("steel",6)
	trade.step(0.1,f,economy,p)
	var truck: Dictionary = trade.trucks(f)[trade.orders[0].truck]
	for i in 2000:
		trade.step(0.1,f,economy,p)
		if truck.delivery_state == "export_departure": break
	check(truck.delivery_state == "export_departure" and economy.stockpiles.steel == 90 and economy.gold == 4800,"Pickup loads ten units and pays nothing yet")
	var copy := Diplomacy.new()
	copy.import_state(trade.export_state())
	check(copy.export_state() == trade.export_state(),"Loaded cargo, price snapshot and export agreements roundtrip")
	for i in 2000:
		trade.step(0.1,f,economy,p)
		if trade.orders.is_empty(): break
	check(trade.orders.is_empty() and economy.gold == 4880,"Map-edge sale pays the original 8g price exactly once")
	for i in 200: trade.step(0.1,f,economy,p)
	check(economy.gold == 4880,"Returning truck cannot pay twice")
	trade.order_export("steel",10,economy,f)
	trade.step(0.1,f,economy,p)
	var victim: String = trade.orders[0].truck
	trade.trucks(f).erase(victim) if side == "blue" else f._enemies.erase(victim)
	trade.step(0.1,f,economy,p)
	check(trade.orders.is_empty() and economy.stockpiles.steel == 90,"Destroyed empty pickup releases its reservation")
	trade.order_export("steel",10,economy,f)
	for i in 2000:
		trade.step(0.1,f,economy,p)
		if not trade.orders.is_empty() and trade.orders[0].loaded: break
	check(not trade.orders.is_empty() and trade.orders[0].loaded,"Second shipment loads for cargo-loss check")
	if not trade.orders.is_empty():
		victim = trade.orders[0].truck
		f._neutrals.erase(victim) if side == "blue" else f._enemies.erase(victim)
		var notices := trade.step(0.1,f,economy,p)
		check(trade.orders.is_empty() and economy.stockpiles.steel == 80 and economy.gold == 4880 and notices.any(func(n): return n.contains("export cargo lost")),"Loaded export destruction loses stock and earns no Gold")
	trade.order_export("steel",10,economy,f)
	p.buildings.values()[0].position = Vector2(300,440) # Inaccessible river destination.
	var blocked := trade.step(0.1,f,economy,p)
	check(trade.orders.size() == 1 and trade.orders[0].truck == "" and economy.stockpiles.steel == 80 and blocked.any(func(n): return n.contains("No route")),"Blocked pickup holds shipment without removing stock")
	for id: String in trade.trucks(f).keys():
		f._neutrals.erase(id) if side == "blue" else f._enemies.erase(id)
	trade.step(0.1,f,economy,p)
	check(trade.orders.is_empty() and economy.stockpiles.steel == 80 and economy.gold == 4880,"Lost fleet cancels unassigned export without losing stock or paying Gold")

func _run() -> void:
	check(Balance.load_workbook(),"Trade workbook loads for terrain-speed checks")
	var trade := Diplomacy.new()
	var bank := Economy.new()
	bank.gold = 1000
	var trucks := Forces.new()
	trucks.theatre = true
	trade.initialize_trucks(trucks)
	trade.negotiate("steel",bank)
	check(trade.order_import("steel",9,bank,trucks) == "Minimum order is 10 units" and bank.gold == 900,"Nine-unit import is rejected without charge")
	check(trade.order_import("steel",10,bank,trucks) == "" and bank.gold == 800,"Ten-unit import is accepted at 10g per unit")
	rules("blue")
	rules("red")
	check(Balance.load_workbook(),"Trade workbook loads")
	check(Diplomacy.SUPPLIERS.fuel.unit_price == 10 and Diplomacy.SUPPLIERS.advanced_munitions.unit_price == 30 and Diplomacy.price_options("advanced_munitions") == [25.0],"Workbook supplies import and Munitions prices")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.economy.gold = 5000
	game.economy.stockpiles.fuel = 100
	var view = game.production_view
	var embassy: String = view.production.add_building("embassy",Vector2(250,330),true)
	view.sync(0)
	view.select(embassy)
	view.refresh()
	var control: Dictionary = view.diplomacy_controls.fuel
	check(control.quantity.min_value == 10 and control.export_price.item_count == 3,"Normal Embassy shows ten-unit minimum and three export prices")
	await press(control.export_button)
	control.export_price.select(2)
	control.export_price.item_selected.emit(2)
	await press(control.export_button)
	check(game.diplomacy.orders.size() == 1 and game.diplomacy.orders[0].unit_price == 8,"Embassy buttons create a selected-price export")
	game._physics_process(0.1)
	var saved := Save.snapshot(game)
	game.diplomacy.export_agreements.clear()
	check(Save.restore(game,saved) == "" and game.diplomacy.export_agreements.fuel and game.diplomacy.export_price("fuel") == 8 and game.diplomacy.orders.size() == 1,"World save restores export controls and shipment")
	view.select(embassy)
	view.refresh()
	control = view.diplomacy_controls.fuel
	await press(control.button)
	check(game.diplomacy.agreements.fuel and control.standing.visible,"Export-only agreement does not grant imports; import button opens its separate 100g agreement")
	# Manual cancellation of a waiting pickup (backlog): no refund or stock change, the truck is released.
	view.refresh()
	var stock_before: int = game.economy.stockpiles.fuel
	check(control.cancel_button.visible and control.cancel_button.text.contains("Cancel pickups"),"Waiting pickups show a Cancel button")
	await press(control.cancel_button)
	check(game.diplomacy.orders.filter(func(o): return o.get("direction","") == "export").is_empty() and game.economy.stockpiles.fuel == stock_before,"Canceling a waiting pickup removes the shipment and keeps the stock")
	check(game.diplomacy.trucks(game.forces).values().all(func(t): return t.get("order_id","") == ""),"Canceling frees any assigned truck")
	view.refresh()
	check(not control.cancel_button.visible,"No Cancel button without waiting pickups")
	game.focus = World.to_metres(Vector2(220,320))
	game.altitude = 600
	game._update_camera()
	await snap("world-trade-exports.png")
	game.free()
	if failures == 0: print("PASS: export agreements, selectable prices, minimum orders, half-speed trucks, pickup/payment/loss, both factions, workbook, Embassy UI and save/load")
	quit(1 if failures else 0)
