extends SceneTree

# A step looks terrain up once and derives the speed factor from the name. That must equal the
# direct speed-factor lookup at every point, for every unit kind, inside and outside the theatre.
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f = game.forces
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var kinds := ["rifle","technical","armored_car","tank","large_drone","delivery_truck"]
	var seen := {}
	var mismatches := 0
	var points := 0
	for i in 6000:
		var at := Vector2(rng.randf_range(-40,World.BOUNDS.end.x+40),rng.randf_range(World.BOUNDS.position.y-40,World.BOUNDS.end.y+40))
		if i%5 == 0: at = at.snapped(Vector2(8,8)) # Cell edges.
		var ground: String = f._terrain(at)
		seen[ground] = true
		points += 1
		for kind: String in kinds:
			if f._terrain_speed_factor(ground,kind) != f._speed_factor(at,kind):
				mismatches += 1
	check(mismatches == 0,"Terrain-name factor equals the direct lookup at %d points (%d mismatches)" % [points,mismatches])
	check(seen.size() >= 4,"Fixture covered several terrain types: %s" % [seen.keys()])
	check(seen.has(""),"Fixture covered points outside the theatre")
	game.free()
	current_scene = null
	await process_frame
	if failures == 0: print("PASS: terrain-name speed factor matches the direct lookup on %d points, kinds and terrains %s" % [points,seen.keys()])
	quit(0 if failures == 0 else 1)
