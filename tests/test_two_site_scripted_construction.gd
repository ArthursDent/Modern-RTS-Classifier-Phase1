extends SceneTree

# Natural strategy opening through the review world's normal production step.
const Controller = preload("res://tools/strategy_maps/two_site.gd")
const Balance = preload("res://campaign/balance.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	check(Balance.load_workbook(),"Balance workbook loads")
	var game = load("res://tools/two_site_review/world.tscn").instantiate()
	game.map_options = {"site":"blue_south","template":"prepared"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.sim_only = true
	game.prepare_opponents()
	game.review_quiet = true
	var c := Controller.new(game,{"red":"helicopter_flank","blue":"helicopter_flank","seed":2711,
		"time_limit":360.0,"match_id":"test-two-site-scripted-construction"})
	var progressed := {"blue":false,"red":false}
	var completed := {"blue":false,"red":false}
	var next_link := {"blue":false,"red":false}
	for side: String in ["blue","red"]:
		var producer = c.production if side == "blue" else c.red_production
		check(not producer.buildings.values().any(func(b): return b.kind == "iron_mine"),side+" starts without an Iron Mine")
	for step in 21600:
		c.tick = step
		if step % 600 == 0: c.advance_review()
		game._physics_process(1.0/60.0)
		for side: String in ["blue","red"]:
			var producer = c.production if side == "blue" else c.red_production
			var book = c.blue_orders if side == "blue" else c.orders
			for building: Dictionary in producer.buildings.values():
				if building.kind == "iron_mine":
					if building.build_remaining < float(c.Data.BUILDINGS.iron_mine.seconds)-0.001: progressed[side] = true
					if producer.operational(building.id): completed[side] = true
				if building.kind == "steel_mill":
					next_link[side] = book.orders.values().any(func(o): return o.type == "build_structure" and o.building == building.id and o.status in ["accepted","completed"])
		if next_link.blue and next_link.red: break
		if step % 3600 == 0:
			print("CONSTRUCTION_PROGRESS ",step/60,"s; iron complete ",completed,"; steel ordered ",next_link)
			await process_frame
	for side: String in ["blue","red"]:
		var book = c.blue_orders if side == "blue" else c.orders
		check(progressed[side],side+" naturally ordered Iron Mine advances through normal world ticks")
		check(completed[side],side+" Iron Mine completes")
		check(book.orders.values().any(func(o): return o.type == "build_structure" and o.status == "completed"),side+" receives construction completion feedback")
		check(next_link[side],side+" naturally orders the next chain link, Steel Mill")
		check(c.rejected[side].is_empty(),side+" has no rejected orders: "+str(c.rejected[side]))
	print("CONSTRUCTION_RESULT ",c.time(),"s; progressed ",progressed,"; completed ",completed,"; steel ordered ",next_link)
	c.finish_review()
	for site: Dictionary in game.review_sites.values():
		site.production.neighbours.clear()
		site.production.commander_check = Callable()
	game.free()
	current_scene = null
	await process_frame
	print("PASS test_two_site_scripted_construction" if failures == 0 else "FAILED test_two_site_scripted_construction (%d)" % failures)
	quit(0 if failures == 0 else 1)
