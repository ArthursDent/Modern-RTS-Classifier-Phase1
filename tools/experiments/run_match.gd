extends SceneTree

# One matched experiment run (tools/experiments/run_experiment.py starts it):
#   godot --headless --path . --script res://tools/experiments/run_match.gd -- --config <run.json>
# The model (through the local commander helper on `port`) commands `model_side`; the scripted commander (personality
# `opponent`) commands the other side. With "schedule": true the scripted raids and expansion sites happen at their fixed
# times (Match.RAIDS, Match.EXPANSIONS). Both sides start in `condition`. Headless: the simulation waits for every
# reply, decisions come every 10 s of game time only, and destroying the enemy Construction Center wins.
# Both sides play the balance workbook's numbers (config "workbook", default true); an unreadable workbook is an error,
# never a silent fall back to the built-in values. Prints one RESULT_JSON line.
const Balance = preload("res://campaign/balance.gd")
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
const External = preload("res://campaign/commander/external_provider.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--config")
	if index < 0 or index+1 >= args.size():
		_finish({"error":"usage: -- --config <run.json>"},2)
		return
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[index+1]))
	if not config is Dictionary:
		_finish({"error":"cannot read config "+args[index+1]},2)
		return
	var workbook: bool = bool(config.get("workbook",true))
	if workbook and not Balance.load_workbook():
		_finish({"error":"balance workbook not loaded: "+Balance.summary()},4)
		return
	var model := External.new({"port":int(config.port),"mission":str(config.mission),"rules":str(config.rules),
		"personality":"free","timeout_ms":int(config.get("timeout_ms",External.TIMEOUT_MS))})
	if model.helper.is_empty() or model.helper.has("error"):
		_finish({"error":"helper unavailable on port %d: %s" % [int(config.port),str(model.helper)]},3)
		return
	var opponent := Scripted.new({"name":str(config.get("opponent","balanced"))})
	var model_red: bool = config.model_side == "red"
	var m := Match.new({"scenario":"economy","seed":int(config.seed),"match_id":str(config.match_id),
		"time_limit":float(config.time_limit_s),"condition":str(config.condition),"fixed_interval":true,"win":"construction_center","schedule":bool(config.get("schedule",false)),
		"terrain_seed":int(config.seed) if bool(config.get("terrain",false)) else -1,
		"provider":model if model_red else opponent,"blue_provider":opponent if model_red else model,"record":true,
		"capture_spatial":true,"fire_support_start":bool(config.get("fire_support_start",false)),"collection":config.get("collection",{})})
	var outcome: Dictionary = m.run()
	_finish({"match_id":config.match_id,"result":outcome.result,"time":outcome.time,"built":outcome.built,
		"decisions":{"red":m.decision,"blue":m.blue_decision},"model_errors":model.errors,"last_error":model.last_error,
		"model_spent":model.spent,"helper":model.helper,
		"workbook":Balance.summary() if workbook else "built-in values (workbook false)"},0)

func _finish(data: Dictionary, code: int) -> void:
	print("RESULT_JSON ",JSON.stringify(data))
	quit(code)
