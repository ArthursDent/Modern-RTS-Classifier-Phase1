extends SceneTree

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
	if failures == 0: print("PASS: synchronized public terrain and faction detection capture through recorded decision")
	quit(0 if failures == 0 else 1)
