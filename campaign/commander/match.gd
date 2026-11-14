extends RefCounted

# A headless commander match (planning/enemy-commander.md, slice 1):
# observation -> commander -> structured order -> simulation -> outcome.
#
# Red: a fixed force (a scout technical and two rifle formations) driven by a
# decision provider (scripted commander or replay). Blue: the starting base and
# force, driven by the scripted defender or by replayed blue orders. Fixed 1/60 s
# steps, built-in balance values (not the workbook) and one seed make a match
# reproducible. Every decision is recorded with what red knew, what it could do,
# what it chose and what happened; full state goes to the evaluation record only.

const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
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
const TIME_LIMIT_TICKS := 60*480
const HOME_REACH := 15.0
const BASE := Vector2(212,321) # The blue base objective: the centre of the starting buildings.
const RED_HOME := Vector2(900,290)
const RED_FORCE := [["technical",Vector2(900,290)],["rifle",Vector2(900,250)],["rifle",Vector2(900,330)]]
const BLUE_FORCE := [["infantry",Vector2(196,257)],["technical",Vector2(291,302)]]
const BLUE_BUILDINGS := [["barracks",Vector2(202,315)],["vehicle_factory",Vector2(222,315)],["construction_center",Vector2(212,333)]]
const OBJECTIVES := [{"id":"enemy_base","kind":"base","position":BASE}]

var match_id := ""
var match_seed := 1
var provider # decide(observation, actions, context) -> {"orders","annotation"}
var blue_replay = null # a replay provider for blue, or null for the scripted defender
var forces := Forces.new()
var production := Production.new()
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
var _blue_ids: Array = []
var _start_counts := {}

func _init(config: Dictionary) -> void:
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
	var number := 1
	for spec: Array in RED_FORCE:
		var unit: Dictionary = forces._unit("E-%02d" % number,spec[0],spec[1])
		forces._enemies[unit.id] = unit
		number += 1
	forces._update_observations()
	defender = BlueDefender.new(BASE,forces)
	_red_ids = forces._enemies.keys()
	_blue_ids = forces._units.keys()
	_start_counts = {"red":_red_ids.size(),"blue":_blue_ids.size(),"red_hp":_hp(forces._enemies),"blue_hp":_hp(forces._units)}
	if config.get("record",true):
		recorder = Recorder.new()
		if not recorder.open(match_id,manifest(config)):
			push_error("Commander match: cannot write %s" % match_id)
			recorder = null

func manifest(config: Dictionary) -> Dictionary:
	return {"match_id":match_id,"seed":match_seed,"map":"theatre (Stonecross outpost)","map_seed":match_seed,
		"game_version":str(ProjectSettings.get_setting("application/config/version","dev")),
		"save_version":WorldSave.VERSION,"balance":"built-in defaults",
		"tick_seconds":1.0/TICKS_PER_SECOND,"decision_seconds":DECISION_TICKS/float(TICKS_PER_SECOND),
		"commander":provider.describe(),"blue":blue_replay.describe() if blue_replay != null else defender.describe(),
		"red_force":RED_FORCE,"blue_force":BLUE_FORCE,"blue_buildings":BLUE_BUILDINGS,"objectives":OBJECTIVES,
		"replay_of":config.get("replay_of",""),"recorded_at":Time.get_datetime_string_from_system(true)}

func time() -> float:
	return tick/float(TICKS_PER_SECOND)

# Play to the end. Returns {"result", "decisions", "hashes", "time"}.
func run() -> Dictionary:
	knowledge.update(forces,time())
	while result == "":
		_step()
	_outcome(true)
	if recorder != null:
		recorder.close()
	return {"result":result,"decisions":decision,"hashes":hashes,"time":time(),"replay_mismatches":replay_mismatches}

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
	_red_ids = _red_ids.filter(func(id): return forces._enemies.has(id))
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
	forces.step(1.0/TICKS_PER_SECOND)
	tick += 1

# ---------------------------------------------------------------- red decisions

