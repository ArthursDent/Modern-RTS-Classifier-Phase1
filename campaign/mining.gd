extends RefCounted

# Gold mining: visible deposits, Miner Vehicles that load at a deposit and haul to a
# Gold Mine, and the Gold Mine's slow baseline income. Design agreed 2026-11-13:
# a Gold Mine can go anywhere, so haul distance is the only reason to build it close.
# Deposits are infinite for now. All numbers are provisional playtest values.
const World = preload("res://shared/world.gd")
static var BASELINE := 1.0 # Gold per second from each operational Gold Mine, with or without miners.
static var LOAD_RATE := 5.0 # Gold per second while a Miner is at a deposit (sheet: 5g per second).
static var CAPACITY := 100.0 # Gold per trip.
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

# Apply the live settings (workbook or defaults).
static func apply_settings(settings: Dictionary) -> void:
	BASELINE = settings.gold_mine_income
	LOAD_RATE = settings.miner_load_rate
	CAPACITY = settings.miner_capacity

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
var baseline_earned := 0.0
var captured: Array[String] = [] # Deposit ids captured during the last step (for notices).

func _init() -> void:
	for district: String in DEPOSIT_SITES:
		var number := 1
		for local: Vector2 in DEPOSIT_SITES[district]:
			deposits.append({"id":"%s-%d" % [district.substr(0,3).to_upper(),number],
				"district":district,"position":World.to_theatre(district,local),
				"owner":"blue" if START_OWNED.has(district) else "","capture":0.0})
			number += 1

func export_state() -> Dictionary:
	var owners := {}
	for deposit: Dictionary in deposits:
		owners[deposit.id] = [deposit.owner,deposit.capture]
	return {"owners":owners,"delivered":delivered,"baseline":baseline_earned}

func import_state(state: Dictionary) -> void:
	for deposit: Dictionary in deposits:
		var saved: Array = state.owners.get(deposit.id,["",0.0])
		deposit.owner = saved[0]
		deposit.capture = saved[1]
	delivered = state.delivered
	baseline_earned = state.baseline

func deposit_by_id(id: String) -> Dictionary:
	for deposit: Dictionary in deposits:
		if deposit.id == id:
			return deposit
	return {}

# The nearest deposit to `from`; with `owner`, only deposits that side owns.
func nearest_deposit(from: Vector2, owner := "*") -> Dictionary:
	var best := {}
	for deposit: Dictionary in deposits:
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

func _step_captures(delta: float, forces) -> void:
	captured.clear()
	for deposit: Dictionary in deposits:
		if deposit.owner == "blue":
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

# The operational Gold Mine nearest `from`, or an empty dictionary.
func nearest_gold_mine(production, from: Vector2) -> Dictionary:
	var best := {}
	for building: Dictionary in production.buildings.values():
		if building.kind != GOLD_MINE or not production.operational(building.id):
			continue
		if best.is_empty() or building.position.distance_to(from) < best.position.distance_to(from):
			best = building
	return best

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
			_work(unit,delta,forces,production,economy)

# Miner state machine: idle -> to_deposit -> loading -> to_mine -> (deliver) -> idle.
# A player move order interrupts a trip; the miner resumes when it stops moving.
func _work(unit: Dictionary, delta: float, forces, production, economy) -> void:
	if not unit.has("mining"):
		unit["mining"] = {"state":"idle","load":0.0,"goal":Vector2.ZERO}
	var job: Dictionary = unit.mining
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
			job.load = minf(CAPACITY,job.load+LOAD_RATE*delta)
			if job.load >= CAPACITY - 0.000001:
				_haul(unit,job,forces,production)
		"to_mine":
			if _arrived(unit,job,forces,MINE_REACH):
				economy.gold += job.load
				delivered += job.load
				job.load = 0.0
				job.state = "idle"

# Player order: haul the current partial load to the nearest Gold Mine now. Returns an error text or "".
func deliver_early(unit: Dictionary, forces, production) -> String:
	if not unit.has("mining") or unit.mining.load < 1.0:
		return "Nothing to deliver"
	if nearest_gold_mine(production,unit.position).is_empty():
		return "No Gold Mine to deliver to"
	_haul(unit,unit.mining,forces,production)
	return "" if unit.mining.state == "to_mine" else "Cannot reach the Gold Mine"

func _go_to_deposit(unit: Dictionary, job: Dictionary, forces, production) -> void:
	# Only work if there is a Gold Mine to deliver to; prefer the deposit nearest to it.
	var mine := nearest_gold_mine(production,unit.position)
	var deposit := {} if mine.is_empty() else nearest_deposit(mine.position,_side_of(unit,forces))
	if deposit.is_empty():
		return
	_dispatch(unit,job,forces,"to_deposit",deposit.position)

func _haul(unit: Dictionary, job: Dictionary, forces, production) -> void:
	var mine := nearest_gold_mine(production,unit.position)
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
