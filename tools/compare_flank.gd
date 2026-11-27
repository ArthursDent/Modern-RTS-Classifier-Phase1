extends SceneTree

# Fire and maneuver, slice 3: 4 attacking squads against 4 equal squads that hold their ground, on open ground.
# frontal: everyone closes to firing range in front. flank: two squads (three for "one") pin from in front, then the rest go
# round outside the defenders' reach and attacks from the side. "area" pins with Suppress instead of aimed fire.
# "built-in" is the in-game Right Flank formation script with a Commander aboard the first squad.
# An argument like 3v1 or 6v2 changes the squad counts; "flank quarter" then sends the same share as the formation.
# "woods" puts the whole fight in woods.
# Run: <godot console> --headless --path . --script tools/compare_flank.gd [-- 3v1 frontal built-in ...]
const Formations = preload("res://campaign/formations.gd")
const World = preload("res://campaign/battlefield.gd")
const AT := Vector2(300,333)
const SEEDS := 32
const STEP := 0.05
const LIMIT := 200.0 # Simulated seconds.
const ARC := 0.45 # Radians between waypoints.
const FLANK_END := 1.75 # Radians round from the attack's bearing.

var f
var attackers := 4
var defenders := 4
var woods := false

func _initialize() -> void:
	create_timer(580.0).timeout.connect(func(): quit(2))
	call_deferred("_run")

func nearest(from: Vector2, roster: Dictionary) -> String:
	var best := ""
	for id: String in roster:
		if best == "" or roster[id].position.distance_to(from) < roster[best].position.distance_to(from):
			best = id
	return best

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	f = game.forces
	var modes: Array = []
	for arg: String in OS.get_cmdline_user_args():
		var counts := arg.split("v")
		if arg == "woods": woods = true
		elif counts.size() == 2 and counts[0].is_valid_int() and counts[1].is_valid_int():
			attackers = int(counts[0])
			defenders = int(counts[1])
		else: modes.append(arg)
	if modes.is_empty(): modes = ["frontal","frontal focused","flank","flank area","flank one","flank one area","built-in","built-in no flank"]
	if woods:
		World.GROVES.clear()
		for x in range(-5,6):
			for y in range(-5,6): World.GROVES.append(AT+Vector2(x,y)*50.0)
		var wooded := 0
		for x in range(-15,16):
			for y in range(-15,16): wooded += 1 if f._terrain(AT+Vector2(x,y)*10.0) == "Woods" else 0
		print("WOODS covers %d of 961 sample points within 150 map units" % wooded)
	for mode: String in modes:
		var totals := {"lost":0.0,"dead":0,"enemy_lost":0.0,"enemy_dead":0,"wins":0,"losses":0,"seconds":0.0}
		for seed_number in SEEDS:
			fight(game,mode,seed_number,totals)
		print("RESULT %dv%d %s%s: own health lost %.0f, own squads lost %.1f, enemy health lost %.0f, enemy squads lost %.1f, wins %d, losses %d, %.0f s" % [
			attackers,defenders,mode," in woods" if woods else "",totals.lost/SEEDS,float(totals.dead)/SEEDS,totals.enemy_lost/SEEDS,float(totals.enemy_dead)/SEEDS,totals.wins,totals.losses,totals.seconds/SEEDS])
	quit(0)

