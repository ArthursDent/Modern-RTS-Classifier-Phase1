extends SceneTree

const Balance = preload("res://campaign/balance.gd")
const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	check(Balance.load_workbook(),"Normal balance workbook loads")
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	# Hard posts units to outposts first (save 107+); pre-garrison both home outposts so the home core + Technical are free to exercise Hard _technical_recon within 180s.
	game.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"armor","red_difficulty":"hard","blue_difficulty":"hard"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.sim_only = true
	for side: String in ["red","blue"]:
		var seen: Dictionary = game.commander.observation() if side == "red" else game.commander.blue_observation()
		for hold: Dictionary in seen.holds:
			for i in 3:
				var at: Vector2 = hold.position+Vector2(10.0*(i-1),10.0)
				if side == "red": game.commander.forces.add_enemy_product("infantry",at)
				else: game.commander.forces.add_product("infantry",at)
	game.commander.forces._update_observations()
	var completed := {}
	for tick in 3600:
		game._physics_process(0.05)
		if tick % 20 != 0: continue
		for side: String in ["red","blue"]:
			var c = game.commander
			var book = c.orders if side == "red" else c.blue_orders
			var scouts: Array = book.orders.values().filter(func(o): return o.type == "scout_area" and o.status == "completed")
			if scouts.is_empty() or completed.has(side): continue
			var seen: Dictionary = c.observation() if side == "red" else c.blue_observation()
			var target: String = scouts[0].target
			check(target.begins_with("recon:outpost:"),"Scout completes a reconnaissance waypoint for "+side)
			var point: Vector2 = Orders.resolve(target,seen)
			var objective: Vector2 = Orders.resolve(target.trim_prefix("recon:"),seen)
			check(point.distance_to(objective) > 20.0,"Scout does not drive into the capture zone for "+side)
			var fresh: bool = seen.reports.any(func(r): return r.type == "unit" and float(r.age) <= 5.0 and r.position.distance_to(objective) < 150.0)
			check(fresh,"Completed scout observes actual nearby defenders for "+side)
			completed[side] = {"time":(tick+1)*0.05,"target":target,"fresh_defenders":fresh}
		if completed.size() == 2: break
	for side: String in ["red","blue"]:
		var book = game.commander.orders if side == "red" else game.commander.blue_orders
		check(completed.has(side),"Normal-world scout completes within 180s for "+side)
		check(not book.orders.values().any(func(o): return o.type == "scout_area" and o.reason == "superseded"),"Active scout is not replaced for "+side)
		check(game.commander.rejected[side].is_empty(),"Reconnaissance has no rejected orders for "+side)
	print("RECON EXECUTION ",completed)
	game.queue_free()
	await process_frame
	print("PASS test_commander_policy_recon" if failures == 0 else "FAILED test_commander_policy_recon: %d" % failures)
	quit(0 if failures == 0 else 1)
