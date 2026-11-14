extends RefCounted

const EPOCH_SECONDS := 120.0
const EPOCH_GROWTH := 1.05
const TIMER_EPSILON := 0.00000001
# Treasury: compounding base income, the home gold mine and supplier imports.
# Units are produced by buildings (campaign/production.gd), not here.
const CREW_SECONDS := 8.0
# Home-base gold mine. Output is a quarter of its cost per minute, so it repays
# itself in four minutes of operation. Values are provisional playtest numbers.
const MINE_COST := 200.0
const MINE_SECONDS := 60.0
const MINE_OUTPUT := MINE_COST/4.0
var orders: Array[Dictionary] = []
var mine_remaining := 0.0
var mine_operating := false
var mine_earned := 0.0

var gold := 300.0
var income_per_minute := 100.0
var _epoch_remaining := EPOCH_SECONDS

func spend(amount: float) -> bool:
	if not is_finite(amount) or amount < 0 or gold < amount:
		return false
	gold -= amount
	return true


func build_mine() -> bool:
	if mine_operating or mine_remaining > 0.0 or not spend(MINE_COST):
		return false
	mine_remaining = MINE_SECONDS
	return true


func mine_rate() -> float:
	return MINE_OUTPUT if mine_operating else 0.0


# Mine output is accounted separately from the compounding base income.
func _advance_mine(delta: float) -> void:
	var producing := delta if mine_operating else 0.0
	if mine_remaining > 0.0:
		var build := minf(mine_remaining, delta)
		mine_remaining -= build
		if mine_remaining <= TIMER_EPSILON:
			mine_remaining = 0.0
			mine_operating = true
			producing = delta - build
	var earned := producing * MINE_OUTPUT / 60.0
	gold += earned
	mine_earned += earned


func step(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_accrue_income(delta)
	_advance_mine(delta)


func _accrue_income(delta: float) -> void:
	var elapsed := delta
	while elapsed > 0.0:
		var segment := minf(elapsed, _epoch_remaining)
		gold += segment * income_per_minute / 60.0
		elapsed -= segment
		_epoch_remaining -= segment
		if _epoch_remaining <= TIMER_EPSILON:
			income_per_minute *= EPOCH_GROWTH
			_epoch_remaining = EPOCH_SECONDS

func import_vehicle(supplier) -> bool:
	if supplier.agreement == "":
		return false
	var terms: Dictionary = supplier.OFFERS[supplier.agreement]
	if not spend(terms.price):
		return false
	orders.append({"stage":"Transit", "remaining":float(terms.transit), "travel_time":float(terms.transit),
		"supplier_country":supplier.country})
	return true

func advance_imports(delta: float, road_closed: bool) -> int:
	if delta <= 0 or not is_finite(delta):
		return 0
	var ready := 0
	for i in range(orders.size()-1, -1, -1):
		var order := orders[i]
		var elapsed := delta
		if order.stage == "Transit":
			if road_closed:
				continue
			var travel := minf(order.remaining, elapsed)
			order.remaining -= travel
			elapsed -= travel
			if order.remaining > 0.000001:
				continue
			order.stage = "Crew training"
			order.remaining = CREW_SECONDS
		order.remaining -= elapsed
		if order.remaining <= 0.000001:
			orders.remove_at(i)
			ready += 1
	return ready
