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
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Data = preload("res://campaign/production_data.gd")
const Knowledge = preload("res://campaign/commander/knowledge.gd")
const Orders = preload("res://campaign/commander/orders.gd")
const Recorder = preload("res://campaign/commander/recorder.gd")
const BlueDefender = preload("res://campaign/commander/blue_defender.gd")
const WorldSave = preload("res://world/world_save.gd")
const World = preload("res://shared/world.gd")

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
	["construction_center",Vector2(940,290)],["uav_factory",Vector2(940,320)],["embassy",Vector2(940,255)]]
# Named defensive sites for red engineer works: a line one cell west of red home, with
# the gap at home open (walls at the ends, bunkers either side of the gap).
const RED_SITES := [{"id":"north_wall","position":Vector2(870,250),"works":["wall"]},{"id":"north_bunker","position":Vector2(870,270),"works":["bunker"]},
	{"id":"south_bunker","position":Vector2(870,310),"works":["bunker"]},{"id":"south_wall","position":Vector2(870,330),"works":["wall"]}]
# Chain provided by the "air_base" option (offsets from RED_HOME): Iron Mine -> Steel Mill, Oil Well -> Refinery.
const STRUCTURE_KINDS := ["iron_mine","steel_mill","oil_well","refinery","helo_factory"]
const STRUCTURE_OFFSETS := {"steel_mill":Vector2(75,100),"refinery":Vector2(75,135),"helo_factory":Vector2(-35,-60),"iron_mine":Vector2.ZERO,"oil_well":Vector2.ZERO}
const RED_AIR_CHAIN := [["iron_mine",Vector2(40,100)],["steel_mill",Vector2(75,100)],["oil_well",Vector2(40,135)],["refinery",Vector2(75,135)]]
const AIR_START_FUEL := 200
const AIR_START_STEEL := 4
const RED_DEPOSITS := [["RED-1",Vector2(890,360)],["RED-2",Vector2(830,385)]]
# Blue's economy in the economy scenario: a Gold Mine on its central deposits and a Miner.
const BLUE_ECONOMY_BUILDINGS := [["gold_mine",Vector2(262,333)]]
const BLUE_ECONOMY_FORCE := [["miner",Vector2(262,350)]]
const BLUE_MIX := {"miner":2,"infantry":3,"technical":1,"anti_armor":1}
const RED_START_GOLD := 600.0
const BLUE_START_GOLD := 600.0

var air_base := false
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
var red_diplomacy := Diplomacy.new()
var blue_diplomacy = null
var knowledge := Knowledge.new()
var orders := Orders.new()
var defender: BlueDefender
var recorder: Recorder = null
var tick := 0
var decision := 0
var hashes: Array = [] # [tick, hash] at every decision point
var result := ""
var human_mode := false
var replay_mismatches: Array = [] # Replays only: decisions that fell on a different tick than recorded.
var _last_decision_tick := -100000
var _pending_events: Array = []
var _red_ids: Array = []
var _start_counts := {}
var _built := {"red":0,"blue":0}

