extends RefCounted

# Structured commander orders (planning/enemy-commander.md, slice 1). The commander
# addresses its own formations by id and names its targets; this file lists what is
# legal now, validates an order, carries it out on the simulation and follows it
# until it completes or is interrupted.
#
# An order: {"type", "units": [ids], "target": name, "params": {}}
# Target names: an objective id ("enemy_base"), "home", or "contact:<id>" for a
# dated report the faction holds.

const TYPES := ["scout_area","attack_objective","defend_position","withdraw","hold"]
const UNAVAILABLE := {"build_unit":"No red economy yet (slice 2)"}
const ARRIVED := 8.0 # Map units: a unit this close to its order's point has arrived.

var next_id := 1
var orders := {} # order id -> {"id","type","units","target","point","status","issued","ended","reason"}
var assigned := {} # unit id -> order id
var events: Array[Dictionary] = [] # {"order","status","reason","time"} since the last drain

# The legal orders now: eligible units, valid targets, costs and constraints.
static func available(observation: Dictionary) -> Dictionary:
	var units: Array = observation.own.units.map(func(u): return u.id)
	var targets: Array = observation.objectives.map(func(o): return o.id)
	var contacts: Array = observation.reports.map(func(r): return "contact:"+r.id)
	var legal := []
	if not units.is_empty():
		legal.append({"type":"scout_area","units":units,"targets":targets+contacts,"cost":{},"constraints":"Moves without stopping to fire"})
		legal.append({"type":"attack_objective","units":units,"targets":targets+contacts,"cost":{},"constraints":"Moves, stopping to fire at anything in reach"})
		legal.append({"type":"defend_position","units":units,"targets":targets+contacts+["home"],"cost":{},"constraints":"Moves there, then holds and fires"})
		legal.append({"type":"withdraw","units":units,"targets":["home"],"cost":{},"constraints":"Returns home without stopping to fire"})
		legal.append({"type":"hold","units":units,"targets":[],"cost":{},"constraints":"Stops and fires at anything in reach"})
	var unavailable := []
	for type: String in UNAVAILABLE:
		unavailable.append({"type":type,"reason":UNAVAILABLE[type]})
	return {"orders":legal,"unavailable":unavailable}

# The point a target name stands for, or null.
static func resolve(target: String, observation: Dictionary) -> Variant:
	if target == "home":
		return observation.home
	for objective: Dictionary in observation.objectives:
		if objective.id == target:
			return objective.position
	if target.begins_with("contact:"):
		var id := target.substr(8)
		for report: Dictionary in observation.reports:
			if report.id == id:
				return report.position
	return null

# Empty string when the order is legal against `observation`, otherwise why not.
static func validate(order: Dictionary, observation: Dictionary) -> String:
	var type: String = order.get("type","")
	if UNAVAILABLE.has(type):
		return UNAVAILABLE[type]
	if not TYPES.has(type):
		return "Unknown order type %s" % type
	var units: Array = order.get("units",[])
	if units.is_empty():
		return "No units assigned"
	var own: Array = observation.own.units.map(func(u): return u.id)
	for id in units:
		if not own.has(id):
			return "Unit %s is not available" % id
	if type == "hold":
		return ""
	if type == "withdraw" and order.get("target","home") != "home":
		return "Withdraw goes home"
	if resolve(order.get("target",""),observation) == null:
		return "Unknown target %s" % order.get("target","")
	return ""

# Validate and carry out. Returns the execution record ("accepted" or "rejected").
func execute(order: Dictionary, observation: Dictionary, forces, time: float) -> Dictionary:
	var error := validate(order,observation)
	var id := "O-%03d" % next_id
	next_id += 1
	if error != "":
		return {"order":id,"status":"rejected","reason":error,"time":time}
	var type: String = order.type
	var target: String = order.get("target","home" if type == "withdraw" else "")
	var point: Variant = null if type == "hold" else resolve(target,observation)
	for unit_id: String in order.units:
		_release(unit_id,time)
		assigned[unit_id] = id
		var unit: Dictionary = forces._enemies[unit_id]
		unit["disengage"] = type in ["scout_area","withdraw"]
		if point == null:
			unit.destination = null
			unit.route = PackedVector2Array()
		elif not forces._assign_route(unit,point):
			unit.destination = null
			unit.route = PackedVector2Array()
	orders[id] = {"id":id,"type":type,"units":order.units.duplicate(),"target":target,"point":point,
		"status":"accepted","issued":time,"ended":-1.0,"reason":""}
	if type == "hold":
		_end(id,"completed","",time)
	return {"order":id,"status":"accepted","reason":"","time":time}

# A unit given a new order leaves its old one; an order left with no units was superseded.
func _release(unit_id: String, time: float) -> void:
	var previous: String = assigned.get(unit_id,"")
	if previous == "" or not orders.has(previous):
		return
	var old: Dictionary = orders[previous]
	old.units.erase(unit_id)
	if old.units.is_empty() and old.status == "accepted":
		_end(previous,"interrupted","superseded",time)

func _end(id: String, status: String, reason: String, time: float) -> void:
	var order: Dictionary = orders[id]
	order.status = status
	order.reason = reason
	order.ended = time
	events.append({"order":id,"type":order.type,"status":status,"reason":reason,"time":time})

# Follow every open order: completed when its surviving units have arrived,
# interrupted when they are all lost.
func track(forces, time: float) -> void:
	for id: String in orders:
		var order: Dictionary = orders[id]
		if order.status != "accepted":
			continue
		var alive: Array = order.units.filter(func(u): return forces._enemies.has(u))
		if alive.is_empty():
			_end(id,"interrupted","units lost",time)
			continue
		if order.point != null and alive.all(func(u): return forces._enemies[u].destination == null and forces._enemies[u].position.distance_to(order.point) <= ARRIVED):
			_end(id,"completed","",time)
		elif order.point != null and alive.all(func(u): return forces._enemies[u].destination == null and forces._enemies[u].position.distance_to(order.point) > ARRIVED):
			_end(id,"interrupted","no route",time)

func drain_events() -> Array[Dictionary]:
	var out := events.duplicate()
	events.clear()
	return out

# The current order of each unit, for the observation.
func order_of(unit_id: String) -> Dictionary:
	var id: String = assigned.get(unit_id,"")
	if id == "" or not orders.has(id):
		return {}
	var order: Dictionary = orders[id]
	return {"order":id,"type":order.type,"target":order.target,"status":order.status}

func export_state() -> Dictionary:
	return {"next_id":next_id,"orders":orders.duplicate(true),"assigned":assigned.duplicate()}
