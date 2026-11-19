extends RefCounted

const EPOCH_SECONDS := 120.0
const EPOCH_GROWTH := 1.05
const TIMER_EPSILON := 0.00000001
# Treasury: compounding base income and supplier imports. Gold mining is campaign/mining.gd.
# Units are produced by buildings (campaign/production.gd), not here.
const CREW_SECONDS := 8.0
var orders: Array[Dictionary] = []

var gold := 300.0
var income_per_minute := 25.0 # Base Gold income halved again (user, 2026-11-15).
var _epoch_remaining := EPOCH_SECONDS
var stockpiles := {
	"steel":0,"advanced_munitions":0,"semiconductor_chips":0,"fuel":0,
	"uas_small_isr":0,"uas_small_attack":0,"uas_medium_isr":0,"uas_medium_attack":0,
	"uas_large_isr":0,"uas_large_attack":0,
}

# Population (planning/population.md): an uncommitted pool that grows at a fixed rate. `economy_share` of it works
# in the economy (re-assignable at any time) and raises resource output; recruiting draws only on the rest.
const Data = preload("res://campaign/production_data.gd")
var population := float(Data.SETTINGS.get("population_start",150.0))
var economy_share := float(Data.SETTINGS.get("population_economy_share",25.0))/100.0

func workers() -> int:
	return floori(population*economy_share+0.000001)

func war_population() -> int:
	return floori(population+0.000001)-workers()

# Multiplier on every resource output: +1% per `population_workers_per_percent` workers, capped.
func output_factor() -> float:
	var per := maxf(0.001,float(Data.SETTINGS.get("population_workers_per_percent",10.0)))
	var cap := maxf(0.0,float(Data.SETTINGS.get("population_bonus_cap",50.0)))
	return 1.0+minf(cap,workers()/per)/100.0

func set_economy_share(share: float) -> bool:
	if not is_finite(share) or share < 0.0 or share > 1.0:
		return false
	economy_share = share
	return true

func spend_population(amount: int) -> bool:
	if amount < 0 or war_population() < amount:
		return false
	population -= amount
	return true

func refund_population(amount: int) -> void:
	population += maxi(0,amount)

func step_population(delta: float) -> void:
	if delta > 0.0 and is_finite(delta):
		population += maxf(0.0,float(Data.SETTINGS.get("population_growth",20.0)))*delta/60.0

func spend(amount: float) -> bool:
	if not is_finite(amount) or amount < 0 or gold < amount:
		return false
	gold -= amount
	return true

func spend_stockpile(costs: Dictionary) -> bool:
	for resource: String in costs:
		if int(stockpiles.get(resource,0)) < int(costs[resource]):
			return false
	for resource: String in costs:
		stockpiles[resource] -= int(costs[resource])
	return true

func refund_stockpile(costs: Dictionary) -> void:
	for resource: String in costs:
		if stockpiles.has(resource):
			stockpiles[resource] += int(costs[resource])

func add_stock(resource: String, quantity: int) -> bool:
	if not stockpiles.has(resource) or quantity < 0:
		return false
	stockpiles[resource] += quantity
	return true


func step(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_accrue_income(delta)
	step_population(delta)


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
