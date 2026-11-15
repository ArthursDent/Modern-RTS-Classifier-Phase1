extends RefCounted

# A headless commander match (planning/enemy-commander.md):
# observation -> commander -> structured order -> simulation -> outcome.
#
# Scenarios:
# - "probe" (slice 1): a fixed red force (a scout technical and two rifle formations)
#   against the blue starting base and force. No economy.
# - "economy" (slice 2): red has a base in the east (Barracks, Vehicle Factory, Gold Mine,
#   Construction Center, UAV Factory), two red deposits, Miners that haul gold, and
#   build_unit over the player's full catalogue. Blue earns income and its scripted
#   defender replaces losses. Ends when either base is destroyed, or at the time limit.
#
# Red is driven by a decision provider (scripted commander or replay); blue by the
# scripted defender or by replayed blue orders. Fixed 1/60 s steps, built-in balance
# values (not the workbook) and one seed make a match reproducible. Every decision is
# recorded with what red knew, what it could do, what it chose and what happened;
# full state goes to the evaluation record only.

const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Mining = preload("res://campaign/mining.gd")
const Data = preload("res://campaign/production_data.gd")
const Knowledge = preload("res://campaign/commander/knowledge.gd")
const Orders = preload("res://campaign/commander/orders.gd")
const Recorder = preload("res://campaign/commander/recorder.gd")
const BlueDefender = preload("res://campaign/commander/blue_defender.gd")
const WorldSave = preload("res://world/world_save.gd")

const TICKS_PER_SECOND := 60
const DECISION_TICKS := 600 # 10 s of simulation time.
const EVENT_GAP_TICKS := 60 # Event decisions at most once per second.
const BLUE_TICKS := 120 # The scripted defender looks every 2 s.
const KNOWLEDGE_TICKS := 30 # Red looks every 0.5 s.
const OUTCOME_TICKS := 600
const TIME_LIMITS := {"probe":60*480,"economy":60*900}
const HOME_REACH := 15.0
const BASE := Vector2(212,321) # The blue base objective: the centre of the starting buildings.
const RED_HOME := Vector2(890,290)
const BLUE_FORCE := [["infantry",Vector2(196,257)],["technical",Vector2(291,302)]]
const BLUE_BUILDINGS := [["barracks",Vector2(202,315)],["vehicle_factory",Vector2(222,315)],["construction_center",Vector2(212,333)]]
const OBJECTIVES := [{"id":"enemy_base","kind":"base","position":BASE}]
# Slice 1: plain enemy formations.
const PROBE_FORCE := [["technical",Vector2(900,290)],["rifle",Vector2(900,250)],["rifle",Vector2(900,330)]]
# Slice 2: sheet formations, a base and deposits (open ground east of the Stonecross woods).
const RED_FORCE := [["technical",Vector2(895,280)],["infantry",Vector2(895,300)],["miner",Vector2(905,330)]]
const RED_BUILDINGS := [["barracks",Vector2(915,240)],["vehicle_factory",Vector2(915,265)],["gold_mine",Vector2(915,335)],
	["construction_center",Vector2(940,290)],["uav_factory",Vector2(940,320)]]
const RED_DEPOSITS := [["RED-1",Vector2(890,360)],["RED-2",Vector2(830,385)]]
# Blue's economy in the economy scenario: a Gold Mine on its central deposits and a Miner.
const BLUE_ECONOMY_BUILDINGS := [["gold_mine",Vector2(262,333)]]
const BLUE_ECONOMY_FORCE := [["miner",Vector2(262,350)]]
const BLUE_MIX := {"miner":2,"infantry":3,"technical":1,"anti_armor":1}
const RED_START_GOLD := 600.0
const BLUE_START_GOLD := 600.0
const RED_STOCK := 100000 # Red's own steel and munitions industry is not modelled: imports never limit it.

