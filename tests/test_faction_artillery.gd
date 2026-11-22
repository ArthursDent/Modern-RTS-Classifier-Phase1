extends SceneTree

const Forces = preload("res://campaign/forces.gd")
const Orders = preload("res://campaign/commander/orders.gd")
const Production = preload("res://campaign/production.gd")
const Save = preload("res://world/world_save.gd")
const World = preload("res://shared/world.gd")
const BASE := Vector2(300,262)
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func recruit(f: Forces, product: String, at: Vector2, red: bool) -> String:
	var id := f.add_enemy_product(product,at) if red else f.add_product(product,at)
	if product.begins_with("artillery"):
		(f._enemies if red else f._units)[id].gun_deployment = 1.0 # Firing fixture starts laid.
	return id

func observer(f: Forces, red: bool, at := BASE) -> String:
	var id := f.add_unit("scout",at)
	var unit: Dictionary = f._units[id]
	unit.sight = 1000.0
	unit["unarmed"] = true
	if red:
		f._units.erase(id)
		f._enemies[id] = unit
	f._update_observations()
	return id

func setup(f: Forces, red: bool) -> Dictionary:
	f.theatre = true
	var gun := recruit(f,"artillery_105",BASE,red)
	var own: Dictionary = f._enemies if red else f._units
	var opposing: Dictionary = f._units if red else f._enemies
	own[gun].sight = 0.0
	var near := recruit(f,"infantry",BASE+Vector2(100,0),not red)
	var far := recruit(f,"infantry",BASE+Vector2(150,0),not red)
	for id: String in [near,far]:
		opposing[id].unarmed = true
		opposing[id].hp = 1000000.0
		opposing[id].max_hp = 1000000.0
	return {"gun":gun,"battery":own[gun],"near":near,"far":far,"own":own,"opposing":opposing}

func focus(f: Forces, c: Dictionary, red: bool) -> void:
	var orders := Orders.new()
	orders.faction = "red" if red else "blue"
	var seen := {"own":{"units":[{"id":c.gun,"role":"artillery"}]},"home":BASE,
		"objectives":[{"id":"enemy_base","position":BASE+Vector2(150,0)}],
		"reports":[{"id":c.far,"position":c.opposing[c.far].position}],"contacts":[c.far]}
	var result := orders.execute({"type":"attack_objective","units":[c.gun],"target":"contact:"+c.far},seen,f,0)
	check(result.status == "accepted" and c.battery.get("focus","") == c.far,"Commander contact order sets artillery focus on either side")

func fire(f: Forces, c: Dictionary, expected: Vector2, label: String) -> void:
	c.battery.reload = 0.0
	var before: int = c.battery.get("volleys",0)
	f.step(1.0/60)
	check(c.battery.get("volleys",0) == before+1 and c.battery.get("aim",Vector2.INF).is_equal_approx(expected),label)

func rules() -> void:
	for red: bool in [false,true]:
		var f := Forces.new()
		var c := setup(f,red)
		# No target: neither side incurs an artificial extra reload delay.
		f.step(0.1)
		check(c.battery.get("volleys",0) == 0 and c.battery.reload == 0.0,"Unobserved artillery holds fire without extra reload")
		var spotter := observer(f,red)
		fire(f,c,c.opposing[c.near].position,"Acquired contact fires immediately at nearest enemy")
		focus(f,c,red)
		fire(f,c,c.opposing[c.far].position,"Named contact overrides nearer enemy")
		c.opposing[c.far].position = BASE+Vector2(500,0)
		fire(f,c,c.opposing[c.near].position,"Out-of-range focus falls back to nearest")
		check(c.battery.focus == c.far,"Temporary range loss retains focus")
		c.opposing[c.far].position = BASE+Vector2(150,0)
		var friend := recruit(f,"drone_infantry",BASE+Vector2(150,1),red)
		fire(f,c,c.opposing[c.near].position,"Danger-close focus falls back to safe enemy")
		c.own.erase(friend)
		var aircraft := observer(f,red,BASE+Vector2(150,1))
		fire(f,c,c.opposing[c.far].position,"Friendly UAV in blast does not block restored focus")
		c.own.erase(aircraft)
		f._update_observations() # Keep a valid cached contact, then remove its only observer.
		c.own.erase(spotter)
		c.battery.reload = 0.0
		var before: int = c.battery.volleys
		f.step(1.0/60)
		check(c.battery.volleys == before,"Loss of current sight prevents fire even with cached contact/focus")
		observer(f,red)
		fire(f,c,c.opposing[c.far].position,"Reacquired safe contact resumes focus")
		c.opposing.erase(c.far)
		fire(f,c,c.opposing[c.near].position,"Destroyed focus lapses and falls back")
		check(not c.battery.has("focus"),"Destroyed contact focus is cleared")
		# An enemy UAV or a dead ground unit cannot steal automatic fire.
		observer(f,not red,BASE+Vector2(10,0))
		var dead := recruit(f,"infantry",BASE+Vector2(30,0),not red)
		c.opposing[dead].hp = 0.0
		fire(f,c,c.opposing[c.near].position,"Automatic artillery ignores UAVs and dead formations")

