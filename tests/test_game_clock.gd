extends "res://tests/test_production.gd"

# Game clock (user, 2026-11-22): one minute is one month; standing imports/exports place one shipment per month.
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")

func _run() -> void:
	check(Balance.load_workbook() and Data.SETTINGS.month_seconds == 60.0 and Diplomacy.MONTH_SECONDS == 60.0,"The workbook sets 60 s per month: %s" % [Balance.warnings])
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.forces._enemies.clear()
	game.economy.gold = 5000
	var d = game.diplomacy
	var production = game.production_view.production
	check(d.date_text() == "Jan, Year 1","The game starts in January of Year 1: %s" % d.date_text())
	d.clock = 59.0
	check(d.date_text() == "Jan, Year 1","Still January before one minute")
	d.clock = 60.0
	check(d.date_text() == "Feb, Year 1" and d.month_index() == 1,"One minute is one month")
	d.clock = 12*60.0
	check(d.date_text() == "Jan, Year 2","Twelve months make a year")
	d.clock = 0.0
	game._update_population()
	check(game.title_label.text.contains("Jan, Year 1"),"The HUD title shows the date: %s" % game.title_label.text)

	# A standing import places one shipment a month, not one the moment the last is done.
	check(d.negotiate("steel",game.economy) == "","Meet the steel supplier")
	check(d.set_standing("import","steel",10,"",production) == "","Standing import started")
	check(d.standing["import:steel"].due == 0,"The first shipment is due this month")
	d.step(1.0,game.forces,game.economy,production)
	check(d.orders.size() == 1 and d.standing["import:steel"].due == 1,"January's shipment is placed at once and the next is due in February")
	d.orders.clear() # Delivered early.
	for i in 40: d.step(1.0,game.forces,game.economy,production)
	check(d.orders.is_empty(),"No second shipment in the same month (clock %.0f)" % d.clock)
	for i in 30: d.step(1.0,game.forces,game.economy,production)
	check(d.month_index() == 1 and d.orders.size() == 1,"February's shipment is placed when the month turns (%s)" % d.date_text())

	# No Gold in March: it keeps trying through the month and then places only one, with no catching up.
	d.orders.clear()
	game.economy.gold = 0.0
	for i in 70: d.step(1.0,game.forces,game.economy,production)
	check(d.month_index() == 2 and d.orders.is_empty() and d.standing["import:steel"].due == 2,"With no Gold the March order waits unpaid")
	game.economy.gold = 5000.0
	for i in 70: d.step(1.0,game.forces,game.economy,production)
	check(d.orders.size() == 1,"A late order is placed once Gold returns, one shipment only (%d orders, %s)" % [d.orders.size(),d.date_text()])

	# Save and load keep the date and the schedule.
	var saved := Save.snapshot(game)
	var clock_before: float = d.clock
	var due_before: int = d.standing["import:steel"].due
	d.clock = 0.0
	d.standing.clear()
	check(Save.restore(game,saved) == "" and absf(game.diplomacy.clock-clock_before) < 0.001 and game.diplomacy.standing["import:steel"].due == due_before,"The date and the schedule round-trip save/load")

	# The length of a month is a workbook setting.
	Diplomacy.apply_settings({"month_seconds":30.0})
	game.diplomacy.clock = 90.0
	check(game.diplomacy.month_index() == 3,"A 30 s month moves the calendar twice as fast")
	Diplomacy.apply_settings(Data.SETTINGS)
	game.free()
	if failures == 0: print("PASS: game clock (1 min = 1 month), HUD date, monthly standing orders, save/load and workbook setting")
	quit(1 if failures else 0)
