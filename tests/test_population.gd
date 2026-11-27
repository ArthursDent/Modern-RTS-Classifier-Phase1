extends SceneTree

# Reworked population mechanics (planning/population.md):
# - Workbook settings & updated Personnel values
# - Total population vs Working-Age pool (+20/min total, +10/min working-age; 2x via Subsidize Birthrate)
# - Building placement costs 20 Working-Age (cancel refunds all 20), operational non-CC Decommission returns workers,
#   enemy building destruction permanently kills staffed workers
# - Recruiting past 0 Working-Age drains staffed buildings evenly (5% speed penalty per missing worker, 0/20 = 0%),
#   auto-refills understaffed buildings before surplus accumulates, and Demobilize refunds floor(personnel * hp / max_hp)
# - World HUD/UI (no slider, live rates, Subsidize Birthrate, Decommission, Demobilize), save v61, and Red Commander parity.

const Balance = preload("res://campaign/balance.gd")
const Data = preload("res://campaign/production_data.gd")
const Economy = preload("res://campaign/economy.gd")
const Production = preload("res://campaign/production.gd")
const Forces = preload("res://campaign/forces.gd")
const Mining = preload("res://campaign/mining.gd")
const Fuel = preload("res://campaign/fuel.gd")
const Training = preload("res://campaign/training.gd")
const Save = preload("res://world/world_save.gd")
const Match = preload("res://campaign/commander/match.gd")
const SAVE_PATH := "user://test_population_v61.dat"

class NoOpProvider extends RefCounted:
	func describe() -> Dictionary: return {"id":"noop"}
	func decide(_o: Dictionary, _a: Dictionary, _c: Dictionary) -> Dictionary: return {"orders":[]}

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_workbook_and_personnel()
	_test_growth_and_subsidy()
	_test_building_staffing_cancel_and_decommission()
	_test_drain_speed_and_refill()
	_test_demobilize_rules()
	await _test_world_ui_destruction_and_save()
	_test_commander_match()
	if failures == 0:
		print("PASS test_population")
	quit(0 if failures == 0 else 1)

func _test_workbook_and_personnel() -> void:
	check(Balance.load_workbook(),"Workbook loads cleanly")
	check(is_equal_approx(Data.SETTINGS.population_start,300.0) and is_equal_approx(Data.SETTINGS.population_working_start,150.0),"Starting Total 300 and Working-Age 150")
	check(is_equal_approx(Data.SETTINGS.population_growth,20.0) and is_equal_approx(Data.SETTINGS.building_staff,20.0),"Growth 20/min and building staff 20")
	check(is_equal_approx(Data.SETTINGS.birthrate_subsidy_cost,200.0) and is_equal_approx(Data.SETTINGS.birthrate_subsidy_seconds,180.0),"Subsidize Birthrate costs 200g for 180s")
	var expected := {
		"infantry":12, "engineer":12,
		"drone_infantry":8, "abrams":8, "bradley":8, "bmp2":8, "apc":8, "chinook":8, "artillery_155":8,
		"technical":4, "anti_armor":4, "engineer_technical":4, "artillery_105":4, "ew_vehicle":4, "s300":4, "apache":4, "uas_team_medium":4, "uas_team_large":4,
		"miner":2, "bulldozer":2, "f18":2, "commander":1,
	}
	for id: String in expected:
		check(int(Data.PRODUCTS[id].personnel) == int(expected[id]),"%s personnel is %d (got %s)" % [id,expected[id],Data.PRODUCTS[id].personnel])