func buildings() -> void:
	for red: bool in [false,true]:
		var f := Forces.new()
		f.theatre = true
		var gun := recruit(f,"artillery_105",BASE,red)
		var own: Dictionary = f._enemies if red else f._units
		var structures := Production.new()
		var target := structures.add_building("barracks",BASE+Vector2(150,0),true)
		structures.buildings[target].hp = 5000.0 # Unarmored buildings fall to a second volley otherwise.
		structures.buildings[target].max_hp = 5000.0
		if red:
			f.set_world_buildings(structures.buildings)
		else:
			f.add_enemy_structure(structures.buildings[target])
		observer(f,red)
		f.step(1.0/60)
		check(own[gun].get("volleys",0) == 1 and structures.buildings[target].hp < structures.buildings[target].max_hp,"Either faction automatically shells observed enemy buildings")
		# A stale/friendly focus cannot direct automatic artillery at its own building.
		var friendly: Dictionary = structures.buildings[target].duplicate(true)
		friendly.id = "OWN"
		friendly.position = BASE+Vector2(100,0)
		if red:
			f.add_enemy_structure(friendly)
		else:
			f._world_buildings[friendly.id] = friendly
		own[gun]["focus"] = friendly.id
		own[gun].reload = 0.0
		f.step(1.0/60)
		check(own[gun].aim == structures.buildings[target].position,"Friendly building focus is ignored")
		if not red:
			f._update_observations()
			check(f.submit_attack(gun,friendly.id) == "Artillery needs an opposing ground unit or building","Human artillery rejects a friendly building target")

func world() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.start_commander_test({"focus":"armor","name":"balanced"},false)
	var recorded_gun: String = game.forces.add_enemy_product("artillery_105",BASE)
	var before_focus: String = game.commander.state_hash()
	game.forces._enemies[recorded_gun]["focus"] = "recorded-contact"
	check(game.commander.state_hash() != before_focus and game.commander.full_state().red[recorded_gun].focus == "recorded-contact","Red contact focus is included in recording and replay fingerprint")
	game.commander.close()
	game.commander = null
	var f: Forces = game.forces
	f._units.clear()
	f._enemies.clear()
	f.rounds.clear()
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	var c := setup(f,true)
	observer(f,true)
	focus(f,c,true)
	var near_hp: float = c.opposing[c.near].hp
	game._physics_process(1.0/60)
	check(c.battery.aim == c.opposing[c.far].position and c.opposing[c.near].hp == near_hp,"Normal world red artillery fires at chosen contact")
	var state := Save.snapshot(game)
	c.battery.erase("focus")
	check(Save.restore(game,state) == "" and f._enemies[c.gun].focus == c.far,"World save restores contact focus")
	f._enemies[c.gun].reload = 0.0
	game._physics_process(1.0/60)
	check(f._enemies[c.gun].aim == f._units[c.far].position,"Restored focus drives normal world fire")
	state.version = 24
	check(Save.restore(game,state) != "","Older development save is rejected")
	if "render" in OS.get_cmdline_user_args():
		game.set_fog(false)
		game.focus = World.to_metres(BASE+Vector2(75,0))
		game.altitude = 600
		game._update_camera()
		game._sync_units(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://planning/media/world-faction-artillery.png")
	game.free()
	await process_frame

func run() -> void:
	rules()
	buildings()
	await world()
	if failures == 0: print("PASS: faction artillery selection, contact focus/fallback, live sight, buildings, ground danger-close safety, UAV exclusion, immediate reacquisition and world save/load")
	quit(0 if failures == 0 else 1)