func _init(config: Dictionary) -> void:
	scenario = config.get("scenario","probe")
	air_base = bool(config.get("air_base",false))
	time_limit_ticks = roundi(float(config.get("time_limit",TIME_LIMITS[scenario]/float(TICKS_PER_SECOND)))*TICKS_PER_SECOND)
	match_id = config.get("match_id","match")
	match_seed = int(config.get("seed",1))
	provider = config.provider
	if "match_id" in provider:
		provider.match_id = match_id # The external provider keys the model's memory by match.
	blue_replay = config.get("blue_replay",null)
	human_mode = config.has("world")
	if human_mode:
		var game = config.world
		forces = game.forces
		production = game.production_view.production
		blue_economy = game.economy
		mining = game.mining
		blue_diplomacy = game.diplomacy
	forces.theatre = true
	forces.set_drone_economy(blue_economy)
	forces.combat_rng.seed = match_seed
	production.oil.reseed(match_seed)
	red_production.oil.reseed(match_seed)
	if not human_mode:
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
	forces.red_drone_economy = red_economy
	red_economy.income_per_minute = 0.0 # Red earns only from its Gold Mine and Miners.
	# Red imports Steel and the rest through its Embassy under the player's rules.
	red_diplomacy.side = "red"
	red_production.id_prefix = "R"
	for spec: Array in RED_BUILDINGS:
		var id: String = red_production.add_building(spec[0],spec[1],true)
		red_production.buildings[id].rally = RED_HOME
		red_production.buildings[id].rally_set = true
		forces.add_enemy_structure(red_production.buildings[id])
	if air_base:
		# The supply chain an aircraft factory needs. Red has no Bulldozer, Iron/Oil logistics or pipes yet, so the scenario provides it;
		# the commander builds the Helo Factory itself. Fuel for the air wing comes from the shared stock.
		for spec: Array in RED_AIR_CHAIN:
			var at := _open_near(red_production,RED_HOME+spec[1])
			var chain_id: String = red_production.add_building(spec[0],at,true)
			red_production.buildings[chain_id].rally = RED_HOME
			forces.add_enemy_structure(red_production.buildings[chain_id])
		red_economy.stockpiles.fuel = AIR_START_FUEL
		red_economy.stockpiles.steel = maxi(int(red_economy.stockpiles.steel),AIR_START_STEEL)
	elif scenario == "economy":
		for reservoir: Dictionary in red_production.oil.reservoirs:
			if reservoir.position.distance_to(RED_HOME) < 250.0:
				reservoir.known = true # Oil reservoirs near each base are public map features, like deposits.
	for spec: Array in RED_DEPOSITS:
		mining.deposits.append({"id":spec[0],"district":"central","position":spec[1],"owner":"red","capture":0.0})
	for spec: Array in RED_FORCE:
		forces.add_enemy_product(spec[0],spec[1])
	red_diplomacy.initialize_trucks(forces)

