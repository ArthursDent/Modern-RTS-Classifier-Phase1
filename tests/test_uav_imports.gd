extends "res://tests/test_production.gd"

const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.auto_haul = false # Trade rules only; logistics is covered by test_logistics_step3.
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.economy.gold = 5000
	var view = game.production_view
	var production = view.production
	if production.buildings.values().all(func(b): return b.kind != "construction_center"):
		production.add_building("construction_center",Vector2(240,285),true)
	var factory: String = production.add_building("uav_factory",Vector2(280,285),true)
	var embassy: String = production.add_building("embassy",Vector2(250,330),true)
	for role: String in ["isr","attack"]: production.set_uav_allocation(factory,role,{"small":0,"medium":0,"large":0}) # Isolate imports from factory output.
	view.sync(0)
	view.select(embassy)
	view.refresh()
	var control: Dictionary = view.diplomacy_controls.uas
	check(control.quantity.min_value == 10 and control.quantity.step == 10,"Embassy UAV quantity starts at 10 and steps by 10")
	check(view.diplomacy_controls.steel.quantity.step == 1,"Commodity quantity step is unchanged")
	await press(control.button)
	check(game.diplomacy.agreements.get("uas",false) and game.economy.gold == 4500,"Meeting opens the UAS agreement for 500g")
	view.refresh()
	control.type.select(0) # Small ISR, 20g each.
	control.quantity.value = 10
	view.refresh()
	check(control.button.text == "Import · 200g" and not control.button.disabled,"Ten Small ISR UAVs show a 200g price")
	control.quantity.value = 25 # SpinBox snaps to the step.
	check(int(control.quantity.value) % 10 == 0,"Control snaps typed quantity to a group of ten")
	control.quantity.value = 10
	var stock_before: int = game.economy.stockpiles.uas_small_isr
	await press(control.button)
	check(game.economy.gold == 4300 and game.diplomacy.orders.size() == 1 and game.diplomacy.orders[0].quantity == 10,"Import charges 10 x 20g and queues one shipment")
	check(game.economy.stockpiles.uas_small_isr == stock_before,"Stock is unchanged until the truck arrives")
	for bad: int in [5,15]:
		check(game.diplomacy.order_import("uas",bad,game.economy,game.forces,"uas_small_isr",production) != "" and game.economy.gold == 4300,"Direct quantity %d rejected without charge" % bad)
	# Save mid-delivery, restore, then finish through the normal world tick.
	game._physics_process(0.1)
	var saved := Save.snapshot(game)
	game.diplomacy.orders.clear()
	game.economy.gold = 0
	check(Save.restore(game,saved) == "" and game.diplomacy.orders.size() == 1 and game.diplomacy.orders[0].quantity == 10 and absf(game.economy.gold-4300.0) < 1.0,"Save/load restores the paid shipment and gold")
	var ticks := 0
	while not game.diplomacy.orders.is_empty() and ticks < 20000:
		game._physics_process(1.0/30.0)
		ticks += 1
	check(game.diplomacy.orders.is_empty() and game.economy.stockpiles.uas_small_isr == stock_before + 10,"Truck delivers exactly ten UAVs to stock (%d ticks)" % ticks)
	var after_delivery := Save.snapshot(game)
	game.economy.stockpiles.uas_small_isr = 0
	check(Save.restore(game,after_delivery) == "" and game.economy.stockpiles.uas_small_isr == stock_before + 10,"Delivered stock survives save/load")
	check(Diplomacy.UAS_IMPORT_GROUP == 10,"Group constant is ten")
	game.focus = World.to_metres(Vector2(250,330))
	game.altitude = 600
	game._update_camera()
	view.select(embassy)
	view.refresh()
	await snap("world-uav-imports.png")
	game.free()
	if failures == 0: print("PASS: UAV imports in groups of ten through the Embassy, cost, truck delivery, stock and save/load")
	quit(1 if failures else 0)
