extends RefCounted

# Gold mining: visible deposits, Miner Vehicles that load at a deposit and haul to a
# Gold Mine, and the Gold Mine's slow baseline income. Design agreed 2026-11-13:
# a Gold Mine can go anywhere, so haul distance is the only reason to build it close.
# Deposits are infinite for now. All numbers are provisional playtest values.
const World = preload("res://shared/world.gd")
static var BASELINE := 0.5 # Gold per second from each operational Gold Mine, with or without miners.
static var LOAD_RATE := 2.5 # Gold per second while a Miner is at a deposit (sheet: 5g per second).
static var CAPACITY := 50.0 # Gold per trip.
const DEPOSIT_REACH := 6.0 # Map units from a deposit's centre at which a Miner can load.
const MINE_REACH := 8.0 # Map units from a Gold Mine's centre at which a Miner can unload.
const DEPOSIT_SIZE := Vector2(28,22) # Metres: the size of a building.
const GOLD_MINE := "gold_mine"

# District-local positions, a few per district (all on open ground).
const DEPOSIT_SITES := {
	"north": [Vector2(100,200), Vector2(180,160), Vector2(140,400)],
	"central": [Vector2(300,230), Vector2(320,335), Vector2(180,300)],
	"south": [Vector2(100,200), Vector2(140,280), Vector2(180,240)],
}

# Iron (economy design, 2026-11-14). Iron deposits are infinite and seeded: each side has three
# candidate sites close to its base and the seed picks two. A deposit is claimed by building an Iron
# Mine on it. Miners haul Iron Ore from a claimed deposit to a Steel Mill, which refines
# ORE_PER_STEEL ore into one Steel every STEEL_SECONDS and adds it to the shared Steel stockpile.
static var ORE_RATE := 1.25 # Iron Ore per second while a Miner loads at an iron deposit.
static var ORE_PER_STEEL := 25.0
static var STEEL_SECONDS := 10.0
const IRON_MINE := "iron_mine"
const STEEL_MILL := "steel_mill"
const IRON_SITES := {
	"blue": [Vector2(150,335), Vector2(262,295), Vector2(168,362)],
	"red": [Vector2(870,215), Vector2(930,200), Vector2(900,400)],
}

# Apply the live settings (workbook or defaults).
static func apply_settings(settings: Dictionary) -> void:
	BASELINE = settings.gold_mine_income
	LOAD_RATE = settings.miner_load_rate
	CAPACITY = settings.miner_capacity
	ORE_RATE = settings.ore_load_rate
	ORE_PER_STEEL = settings.ore_per_steel
	STEEL_SECONDS = settings.steel_seconds

# Deposit ownership (user, 2026-11-14): Miners load only at deposits the player owns.
# The central deposits start owned; the rest start neutral. Infantry given a Capture
# order take a deposit by standing on it, stopped and unopposed, for CAPTURE_SECONDS.
# Progress resets when no capturer is there. (Enemy recapture: not yet, no enemy does it.)
const CAPTURE_SECONDS := 20.0
const CAPTURE_REACH := 10.0 # Map units from a deposit's centre.
const CONTEST_REACH := 40.0 # An enemy this close stops the capture.
const START_OWNED := ["central"]

var deposits: Array[Dictionary] = [] # {"id","district","position","owner","capture"} in theatre coordinates.
var delivered := 0.0 # Gold hauled by miners so far.
var ore_delivered := 0.0 # Iron Ore hauled to Steel Mills so far.
var steel_made := 0
var baseline_earned := 0.0
var captured: Array[String] = [] # Deposit ids captured during the last step (for notices).

func _init(map_seed := 0) -> void:
	for district: String in DEPOSIT_SITES:
		var number := 1
		for local: Vector2 in DEPOSIT_SITES[district]:
			deposits.append({"id":"%s-%d" % [district.substr(0,3).to_upper(),number],
				"district":district,"position":World.to_theatre(district,local),
				"owner":"blue" if START_OWNED.has(district) else "","capture":0.0,"resource":"gold"})
			number += 1
	# Two of each side's three iron sites, chosen by the seed (seed 0 takes the first two).
	var offset := 0
	for side: String in ["blue","red"]:
		var sites: Array = IRON_SITES[side]
		var first := (map_seed+offset) % sites.size()
		for k in 2:
			deposits.append({"id":"IRN-%s%d" % [side.substr(0,1).to_upper(),k+1],"district":"central",
				"position":sites[(first+k) % sites.size()],"owner":"","capture":0.0,"resource":"iron"})
		offset += 1

