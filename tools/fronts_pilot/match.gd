extends SceneTree

const Balance = preload("res://campaign/balance.gd")
const External = preload("res://campaign/commander/external_provider.gd")
const Recorder = preload("res://campaign/commander/recorder.gd")
const Briefing = preload("res://tools/fronts_pilot/briefing.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := OS.get_environment("FRONTS_PILOT_CONFIG")
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not config is Dictionary or not Balance.load_workbook():
		printerr("Pilot config/workbook unavailable")
		quit(2)
		return
	var model := External.new({"port":int(config.port),"personality":"free","mission":str(config.mission),"rules":str(config.rules)})
	if model.helper.has("error") or model.helper.is_empty():
		printerr("Pilot helper unavailable")
		quit(3)
		return
	var game = load("res://tools/fronts_pilot/world.tscn").instantiate()
	var model_side := str(config.get("model_side","blue"))
	if model_side not in ["blue","red"]:
		printerr("Invalid model_side: ",model_side)
		quit(2)
		return
	var opponent := str(config.get("opponent","balanced"))
	var opponent_difficulty := str(config.get("opponent_difficulty","easy"))
	var start_preset := str(config.get("start","start_1"))
	var match_seed := int(config.get("seed",1))
	game.map_options = {
		"site":"blue_north","template":"fronts",
		"red":opponent if model_side == "blue" else "balanced",
		"blue":"balanced" if model_side == "blue" else opponent,
		"red_difficulty":opponent_difficulty if model_side == "blue" else "easy",
		"blue_difficulty":"easy" if model_side == "blue" else opponent_difficulty,
		"start":start_preset,"seed":match_seed,
	}
	game.sim_only = true
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var c = game.commander
	var briefing := Briefing.text(game,model_side)
	model.rules = str(config.rules)+("\n\n"+briefing if bool(config.get("briefing",true)) else "")
	c.match_id = str(config.match_id)
	c.fixed_interval = true
	c.capture_spatial = bool(config.get("capture_spatial",true))
	c.match_seed = match_seed
	if c.forces != null and c.forces.combat_rng != null:
		c.forces.combat_rng.seed = match_seed
	if model_side == "blue":
		c.blue_provider = model
	else:
		c.provider = model
	model.match_id = c.match_id+"/"+model_side
	var recorder := Recorder.new()
	var manifest: Dictionary = c.manifest({})
	manifest.merge({"map":"fronts","map_revision":game.Map.REVISION,"balance":Balance.summary(),
		"pilot":bool(config.get("pilot",true)),"training_eligible":bool(config.get("training_eligible",false)),
		"condition":str(config.get("group","")),"seed":match_seed,"capture_spatial":c.capture_spatial,
		"mode":"fronts-model-pilot","collection":config.collection,"model_side":model_side,"opponent":opponent,"opponent_difficulty":opponent_difficulty,"start_preset":start_preset,"time_limit":config.seconds,
		"win":"hold both enemy outposts","rules":model.rules,"decision_seconds":10,"timing":"normal world physics; simulation paused for synchronous replies",
		"sites":game.registry.records.keys(),"grants":"scripted start preset "+start_preset+"; none added for the model"},true)
	if not recorder.open(c.match_id,manifest):
		printerr("Cannot open pilot recording")
		quit(4)
		return
	c.pilot_recorder = recorder
	var owners := {}
	for site: String in game.registry.outposts: owners[site] = game.registry.outposts[site].owner
	var captures := []
	var seconds := float(config.seconds)
	while c.time() <= seconds and game.fronts_result() == "" and model.errors == 0:
		game._physics_process(0.05)
		for site: String in game.registry.outposts:
			var owner: String = game.registry.outposts[site].owner
			if owner != owners[site]:
				var event := {"kind":"outpost_capture","site":site,"from":owners[site],"to":owner,"time":c.time()}
				captures.append(event)
				c._record("scenario",event)
				owners[site] = owner
		if c.tick % 600 == 0:
			var model_decisions: int = c.blue_decision if model_side == "blue" else c.decision
			print("PILOT_PROGRESS ",roundi(c.time())," s; model decisions ",model_decisions,"; charged $",model.spent)
			await process_frame
	var result: String = game.fronts_result()
	c.result = "blue_won" if result == "victory" else ("red_won" if result == "defeat" else ("model_error" if model.errors > 0 else "timeout"))
	c._outcome(true)
	var outcome := {"match_id":c.match_id,"result":c.result,"time":c.time(),"decisions":{"red":c.decision,"blue":c.blue_decision},
		"model_errors":model.errors,"last_error":model.last_error,"model_spent":model.spent,"helper":model.helper,"rejected":c.rejected,
		"captures":captures,"outposts":owners,"workbook":Balance.summary()}
	c.pilot_recorder = null
	recorder.close()
	print("RESULT_JSON ",JSON.stringify(outcome))
	game.free()
	current_scene = null
	if model.errors == 0: print("PASS: recorded fronts model pilot through normal world physics")
	quit(0 if model.errors == 0 else 5)