var scenario := "probe"
var time_limit_ticks := 0
var match_id := ""
var match_seed := 1
var provider # decide(observation, actions, context) -> {"orders","annotation"}
var blue_replay = null # a replay provider for blue, or null for the scripted defender
var forces := Forces.new()
var production := Production.new() # blue
var red_production := Production.new()
var blue_economy := Economy.new()
var red_economy := Economy.new()
var mining := Mining.new()
var knowledge := Knowledge.new()
var orders := Orders.new()
var defender: BlueDefender
var recorder: Recorder = null
var tick := 0
var decision := 0
var hashes: Array = [] # [tick, hash] at every decision point
var result := ""
var replay_mismatches: Array = [] # Replays only: decisions that fell on a different tick than recorded.
var _last_decision_tick := -100000
var _pending_events: Array = []
var _red_ids: Array = []
var _start_counts := {}
var _built := {"red":0,"blue":0}

func _init(config: Dictionary) -> void:
	scenario = config.get("scenario","probe")
	time_limit_ticks = roundi(float(config.get("time_limit",TIME_LIMITS[scenario]/float(TICKS_PER_SECOND)))*TICKS_PER_SECOND)
	match_id = config.get("match_id","match")
	match_seed = int(config.get("seed",1))
	provider = config.provider
	blue_replay = config.get("blue_replay",null)
	forces.theatre = true
	forces.combat_rng.seed = match_seed
	for spec: Array in BLUE_FORCE:
		forces.add_product(spec[0],spec[1])
	for spec: Array in BLUE_BUILDINGS:
		production.add_building(spec[0],spec[1],true)
	forces.set_world_buildings(production.buildings)
	if scenario == "economy":
		_set_up_red_economy()
	else:
		var number := 1
		for spec: Array in PROBE_FORCE:
			var unit: Dictionary = forces._unit("E-%02d" % number,spec[0],spec[1])
			forces._enemies[unit.id] = unit
			number += 1
	forces._update_observations()
	defender = BlueDefender.new(BASE,forces,BLUE_MIX if scenario == "economy" else {})
	_red_ids = _red_units().keys()
	_start_counts = {"red":_red_ids.size(),"blue":forces._units.size(),"red_hp":_hp(_red_units()),"blue_hp":_hp(forces._units)}
	if config.get("record",true):
		recorder = Recorder.new()
		if not recorder.open(match_id,manifest(config)):
			push_error("Commander match: cannot write %s" % match_id)
			recorder = null

func _set_up_red_economy() -> void:
	blue_economy.gold = BLUE_START_GOLD
	for spec: Array in BLUE_ECONOMY_BUILDINGS:
		production.add_building(spec[0],spec[1],true)
	for spec: Array in BLUE_ECONOMY_FORCE:
		forces.add_product(spec[0],spec[1])
	red_economy.gold = RED_START_GOLD
	red_economy.income_per_minute = 0.0 # Red earns only from its Gold Mine and Miners.
	for resource: String in red_economy.stockpiles:
		red_economy.stockpiles[resource] = RED_STOCK
	red_production.id_prefix = "R"
	for spec: Array in RED_BUILDINGS:
		var id: String = red_production.add_building(spec[0],spec[1],true)
		red_production.buildings[id].rally = RED_HOME
		red_production.buildings[id].rally_set = true
		forces.add_enemy_structure(red_production.buildings[id])
	for spec: Array in RED_DEPOSITS:
		mining.deposits.append({"id":spec[0],"district":"central","position":spec[1],"owner":"red","capture":0.0})
	for spec: Array in RED_FORCE:
		forces.add_enemy_product(spec[0],spec[1])

func manifest(config: Dictionary) -> Dictionary:
	return {"match_id":match_id,"scenario":scenario,"seed":match_seed,"map":"theatre (Stonecross outpost)","map_seed":match_seed,
		"game_version":str(ProjectSettings.get_setting("application/config/version","dev")),
		"save_version":WorldSave.VERSION,"balance":"built-in defaults",
		"tick_seconds":1.0/TICKS_PER_SECOND,"decision_seconds":DECISION_TICKS/float(TICKS_PER_SECOND),
		"time_limit":time_limit_ticks/float(TICKS_PER_SECOND),
		"commander":provider.describe(),"blue":blue_replay.describe() if blue_replay != null else defender.describe(),
		"red_force":RED_FORCE if scenario == "economy" else PROBE_FORCE,"red_buildings":RED_BUILDINGS if scenario == "economy" else [],
		"red_deposits":RED_DEPOSITS if scenario == "economy" else [],"red_start_gold":RED_START_GOLD if scenario == "economy" else 0.0,
		"blue_force":BLUE_FORCE+(BLUE_ECONOMY_FORCE if scenario == "economy" else []),
		"blue_buildings":BLUE_BUILDINGS+(BLUE_ECONOMY_BUILDINGS if scenario == "economy" else []),"objectives":OBJECTIVES,
		"replay_of":config.get("replay_of",""),"recorded_at":Time.get_datetime_string_from_system(true)}