func _test_growth_and_subsidy() -> void:
	var economy := Economy.new()
	check(is_equal_approx(economy.population,300.0) and economy.working_age_count() == 150,"Initial Total 300 and Working-Age 150")
	economy.step(60.0)
	check(is_equal_approx(economy.population,320.0) and is_equal_approx(economy.working_age,160.0),"1 min base growth adds +20 Total and +10 Working-Age")
	economy.gold = 500.0
	check(economy.subsidize_error() == "" and economy.subsidize_birthrate(),"Subsidize Birthrate succeeds with 500g")
	check(is_equal_approx(economy.gold,300.0) and is_equal_approx(economy.subsidize_remaining,180.0),"Subsidize Birthrate spends 200g for 180s")
	check(economy.subsidize_error() != "" and not economy.subsidize_birthrate(),"Cannot re-trigger Subsidize Birthrate while active")
	economy.step(60.0)
	check(is_equal_approx(economy.population,360.0) and is_equal_approx(economy.working_age,180.0),"Subsidized growth adds +40 Total and +20 Working-Age in 60s")
	economy.step(130.0) # 120s subsidized (+80 total/+40 working) + 10s normal (+20/6 total, +10/6 working)
	check(economy.subsidize_remaining == 0.0 and is_equal_approx(economy.population,443.3333) and is_equal_approx(economy.working_age,221.6667),"Subsidy expires at 180s and resumes base growth")
	economy.gold = 150.0
	check(economy.subsidize_error() != "" and not economy.subsidize_birthrate(),"Subsidize Birthrate requires 200g")

func _test_building_staffing_cancel_and_decommission() -> void:
	var economy := Economy.new()
	var production := Production.new()
	var cc := production.add_building("construction_center",Vector2(200,200),true)
	check(production.buildings[cc].workers == 20 and economy.working_age_count() == 150,"Starter CC starts at 20/20 without touching starting 150 Working-Age")
	var spot := Vector2(260,200)
	check(production.placement_error("barracks",spot,null,15.0).find("20 workers") >= 0,"Placement requires 20 Working-Age workers")
	var b_id := production.place("barracks",spot,economy)
	check(b_id != "" and economy.working_age_count() == 130 and production.buildings[b_id].workers == 20,"Placing Barracks deducts 20 Working-Age immediately")
	check(production.cancel_site(b_id,economy) and economy.working_age_count() == 150 and not production.buildings.has(b_id),"Cancelling unfinished site refunds all 20 Working-Age")
	# Place and finish two Barracks; check Decommission rules.
	economy.gold = 1000.0
	b_id = production.place("barracks",spot,economy)
	production.buildings[b_id].build_remaining = 0.0
	var b2_pos := Vector2(320,200)
	var m_id := production.place("barracks",b2_pos,economy)
	production.buildings[m_id].build_remaining = 0.0
	check(economy.working_age_count() == 110,"Two new buildings take 40 Working-Age (110 remaining)")
	check(production.decommission_error(cc) != "" and not production.decommission(cc,economy),"Construction Center cannot be decommissioned")
	check(production.decommission_error(m_id) == "" and production.decommission(m_id,economy),"Operational Barracks decommissions")
	check(not production.buildings.has(m_id) and economy.working_age_count() == 130,"Decommission removes Barracks and returns its 20 staffed workers")
	check(is_equal_approx(economy.gold,1000.0-2.0*Data.BUILDINGS.barracks.cost),"Decommission gives no Gold refund")
	# Decommissioning returns workers to understaffed buildings before Working-Age.
	production.buildings[cc].workers = 14
	production.buildings[b_id].workers = 16
	economy.working_age = 0.0
	var v_id := production.add_building("barracks",Vector2(380,200),true)
	check(production.decommission(v_id,economy) and production.buildings[cc].workers == 20 and production.buildings[b_id].workers == 20 and economy.working_age_count() == 10,"Decommission refills CC(+6) & Barracks(+4) first, returning remaining 10 to Working-Age")

