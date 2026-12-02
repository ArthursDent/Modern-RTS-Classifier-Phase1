extends "res://tools/fronts_pilot/match.gd"

func _run() -> void:
	if OS.has_environment("FRONTS_PILOT_CONFIG"):
		await super()
		return
	var python := OS.get_environment("PYTHON")
	if python == "": python = "python" if OS.get_name() == "Windows" else "python3"
	var output := []
	var code := OS.execute(python,["tools/fronts_pilot/run.py","--dry-run","--cleanup"],output,true)
	if code == 0: print("PASS: free fronts pilot transport, cadence, faction observations, recordings and execution feedback")
	else: printerr("FAIL: fronts mock pilot: ",output)
	quit(code)
