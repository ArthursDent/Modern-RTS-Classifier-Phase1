extends SceneTree

const Probe = preload("res://tools/theatre_physics_forces.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0
var comparisons := 0
var game

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func parity(f, observer: Dictionary, subject: Dictionary) -> bool:
	f.legacy_sight_lookup = true
	var before: bool = f._can_see(observer,subject)
	f.legacy_sight_lookup = false
	var after: bool = f._can_see(observer,subject)
	comparisons += 1
	check(before==after,"Legacy sight parity: %s / %s" % [observer,subject])
	return after

func queries(f, red: bool) -> void:
	var own: Dictionary = f._enemies if red else f._units
	var opposition: Dictionary = f._units if red else f._enemies
	var observer_id := "red_probe" if red else "blue_probe"
	own[observer_id] = {"id":observer_id}
	for at: Vector2 in [Vector2(120,250),Vector2(210,170),Vector2(660,302),Vector2(600,150)]:
		for kind: String in ["rifle","technical","large_drone","antiair_battery","unknown_legacy"]:
			for value in [null,0.0,20.0,60.0,-20.0]: # null means absent, not a null-valued key.
				for attached: bool in [false,true]:
					for complete: bool in [false,true]:
						var observer := {"id":observer_id,"kind":kind,"position":at,
							"drone_active":attached,"watch_direction":Vector2.RIGHT,"build_remaining":0.0 if complete else 1.0}
						if value != null: observer.sight = value
						for offset: Vector2 in [Vector2.ZERO,Vector2(12,0),Vector2(20,0),Vector2(20.01,0),Vector2(0,60),Vector2(400,0)]:
							for target_kind: String in ["rifle","technical"]:
								var target := {"id":"target","kind":target_kind,"position":at+offset,"special_forces":target_kind=="rifle"}
								for screen: String in ["clear","jammer","smoke"]:
									if screen == "jammer": opposition["probe_jammer"] = {"jamming":true,"position":target.position}
									if screen == "smoke": f.shell_effects.append({"type":"smoke","position":at+offset*0.5,"radius":10.0})
									parity(f,observer,target)
									opposition.erase("probe_jammer")
									f.shell_effects.clear()
	var observer := {"id":observer_id,"kind":"rifle","position":Vector2(120,250),"sight":0.0}
	var target := {"id":"target","kind":"technical","position":Vector2(121,250)}
	check(not parity(f,observer,target),"Explicit zero sight does not use default")
	observer.erase("sight")
	check(parity(f,observer,target),"Missing sight retains base fallback")
	observer.sight = 40.0
	target.position = Vector2(160,250)
	check(parity(f,observer,target),"Exact explicit sight boundary retained")
	target.position.x += 0.01
	check(not parity(f,observer,target),"Explicit sight boundary is not extended")
	own.erase(observer_id)

func replay(f) -> void:
	f._units.clear()
	f._enemies.clear()
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	f.add_product("infantry",Vector2(350,60))
	f.add_enemy_product("infantry",Vector2(370,60))
	f.combat_rng.seed = 123456
	var initial := Save.snapshot(game)
	var reference := {}
	for legacy: bool in [true,false]:
		check(Save.restore(game,initial)=="","Combat/visibility fixture restores")
		f.legacy_sight_lookup = legacy
		for i in 120:
			game._physics_process(1.0/60.0)
			game._process(1.0/60.0)
		var state := {"save":Save.snapshot(game),"visible":f._visible.duplicate(true),"shots":f.shots.duplicate(true)}
		check(f.combat_rng.state != initial.combat_rng,"Actual combat dice exercised")
		if reference.is_empty(): reference = state
		else: check(state==reference,"Both-faction combat/save/contacts/shots match old sight lookup")
	f.legacy_sight_lookup = false

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.forces = Probe.new()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f = game.forces
	f._units.clear()
	f._enemies.clear()
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	for red: bool in [false,true]: queries(f,red)
	replay(f)
	game.free()
	current_scene = null
	await process_frame
	if failures==0: print("PASS: %d sight comparisons, explicit/absent/zero sight, sensors/terrain/screens and combat/save/contact parity" % comparisons)
	quit(0 if failures==0 else 1)
