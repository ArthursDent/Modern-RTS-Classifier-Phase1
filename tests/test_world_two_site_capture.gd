extends "res://tests/test_world_two_site_pair.gd"

const CapturePoints = preload("res://campaign/capture_points.gd")
const Economy = preload("res://campaign/economy.gd")
const Production = preload("res://campaign/production.gd")
const Forces = preload("res://campaign/forces.gd")

func _rules() -> void:
	Map.configure(true)
	var cp := CapturePoints.new(true)
	check(cp.points.size() == 3,"Continuous map seeds three capture points")
	for p: Dictionary in cp.points:
		check(p.owner == "" and p.credited_site_id == "" and p.progress == 0.0,"Points start neutral")
		check(is_equal_approx(p.radius,50.0/World.METRES_PER_UNIT),"Capture radius is 50 m")

	var f := Forces.new()
	f.theatre = true
	var central: Dictionary = cp.points.filter(func(p): return p.id == "central")[0]
	var c_pos: Vector2 = central.position

	# Eligibility: only infantry captures; all foot infantry + ground combat vehicles contest.
	var blue_inf_id := f.add_product("infantry",c_pos)
	var blue_eng_id := f.add_product("engineer",c_pos)
	var blue_drone_inf_id := f.add_product("drone_infantry",c_pos)
	var blue_cdr_id := f.add_product("commander",c_pos)
	var blue_dozer_id := f.add_product("bulldozer",c_pos)
	var blue_miner_id := f.add_product("miner",c_pos)
	var blue_tech_id := f.add_product("technical",c_pos)
	var blue_ew_id := f.add_product("ew_vehicle",c_pos)
	var blue_s300_id := f.add_product("s300",c_pos)
	var blue_arty_id := f.add_product("artillery_105",c_pos)
	var blue_uas_id := f.add_product("uas_team_medium",c_pos)
	var blue_f18_id := f.add_product("f18",c_pos)
	check(CapturePoints.is_capturer(f._units[blue_inf_id]),"Infantry captures")
	check(not CapturePoints.is_capturer(f._units[blue_eng_id]),"Engineer does not capture")
	check(not CapturePoints.is_capturer(f._units[blue_drone_inf_id]),"Drone Infantry does not capture")
	check(not CapturePoints.is_capturer(f._units[blue_cdr_id]),"Standalone Commander does not capture")
	check(not CapturePoints.is_capturer(f._units[blue_tech_id]),"Vehicle does not capture")
	for cid: String in [blue_inf_id,blue_eng_id,blue_drone_inf_id,blue_tech_id,blue_ew_id,blue_s300_id,blue_arty_id]:
		check(CapturePoints.is_contester(f._units[cid]),"Combat unit contests: "+cid)
	for ncid: String in [blue_cdr_id,blue_dozer_id,blue_miner_id,blue_uas_id,blue_f18_id]:
		check(not CapturePoints.is_contester(f._units[ncid]),"Non-combat/air unit does not contest: "+ncid)

	# Building count excludes AA batteries and unfinished buildings.
	var p_north := Production.new()
	var p_south := Production.new()
	for i in 10: p_north.add_building("barracks",Vector2(200+i*15,200),true)
	p_north.add_building("antiair_battery",Vector2(200,230),true)
	p_north.add_building("barracks",Vector2(220,230),false) # Unfinished.
	check(CapturePoints.eligible_buildings(p_north) == 10,"AA Battery and unfinished buildings excluded from B: %d" % CapturePoints.eligible_buildings(p_north))

	var e_north := Economy.new()
	var e_south := Economy.new()
	e_north.gold = 0.0
	e_north.population = 0.0
	e_south.gold = 0.0
	e_south.population = 0.0
	var econs := {"blue_north":e_north,"blue_south":e_south}
	var prods := {"blue_north":p_north,"blue_south":p_south}

	# Non-infantry / non-capturer alone cannot advance capture.
	f._units.clear()
	var uas_only := f.add_product("uas_team_medium",c_pos)
	var eng_only := f.add_product("engineer",c_pos)
	cp.step(10.0,f,econs,prods,"blue_north")
	check(central.progress == 0.0 and central.owner == "","Engineer and UAS team cannot capture")
	f._units.erase(uas_only)
	f._units.erase(eng_only)

	# Mixed-home group keeps initiator credit while it stays inside; leaving resets partial progress.
	var inf_n := f.add_product("infantry",c_pos)
	f._units[inf_n]["home_site_id"] = "blue_north"
	var inf_s := f.add_product("infantry",c_pos+Vector2(1,0))
	f._units[inf_s]["home_site_id"] = "blue_south"
	cp.step(15.0,f,econs,prods,"blue_north")
	check(central.capturing_site_id == "blue_north" and is_equal_approx(central.progress,15.0),"Mixed group advances capture with deterministic site credit")
	# Enemy combat vehicle interrupts capture and resets progress to 0.
	var red_tech := f.add_enemy_product("technical",c_pos)
	cp.step(1.0,f,econs,prods,"blue_north")
	check(central.contested and central.progress == 0.0,"Enemy vehicle contests and resets capture progress")
	f._enemies.erase(red_tech)

	# Complete 30s uninterrupted capture -> holds even when vacated, pays exact 10B gold/min & B pop/min.
	cp.step(30.0,f,econs,prods,"blue_north")
	check(central.owner == "blue" and central.credited_site_id == "blue_north","30s uninterrupted capture flips ownership to initiating home site")
	f._units.erase(inf_n)
	f._units.erase(inf_s)
	cp.step(60.0,f,econs,prods,"blue_north")
	check(is_equal_approx(e_north.gold,100.0) and is_equal_approx(e_north.population,10.0),"Empty held point pays 10B gold/min and B pop/min (B=10 -> 100g, 10 pop)")
	check(e_south.gold == 0.0 and e_south.population == 0.0,"Other site receives nothing")

	# While enemy infantry captures an owned point (0..29s), owner STILL earns until enemy completes 30s.
	var red_inf := f.add_enemy_product("infantry",c_pos)
	f._enemies[red_inf]["home_site_id"] = "red_south"
	cp.step(15.0,f,econs,prods,"blue_north")
	check(central.owner == "blue" and is_equal_approx(central.progress,15.0),"Enemy capture mid-way leaves owner intact")
	check(is_equal_approx(e_north.gold,125.0) and is_equal_approx(e_north.population,12.5),"Owner continues earning during uninterrupted enemy capture")
	cp.step(15.0,f,econs,prods,"blue_north")
	check(central.owner == "red" and central.credited_site_id == "red_south","Enemy capture completes at 30s and switches ownership")
	cp.step(60.0,f,econs,prods,"blue_north")
	check(is_equal_approx(e_north.gold,150.0),"Former owner stops earning after enemy capture completes")
	Map.configure(false)