func _test_drain_speed_and_refill() -> void:
	var economy := Economy.new()
	economy.gold = 5000.0
	economy.working_age = 10.0
	var production := Production.new()
	var mining := Mining.new(0)
	var cc := production.add_building("construction_center",Vector2(200,200),true)
	var b1 := production.add_building("barracks",Vector2(260,200),true)
	var b2 := production.add_building("barracks",Vector2(320,200),true)
	var mine := production.add_building("gold_mine",Vector2(380,200),true)
	var mill := production.add_building("steel_mill",Vector2(440,200),true)
	var well_pos: Vector2 = production.oil.reservoirs[0].position
	var well := production.add_building("oil_well",well_pos,true)
	# 6 operational buildings * 20 = 120 staffed + 10 Working-Age = 130 available.
	check(production.available_population(economy) == 130,"Available population combines Working-Age + staffed building workers")
	check(production.queue(b1,"infantry",economy),"Recruiting 12-person infantry spends 10 Working-Age and drains 2 from buildings")
	check(economy.working_age_count() == 0,"Working-Age is exhausted to 0")
	var total_staffed := production.staffed_workers()
	check(total_staffed == 118,"2 workers drained across the 6 staffed buildings (%d)" % total_staffed)
	# Drain 6 buildings down to 10/20 (50% speed).
	production.buildings[b1].queue.clear()
	for id: String in [cc,b1,b2,mine,mill,well]:
		production.buildings[id].workers = 10
	check(is_equal_approx(production.staff_speed(production.buildings[b1]),0.5),"10/20 staffing gives 50% speed")
	check(is_equal_approx(mining.baseline_rate(production),0.5*Mining.BASELINE),"Gold Mine baseline scales linearly with staffing (got %.3f)" % mining.baseline_rate(production))
	var well_cell: Vector2i = production.OilNetwork.cell(well_pos)
	var ref_cell := well_cell
	for d: Vector2i in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]:
		var candidate := well_cell+d
		if production.oil.edge_clear(well_cell,candidate):
			ref_cell = candidate
			break
	var ref_pos: Vector2 = production.oil.centre(ref_cell)
	var ref := production.add_building("refinery",ref_pos,true)
	production.buildings[ref].workers = 10
	check(production.oil.build([well_cell,ref_cell],economy) == "","Well connected to Refinery")
	for cell: Vector2i in production.oil.sites: production.oil.pipes[cell] = true # Stands in for the Bulldozer.
	production.oil.sites.clear()
	production.oil.revision += 1
	check(is_equal_approx(Fuel.production_per_minute(production),3.0),"Oil Well + Refinery output scales to 50%% (3.0/min, got %.3f)" % Fuel.production_per_minute(production))
	production.buildings.erase(ref)
	check(production.queue(b1,"infantry",economy),"Can still queue at 50% staffing when enough staffed workers exist")
	production.buildings[b1].workers = 10 # Pin to 10/20 (50% speed) for timing check.
	var build_time: float = Data.PRODUCTS.infantry.seconds
	var ready := production.step(build_time*0.5,null,economy)
	check(ready.is_empty(),"Half staffing does not finish infantry in half the normal time")
	ready = production.step(build_time*1.6,null,economy)
	check(ready.size() == 1,"Half staffing finishes infantry after 2x build time")
	# Drain all buildings to 0/20 and check 0% stall + "Needs 12 population" refusal.
	for id: String in [cc,b1,b2,mine,mill,well]:
		production.buildings[id].workers = 0
	economy.working_age = 0.0
	check(production.staff_speed(production.buildings[b1]) == 0.0,"0/20 staffing stalls building speed at 0%")
	check(production.queue_error(b1,"infantry",economy.gold,economy.stockpiles,float(production.available_population(economy))) == "Needs 12 population","0/20 total blocks recruiting with 'Needs 12 population'")
	# Adding population splits half into Working-Age: +120 Total (+60 Working-Age) refills 10 into each of the 6 buildings before surplus accumulates.
	economy.add_population(120.0,production)
	check(production.staffed_workers() == 60 and economy.working_age_count() == 0,"+120 Total (+60 Working-Age) goes into understaffed buildings (10 each) before surplus accumulates")
	var min_w := 20
	var max_w := 0
	for id: String in [cc,b1,b2,mine,mill,well]:
		min_w = mini(min_w,int(production.buildings[id].workers))
		max_w = maxi(max_w,int(production.buildings[id].workers))
	check(min_w == 10 and max_w == 10,"Refill distributes workers evenly across understaffed buildings (%d..%d)" % [min_w,max_w])
	economy.add_population(150.0,production) # +75 Working-Age: 60 to fill all 6 to 20/20, remaining 15 to Working-Age.
	check(production.staffed_workers() == 120 and economy.working_age_count() == 15,"Surplus past 20/20 across all buildings stays in Working-Age")

