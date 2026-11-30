extends SceneTree

const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
var failures := 0

func _initialize() -> void:
	var match_game := Match.new({"scenario":"economy","condition":"accelerated","record":false,
		"provider":Scripted.new(),"blue_provider":Scripted.new()})
	for kind: String in ["iron_mine","rare_earth_mine"]:
		var expected := "iron" if kind == "iron_mine" else "rare_earth"
		var before := {}
		for side: String in ["blue","red"]:
			var roster: Dictionary = match_game.forces._units if side == "blue" else match_game.forces._enemies
			var producer = match_game.production if side == "blue" else match_game.red_production
			before[side] = roster.keys()
			var builder: Dictionary = roster.values().filter(func(u): return u.get("builder",false))[0]
			var id: String = producer.add_building(kind,builder.position)
			producer.buildings[id].build_remaining = 0.01
			builder.build_project = id
			builder.destination = null
		match_game._step_economy(0.02)
		for side: String in ["blue","red"]:
			var roster: Dictionary = match_game.forces._units if side == "blue" else match_game.forces._enemies
			var miners: Array = roster.values().filter(func(u): return u.id not in before[side] and u.get("miner",false))
			if miners.size() != 1 or miners[0].get("resource","") != expected:
				failures += 1
				printerr("FAIL: ",side," included ",kind," Miner keeps its resource through the normal Match economy callback: ",miners)
	print("PASS test_commander_miner_resources" if failures == 0 else "FAILED test_commander_miner_resources")
	quit(0 if failures == 0 else 1)
