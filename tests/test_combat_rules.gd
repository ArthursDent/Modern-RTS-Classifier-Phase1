extends SceneTree

# Focused checks for overhead cover in woods, trench/bunker warfare, and suppression rates.
const Forces = preload("res://campaign/forces.gd")
const Combat = preload("res://campaign/combat.gd")
const Field = preload("res://campaign/battlefield.gd")
const World = preload("res://shared/world.gd")
const Map = preload("res://shared/two_site_map.gd")
const TwoSiteView = preload("res://world/two_site_view.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0

class SiteStub extends Node:
	var map_site_id := "blue_south"

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	call_deferred("_run")

func fresh() -> Forces:
	var f := Forces.new()
	f.theatre = true
	return f

func step(f: Forces, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		f.step(1.0 / 60.0)

func find_open_strip() -> Vector2:
	for y in range(60, 520, 4):
		var ok := true
		for x in range(280, 440, 8):
			if World.terrain_at(Vector2(x, y)) != "Open":
				ok = false
				break
		if ok:
			return Vector2(340, float(y))
	return Vector2.INF

func _woods_detection() -> void:
	var f := fresh()
	# Grove at (335, 110) overlaps (290, 95) and (385, 125). Pick an exposed north-south edge on (335, 110).
	var deep := Vector2(335, 110)
	var edge := Vector2(335, 145) # 3 units (12.5 m) inside the 38-unit southern rim of (335, 110).
	var outside := Vector2(335, 170) # Open ground 22 units south of the woods edge.
	check(Field.terrain_at(deep) == "Woods" and Field.terrain_at(edge) == "Woods" and Field.terrain_at(outside) == "Open",
		"Woods fixture points: deep=%s edge=%s out=%s" % [Field.terrain_at(deep), Field.terrain_at(edge), Field.terrain_at(outside)])

	var deep_id := f.add_enemy_product("infantry", deep)
	var edge_id := f.add_enemy_product("infantry", edge)
	var veh_id := f.add_enemy_product("bmp2", deep)
	f._enemies[deep_id]["unarmed"] = true
	f._enemies[edge_id]["unarmed"] = true
	f._enemies[veh_id]["unarmed"] = true

	# Every airborne asset (drone, Apache, F-18, Chinook, attached squad drone) misses infantry in woods but sees vehicles.
	var apache: Dictionary = f._units[f.add_product("apache", deep + Vector2(20, 0))]
	apache.landed = false
	var jet: Dictionary = f._units[f.add_product("f18", deep + Vector2(25, 0))]
	jet.landed = false
	var chinook: Dictionary = f._units[f.add_product("chinook", deep + Vector2(30, 0))]
	chinook.landed = false
	var scout := f._units[f.add_unit("large_drone", deep + Vector2(10, 0))] as Dictionary
	var drone_squad: Dictionary = f._units[f.add_product("drone_infantry", outside)]
	drone_squad["drone_active"] = true
	drone_squad["sight"] = 10.0 # Isolate attached drone sensor from ground eyes.
	f._update_observations()
	check(not f._visible.has(deep_id) and not f._visible.has(edge_id),
		"Airborne assets and attached drones cannot spot non-firing infantry in woods")
	check(f._visible.has(veh_id), "Vehicles in woods remain detectable by overhead assets")

	# Remove overhead observers; ground observer outside sees edge (<=25 m) but not deep (>25 m).
	f._units.clear()
	f._enemies.erase(veh_id)
	var outside_id := f.add_product("infantry", outside)
	var observer: Dictionary = f._units[outside_id]
	observer.unarmed = true
	f._update_observations()
	check(f._visible.has(edge_id), "Outside ground unit spots infantry within 25 m of woods edge")
	check(not f._visible.has(deep_id), "Outside ground unit cannot spot infantry deeper than 25 m inside woods")
	check(not f._can_engage(observer, f._enemies[deep_id], 200.0), "Outside ground unit cannot auto-engage unspotted deep woods infantry")

	# Observer inside the woods uses standard detection rules.
	var inside_id := f.add_product("infantry", deep + Vector2(20, 0))
	f._units[inside_id]["unarmed"] = true
	f._update_observations()
	check(f._visible.has(deep_id), "Inside woods, standard ground detection reveals deep infantry")
	# Once spotted by a ground unit, Call for Fire / air can engage them.
	var strike_jet: Dictionary = f._units[f.add_product("f18", deep + Vector2(40, 0))]
	strike_jet.landed = false
	check(f.submit_call_fire(inside_id, deep_id) == "" and strike_jet.get("focus", "") == deep_id,
		"Ground observer in woods can call air fire on spotted woods infantry")

	# Firing from deep inside woods reveals the shooter to both ground and airborne observers for 3 s.
	f._units.erase(inside_id)
	f._units.erase(strike_jet.id)
	var deep_enemy: Dictionary = f._enemies[deep_id]
	deep_enemy.unarmed = false
	var airborne_scout: Dictionary = f._units[f.add_unit("large_drone", deep + Vector2(15, 0))]
	f._update_observations()
	check(not f._visible.has(deep_id), "Before firing, deep woods infantry stay hidden from outside ground and airborne")
	f._fire(deep_enemy, observer, "red", 0.0)
	f._update_observations()
	check(f._can_see(observer, deep_enemy) and f._can_see(airborne_scout, deep_enemy),
		"Firing from deep woods reveals the shooter to both outside ground and airborne observers")
	step(f, Combat.WOODS_FIRE_REVEAL_SECONDS + 0.1)
	check(not f._can_see(observer, deep_enemy) and not f._can_see(airborne_scout, deep_enemy),
		"Woods firing reveal expires after %.1f s" % Combat.WOODS_FIRE_REVEAL_SECONDS)

func _trench_and_suppression() -> void:
	# Suppression rates: 10/s Lv1, 5/s Lv2, 3/s Lv3, multiplied by cover.
	var rates := [[0.0, 20.0], [100.0, 10.0], [300.0, 6.0]]
	for entry: Array in rates:
		var u := {"kind": "rifle", "hp": 100.0, "max_hp": 100.0, "members": 12, "xp": entry[0], "suppression": 0.0, "fire_events": []}
		for i in 12:
			Combat.add_event(u, 0.0, 1.0, 1.0)
		Combat.step_suppression(u, 0.5, 1.0)
		check(is_equal_approx(u.suppression, entry[1]), "XP %.0f builds %.1f/s in open (got %.2f)" % [entry[0], entry[1], u.suppression])
		# With Trench cover (50%), build rate halves.
		u.suppression = 0.0
		u.fire_events = []
		for i in 20:
			Combat.add_event(u, 0.0, 0.5, 0.5)
		Combat.step_suppression(u, 0.5, 1.0)
		check(is_equal_approx(u.suppression, entry[1] * 0.5), "XP %.0f builds %.2f/s in 50%% cover (got %.2f)" % [entry[0], entry[1] * 0.5, u.suppression])

	# Trench suppression: 50% rate from outside, 100% rate from inside connected trench.
	var f := fresh()
	var open := find_open_strip()
	check(open.is_finite(), "Found open ground for trench tests")
	var start := Field.fine_key(open)
	for i in 8:
		f.field.structures[start + Vector2i(i, 0)] = "trench"
	var target_pos := Field.key_center(start + Vector2i(4, 0))
	var same_trench_pos := Field.key_center(start + Vector2i(0, 0))
	var outside_pos := open + Vector2(0, 20)

	var target: Dictionary = f._enemies[f.add_enemy_product("infantry", target_pos)]
	target.hp = 1.0e6
	target.max_hp = 1.0e6
	target["unarmed"] = true
	var shooter_out: Dictionary = f._units[f.add_product("infantry", outside_pos)]
	var shooter_in: Dictionary = f._units[f.add_product("infantry", same_trench_pos)]
	shooter_in["unarmed"] = true
	check(f.cover_of(target) == "Trench" and f.in_trench(shooter_in) and not f.in_trench(shooter_out), "Trench setup valid")

	for i in 12:
		f._fire(shooter_out, target, "blue", 0.0)
	f.shots.clear()
	for r: Dictionary in f.rounds:
		r.remaining = 0.0
	step(f, 1.0)
	check(absf(target.suppression - 10.0) < 0.5, "Outside shooter suppresses trench unit at 50%% rate (~10.0/s, got %.2f)" % target.suppression)

	target.suppression = 0.0
	target.fire_events = []
	f.rounds.clear()
	shooter_out["unarmed"] = true
	shooter_in["unarmed"] = false
	for i in 12:
		f._fire(shooter_in, target, "blue", 0.0)
	f.shots.clear()
	for r: Dictionary in f.rounds:
		r.remaining = 0.0
	step(f, 1.0)
	check(absf(target.suppression - 20.0) < 0.5, "Connected trench shooter suppresses at 100%% rate (~20.0/s, got %.2f)" % target.suppression)

	# Air and drones vs Trench and Bunker.
	f = fresh()
	f.combat_rng.seed = 424242
	f.field.structures[Field.fine_key(open)] = "trench"
	var open_victim: Dictionary = f._enemies[f.add_enemy_product("infantry", open + Vector2(30, 0))]
	var trench_victim: Dictionary = f._enemies[f.add_enemy_product("infantry", open)]
	open_victim.hp = 1.0e6
	open_victim.max_hp = 1.0e6
	open_victim["unarmed"] = true
	trench_victim.hp = 1.0e6
	trench_victim.max_hp = 1.0e6
	trench_victim["unarmed"] = true

	# Apache 30mm gun: 40% hit * 50% dmg in trench vs 60% in open (1/3 of open DPS), plus suppression.
	var apache: Dictionary = f._units[f.add_product("apache", open + Vector2(0, 20))]
	apache.landed = false
	apache.ammo.hellfire = 0
	f._update_observations()
	apache["focus"] = open_victim.id
	step(f, 2.0)
	var open_gun_dmg: float = open_victim.max_hp - open_victim.hp
	check(open_victim.suppression > 0.0, "Apache gun adds suppression on open target: %.2f" % open_victim.suppression)
	apache["focus"] = trench_victim.id
	step(f, 2.0)
	var trench_gun_dmg: float = trench_victim.max_hp - trench_victim.hp
	var expected_trench_gun := open_gun_dmg * (0.40 / 0.60) * 0.50
	check(absf(trench_gun_dmg - expected_trench_gun) < 0.5,
		"Apache 30mm vs trench deals 40%% hit * 50%% dmg (%.2f vs %.2f)" % [trench_gun_dmg, expected_trench_gun])
	check(trench_victim.suppression > 0.0, "Apache gun adds suppression in trench: %.2f" % trench_victim.suppression)

	# F/A-18 bomb: 100% hit, 50% damage in trench, plus suppression equal to 2 Abrams shots (6.0 * 0.5 in trench).
	var jet: Dictionary = f._units[f.add_product("f18", open + Vector2(0, -25))]
	jet.landed = false
	var bomb_trench: Dictionary = f._enemies[f.add_enemy_product("infantry", open)]
	bomb_trench.hp = 1000.0
	bomb_trench.max_hp = 1000.0
	bomb_trench["unarmed"] = true
	var bomb_open: Dictionary = f._enemies[f.add_enemy_product("infantry", open + Vector2(30, 0))]
	bomb_open.hp = 1000.0
	bomb_open.max_hp = 1000.0
	bomb_open["unarmed"] = true
	f._enemies.erase(open_victim.id)
	f._enemies.erase(trench_victim.id)
	f._units.erase(apache.id)
	f._update_observations()
	jet["focus"] = bomb_open.id
	step(f, 0.1)
	var jet_open_dmg: float = 1000.0 - bomb_open.hp
	jet.weapon_cd.clear()
	jet["focus"] = bomb_trench.id
	step(f, 0.1)
	var jet_trench_dmg: float = 1000.0 - bomb_trench.hp
	check(is_equal_approx(jet_trench_dmg, jet_open_dmg * 0.5),
		"F/A-18 bomb always hits trench for 50%% damage (%.1f vs %.1f)" % [jet_trench_dmg, jet_open_dmg * 0.5])
	check(not bomb_trench.get("fire_events", []).is_empty() and is_equal_approx(float(bomb_trench.fire_events[-1][1]), 3.0),
		"Jet bomb adds 6.0 suppression halved by trench cover to 3.0")

	# Drones vs bunker: ~80% hit rate, misses expend drone for 0 damage, hits deal 50% damage.
	f = fresh()
	f.combat_rng.seed = 99991
	var bunker_cell := Field.cell_at(open)
	f.field.structures[bunker_cell] = "bunker"
	var op_id := f.add_product("drone_infantry", open + Vector2(0, 40))
	var bunker_enemy: Dictionary = f._enemies[f.add_enemy_product("infantry", Field.center_of(bunker_cell))]
	bunker_enemy.hp = 1.0e6
	bunker_enemy.max_hp = 1.0e6
	bunker_enemy["unarmed"] = true
	var hits := 0
	var misses := 0
	var base_fpv := float(Forces.ProductionData.PRODUCTS.drone_infantry.sheet.attack)
	for i in 200:
		var d_id := f.launch_drone(op_id, "fpv")
		var d: Dictionary = f._units[d_id]
		var hp_before: float = bunker_enemy.hp
		f._strike(d, bunker_enemy)
		var dealt: float = hp_before - bunker_enemy.hp
		if dealt > 0.0:
			hits += 1
			check(is_equal_approx(dealt, base_fpv * 0.75 * 0.5), "Bunker hit applies 0.5 armor (50%% AP) and 50%% air damage: %.2f" % dealt)
		else:
			misses += 1
		check(not f._units.has(d_id), "Drone is expended whether it hits or misses")
	var hit_pct := float(hits) / 200.0
	check(hit_pct > 0.70 and hit_pct < 0.90 and misses > 10, "Drone bunker hit rate is ~80%% (%.2f, misses=%d)" % [hit_pct, misses])

func _world_and_scenery() -> void:
	Map.configure(true)
	var holder := Node3D.new()
	root.add_child(holder)
	var view := TwoSiteView.new()
	holder.add_child(view)
	var stub := SiteStub.new()
	view.setup(stub)
	check(view.tree_positions.size() > 2500, "Two-site map tree count doubled (%d)" % view.tree_positions.size())
	holder.free()
	stub.free()
	Map.configure(false)

	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	check(is_equal_approx(game.TREE_SPACING, 8.0), "Main world TREE_SPACING doubled to 8.0 m")
	check(game.tree_spots.size() > 9000, "Main world woods thickened +100%% out to edge (%d trees)" % game.tree_spots.size())

	# Save/load preserves woods_reveal_until and rejects pre-70 saves.
	var f: Forces = game.forces
	f._enemies.clear()
	var woods := Vector2(335, 110)
	var enemy_id := f.add_enemy_product("infantry", woods)
	f._enemies[enemy_id]["woods_reveal_until"] = f.combat_clock + 3.0
	var saved := Save.snapshot(game)
	check(int(saved.version) >= 72, "Save version includes the combat rules")
	f._enemies[enemy_id].erase("woods_reveal_until")
	check(Save.restore(game, saved) == "" and is_equal_approx(float(f._enemies[enemy_id].get("woods_reveal_until", 0.0)), f.combat_clock + 3.0),
		"World save restores woods_reveal_until")
	saved.version = 69
	check(Save.restore(game, saved) != "", "Pre-70 saves are rejected")
	game.free()
	current_scene = null
	await process_frame

func _run() -> void:
	_woods_detection()
	_trench_and_suppression()
	await _world_and_scenery()
	if failures == 0:
		print("PASS: woods overhead cover, 25 m edge sight, firing reveal, trench/bunker air rules, suppression rates and dense woods")
	quit(1 if failures else 0)