func time() -> float:
	return tick/float(TICKS_PER_SECOND)

# Play to the end. Returns {"result", "decisions", "hashes", "time", "built", "replay_mismatches"}.
func run() -> Dictionary:
	knowledge.update(forces,time())
	while result == "":
		_step()
	_outcome(true)
	if recorder != null:
		recorder.close()
	return {"result":result,"decisions":decision,"hashes":hashes,"time":time(),"built":_built.duplicate(),"replay_mismatches":replay_mismatches}

func _step() -> void:
	if tick % KNOWLEDGE_TICKS == 0:
		for id: String in knowledge.update(forces,time()):
			_pending_events.append({"kind":"first_contact","id":id,"time":time()})
	orders.track(forces,time())
	for event: Dictionary in orders.drain_events():
		_record("execution",event)
		_pending_events.append({"kind":"order_"+event.status,"order":event.order,"type":event.type,"time":event.time})
	for id: String in _red_ids:
		if not forces._enemies.has(id):
			_pending_events.append({"kind":"unit_lost","id":id,"time":time()})
	_red_ids = _red_units().keys()
	for id: String in red_production.buildings.keys():
		if not forces._enemies.has(id):
			red_production.buildings.erase(id)
			orders.building_lost(id,time())
			_pending_events.append({"kind":"building_lost","id":id,"time":time()})
	var scheduled := tick % DECISION_TICKS == 0
	var by_event := not _pending_events.is_empty() and tick-_last_decision_tick >= EVENT_GAP_TICKS
	if scheduled or by_event:
		_decide("tick" if scheduled else "event")
	_blue()
	if tick % OUTCOME_TICKS == 0:
		_outcome(false)
	_check_end()
	if result != "":
		return
	var delta := 1.0/TICKS_PER_SECOND
	if scenario == "economy":
		_step_economy(delta)
	forces.step(delta)
	tick += 1

# Income, Miners and both sides' production queues.
func _step_economy(delta: float) -> void:
	blue_economy.step(delta)
	mining.step(delta,forces,production,blue_economy,"blue")
	mining.step(delta,forces,red_production,red_economy,"red")
	for done: Dictionary in red_production.step(delta):
		var id := forces.add_enemy_product(done.product,done.at)
		if id == "":
			continue
		_built.red += 1
		if not forces._enemies[id].get("miner",false):
			forces._assign_route(forces._enemies[id],done.rally)
		orders.unit_built(done.building,id,time())
		_pending_events.append({"kind":"unit_built","id":id,"product":done.product,"time":time()})
	for done: Dictionary in production.step(delta):
		var id := forces.add_product(done.product,done.at)
		if id == "":
			continue
		_built.blue += 1
		forces.submit_move(id,done.rally)
		defender.posts[id] = done.rally

# Red mobile formations (not its buildings).
func _red_units() -> Dictionary:
	var out := {}
	for id: String in forces._enemies:
		if not forces._enemies[id].get("structure",false):
			out[id] = forces._enemies[id]
	return out

# ---------------------------------------------------------------- red decisions

