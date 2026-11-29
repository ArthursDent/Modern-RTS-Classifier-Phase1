extends SceneTree

# Review P3: loading a save must not leave the old buildings' rally markers behind (one leaked per building per load).
const Save = preload("res://world/world_save.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func markers() -> int:
	return game.get_children().filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion() and n.has_meta("rally_marker")).size()

func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("FAIL: timed out"); quit(2))
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.production_view.sync(0.0)
	var before := markers()
	var buildings: int = game.production_view.nodes.size()
	check(before > 0 and before == buildings,"One rally marker per building view at start (%d markers, %d views)" % [before,buildings])
	var state := Save.snapshot(game)
	for i in 3:
		check(Save.restore(game,state) == "","Save %d restored" % (i+1))
		game.production_view.sync(0.0)
		await process_frame
	check(markers() == game.production_view.nodes.size(),"After three loads, still one marker per building view (%d markers, %d views)" % [markers(),game.production_view.nodes.size()])
	print("PASS test_rally_marker_load" if failures == 0 else "FAILED test_rally_marker_load (%d)" % failures)
	quit(0 if failures == 0 else 1)