func export_state() -> Dictionary:
	var owners := {}
	for deposit: Dictionary in deposits:
		owners[deposit.id] = [deposit.owner,deposit.capture]
	return {"owners":owners,"delivered":delivered,"baseline":baseline_earned,"ore":ore_delivered,"steel":steel_made}

func import_state(state: Dictionary) -> void:
	for deposit: Dictionary in deposits:
		var saved: Array = state.owners.get(deposit.id,["",0.0])
		deposit.owner = saved[0]
		deposit.capture = saved[1]
	delivered = state.delivered
	baseline_earned = state.baseline
	ore_delivered = state.ore
	steel_made = state.steel

func deposit_by_id(id: String) -> Dictionary:
	for deposit: Dictionary in deposits:
		if deposit.id == id:
			return deposit
	return {}

# The nearest deposit of `resource` to `from`; with `owner`, only deposits that side owns.
func nearest_deposit(from: Vector2, owner := "*", resource := "gold") -> Dictionary:
	var best := {}
	for deposit: Dictionary in deposits:
		if deposit.get("resource","gold") != resource:
			continue
		if owner != "*" and deposit.owner != owner:
			continue
		if best.is_empty() or deposit.position.distance_to(from) < best.position.distance_to(from):
			best = deposit
	return best

# Player order: infantry `unit` goes to capture `deposit`. Returns an error text or "".
func order_capture(unit: Dictionary, deposit: Dictionary, forces) -> String:
	if unit.get("kind","") != "rifle" or unit.get("drone_role","") != "":
		return "Only infantry can capture"
	if deposit.is_empty():
		return "No gold deposit there"
	if deposit.owner == "blue":
		return "That deposit is already yours"
	if unit.position.distance_to(deposit.position) > CAPTURE_REACH*0.5 and not forces.submit_move(unit.id,deposit.position):
		return "Cannot reach the deposit"
	unit["capture"] = deposit.id
	return ""

# The unclaimed deposit of `resource` within DEPOSIT_REACH of `at` (where an Iron Mine may go), or {}.
func free_deposit(resource: String, at: Vector2) -> Dictionary:
	for deposit: Dictionary in deposits:
		if deposit.get("resource","gold") == resource and deposit.owner == "" and deposit.position.distance_to(at) <= DEPOSIT_REACH:
			return deposit
	return {}

func _step_captures(delta: float, forces) -> void:
	captured.clear()
	for deposit: Dictionary in deposits:
		if deposit.owner == "blue" or deposit.get("resource","gold") != "gold":
			continue
		var holding := false
		for unit: Dictionary in forces._units.values():
			if unit.get("capture","") == deposit.id and unit.destination == null and unit.position.distance_to(deposit.position) <= CAPTURE_REACH:
				holding = true
				break
		var contested: bool = forces._enemies.values().any(func(e): return e.position.distance_to(deposit.position) <= CONTEST_REACH)
		if not holding:
			deposit.capture = 0.0
		elif not contested:
			deposit.capture += delta
			if deposit.capture >= CAPTURE_SECONDS:
				deposit.owner = "blue"
				deposit.capture = 0.0
				captured.append(deposit.id)
				for unit: Dictionary in forces._units.values():
					if unit.get("capture","") == deposit.id:
						unit.erase("capture")

# The operational building of `kind` nearest `from`, or an empty dictionary.
func nearest_operational(production, kind: String, from: Vector2) -> Dictionary:
	var best := {}
	for building: Dictionary in production.buildings.values():
		if building.kind != kind or not production.operational(building.id):
			continue
		if best.is_empty() or building.position.distance_to(from) < best.position.distance_to(from):
			best = building
	return best