func observation() -> Dictionary:
	var units := []
	for unit: Dictionary in forces._enemies.values():
		units.append({"id":unit.id,"kind":unit.kind,"position":unit.position,"hp":unit.hp,"max_hp":unit.max_hp,
			"moving":unit.destination != null,"suppression":float(unit.get("suppression",0.0)),"order":orders.order_of(unit.id)})
	var contacts := []
	var reports := []
	for id: String in knowledge.reports:
		var report: Dictionary = knowledge.reports[id]
		var entry := report.duplicate()
		entry["age"] = time()-float(report.last_seen)
		reports.append(entry)
		if knowledge.visible.has(id):
			contacts.append(id)
	return {"time":time(),"side":"red","own":{"units":units,"economy":{}},"contacts":contacts,"reports":reports,
		"objectives":OBJECTIVES.duplicate(true),"home":RED_HOME}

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
		executions.append(orders.execute(order,seen,forces,time()))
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
		issued = defender.decide(forces)
	else:
		return
	if issued.is_empty():
		return
	for order: Dictionary in issued:
		BlueDefender.apply(order,forces)
	if blue_replay == null:
		_record("inputs",{"tick":tick,"side":"blue","orders":issued})

# ---------------------------------------------------------------- outcome

func _check_end() -> void:
	if forces._enemies.is_empty():
		result = "red_destroyed"
	elif production.buildings.is_empty():
		result = "blue_base_destroyed"
	elif forces._enemies.values().all(func(e): return orders.order_of(e.id).get("type","") == "withdraw" and e.position.distance_to(RED_HOME) <= HOME_REACH):
		result = "red_withdrew"
	elif tick >= TIME_LIMIT_TICKS:
		result = "timeout"

func _outcome(final: bool) -> void:
	_record("outcome",{"tick":tick,"time":time(),"final":final,"result":result,
		"red":{"formations":forces._enemies.size(),"lost":_start_counts.red-forces._enemies.size(),"hp":_hp(forces._enemies),"hp_lost":_start_counts.red_hp-_hp(forces._enemies)},
		"blue":{"formations":forces._units.size(),"lost":_start_counts.blue-forces._units.size(),"hp":_hp(forces._units),"hp_lost":_start_counts.blue_hp-_hp(forces._units),
			"buildings":production.buildings.size(),"building_hp":_hp(production.buildings)},
		"resources":{},"territory":{"red_reports":knowledge.reports.size()}})

static func _hp(roster: Dictionary) -> float:
	var total := 0.0
	for unit: Dictionary in roster.values():
		total += float(unit.hp)
	return total

# ---------------------------------------------------------------- state

# Everything, both sides: for analysis only, never given to a commander.
func full_state() -> Dictionary:
	var red := {}
	for unit: Dictionary in forces._enemies.values():
		red[unit.id] = {"kind":unit.kind,"position":unit.position,"hp":unit.hp,"destination":unit.destination,"suppression":float(unit.get("suppression",0.0))}
	var blue := {}
	for unit: Dictionary in forces._units.values():
		blue[unit.id] = {"kind":unit.kind,"position":unit.position,"hp":unit.hp,"destination":unit.destination,"suppression":float(unit.get("suppression",0.0)),"focus":unit.get("focus","")}
	var buildings := {}
	for building: Dictionary in production.buildings.values():
		buildings[building.id] = {"kind":building.kind,"position":building.position,"hp":building.hp}
	return {"time":time(),"red":red,"blue":blue,"buildings":buildings,"rounds_in_flight":forces.rounds.size(),
		"red_knowledge":knowledge.export_state(),"orders":orders.export_state()}

# A fingerprint of the whole simulation, for replay checks.
func state_hash() -> String:
	var state := full_state()
	state["rng"] = forces.combat_rng.state
	state["rounds"] = forces.rounds
	state["clock"] = forces.combat_clock
	return var_to_str(state).sha256_text()

func _record(key: String, row: Dictionary) -> void:
	if recorder != null:
		recorder.write(key,row)