func _test_demobilize_rules() -> void:
	var economy := Economy.new()
	var production := Production.new()
	var b_id := production.add_building("barracks",Vector2(240,240),true)
	production.buildings[b_id].workers = 12 # Understaffed by 8
	economy.working_age = 0.0
	var forces := Forces.new()
	var inf_full := forces.add_product("infantry",Vector2(100,100))
	var inf_half := forces.add_product("infantry",Vector2(140,100))
	forces._units[inf_half].hp = forces._units[inf_half].max_hp*0.5
	var cmd := forces.add_product("commander",Vector2(180,100))
	forces._units[cmd].hp = forces._units[cmd].max_hp*0.4
	var apc := forces.add_product("apc",Vector2(220,100))
	forces._units[apc].cargo = [inf_full]
	check(forces.demobilize_error(apc) != "" and forces.demobilize(apc,economy,production) == -1,"Cannot demobilize carrier holding troops")
	forces._units[apc].cargo.clear()
	check(forces.demobilize(inf_full,economy,production) == 12,"Demobilizing full-HP infantry returns 12 workers")
	check(production.buildings[b_id].workers == 20 and economy.working_age_count() == 4,"Returned workers refill Barracks (+8) then leave 4 Working-Age")
	check(forces.demobilize(inf_half,economy,production) == 6,"Demobilizing 50% HP infantry returns floor(12*0.5)=6 workers")
	check(economy.working_age_count() == 10,"Working-Age rises by 6 after Barracks is full")
	check(forces.demobilize(cmd,economy,production) == 0,"Damaged 1-personnel commander below 100% HP returns floor(0.4)=0 workers")
	check(not forces._units.has(inf_full) and not forces._units.has(cmd),"Demobilized units are removed from forces")