# The operational Gold Mine nearest `from`, or an empty dictionary.
func nearest_gold_mine(production, from: Vector2) -> Dictionary:
	return nearest_operational(production,GOLD_MINE,from)

# Where a Miner of `resource` delivers: a Gold Mine for gold, a Steel Mill for Iron Ore.
func nearest_sink(production, resource: String, from: Vector2) -> Dictionary:
	return nearest_operational(production,STEEL_MILL if resource == "iron" else GOLD_MINE,from)

# A Miner's resource is what the mine that built it produces; the mine tags it once.
static func resource_of_mine(kind: String) -> String:
	return "iron" if kind == IRON_MINE else "gold"

static func load_rate(resource: String) -> float:
	return ORE_RATE if resource == "iron" else LOAD_RATE

func operational_mines(production) -> int:
	return production.buildings.values().filter(func(b): return b.kind == GOLD_MINE and production.operational(b.id)).size()

# Gold per second from baselines alone (the miners' deliveries come in bursts).
func baseline_rate(production) -> float:
	return BASELINE*operational_mines(production)

# Seconds a full trip takes, ignoring terrain, for a miner at `miner` (a quick guide for the UI).
func trip_estimate(deposit: Vector2, mine: Vector2, speed: float) -> float:
	return CAPACITY/LOAD_RATE+2.0*deposit.distance_to(mine)/speed

# `side` "red" runs the enemy commander's economy (slice 2): red Miners in
# `forces._enemies`, red's Gold Mines in `production`, red-owned deposits, red gold.
func step(delta: float, forces, production, economy, side := "blue") -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	var earned := baseline_rate(production)*delta
	economy.gold += earned
	if side == "blue":
		baseline_earned += earned
		_step_captures(delta,forces)
	var roster: Dictionary = forces._enemies if side == "red" else forces._units
	for unit: Dictionary in roster.values():
		if unit.get("miner",false):
			_work(unit,delta,forces,production,economy,side)
	_step_mills(delta,production,economy)

# Each operational Steel Mill refines its stored ore: ORE_PER_STEEL ore becomes 1 Steel, at most one every
# STEEL_SECONDS. The Steel joins the side's shared stockpile.
func _step_mills(delta: float, production, economy) -> void:
	for building: Dictionary in production.buildings.values():
		if building.kind != STEEL_MILL or not production.operational(building.id):
			continue
		if building.get("ore",0.0) < ORE_PER_STEEL - 0.000001:
			building["refining"] = 0.0
			continue
		building["refining"] = building.get("refining",0.0)+delta
		if building.refining >= STEEL_SECONDS - 0.000001:
			building.refining = 0.0
			building.ore -= ORE_PER_STEEL
			economy.add_stock("steel",1)
			steel_made += 1

# Miner state machine: idle -> to_deposit -> loading -> to_mine -> (deliver) -> idle.
# A player move order interrupts a trip; the miner resumes when it stops moving. A Miner works the
# resource of the mine that built it: gold to a Gold Mine, Iron Ore to a Steel Mill.
func _work(unit: Dictionary, delta: float, forces, production, economy, side := "blue") -> void:
	if not unit.has("mining"):
		unit["mining"] = {"state":"idle","load":0.0,"goal":Vector2.ZERO}
	var job: Dictionary = unit.mining
	var resource: String = unit.get("resource","gold")
	match job.state:
		"idle":
			if unit.destination != null:
				return # A manual move is under way.
			if job.load >= CAPACITY - 0.000001:
				_haul(unit,job,forces,production)
			else:
				_go_to_deposit(unit,job,forces,production)
		"to_deposit":
			if _arrived(unit,job,forces,DEPOSIT_REACH):
				job.state = "loading"
		"loading":
			if unit.destination != null:
				job.state = "idle" # Ordered away mid-load; the load so far is kept.
				return
			job.load = minf(CAPACITY,job.load+load_rate(resource)*delta)
			if job.load >= CAPACITY - 0.000001:
				_haul(unit,job,forces,production)
		"to_mine":
			if _arrived(unit,job,forces,MINE_REACH):
				_deliver(unit,job,production,economy,resource)
				job.state = "idle"

