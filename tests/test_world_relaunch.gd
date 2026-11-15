extends SceneTree

# Merge stage 7 continuity: a save written by one launch of the game loads in a
# separate launch (a real process restart) and plays on exactly as it would have.
# Run with no arguments; it starts two child Godot processes ("write", "read").
const WorldSave = preload("res://world/world_save.gd")
const SAVE := "user://relaunch_save.dat"
const DIGESTS := "user://relaunch_digests.txt"
var game

func _initialize() -> void:
	call_deferred("_run")

func step(seconds: float) -> void:
	for i in roundi(seconds*60):
		game._physics_process(1.0/60)

func digest() -> String:
	var data := WorldSave.snapshot(game)
	data.erase("camera")
	return str(var_to_str(data).hash())

func _open() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame

func _run() -> void:
	var mode := ""
	for arg in OS.get_cmdline_user_args():
		mode = arg
	if mode == "write":
		await _open()
		var view = game.production_view
		view.production.add_building("barracks",Vector2(202,315),true) # The start has only a Construction Center.
		var barracks: Dictionary = view.production.buildings.values().filter(func(b): return b.kind == "barracks")[0]
		game.economy.gold = 700.0
		view.select(barracks.id)
		view.queue_product("infantry")
		view.queue_product("engineer")
		game.forces.raid()
		step(10.0)
		game.save_game(SAVE)
		var saved := digest()
		step(25.0)
		var f := FileAccess.open(DIGESTS,FileAccess.WRITE)
		f.store_string(saved+"\n"+digest())
		f.close()
		game.free()
		quit(0)
		return
	if mode == "read":
		await _open()
		var lines := FileAccess.get_file_as_string(DIGESTS).split("\n")
		var loaded: bool = game.load_game(SAVE)
		var at_load := digest()
		step(25.0)
		var ok: bool = loaded and at_load == lines[0] and digest() == lines[1]
		if not ok:
			printerr("loaded %s at-load match %s after-25s match %s" % [loaded,at_load == lines[0],digest() == lines[1]])
		game.free()
		quit(0 if ok else 1)
		return
	var exe := OS.get_executable_path()
	var project := ProjectSettings.globalize_path("res://")
	var base := ["--headless","--path",project,"--script","res://tests/test_world_relaunch.gd","--"]
	var out := []
	var wrote := OS.execute(exe,base+["write"],out)
	var read := OS.execute(exe,base+["read"],out) if wrote == 0 else -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIGESTS))
	if wrote == 0 and read == 0:
		print("PASS: world save written by one launch loads in a fresh launch and plays on identically")
		quit(0)
	else:
		printerr("Relaunch check failed: write exit %d, read exit %d" % [wrote,read])
		quit(1)
