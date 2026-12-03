extends SceneTree

# Merged short commander rule checks. Each sub-test builds its own Match/Orders, so no state carries over.
# Add new small commander rule checks here as another `_check_*` call instead of a new tests/ file.
const Orders = preload("res://campaign/commander/orders.gd")
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
const Recorder = preload("res://campaign/commander/recorder.gd")
const Spatial = preload("res://campaign/commander/spatial_capture.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	_check_invalid_order_type()
	_check_miner_resources()
	_check_spatial_capture()
	print("PASS: commander rules (invalid order types, miner resources, spatial capture)" if failures == 0 else "FAILED test_commander_rules")
	quit(0 if failures == 0 else 1)

func _check_invalid_order_type() -> void:
	var orders := Orders.new()
	for invalid: Variant in [null, 3, {}, []]:
		var result: Dictionary = orders.execute({"type":invalid},{},null,0.0)
		check(result.status == "rejected" and result.reason != "","malformed order type was not rejected: "+str(invalid))
	check(orders.orders.is_empty() and orders.assigned.is_empty(),"malformed orders changed active assignments")

func _check_miner_resources() -> void:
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
			check(miners.size() == 1 and miners[0].get("resource","") == expected,
				side+" included "+kind+" Miner keeps its resource through the normal Match economy callback: "+str(miners))

func _check_spatial_capture() -> void:
	var m := Match.new({"match_id":"test-commander-capture","provider":Scripted.new({}),"scenario":"economy","condition":"accelerated","capture_spatial":true,"fire_support_start":true})
	check(m.forces._units.values().any(func(u): return u.has("artillery")) and m.forces._enemies.values().any(func(u): return u.has("artillery")),"Research start gives both factions artillery")
	check(m.red_economy.stockpiles.uas_small_isr == m.blue_economy.stockpiles.uas_small_isr and m.red_economy.stockpiles.uas_small_isr >= 3,"Research start gives matched ISR stock")
	m._decide("tick")
	m.recorder.close()
	m.recorder = null
	var rows := Recorder.read_lines("res://data/matches/test-commander-capture/decisions.jsonl")
	check(rows.size() == 1,"Normal decision entry point writes a record")
	if rows.size() == 1:
		var row: Dictionary = rows[0]
		var grid: Dictionary = row.observation.spatial
		check(grid.time == row.context.time and grid.tick == row.context.tick,"Capture and decision share time/tick")
		check(grid.side == "red" and grid.columns == 32,"Capture identifies the observing faction and resolution")
		for key in ["terrain","hills","infantry_visible","vehicle_visible"]:
			var count := 0
			for run: Array in grid[key]: count += int(run[1])
			check(count == grid.rows*grid.columns,"RLE layer has every cell: "+key)
		# Moving an unseen ordinary opponent cannot populate the capture with positions.
		var before := Spatial.capture(m.forces,m.knowledge,m.time(),m.tick)
		for unit: Dictionary in m.forces._units.values(): unit.position += Vector2(5,0)
		var after := Spatial.capture(m.forces,m.knowledge,m.time(),m.tick)
		check(before == after,"Detection masks do not depend on hidden ordinary enemy locations")
		var path := "res://outputs/commander-spatial-review/record.json"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://outputs/commander-spatial-review"))
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(row))
		file.close()
