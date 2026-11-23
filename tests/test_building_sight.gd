extends SceneTree

const Probe = preload("res://tools/theatre_physics_forces.gd")
const Save = preload("res://world/world_save.gd")
const Data = preload("res://campaign/production_data.gd")
var failures := 0
var comparisons := 0
var game

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func contacts(f) -> Dictionary:
	return {"visible":f._visible.duplicate(true),"buildings":f._visible_buildings.duplicate(true),"memory":f._remembered.duplicate(true)}

func parity(f, label: String) -> void:
	var memory: Dictionary = f._remembered.duplicate(true)
	f.legacy_building_sight = true
	f._update_observations()
	var before := contacts(f)
	f._remembered = memory
	f.legacy_building_sight = false
	f._update_observations()
	check(contacts(f)==before,label+": contacts/buildings/memory match per-target setup")
	for target: Dictionary in f._enemies.values()+f._neutrals.values():
		check(f._observed(target)==f._observed_by_before_buildings(target,f._units.values()),label+": direct query remains fresh")
	comparisons += 1

func cases(f) -> void:
	f._units.clear()
	f._enemies.clear()
	f._neutrals.clear()
	f._remembered.clear()
	f.field.structures.clear()
	var p = game.production_view.production
	p.buildings.clear()
	f.set_world_buildings(p.buildings)
	var original_scale: float = Data.SETTINGS.range_scale
	var original_aa: float = Data.PRODUCTS.s300.sheet.observation
	Data.SETTINGS.range_scale = 0.5
	Data.PRODUCTS.s300.sheet.observation = 2000.0 # Known extended-radius fixture, restored below.
	var at := Vector2(120,250)
	var id: String = p.add_building("barracks",at,true)
	var building: Dictionary = p.buildings[id]
	f._enemies.T = {"id":"T","kind":"technical","position":at+Vector2(0,f.building_sight()),"hp":150.0,"max_hp":150.0}
	parity(f,"Exact ordinary-building radius")
	check(f._visible.has("T"),"Ordinary building sees its exact boundary")
	f._enemies.T.position.y += 0.001
	parity(f,"Just outside ordinary-building radius")
	check(not f._visible.has("T"),"Ordinary building does not gain range")
	p.buildings.erase(id)
	id = p.add_building("antiair_battery",at,false)
	building = p.buildings[id]
	var extended: float = f.AntiAir.sight(building)
	check(extended>f.building_sight(),"Fixture has extended battery sight")
	f._enemies.T.position = at+Vector2(0,(extended+f.building_sight())*0.5)
	parity(f,"Unfinished battery")
	check(not f._visible.has("T"),"Unfinished battery uses ordinary building sight")
	building.build_remaining = 0.0
	parity(f,"Completed battery")
	check(f._visible.has("T"),"Completion enables extended sensor immediately")
	# No refresh between edits and direct queries: no stale prepared radius may leak.
	building.build_remaining = 1.0
	check(not f._observed(f._enemies.T),"Direct query sees changed construction state immediately")
	building.build_remaining = 0.0
	check(f._observed(f._enemies.T),"Direct query sees completed battery immediately")
	Data.PRODUCTS.s300.sheet.observation = 1000.0
	check(not f._observed(f._enemies.T),"Direct query uses changed sensor sheet immediately")
	parity(f,"Changed sensor sheet")
	Data.PRODUCTS.s300.sheet.observation = 2000.0
	for scale: float in [0.0,0.25,0.5,1.0]:
		Data.SETTINGS.range_scale = scale
		for pending: float in [0.0,1.0]:
			building.build_remaining = pending
			for hp: float in [0.0,building.max_hp]:
				building.hp = hp
				for stealth: bool in [false,true]:
					f._enemies.T.special_forces = stealth
					f._neutrals.N = {"id":"N","kind":"delivery_truck","position":at+Vector2(10,0),"hp":100.0,"max_hp":100.0}
					parity(f,"Settings/construction/health/stealth/neutral matrix")
	Data.SETTINGS.range_scale = 0.5
	building.hp = building.max_hp
	building.build_remaining = 0.0
	f._enemies.T.special_forces = false
	building.position = Vector2(600,150)
	f._enemies.T.position = Vector2(772,150)
	parity(f,"Building sight across a hill")
	check(not f._visible.has("T"),"Prepared radius does not bypass terrain occlusion")
	building.position = Vector2(600,235)
	f._enemies.T.position = Vector2(772,235)
	parity(f,"Building sight over clear terrain")
	check(f._visible.has("T"),"Clear long-range fixture is visible")
	var blocker: String = p.add_building("barracks",Vector2(660,235),true)
	parity(f,"Other building blocks sight")
	check(not f._visible.has("T"),"Prepared radius does not bypass building occlusion")
	p.buildings.erase(blocker)
	building.position = at
	f._enemies.T.position = at+Vector2(0,(extended+f.building_sight())*0.5)
	f.shell_effects.append({"type":"smoke","position":at+Vector2(0,50),"radius":12.0})
	parity(f,"Building sight remains smoke blocked")
	check(not f._visible.has("T"),"Prepared radius does not bypass smoke")
	f.shell_effects.clear()
	f._enemies.T.special_forces = true
	parity(f,"Building long-range stealth rejection")
	check(not f._visible.has("T"),"Prepared radius does not reveal distant stealth")
	f._enemies.T.position = at+Vector2(0,12)
	parity(f,"Building close stealth boundary")
	check(f._visible.has("T"),"Building retains close stealth detection")
	building.hp = 0.0
	parity(f,"Destroyed battery")
	check(not f._visible.has("T"),"Destroyed battery loses sight")
	p.buildings.clear()
	parity(f,"Removed building")
	Data.SETTINGS.range_scale = original_scale
	Data.PRODUCTS.s300.sheet.observation = original_aa