func manifest(config: Dictionary) -> Dictionary:
	return {"match_id":match_id,"scenario":scenario,"seed":match_seed,"map":"theatre (Stonecross outpost)","map_seed":match_seed,
		"game_version":str(ProjectSettings.get_setting("application/config/version","dev")),
		"save_version":WorldSave.VERSION,"balance":"built-in defaults",
		"tick_seconds":1.0/TICKS_PER_SECOND,"decision_seconds":DECISION_TICKS/float(TICKS_PER_SECOND),
		"time_limit":time_limit_ticks/float(TICKS_PER_SECOND),
		"commander":provider.describe(),"blue":{"id":"human","input_format":"UI events and world checkpoints"} if human_mode else (blue_replay.describe() if blue_replay != null else defender.describe()),
		"mode":"live" if human_mode else "headless","air_base":air_base,
		"red_force":RED_FORCE if scenario == "economy" else PROBE_FORCE,"red_buildings":RED_BUILDINGS if scenario == "economy" else [],
		"red_deposits":RED_DEPOSITS if scenario == "economy" else [],"red_sites":RED_SITES if scenario == "economy" else [],"red_start_gold":RED_START_GOLD if scenario == "economy" else 0.0,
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
	_red_turn()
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

func _red_turn() -> void:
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

# Income, Miners and both sides' production queues.
func _step_economy(delta: float) -> void:
	if not human_mode:
		blue_economy.step(delta)
		mining.step(delta,forces,production,blue_economy,"blue")
	red_economy.step_population(delta) # Red earns no base income, but its population grows like blue's.
	mining.step(delta,forces,red_production,red_economy,"red")
	for notice: String in red_diplomacy.step(delta,forces,red_economy,red_production):
		_pending_events.append({"kind":"trade","notice":notice,"time":time()})
	for done: Dictionary in red_production.step(delta,_red_builders(),red_economy):
		var id := forces.add_enemy_product(done.product,done.at)
		if id == "":
			continue
		_built.red += 1
		if not (forces._enemies[id].get("miner",false) or forces._enemies[id].get("aircraft",false)): # Aircraft wait on the pad.
			forces._assign_route(forces._enemies[id],done.rally)
		orders.unit_built(done.building,id,time())
		_pending_events.append({"kind":"unit_built","id":id,"product":done.product,"time":time()})
	if human_mode:
		return
	for done: Dictionary in production.step(delta,null,blue_economy):
		var id := forces.add_product(done.product,done.at)
		if id == "":
			continue
		_built.blue += 1
		if not forces._units[id].get("aircraft",false):
			forces.submit_move(id,done.rally)
		defender.posts[id] = done.rally

# Red Bulldozers standing at the building they were sent to build; the production step advances only those projects.
func _red_builders() -> Array:
	var workers := []
	for unit: Dictionary in forces._enemies.values():
		var project: String = unit.get("red_project","")
		if project == "":
			continue
		if not red_production.buildings.has(project) or red_production.operational(project):
			unit["red_project"] = ""
			orders.structure_ended(project,"completed" if red_production.buildings.has(project) else "interrupted","" if red_production.buildings.has(project) else "building destroyed",time())
		elif unit.destination == null:
			workers.append({"position":unit.position,"project":project})
	return workers

# Red mobile formations (not its buildings).
func _red_units(side := "red") -> Dictionary:
	var out := {}
	var roster: Dictionary = forces._enemies if side == "red" else forces._units
	for id: String in roster:
		if not roster[id].get("structure",false):
			out[id] = roster[id]
	return out

# ---------------------------------------------------------------- red decisions

func observation(side := "red", faction_knowledge = null, faction_orders = null) -> Dictionary:
	var known = knowledge if faction_knowledge == null else faction_knowledge
	var issued = orders if faction_orders == null else faction_orders
	var units := []
	for unit: Dictionary in _red_units(side).values():
		var role := "combat"
		if unit.kind == "delivery_truck":
			role = "truck"
		elif unit.get("miner",false):
			role = "miner"
		elif unit.get("builder",false):
			role = "builder"
		elif unit.get("engineer",false):
			role = "engineer"
		elif unit.has("artillery"):
			role = "artillery"
		elif unit.get("unarmed",false):
			role = "support"
		units.append({"id":unit.id,"kind":unit.kind,"product":unit.get("variant",""),"role":role,"position":unit.position,
			"has_drone":unit.get("has_drone",false),"drones":unit.get("drones",{}).duplicate(),"drone_role":unit.get("drone_role",""),
			"aircraft":unit.get("aircraft",false),"helicopter":unit.get("helicopter",false),"landed":unit.get("landed",false),
			"capacity":forces.transport_capacity(unit),"cargo_load":forces.transport_load(unit),"ammo":unit.get("ammo",{}).duplicate(),
			"hp":unit.hp,"max_hp":unit.max_hp,"moving":unit.destination != null,"suppression":float(unit.get("suppression",0.0)),
			"order":issued.order_of(unit.id),"load":float(unit.get("mining",{}).get("load",0.0)),"cover":forces.cover_of(unit)})
	var contacts := []
	var reports := []
	for id: String in known.reports:
		var report: Dictionary = known.reports[id]
		var entry := report.duplicate()
		entry["age"] = time()-float(report.last_seen)
		reports.append(entry)
		if known.visible.has(id):
			contacts.append(id)
	return {"time":time(),"side":side,"own":{"units":units,"economy":_red_economy_view(side),"sites":_red_sites(side)},"contacts":contacts,"reports":reports,
		"objectives":OBJECTIVES.duplicate(true) if side == "red" else [{"id":"enemy_base","kind":"base","position":RED_HOME}],"home":RED_HOME if side == "red" else BASE}

# Red's named defensive sites: what stands or is being built there, and who holds a bunker.
func _red_sites(side := "red") -> Array:
	var out := []
	if scenario != "economy":
		return out
	for original: Dictionary in RED_SITES:
		var spec: Dictionary = original.duplicate(true)
		if side == "blue": spec.position = BASE+Vector2(RED_HOME.x-spec.position.x,spec.position.y-RED_HOME.y)
		var cell: Vector2i = forces.field.cell_at(spec.position)
		var built: String = forces.field.structures.get(cell,"")
		var site: Dictionary = forces.work_sites.get(cell,{})
		var state := "built" if built != "" else ("under_way" if not site.is_empty() else "empty")
		var occupant := ""
		for unit: Dictionary in _red_units(side).values():
			if built == "bunker" and forces.field.cell_at(unit.position) == cell and forces.in_bunker(unit):
				occupant = unit.id
		out.append({"id":spec.id,"position":spec.position,"works":spec.works.duplicate(),"state":state,
			"work":built if built != "" else site.get("kind",""),"remaining":float(site.get("remaining",0.0)),
			"attended":bool(site.get("attended",false)),"occupant":occupant})
	return out

# Red's own economy: gold, buildings and queues, what it can build now, deposits.
func _red_economy_view(side := "red") -> Dictionary:
	if scenario != "economy":
		return {}
	var producer = red_production if side == "red" else production
	var bank = red_economy if side == "red" else blue_economy
	var trade_office = red_diplomacy if side == "red" else blue_diplomacy
	var buildings := []
	var makers := {}
	for building: Dictionary in producer.buildings.values():
		buildings.append({"id":building.id,"kind":building.kind,"position":building.position,"hp":building.hp,"max_hp":building.max_hp,
			"build_remaining":building.build_remaining,"queue":building.queue.map(func(q): return {"product":q.product,"remaining":q.remaining})})
		for product: String in Data.BUILDINGS[building.kind].products:
			if not makers.has(product):
				makers[product] = building
	var catalogue := []
	for product: String in Data.PRODUCTS:
		var spec: Dictionary = Data.PRODUCTS[product]
		var maker: Dictionary = makers.get(product,{})
		var error := "No %s" % Data.BUILDINGS.get(spec.get("building",""),{}).get("name","building") if maker.is_empty() \
			else producer.queue_error(maker.id,product,bank.gold,bank.stockpiles,bank.war_population())
		catalogue.append({"product":product,"building":spec.get("building",""),"cost":float(spec.get("cost",0.0)),
			"seconds":float(spec.get("seconds",0.0)),"error":error})
	var deposits := []
	for deposit: Dictionary in mining.deposits:
		deposits.append({"id":deposit.id,"position":deposit.position,"owner":deposit.owner}) # Map features: public.
	var suppliers := []
	for supplier: String in Diplomacy.SUPPLIERS:
		var terms: Dictionary = Diplomacy.SUPPLIERS[supplier]
		var pending := 0
		for order: Dictionary in trade_office.orders:
			if order.supplier == supplier and order.get("direction","") != "export":
				pending += int(order.quantity)
		suppliers.append({"supplier":supplier,"resource":terms.resource,"meeting_fee":float(terms.meeting_fee),"unit_price":float(terms.unit_price),
			"agreed":bool(trade_office.agreements.get(supplier,false)),"in_transit":pending,"minimum_order":Diplomacy.MIN_ORDER,"order_multiple":Diplomacy.UAS_IMPORT_GROUP if supplier == "uas" else 1,
			"export_prices":Diplomacy.price_options(supplier),"export_agreed":bool(trade_office.export_agreements.get(supplier,false)),"export_fee":Diplomacy.export_fee(),
			"free_stock":trade_office.available_export_stock(supplier,bank) if not Diplomacy.price_options(supplier).is_empty() else 0})
	var structures := []
	if side == "red":
		for kind: String in STRUCTURE_KINDS:
			var spot := _structure_site(kind)
			var why: String = producer.requirement_error(kind)
			if why == "" and producer.buildings.values().any(func(b): return b.kind == kind):
				why = "Already built"
			elif why == "" and spot.is_empty():
				why = "No free site"
			elif why == "" and bank.gold < Data.BUILDINGS[kind].cost:
				why = "Needs %dg" % ceili(Data.BUILDINGS[kind].cost)
			structures.append({"kind":kind,"cost":float(Data.BUILDINGS[kind].cost),"seconds":float(Data.BUILDINGS[kind].seconds),"error":why,
				"position":spot.get("position",Vector2.ZERO)})
	var embassy: bool = producer.buildings.values().any(func(b): return b.kind == "embassy" and producer.operational(b.id))
	var trucks: Array = trade_office.trucks(forces).values()
	return {"gold":bank.gold,"baseline_per_second":mining.baseline_rate(producer),"buildings":buildings,
		"catalogue":catalogue,"structures":structures,"deposits":deposits,"stockpiles":bank.stockpiles.duplicate(),
		"trade":{"embassy":embassy,"suppliers":suppliers,"trucks":trucks.size(),
			"idle_trucks":trucks.filter(func(t): return t.delivery_state == "idle").size()}}

# Where red's next building of `kind` goes: a free Iron deposit, the reservoir for the Oil Well, otherwise open ground near home. {} if none.
func _structure_site(kind: String) -> Dictionary:
	if kind == "iron_mine":
		for deposit: Dictionary in mining.deposits:
			if deposit.get("resource","gold") == "iron" and deposit.owner == "" and deposit.position.distance_to(RED_HOME) < 250.0:
				return {"position":deposit.position}
		return {}
	if kind == "oil_well":
		var best := {}
		for reservoir: Dictionary in red_production.oil.reservoirs:
			if reservoir.known and reservoir.position.distance_to(RED_HOME) < 250.0 					and red_production.buildings.values().all(func(b): return b.position.distance_to(reservoir.position) >= 14.0) 					and (best.is_empty() or reservoir.position.distance_to(RED_HOME) < best.position.distance_to(RED_HOME)):
				best = reservoir
		return {} if best.is_empty() else {"position":best.position}
	return {"position":_open_near(red_production,RED_HOME+STRUCTURE_OFFSETS[kind])}

func _open_near(producer, anchor: Vector2) -> Vector2:
	for ring in 12:
		for k in 8:
			var at := anchor+Vector2.from_angle(TAU*k/8.0)*ring*6.0
			if World.terrain_at(at) == "Open" and World.passable(at,"technical") 					and producer.buildings.values().all(func(b): return b.position.distance_to(at) >= 30.0):
				return at
	return anchor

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
		executions.append(orders.execute(order,seen,forces,time(),{"production":red_production,"economy":red_economy,"diplomacy":red_diplomacy,"mining":mining}))
	if provider.has_method("report"):
		provider.report(issued,executions)
	for record: Dictionary in executions:
		_record("execution",record)
	_record("decisions",{"context":context,"state_hash":fingerprint,"observation":seen,"available_actions":actions,
		"decision":{"orders":issued,"executions":executions},"annotation":choice.get("annotation",""),"provider":choice.get("meta",{})})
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
			"suppression":float(unit.get("suppression",0.0)),"mining":unit.get("mining",{}),"focus":unit.get("focus",""),
			"sa7":unit.get("sa7",false),"aa_cooldown":unit.get("aa_cooldown",0.0)}
	var blue := {}
	for unit: Dictionary in forces._units.values():
		blue[unit.id] = {"kind":unit.kind,"product":unit.get("variant",""),"position":unit.position,"hp":unit.hp,"destination":unit.destination,
			"suppression":float(unit.get("suppression",0.0)),"focus":unit.get("focus",""),
			"sa7":unit.get("sa7",false),"aa_cooldown":unit.get("aa_cooldown",0.0),"sa7_training":unit.get("sa7_training_remaining",0.0),
			"work_cell":unit.get("work_cell"),"work_queue":unit.get("work_queue",[]),"work_queue_error":unit.get("work_queue_error","")}
	var buildings := {}
	for building: Dictionary in production.buildings.values():
		buildings[building.id] = {"kind":building.kind,"position":building.position,"hp":building.hp,"queue":building.queue,"aa_cooldown":building.get("aa_cooldown",0.0),"uav":_manufacturing_state(building)}
	var red_buildings := {}
	for building: Dictionary in red_production.buildings.values():
		red_buildings[building.id] = {"kind":building.kind,"position":building.position,"hp":building.hp,"queue":building.queue,"aa_cooldown":building.get("aa_cooldown",0.0),"uav":_manufacturing_state(building)}
	return {"time":time(),"red":red,"blue":blue,"buildings":buildings,"red_buildings":red_buildings,
		"blue_oil":production.oil.export_state(),"red_oil":red_production.oil.export_state(),
		"economy":{"red_gold":red_economy.gold,"blue_gold":blue_economy.gold,"blue_income":blue_economy.income_per_minute,"red_mined":mining.delivered,
			"red_population":red_economy.population,"blue_population":blue_economy.population,"red_share":red_economy.economy_share,"blue_share":blue_economy.economy_share},
		"deposits":mining.deposits.map(func(d): return {"id":d.id,"owner":d.owner}),
		"rounds_in_flight":forces.rounds.size(),"red_knowledge":knowledge.export_state(),"orders":orders.export_state(),
		"red_stockpiles":red_economy.stockpiles.duplicate(),"red_trade":red_diplomacy.export_state(),
		"blue_stockpiles":blue_economy.stockpiles.duplicate(),"blue_trade":blue_diplomacy.export_state() if blue_diplomacy != null else {},
		"works":forces.work_sites.duplicate(true),"structures":forces.field.structures.duplicate(),"wall_axes":forces.wall_axes.duplicate()}

# Include per-factory allocations and partial units in both sides' replay state.
func _manufacturing_state(building: Dictionary) -> Dictionary:
	if building.kind != "uav_factory": return {}
	var state := {"allocation":building.get("uav_allocation",{}).duplicate(true),"level":building.get("uav_level",1),"upgrade":building.get("upgrade_remaining",0.0)}
	for size: String in Data.UAV_SIZES:
		for role: String in Data.UAV_ROLES:
			var key := Data.uav_stock_key(size,role)+"_progress"
			state[key] = building.get(key,0.0)
	return state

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
