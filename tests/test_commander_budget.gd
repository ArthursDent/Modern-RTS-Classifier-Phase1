extends SceneTree

var failures := 0
var helpers: Array[int] = []
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for port: int in [8813,8814]:
		var pid := OS.create_process("py",[ProjectSettings.globalize_path("res://tools/commander_helper/helper.py"),"--port",str(port),"--backend","mock","--max-calls","1","--max-cost","1.5"])
		helpers.append(pid)
		check(pid > 0,"Limited mock helper starts")
	await create_timer(1).timeout
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.start_model_duel({"port":8813,"blue_port":8814},false)
	var c = game.commander
	var deadline := Time.get_ticks_msec()+12000
	while not game.duel_paused and Time.get_ticks_msec() < deadline:
		game._physics_process(0.5)
		await process_frame
	check(c.decision >= 1 and c.blue_decision >= 1,"Both models complete their permitted decision")
	check(game.duel_paused,"A model budget limit pauses spectator battle")
	check("budget limit:" in c.provider.last_error or "budget limit:" in c.blue_provider.last_error,"Budget exhaustion remains explicit; no scripted substitute")
	var tick: int = c.tick
	for i in 10:
		game._physics_process(0.5)
		await process_frame
	check(c.tick == tick,"Paused battle stops simulation and further scheduling")
	check(c.provider.spent == 0 and c.blue_provider.spent == 0,"Mock limit test makes no paid calls")
	game.free()
	current_scene = null
	for pid: int in helpers:
		if pid > 0 and OS.is_process_running(pid): OS.kill(pid)
	await process_frame
	if failures == 0: print("PASS: permitted external decisions, explicit budget exhaustion, automatic spectator pause and zero paid calls")
	quit(0 if failures == 0 else 1)