# Unload at the nearest sink: gold goes straight to the treasury; ore goes into the Steel Mill's store.
func _deliver(unit: Dictionary, job: Dictionary, production, economy, resource: String) -> void:
	if resource == "iron":
		var mill := nearest_sink(production,resource,unit.position)
		if mill.is_empty():
			return # The mill was lost; keep the load.
		mill["ore"] = mill.get("ore",0.0)+job.load
		ore_delivered += job.load
	else:
		economy.gold += job.load
		delivered += job.load
	job.load = 0.0

# Player order: haul the current partial load to the nearest sink now. Returns an error text or "".
func deliver_early(unit: Dictionary, forces, production) -> String:
	var resource: String = unit.get("resource","gold")
	if not unit.has("mining") or unit.mining.load < 1.0:
		return "Nothing to deliver"
	if nearest_sink(production,resource,unit.position).is_empty():
		return "No Steel Mill to deliver to" if resource == "iron" else "No Gold Mine to deliver to"
	_haul(unit,unit.mining,forces,production)
	return "" if unit.mining.state == "to_mine" else "Cannot reach the delivery point"

# Gold: the owned deposit nearest the Gold Mine. Iron: a deposit whose Iron Mine stands finished,
# nearest the Steel Mill. A Miner with no sink to deliver to stays idle.
func _go_to_deposit(unit: Dictionary, job: Dictionary, forces, production) -> void:
	var resource: String = unit.get("resource","gold")
	var mine := nearest_sink(production,resource,unit.position)
	if mine.is_empty():
		return
	var deposit := {}
	if resource == "iron":
		deposit = _worked_iron_deposit(production,mine.position,_side_of(unit,forces))
	else:
		deposit = nearest_deposit(mine.position,_side_of(unit,forces))
	if deposit.is_empty():
		return
	_dispatch(unit,job,forces,"to_deposit",deposit.position)

# The deposit nearest `from` that `side` owns and that has an operational Iron Mine on it.
func _worked_iron_deposit(production, from: Vector2, side: String) -> Dictionary:
	var best := {}
	for deposit: Dictionary in deposits:
		if deposit.get("resource","gold") != "iron" or deposit.owner != side:
			continue
		if production.buildings.values().all(func(b): return b.kind != IRON_MINE or b.position.distance_to(deposit.position) > 1.0 or not production.operational(b.id)):
			continue
		if best.is_empty() or deposit.position.distance_to(from) < best.position.distance_to(from):
			best = deposit
	return best

func _haul(unit: Dictionary, job: Dictionary, forces, production) -> void:
	var mine := nearest_sink(production,unit.get("resource","gold"),unit.position)
	if mine.is_empty():
		job.state = "idle"
		return
	_dispatch(unit,job,forces,"to_mine",mine.position)

func _dispatch(unit: Dictionary, job: Dictionary, forces, state: String, goal: Vector2) -> void:
	job.state = state
	job.goal = goal
	if unit.position.distance_to(goal) > 0.0 and not _move(unit,goal,forces):
		job.state = "idle"

# True once the miner is within reach. A destination other than the job's goal means the
# player redirected the miner, which drops the trip back to idle (the load is kept).
func _arrived(unit: Dictionary, job: Dictionary, forces, reach: float) -> bool:
	if unit.position.distance_to(job.goal) <= reach:
		_move(unit,unit.position,forces) # Stop here.
		return true
	if unit.destination == null:
		if not _move(unit,job.goal,forces):
			job.state = "idle"
	elif unit.destination != job.goal:
		job.state = "idle"
	return false

static func _side_of(unit: Dictionary, forces) -> String:
	return "red" if forces._enemies.has(unit.id) else "blue"

# Player Miners take a player move order; red Miners are routed directly.
static func _move(unit: Dictionary, goal: Vector2, forces) -> bool:
	if forces._units.has(unit.id):
		return forces.submit_move(unit.id,goal)
	return forces._assign_route(unit,goal)