func observation() -> Dictionary:
	var units := []
	for unit: Dictionary in _red_units().values():
		var role := "combat"
		if unit.get("miner",false):
			role = "miner"
		elif unit.get("builder",false):
			role = "builder"
		elif unit.get("unarmed",false) or unit.has("artillery"):
			role = "support"
		units.append({"id":unit.id,"kind":unit.kind,"product":unit.get("variant",""),"role":role,"position":unit.position,
			"hp":unit.hp,"max_hp":unit.max_hp,"moving":unit.destination != null,"suppression":float(unit.get("suppression",0.0)),
			"order":orders.order_of(unit.id),"load":float(unit.get("mining",{}).get("load",0.0))})
	var contacts := []
	var reports := []
	for id: String in knowledge.reports:
		var report: Dictionary = knowledge.reports[id]
		var entry := report.duplicate()
		entry["age"] = time()-float(report.last_seen)
		reports.append(entry)
		if knowledge.visible.has(id):
			contacts.append(id)
	return {"time":time(),"side":"red","own":{"units":units,"economy":_red_economy_view()},"contacts":contacts,"reports":reports,
		"objectives":OBJECTIVES.duplicate(true),"home":RED_HOME}

# Red's own economy: gold, buildings and queues, what it can build now, deposits.
func _red_economy_view() -> Dictionary:
	if scenario != "economy":
		return {}
	var buildings := []
	var makers := {}
	for building: Dictionary in red_production.buildings.values():
		buildings.append({"id":building.id,"kind":building.kind,"position":building.position,"hp":building.hp,"max_hp":building.max_hp,
			"queue":building.queue.map(func(q): return {"product":q.product,"remaining":q.remaining})})
		for product: String in Data.BUILDINGS[building.kind].products:
			if not makers.has(product):
				makers[product] = building
	var catalogue := []
	for product: String in Data.PRODUCTS:
		var spec: Dictionary = Data.PRODUCTS[product]
		var maker: Dictionary = makers.get(product,{})
		var error := "No %s" % Data.BUILDINGS.get(spec.get("building",""),{}).get("name","building") if maker.is_empty() \
			else red_production.queue_error(maker.id,product,red_economy.gold,red_economy.stockpiles)
		catalogue.append({"product":product,"building":spec.get("building",""),"cost":float(spec.get("cost",0.0)),
			"seconds":float(spec.get("seconds",0.0)),"error":error})
	var deposits := []
	for deposit: Dictionary in mining.deposits:
		deposits.append({"id":deposit.id,"position":deposit.position,"owner":deposit.owner}) # Map features: public.
	return {"gold":red_economy.gold,"baseline_per_second":mining.baseline_rate(red_production),"buildings":buildings,
		"catalogue":catalogue,"deposits":deposits}

func _decide(trigger: String) -> void:
	var seen := observation()
	var actions := Orders.available(seen)
	var fingerprint := state_hash()
	hashes.append([tick,fingerprint])
	var context := {"match_id":match_id,"time":time(),"tick":tick,"decision":decision,"trigger":trigger,
		"events":_pending_events.duplicate(true)}
	var choice: Dictionary = provider.decide(seen,actions,context)
	if choice.get("missing",false) or (choice.has("recorded_tick") and int(choice.recorded_tick) != tick):
		replay_mismatches.append({"decision":decision,"tick":tick,"recorded_tick":choice.get("recorded_tick",-1)})
	var issued: Array = choice.get("orders",[])
	var executions := []
	for order: Dictionary in issued:
		executions.append(orders.execute(order,seen,forces,time(),{"production":red_production,"economy":red_economy}))
	for record: Dictionary in executions:
		_record("execution",record)
	_record("decisions",{"context":context,"state_hash":fingerprint,"observation":seen,"available_actions":actions,
		"decision":{"orders":issued,"executions":executions},"annotation":choice.get("annotation","")})
	_record("evaluation",{"tick":tick,"decision":decision,"state_hash":fingerprint,"world":full_state()})
	_record("inputs",{"tick":tick,"side":"red","decision":decision,"orders":issued})
	decision += 1
	_last_decision_tick = tick
	_pending_events.clear()

# ---------------------------------------------------------------- blue

func _blue() -> void:
	var issued: Array
	if blue_replay != null:
		issued = blue_replay.blue_orders(tick)
	elif tick % BLUE_TICKS == 0:
		issued = defender.decide(forces,production,blue_economy if scenario == "economy" else null)
	else:
		return
	if issued.is_empty():
		return
	for order: Dictionary in issued:
		BlueDefender.apply(order,forces,production,blue_economy)
	if blue_replay == null:
		_record("inputs",{"tick":tick,"side":"blue","orders":issued})

