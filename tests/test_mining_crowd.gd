extends "res://tests/test_mining.gd"

const Balance = preload("res://campaign/balance.gd")
# Crowding (user, 2026-11-22): the first three Miners at a deposit load at full rate, each extra one adds 20% less
# than the one before; other deposits are counted separately.
func _initialize() -> void:
	call_deferred("_crowd")

var game: Node
func _crowd() -> void:
	check(Mining.crowd_factor(1) == 1.0 and Mining.crowd_factor(3) == 1.0,"Miners 1-3 work at full rate")
	check(is_equal_approx(Mining.crowd_factor(4),0.8) and is_equal_approx(Mining.crowd_factor(5),0.64) and is_equal_approx(Mining.crowd_factor(6),0.512),"Each extra Miner adds 20% less than the one before")
	# The numbers come from the workbook (Global Settings), and an edited sheet changes the rule.
	check(Balance.load_workbook() and Data.SETTINGS.miner_full_rate_count == 3 and Data.SETTINGS.miner_crowd_loss_pct == 20.0,"The workbook holds the crowding settings: %s" % [Balance.warnings])
	check(Balance.setting_rows.get("miner_full_rate_count","") == "Global Settings!A37" or Balance.setting_rows.has("miner_full_rate_count"),"The settings are read from a sheet row")
	Mining.apply_settings({"gold_mine_income":0.25,"miner_load_rate":1.25,"miner_capacity":50.0,"ore_load_rate":1.25,"ore_per_steel":5.0,"steel_seconds":10.0,"miner_full_rate_count":2,"miner_crowd_loss_pct":50.0})
	check(Mining.crowd_factor(2) == 1.0 and is_equal_approx(Mining.crowd_factor(3),0.5) and is_equal_approx(Mining.crowd_factor(4),0.25),"Edited settings: 2 full, then 50% less each")
	Mining.apply_settings(Data.SETTINGS)
	var r := rig(Vector2(300,300),Vector2(300,330))
	var forces: Forces = r.forces
	var ids: Array[String] = [r.miner]
	for i in 5: ids.append(forces.add_product("miner",Vector2(300,330+i*3)))
	for i in ids.size():
		var unit: Dictionary = forces._units[ids[i]]
		unit.destination = null
		unit["mining"] = {"state":"loading","load":0.0,"goal":Vector2.ZERO,"deposit":"A" if i < 5 else "B"}
	r.mining.step(1.0,forces,r.production,r.economy)
	var loads: Array = ids.map(func(id): return forces._units[id].mining.load)
	var rate := Mining.LOAD_RATE
	var expected := [rate,rate,rate,rate*0.8,rate*0.64,rate]
	var ok := true
	for i in loads.size(): ok = ok and is_equal_approx(loads[i],expected[i])
	check(ok,"One second of loading per Miner: %s, expected %s" % [loads,expected])
	# The Miner HUD: crowded deposits say so, and the 4th Miner reads 80%.
	var info: Dictionary = r.mining.crowd_info(forces._units[ids[3]],forces._units)
	check(info.count == 5 and info.rank == 4 and is_equal_approx(info.factor,0.8),"HUD info for the 4th of five Miners: %s" % [info])
	check(r.mining.crowd_info(forces._units[ids[5]],forces._units).count == 1,"A Miner alone at its deposit is not crowded")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var wf: Forces = game.forces
	var crowd: Array[String] = []
	for i in 5:
		var id: String = wf.add_product("miner",Vector2(300,330+i*3))
		wf._units[id]["mining"] = {"state":"loading","load":0.0,"goal":Vector2.ZERO,"deposit":"CEN-1"}
		crowd.append(id)
	game.select_unit(crowd[3])
	game.production_view.refresh()
	var text: String = game.production_view.detail.text
	check(game.production_view.mode() == "miner" and text.contains("Crowded: 5 Miners here") and text.contains("loads at 80%"),"The Miner bar reports the crowd and the 80%% rate: %s" % text)
	check(game.production_view.detail.tooltip_text.contains("first 3 Miners"),"The tooltip explains the rule from the workbook values")
	game.select_unit(crowd[0])
	game.production_view.refresh()
	check(game.production_view.detail.text.contains("Crowded: 5 Miners here") and not game.production_view.detail.text.contains("loads at"),"A full-rate Miner shows the crowd but no penalty")
	game.free()
	if failures == 0: print("PASS: Miners crowding a deposit lose 20% marginal output after the third")
	quit(1 if failures else 0)