func replay(f) -> void:
	f._units.clear()
	f._enemies.clear()
	f._neutrals.clear()
	f._remembered.clear()
	var p = game.production_view.production
	p.buildings.clear()
	f.set_world_buildings(p.buildings)
	var blue: String = f.add_product("infantry",Vector2(350,60))
	var red: String = f.add_enemy_product("technical",Vector2(370,60))
	f._units[blue].sight = 0.0 # Force contacts to depend on buildings in this replay.
	for unit: Dictionary in [f._units[blue],f._enemies[red]]:
		unit.hp = 1000000.0
		unit.max_hp = 1000000.0
	var battery: String = p.add_building("antiair_battery",Vector2(350,95),false)
	f.set_world_buildings(p.buildings)
	game.select_unit(blue)
	check(game.order_to_point(Vector2(340,60)),"Normal world move accepted")
	f.combat_rng.seed = 123456
	var initial := Save.snapshot(game)
	var original_scale: float = Data.SETTINGS.range_scale
	var reference := []
	for legacy: bool in [true,false]:
		Data.SETTINGS.range_scale = original_scale
		check(Save.restore(game,initial)=="","Construction/combat fixture restores")
		f.legacy_building_sight = legacy
		for i in 180:
			if i==30: p.buildings[battery].build_remaining = 0.0
			if i==60: f._enemies[red].position = Vector2(800,60)
			if i==90: p.buildings[battery].hp = 0.0
			if i==105: Data.SETTINGS.range_scale = original_scale*0.5
			if i==120: f._enemies[red].position = Vector2(370,60)
			if i==130: Data.SETTINGS.range_scale = original_scale
			if i==140:
				p.buildings.erase(battery)
				p.add_building("barracks",Vector2(350,95),true)
				f.set_world_buildings(p.buildings)
			game._physics_process(1.0/60.0)
			game._process(1.0/60.0)
			if i==120: check(not f._visible.has(red),"Returning enemy stays hidden after building destruction")
			if i==141: check(f._visible.has(red),"New building restores the contact on the normal tick")
			var state := {"save":Save.snapshot(game),"contacts":contacts(f),"shots":f.shots.duplicate(true)}
			if legacy: reference.append(state)
			else: check(state==reference[i],"Every construction/combat/save/contact/shot tick matches: %d" % i)
		check(f.combat_rng.state != initial.combat_rng,"Replay exercised actual combat dice")
	Data.SETTINGS.range_scale = original_scale
	f.legacy_building_sight = false

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.forces = Probe.new()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	cases(game.forces)
	replay(game.forces)
	game.free()
	current_scene = null
	await process_frame
	if failures==0: print("PASS: %d building refresh comparisons, fresh direct sight, construction/destruction/settings/screens and 180-tick world replay" % comparisons)
	quit(0 if failures==0 else 1)