func fight(game, mode: String, seed_number: int, totals: Dictionary) -> void:
	f._units.clear(); f._enemies.clear(); f._neutrals.clear(); f.rounds.clear(); f.retro_drills.clear(); f.shell_effects.clear()
	f.field.structures.clear(); game.production_view.production.buildings.clear(); f.set_world_buildings({})
	f.combat_rng.seed = seed_number
	var ids: Array = []
	var foes: Array = []
	for i in attackers: ids.append(f.add_product("infantry",AT+Vector2(-45,i*4-(attackers-1)*2)))
	for i in defenders: foes.append(f.add_enemy_product("infantry",AT+Vector2(0,i*4-(defenders-1)*2)))
	for id: String in ids: f._units[id].watch_direction = Vector2.RIGHT
	for id: String in foes: f._enemies[id].watch_direction = Vector2.LEFT
	var health := 0.0
	for id: String in ids: health += f._units[id].hp
	var enemy_health := 0.0
	for id: String in foes: enemy_health += f._enemies[id].hp
	var reach: float = f.direct_reach(f._units[ids[0]])
	var enemy_reach: float = f.direct_reach(f._enemies[foes[0]])
	var share: int = 1 if mode.contains("one") else 2
	if mode.contains("quarter"): share = maxi(1,roundi(attackers/4.0))
	var flankers: Array = ids.slice(0,share) if mode.begins_with("flank") else [] # The northern squads.
	for id: String in ids:
		f.submit_move(id,Vector2(AT.x-reach*0.85,f._units[id].position.y))
	if mode.begins_with("built-in"):
		var line := Vector2(AT.x-reach*0.85,AT.y)
		var roles: Array = []
		roles.resize(attackers)
		roles.fill("infantry")
		var halves: Array = Formations.flank_halves(roles)
		if mode == "built-in no flank": halves.fill(false)
		var offsets: Array = Formations.flank_offsets("right_flank",roles,Vector2.RIGHT,game.GROUP_SPACING)
		for i in attackers: f.submit_move(ids[i],line+offsets[i])
		f._units[ids[0]]["commander"] = {"id":"CDR","hp":200.0,"max_hp":200.0,"kills":0,"group":ids.duplicate(),"site":""}
		f.set_group_script(ids,"right_flank",{"side":1,"flankers":ids.filter(func(id): return halves[ids.find(id)]),"point":line,"waypoints":{},"go":false})
	f._update_observations()
	f._update_cover() # Starts everyone's stationary clock.
	for id: String in foes: f._enemies[id]["still_since"] = f.combat_clock-10.0 # The defenders have been holding: settled.
	var paths := {}
	var going := false
	var seconds := 0.0
	while seconds < LIMIT:
		if int(roundf(seconds/STEP))%10 == 0 and not f._enemies.is_empty() and not mode.begins_with("built-in"): # Orders twice a second.
			var centre := Vector2.ZERO
			for id: String in foes:
				if f._enemies.has(id): centre += f._enemies[id].position/f._enemies.size()
			var pin: Array = ids.filter(func(id): return f._units.has(id) and not flankers.has(id))
			var firing := 0
			for id: String in pin:
				var unit: Dictionary = f._units[id]
				if unit.destination != null: continue
				var foe: String = nearest(unit.position,f._enemies)
				if mode == "frontal" or mode == "frontal focused":
					if mode == "frontal focused": foe = nearest(Vector2(AT.x-reach,AT.y),f._enemies)
					if unit.position.distance_to(f._enemies[foe].position) > reach:
						f.submit_move(id,unit.position.move_toward(f._enemies[foe].position,reach*0.2))
					elif mode == "frontal focused": f.submit_attack(id,foe)
				elif unit.position.distance_to(f._enemies[foe].position) > reach:
					f.submit_move(id,unit.position.move_toward(f._enemies[foe].position,reach*0.2))
				elif mode.ends_with("area"):
					if not unit.has("suppress_at") or unit.suppress_at.distance_to(centre) > 5.0: f.submit_suppress(id,centre)
					firing += 1
				else:
					f.submit_attack(id,foe)
					firing += 1
			if not going and not flankers.is_empty() and (firing > 0 or pin.is_empty()):
				going = true
				for id: String in flankers:
					if not f._units.has(id): continue
					var from: Vector2 = f._units[id].position-centre
					var radius := maxf(enemy_reach*1.2,from.length())
					var angle := from.angle()
					var goal := PI+FLANK_END # Attack bearing is west; swing round by the north.
					var path: Array = []
					while absf(wrapf(goal-angle,-PI,PI)) > ARC:
						angle += ARC
						path.append(centre+Vector2.from_angle(angle)*radius/cos(ARC*0.5))
					paths[id] = path
			if going:
				for id: String in flankers:
					if not f._units.has(id) or f._units[id].destination != null: continue
					var unit: Dictionary = f._units[id]
					if not paths.get(id,[]).is_empty():
						f.submit_move(id,paths[id].pop_front())
						continue
					var foe: String = nearest(unit.position,f._enemies)
					if unit.position.distance_to(f._enemies[foe].position) > reach*0.8:
						f.submit_move(id,f._enemies[foe].position+(unit.position-f._enemies[foe].position).normalized()*reach*0.7)
					else: f.submit_attack(id,foe)
		f.step(STEP)
		seconds += STEP
		if f._enemies.is_empty() or ids.all(func(id): return not f._units.has(id)): break
	var left := 0.0
	var alive := 0
	for id: String in ids:
		if f._units.has(id): left += f._units[id].hp; alive += 1
	var enemy_left := 0.0
	var enemy_alive := 0
	for id: String in foes:
		if f._enemies.has(id): enemy_left += f._enemies[id].hp; enemy_alive += 1
	totals.lost += health-left
	totals.dead += ids.size()-alive
	totals.enemy_lost += enemy_health-enemy_left
	totals.enemy_dead += foes.size()-enemy_alive
	totals.wins += 1 if enemy_alive == 0 else 0
	totals.losses += 1 if alive == 0 else 0
	totals.seconds += seconds
