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

var deposits: Array[Dictionary] = [] # {"id","district","position"} in theatre coordinates.
var delivered := 0.0 # Gold hauled by miners so far.
var baseline_earned := 0.0

func _init() -> void:
	for district: String in DEPOSIT_SITES:
		var number := 1
		for local: Vector2 in DEPOSIT_SITES[district]:
			deposits.append({"id":"%s-%d" % [district.substr(0,3).to_upper(),number],
				"district":district,"position":World.to_theatre(district,local)})
			number += 1

func nearest_deposit(from: Vector2) -> Dictionary:
	var best := {}
	for deposit: Dictionary in deposits:
		if best.is_empty() or deposit.position.distance_to(from) < best.position.distance_to(from):
			best = deposit
	return best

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

func step(delta: float, forces, production, economy) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	var earned := baseline_rate(production)*delta
	economy.gold += earned
	baseline_earned += earned
	for unit: Dictionary in forces._units.values():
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
	if mine.is_empty() or deposits.is_empty():
		return
	var deposit := nearest_deposit(mine.position)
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
	if unit.position.distance_to(goal) > 0.0 and not forces.submit_move(unit.id,goal):
		job.state = "idle"

# True once the miner is within reach. A destination other than the job's goal means the
# player redirected the miner, which drops the trip back to idle (the load is kept).
func _arrived(unit: Dictionary, job: Dictionary, forces, reach: float) -> bool:
	if unit.position.distance_to(job.goal) <= reach:
		forces.submit_move(unit.id,unit.position) # Stop here.
		return true
	if unit.destination == null:
		if not forces.submit_move(unit.id,job.goal):
			job.state = "idle"
	elif unit.destination != job.goal:
		job.state = "idle"
	return false
