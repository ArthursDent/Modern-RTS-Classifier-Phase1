extends SceneTree

const Commander = preload("res://campaign/commander/fronts_commander.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"armor","red_difficulty":"hard","blue_difficulty":"hard"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.sim_only = true
	for side: String in ["red","blue"]:
		var seen: Dictionary = game.commander.observation() if side == "red" else game.commander.blue_observation()
		var actions: Dictionary = {"orders":[],"unavailable":[]}
		seen.own.economy.gold = 0.0
		seen.own.economy.mining.miners_bought = 2
		seen.own.sites = []
		seen.reports = []
		seen.contacts = []
		seen.time = 600.0
		var rifle: Dictionary = seen.own.units.filter(func(u): return u.product == "infantry")[0]
		seen.own.units = []
		for i in 10:
			var unit := rifle.duplicate(true)
			unit.id = "check-"+str(i)
			unit.position = seen.home
			unit.order = {}
			unit.moving = false
			seen.own.units.append(unit)
		var p = Commander.provider_for("infantry_rush","hard")
		p.phase = "regrouping"
		p.wave = ["check-0"]
		p.lifecycle.regroup_since = 500.0
		seen.own.units[0].position = seen.home+Vector2(400,0)
		seen.own.units[0].order = {"type":"withdraw","status":"accepted","target":"home"}
		p.attack_wait = 400.0
		var result: Dictionary = p._waves(seen,actions,{"events":[]})
		check(p.phase == "attacking" and not p.wave.has("check-0"),"Timeout launches returned troops independently of straggler, "+side)
		check(not result.orders.any(func(o): return o.type == "attack_objective" and o.units.has("check-0")),"Straggler retains retreat, "+side)
		# Unassigned factory output must physically travel to staging.
		p = Commander.provider_for("armor","hard")
		p.phase = "massing"
		seen.own.units[0].order = {}
		var muster: Array = p._muster(seen,[])
		check(muster.any(func(o): return o.units.has("check-0") and o.type == "withdraw" and o.target == "home"),"Hub output receives a staging order, "+side)
		var readiness: Dictionary = p._readiness(seen,100000.0)
		check(readiness.blockers.has("strength") and readiness.blockers.has("breach_equipment"),"Readiness identifies independent blockers, "+side)
		seen.own.units[0].position = seen.home
		p.personality.attack_at = 9.5*rifle.hp
		check(not p._can_spare(seen.own.units,["check-0"],seen),"Optional mission cannot take required assault HP, "+side)
		p.personality.attack_at = 6.0*rifle.hp
		check(p._can_spare(seen.own.units,["check-0"],seen),"Surplus remains available for side missions, "+side)
		# Keep one local infantry defender while mustering surplus at a remote held point.
		var rear: Vector2 = seen.home+Vector2(0,400)
		seen.holds.append({"id":"hold:check-rear","position":rear})
		seen.own.units[0].position = rear
		seen.own.units[1].position = rear+Vector2(5,0)
		var reinforcements: Array = p._muster(seen,[])
		check(not reinforcements.any(func(o): return o.units.has("check-0")) and reinforcements.any(func(o): return o.units.has("check-1")),"Muster leaves a local defender and recalls only surplus, "+side)
		seen.holds = seen.holds.filter(func(h): return h.id != "hold:check-rear")
		for unit: Dictionary in seen.own.units: unit.position = seen.home
		# Fresh defended sightings cause replanning, never a blind odds override.
		var target: Dictionary = seen.objectives[0]
		seen.reports = [{"id":"check-enemy","type":"unit","kind":"rifle","product":"infantry","position":target.position,"hp_fraction":1.0,"age":0.0}]
		p.lifecycle.stall_since = 400.0
		p.lifecycle.stall_target = target.id
		p._stalled_plan(seen)
		check(p.lifecycle.response_at == seen.time and p.recon_at < 0.0 and p.lifecycle.response == "change_lane","Stalled attack changes to weaker observed lane and requests recon, "+side)
		check(p._odds({"objectives":[target],"reports":seen.reports},[]).enemy > 0.0,"Replanning preserves unfavorable odds, "+side)
		# Capturing removes the old objective, adds the normal public held target.
		seen.reports = []
		p = Commander.provider_for("infantry_rush","hard")
		p.phase = "attacking"
		p._wave_target = target.id
		p.wave = seen.own.units.map(func(u): return u.id)
		p._wave_strength = 10.0*rifle.hp
		seen.objectives = seen.objectives.filter(func(o): return o.id != target.id)
		seen.holds.append({"id":str(target.id).replace("outpost:","hold:"),"position":target.position})
		for unit: Dictionary in seen.own.units: unit.position = target.position
		var capture: Array = p._lifecycle(seen)
		check(p.phase == "consolidating" and p.lifecycle.garrisons.size() == 2 and p.wave.size() == 8,"Capture assigns infantry and pauses the wave, "+side)
		check(not capture.any(func(o): return o.type == "attack_objective"),"Capture does not immediately chain an attack, "+side)
		seen.time += 31.0
		var advance: Array = p._lifecycle(seen)
		check(p.phase == "attacking" and advance.any(func(o): return o.type == "attack_objective" and o.units.size() == 8),"Secured strong survivors resume offensive, "+side)
		check(p.lifecycle.garrisons.keys().all(func(id): return not p.wave.has(id)),"Garrison stays behind, "+side)
		var saved: Dictionary = p.export_tactics()
		var restored = Commander.provider_for("infantry_rush","hard")
		restored.restore_tactics(saved)
		check(restored.export_tactics() == saved,"Lifecycle state round trips exactly, "+side)
		p.phase = "consolidating"
		p.wave = ["check-5"]
		p.lifecycle.capture.since = seen.time-31.0
		var retreat: Array = p._lifecycle(seen)
		check(p.phase == "regrouping" and retreat.any(func(o): return o.type == "withdraw"),"Weak capture survivors regroup, "+side)
	if failures == 0: print("PASS: commander lifecycle through both normal-world observation schemas")
	quit(0 if failures == 0 else 1)