func _world_case(faction: String) -> void:
	var north := faction+"_north"
	var south := faction+"_south"
	await open(north,"prepared_pair")
	var central_pt: Dictionary = game.capture_points.points.filter(func(p): return p.id == "central")[0]
	var north_pt: Dictionary = game.capture_points.points.filter(func(p): return p.id == "north_pair")[0]
	check(game.capture_points.points.all(func(p): return p.owner == ""),faction+" all three world capture points start neutral")
	for p: Dictionary in game.capture_points.points:
		check(records()[north].production.placement_error("barracks",p.position,game.mining) != "",faction+" buildings banned inside "+p.id)
		check(game.forces.work_error("bunker",p.position,faction) != "",faction+" defensive works banned inside "+p.id)

	# Add an operational AA battery + an unfinished Barracks at north to verify both are excluded from B (=8).
	var center := building(north,"construction_center")
	var aa_spot := Vector2.ZERO
	var unfinished_spot := Vector2.ZERO
	for radius in range(50,240,12):
		for k in 24:
			var at: Vector2 = center.position+Vector2.from_angle(k*TAU/24.0)*radius
			if records()[north].production.placement_error("antiair_battery",at,game.mining) == "":
				if aa_spot == Vector2.ZERO: aa_spot = at
				elif unfinished_spot == Vector2.ZERO and at.distance_to(aa_spot) > 30.0: unfinished_spot = at
	check(aa_spot != Vector2.ZERO and unfinished_spot != Vector2.ZERO,faction+" found spots for AA and unfinished Barracks")
	records()[north].production.add_building("antiair_battery",aa_spot,true)
	records()[north].production.add_building("barracks",unfinished_spot,false)
	game.registry.refresh_buildings()
	check(CapturePoints.eligible_buildings(records()[north].production) == 8,faction+" B counts only the 8 operational non-defensive buildings")

	# Move north Infantry onto central -> mid-capture save replay -> complete capture.
	var inf_list: Array = game.player_units().values().filter(func(u): return u.get("variant","") == "infantry" and u.home_site_id == north)
	check(not inf_list.is_empty(),faction+" north infantry exists")
	var inf: Dictionary = inf_list[0]
	inf.position = central_pt.position
	inf.destination = null
	inf.route = PackedVector2Array()
	await step(15.0)
	game._sync_units(0.0)
	check(central_pt.capturing_side == faction and central_pt.capturing_site_id == north and is_equal_approx(central_pt.progress,15.0),faction+" central at 50% mid-capture")
	check(game.map_view.capture_visuals.central.label.text.contains("50%"),faction+" 3D flag label shows 50% progress: "+game.map_view.capture_visuals.central.label.text)

	check(game.save_game("user://two_site_capture.dat"),faction+" mid-capture save succeeds")
	var saved := Save.snapshot(game)
	await step(10.0)
	var expected := state()
	check(game.load_game("user://two_site_capture.dat"),faction+" mid-capture load succeeds")
	await step(10.0)
	check(state() == expected,faction+" exact mid-capture replay")
	central_pt = game.capture_points.points.filter(func(p): return p.id == "central")[0]
	north_pt = game.capture_points.points.filter(func(p): return p.id == "north_pair")[0]
	check(is_equal_approx(central_pt.progress,25.0),faction+" restored progress reached 25s")
	var old := saved.duplicate(true)
	old.version = 59
	var held := state()
	check(Save.restore(game,old) != "" and state() == held,faction+" save 59 rejected atomically")

	await step(6.0)
	check(central_pt.owner == faction and central_pt.credited_site_id == north,faction+" central captured by north")
	game._sync_units(0.0)
	check(game.map_view.capture_visuals.central.label.text.contains(north.replace("_"," ").capitalize()),faction+" 3D flag label shows credited home site")

	# Remove Gold Mines & Miners at both sites to isolate exact capture gold & pop rates while viewing south.
	for site: String in [north,south]:
		records()[site].production.buildings.erase(building(site,"gold_mine").id)
		for m: Dictionary in game.player_units().values().filter(func(u): return u.get("miner",false) and u.home_site_id == site):
			game.forces.controlled_units().erase(m.id)
	game.registry.refresh_buildings()
	inf_list = game.player_units().values().filter(func(u): return u.get("variant","") == "infantry" and u.home_site_id == north)
	inf = inf_list[0]
	inf.position = central_pt.position+Vector2(30,0) # Vacate the capture circle.
	records()[north].economy.gold = 1000.0
	records()[south].economy.gold = 1000.0
	records()[north].economy.population = 100.0
	records()[south].economy.population = 100.0
	press_tab()
	check(game.registry.active == south,faction+" viewing south while north owns central")
	game._refresh()
	check(game.treasury.text.contains("+0.0/min") and game.population_label.text.contains("+20/min"),faction+" south HUD shows no capture bonus")
	await step(30.0)
	# B = 7 remaining operational non-defensive buildings after removing gold_mine (8 -> 7).
	check(is_equal_approx(records()[north].economy.gold,1000.0+10.0*7.0*0.5),faction+" north earned exact 10B gold/min while vacated and south viewed")
	check(is_equal_approx(records()[north].economy.population,100.0+(20.0+7.0)*0.5),faction+" north earned exact B population/min")
	check(records()[south].economy.gold == 1000.0 and is_equal_approx(records()[south].economy.population,100.0+20.0*0.5),faction+" south earned no capture bonus")

	# Stack a second point (north_pair) to verify 2x bonus in HUD and simulation.
	inf.position = north_pt.position
	await step(30.5)
	check(north_pt.owner == faction and north_pt.credited_site_id == north,faction+" north_pair captured by north")
	press_tab()
	game._refresh()
	check(game.treasury.text.contains("+140.0/min") and game.population_label.text.contains("+34/min"),faction+" north HUD shows stacked 2-point bonus (+140 gold/min, +34 pop/min)")

	# Opposing vehicle contests central while north keeps earning; opposing infantry flips it after 30s.
	var opp_id: String = game.forces.add_product("technical",central_pt.position) if faction == "red" else game.forces.add_enemy_product("technical",central_pt.position)
	var north_before: float = records()[north].economy.gold
	await step(10.0)
	check(central_pt.contested and central_pt.owner == faction,faction+" opposing vehicle contests without capturing")
	check(records()[north].economy.gold > north_before+10.0,faction+" north continues earning during contest")
	(game.forces._units if faction == "red" else game.forces._enemies).erase(opp_id)
	var opp_inf_id: String = game.forces.add_product("infantry",central_pt.position) if faction == "red" else game.forces.add_enemy_product("infantry",central_pt.position)
	await step(31.0)
	check(central_pt.owner != faction,faction+" opposing infantry completes recapture after 30s")

	game.free()
	current_scene = null
	await process_frame

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	_rules()
	for faction: String in ["blue","red"]:
		await _world_case(faction)
	Map.configure(false)
	if failures == 0: print("PASS: continuous-map capture points, unit/building eligibility, contest, stacking bonuses, HUD/3D visuals and mid-capture save replay")
	quit(0 if failures == 0 else 1)