# ---------------------------------------------------------------- outcome

func _check_end() -> void:
	if scenario == "economy":
		if red_production.buildings.is_empty():
			result = "red_base_destroyed"
		elif production.buildings.is_empty():
			result = "blue_base_destroyed"
		elif tick >= time_limit_ticks:
			result = "timeout"
		return
	if forces._enemies.is_empty():
		result = "red_destroyed"
	elif production.buildings.is_empty():
		result = "blue_base_destroyed"
	elif forces._enemies.values().all(func(e): return orders.order_of(e.id).get("type","") == "withdraw" and e.position.distance_to(RED_HOME) <= HOME_REACH):
		result = "red_withdrew"
	elif tick >= time_limit_ticks:
		result = "timeout"

func _outcome(final: bool) -> void:
	var red_units := _red_units()
	_record("outcome",{"tick":tick,"time":time(),"final":final,"result":result,
		"red":{"formations":red_units.size(),"built":_built.red,"lost":_start_counts.red+_built.red-red_units.size(),"hp":_hp(red_units),
			"buildings":red_production.buildings.size(),"building_hp":_hp(red_production.buildings)},
		"blue":{"formations":forces._units.size(),"built":_built.blue,"lost":_start_counts.blue+_built.blue-forces._units.size(),"hp":_hp(forces._units),
			"buildings":production.buildings.size(),"building_hp":_hp(production.buildings)},
		"resources":{"red_gold":red_economy.gold,"blue_gold":blue_economy.gold,"red_mined":mining.delivered},
		"territory":{"red_deposits":mining.deposits.filter(func(d): return d.owner == "red").size(),
			"blue_deposits":mining.deposits.filter(func(d): return d.owner == "blue").size(),"red_reports":knowledge.reports.size()}})

static func _hp(roster: Dictionary) -> float:
	var total := 0.0
	for unit: Dictionary in roster.values():
		total += float(unit.hp)
	return total

# ---------------------------------------------------------------- state

# Everything, both sides: for analysis only, never given to a commander.
func full_state() -> Dictionary:
	var red := {}
	for unit: Dictionary in _red_units().values():
		red[unit.id] = {"kind":unit.kind,"product":unit.get("variant",""),"position":unit.position,"hp":unit.hp,"destination":unit.destination,
			"suppression":float(unit.get("suppression",0.0)),"mining":unit.get("mining",{})}
	var blue := {}
	for unit: Dictionary in forces._units.values():
		blue[unit.id] = {"kind":unit.kind,"product":unit.get("variant",""),"position":unit.position,"hp":unit.hp,"destination":unit.destination,
			"suppression":float(unit.get("suppression",0.0)),"focus":unit.get("focus","")}
	var buildings := {}
	for building: Dictionary in production.buildings.values():
		buildings[building.id] = {"kind":building.kind,"position":building.position,"hp":building.hp,"queue":building.queue}
	var red_buildings := {}
	for building: Dictionary in red_production.buildings.values():
		red_buildings[building.id] = {"kind":building.kind,"position":building.position,"hp":building.hp,"queue":building.queue}
	return {"time":time(),"red":red,"blue":blue,"buildings":buildings,"red_buildings":red_buildings,
		"economy":{"red_gold":red_economy.gold,"blue_gold":blue_economy.gold,"blue_income":blue_economy.income_per_minute,"red_mined":mining.delivered},
		"deposits":mining.deposits.map(func(d): return {"id":d.id,"owner":d.owner}),
		"rounds_in_flight":forces.rounds.size(),"red_knowledge":knowledge.export_state(),"orders":orders.export_state()}

# A fingerprint of the whole simulation, for replay checks.
func state_hash() -> String:
	var state := full_state()
	state["rng"] = forces.combat_rng.state
	state["rounds"] = forces.rounds
	state["clock"] = forces.combat_clock
	state["epoch"] = blue_economy._epoch_remaining
	return var_to_str(state).sha256_text()

func _record(key: String, row: Dictionary) -> void:
	if recorder != null:
		recorder.write(key,row)