func _test_world_ui_destruction_and_save() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	# Confirm slider removal and initial HUD label.
	check(game.get("economy_slider") == null and game.get("economy_share_label") == null,"Old economy slider removed from World HUD")
	game._update_population()
	check(game.population_label.text.begins_with("Population 300 (+20/min)  ·  Working-Age 150 (+10/min)"),"HUD displays Total + Working-Age with live growth rates (%s)" % game.population_label.text)
	# Select starter Construction Center -> Subsidize Birthrate shown, Decommission hidden.
	var cc_id := ""
	for id: String in view.production.buildings:
		cc_id = id
		break
	view.select(cc_id)
	check(view.subsidize_button.visible and not view.subsidize_button.disabled,"Subsidize Birthrate button visible and enabled on Construction Center")
	check(not view.decommission_button.visible,"Decommission hidden on Construction Center")
	view.subsidize_birthrate()
	game._update_population()
	check(game.population_label.text.find("Birthrate 2x") >= 0 and view.subsidize_button.disabled,"Subsidizing birthrate shows Birthrate 2x in HUD and disables re-trigger")
	# Place and complete a Barracks via ProductionView, verify 20 workers deducted and Decommission visible.
	game.economy.gold = 2000.0
	var b_id: String = view.production.place("barracks",Vector2(280,333),game.economy)
	check(b_id != "" and game.economy.working_age_count() == 130,"Placing Barracks deducts 20 Working-Age in world")
	view.production.buildings[b_id].build_remaining = 0.0
	view.sync(0.0)
	view.select(b_id)
	check(view.decommission_button.visible and view.decommission_button.text.find("+20 workers") >= 0,"Decommission button visible on operational Barracks (%s)" % view.decommission_button.text)
	view.decommission_selected()
	check(not view.production.buildings.has(b_id) and game.economy.working_age_count() == 150,"Decommission button removes Barracks and refunds 20 workers")
	# Build another Barracks, destroy it via hostile fire -> workers die (not refunded to Working-Age, deducted from Total).
	var b2: String = view.production.place("barracks",Vector2(300,333),game.economy)
	view.production.buildings[b2].build_remaining = 0.0
	view.production.buildings[b2].hp = 1.0
	view.production.buildings[b2].armor = 0.0
	view.sync(0.0)
	game.forces.set_world_buildings(view.production.buildings)
	var killer: String = game.forces.add_enemy_product("infantry",Vector2(308,333))
	var total_before: float = game.economy.population
	var wa_before: int = game.economy.working_age_count()
	check(wa_before == 130,"130 Working-Age before b2 destruction")
	for _i in 60:
		if not view.production.buildings.has(b2):
			break
		game._physics_process(1.0/60.0)
	game.forces._enemies.erase(killer)
	check(not view.production.buildings.has(b2),"Destroyed player Barracks removed")
	check(game.economy.working_age_count() == wa_before and game.economy.population <= total_before-19.0,"Building destruction kills staffed workers permanently (Total %f -> %f, WA %d)" % [total_before,game.economy.population,game.economy.working_age_count()])
	# Select starter infantry -> Demobilize button shows +12 workers and works through world.demobilize_selected().
	var inf_id := ""
	for id: String in game.forces._units:
		var u: Dictionary = game.forces._units[id]
		if u.get("variant","") == "infantry" or u.get("kind","") == "rifle":
			inf_id = id
			break
	check(inf_id != "","Starter infantry present")
	game.selected_id = inf_id
	game.selected_group.assign([inf_id])
	view.select("")
	view.refresh()
	check(view.demobilize_button.visible and view.demobilize_button.text.find("+12 workers") >= 0,"Demobilize button visible for selected unit (%s)" % view.demobilize_button.text)
	game.demobilize_selected()
	check(not game.forces._units.has(inf_id) and game.economy.working_age_count() == wa_before+12,"Demobilize removes unit and restores 12 Working-Age")
	# Save v61 & restore preserves population, working_age, subsidize_remaining, and building workers.
	view.production.buildings[cc_id].workers = 14
	var saved_wa: float = game.economy.working_age
	var saved_sub: float = game.economy.subsidize_remaining
	check(Save.save(game,SAVE_PATH),"Save v61 succeeds")
	game.economy.population = 99.0
	game.economy.working_age = 5.0
	game.economy.subsidize_remaining = 0.0
	view.production.buildings[cc_id].workers = 20
	var load_err: String = Save.load_into(game,SAVE_PATH)
	check(load_err == "","Restore succeeds (%s)" % load_err)
	check(is_equal_approx(game.economy.working_age,saved_wa) and is_equal_approx(game.economy.subsidize_remaining,saved_sub) and view.production.buildings[cc_id].workers == 14,"Restore preserves Working-Age, subsidize timer, and per-building workers")
	DirAccess.remove_absolute(SAVE_PATH)
	game.queue_free()

func _test_commander_match() -> void:
	var m := Match.new({"scenario":"economy","seed":101,"record":false,"condition":"contested","win":"construction_center","provider":NoOpProvider.new(),"schedule":false})
	var side := {"production":m.red_production,"economy":m.red_economy,"diplomacy":m.red_diplomacy,"mining":m.mining}
	m.red_economy.gold = 400.0
	var r: Dictionary = m.orders.execute({"type":"subsidize_birthrate"},m.observation("red"),m.forces,0.0,side)
	check(r.status == "accepted" and is_equal_approx(m.red_economy.gold,200.0) and is_equal_approx(m.red_economy.subsidize_remaining,180.0),"Red commander can execute subsidize_birthrate")
	# Red building destruction kills its workers without refunding.
	var red_b := m.red_production.add_building("barracks",Vector2(1800,300),true)
	m.forces.add_enemy_structure(m.red_production.buildings[red_b])
	var workers := int(m.red_production.buildings[red_b].get("workers",20))
	var total_before: float = m.red_economy.population
	var wa_before: float = m.red_economy.working_age
	m.forces._enemies.erase(red_b)
	m._step()
	check(not m.red_production.buildings.has(red_b) and absf(m.red_economy.working_age-wa_before) < 0.5 and m.red_economy.population <= total_before-workers+0.5,"Red building destruction kills staffed workers cleanly")
