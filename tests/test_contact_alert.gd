extends SceneTree

# Enemy contact alert (playtest 2026-11-28 #4), through the normal world step on the fronts start.

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	world.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(world)
	await process_frame
	var forces = world.forces
	var alert = world.contact_alert
	world._physics_process(0.1)
	check(alert.alerts == 0,"No alert while no enemy is in sight")
	var scout: Dictionary = forces._units.values()[0]
	var enemies: Array = forces._enemies.values().filter(func(e): return e.kind == "rifle" or e.get("move_kind","") != "")
	check(enemies.size() >= 3,"Red has units to be seen (%d)" % enemies.size())
	enemies[0].position = scout.position+Vector2(10,0)
	world._physics_process(0.1)
	check(alert.alerts == 1 and world.notice == "Enemy contact","A newly seen enemy raises the alert")
	for i in 20: await process_frame
	var picture := root.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if picture != null: picture.save_png("user://contact_alert.png")
	world._physics_process(0.1)
	check(alert.alerts == 1,"The same enemy does not alert again")
	enemies[1].position = scout.position+Vector2(-10,0)
	world._physics_process(0.1)
	check(alert.alerts == 1,"A second arrival within the quiet time stays quiet")
	alert.quiet = 0.0
	world._physics_process(0.1)
	check(alert.alerts == 1,"An already reported enemy does not alert when the quiet time ends")
	enemies[2].position = scout.position+Vector2(0,10)
	world._physics_process(0.1)
	check(alert.alerts == 2,"A later new enemy alerts again")
	print("contact alert: %d failures" % failures)
	quit(1 if failures else 0)
