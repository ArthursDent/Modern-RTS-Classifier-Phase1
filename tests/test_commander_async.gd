extends SceneTree

const External = preload("res://campaign/commander/external_provider.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0
var game
var helper_pid := -1
const PORT := 8801

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	helper_pid = OS.create_process("py",[ProjectSettings.globalize_path("res://tools/commander_helper/helper.py"),"--port",str(PORT),"--backend","mock","--mock-delay","0.6"])
	check(helper_pid > 0,"Delayed mock helper starts")
	# Await the local server without blocking a game frame.
	await create_timer(1.0).timeout
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.start_commander_test({"provider":"external","focus":"drones","name":"balanced","port":PORT},false)
	var c = game.commander
	var infantry: Dictionary = game.forces._units.values().filter(func(u): return u.get("variant","") == "infantry")[0]
	var start: Vector2 = infantry.position
	game.forces.submit_move(infantry.id,start+Vector2(40,30))
	var moved_during_wait := false
	var deadline := Time.get_ticks_msec()+12000
	while c.decision == 0 and Time.get_ticks_msec() < deadline:
		game._physics_process(0.05)
		if not c._request.is_empty() and infantry.position.distance_to(start) > 1:
			moved_during_wait = true
		await process_frame
	check(c.decision > 0 and c.provider.errors == 0,"Async helper reply completes: %s" % c.provider.last_error)
	print("ASYNC: decisions=",c.decision," errors=",c.provider.errors," helper=",c.provider.helper," status=",c.provider._client.get_status() if c.provider._client != null else -1," route=",c.provider._route," result=",c.result," t=",c.time())
	check(moved_during_wait and c.time() > 0.1,"Human unit and simulation advance during delayed model reply")
	check(c.provider.helper.get("backend","") == "mock" and c.provider.spent == 0,"External run identifies mock and spends zero")
	check(c.orders.orders.values().any(func(o): return o.type == "build_unit"),"External reply executes through shared orders")
	# A later request skips /info and must complete on a fresh connection too.
	deadline = Time.get_ticks_msec()+12000
	while c.decision < 2 and Time.get_ticks_msec() < deadline:
		game._physics_process(0.05)
		await process_frame
	check(c.decision >= 2 and c.provider.errors == 0,"Repeated async decision completes: %s" % c.provider.last_error)
	var state := Save.snapshot(game)
	check(Save.restore(game,state) == "" and game.commander.provider is External,"External provider survives save/load without switching to script")
	game.commander.close()
	# No helper: socket errors are reported while existing orders keep running.
	var down := External.new({"port":8802,"non_blocking":true,"timeout_ms":1000})
	down.begin_decision({},{},{})
	var reply := {}
	deadline = Time.get_ticks_msec()+3000
	while reply.is_empty() and Time.get_ticks_msec() < deadline:
		reply = down.poll_decision()
		await process_frame
	check(not reply.is_empty() and reply.get("meta",{}).has("error") and reply.orders.is_empty(),"Async helper-down returns an error, never a scripted substitute")
	print("DOWN: reply=",reply," status=",down._client.get_status() if down._client != null else -1)
	down.cancel_pending()
	# A helper that accepts and never replies: the blocking request of headless matches obeys timeout_ms.
	var silent := TCPServer.new()
	check(silent.listen(8803,"127.0.0.1") == OK,"Silent helper listens")
	var waited := Time.get_ticks_msec()
	var slow := External.new({"port":8803,"timeout_ms":500})
	waited = Time.get_ticks_msec()-waited
	check(str(slow.helper.get("error","")).contains("timed out") and waited < 5000,"Blocking request stops at timeout_ms (%s after %d ms)" % [slow.helper,waited])
	silent.stop()
	game.free()
	current_scene = null
	await process_frame
	# The process was created by this test and is never a user-owned helper.
	if helper_pid > 0 and OS.is_process_running(helper_pid): OS.kill(helper_pid)
	if failures == 0: print("PASS: delayed external mock stays responsive, applies orders, saves provider and reports helper-down; zero paid calls")
	quit(0 if failures == 0 else 1)
