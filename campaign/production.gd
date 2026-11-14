extends RefCounted

# Production buildings with construction and a per-building unit queue.
# Gold is charged when a building is placed or a unit is queued and refunded in
# full on cancel (provisional). Imported building inputs are charged per order.
const Data = preload("res://campaign/production_data.gd")
const World = preload("res://shared/world.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const EPSILON := 0.00000001
const SPACING := 14.0 # Minimum distance between buildings, in map units.
const OUTPOST := Vector2(240,285) # Centre of the build area.
const BUILD_RADIUS := 220.0
const BUILD_REACH := 30.0 # A builder this close (map units) to a site advances its construction.

var buildings: Dictionary = {} # id -> {"id","kind","position","hp","max_hp","build_remaining","queue"}
var _next_number := 1

func export_state() -> Dictionary:
	return {"buildings":buildings.duplicate(true),"next":_next_number}

func import_state(state: Dictionary) -> void:
	buildings = state.buildings.duplicate(true)
	_next_number = state.next

func add_building(kind: String, at: Vector2, built := false) -> String:
	if not Data.BUILDINGS.has(kind):
		return ""
	var spec: Dictionary = Data.BUILDINGS[kind]
	var id := "%s-%02d" % [kind.substr(0,3).to_upper(),_next_number]
	_next_number += 1
	buildings[id] = {"id":id,"kind":kind,"position":at,"hp":spec.health,"max_hp":spec.health,
		"armor":0.5,"build_remaining":0.0 if built else spec.seconds,"queue":[]}
	return id

# Empty string when `kind` may be placed at `at`, otherwise the reason.
func placement_error(kind: String, at: Vector2) -> String:
	if not Data.BUILDINGS.has(kind):
		return "Unknown building"
	var requirement: String = requirement_error(kind)
	if requirement != "":
		return requirement
	if not at.is_finite() or not World.BOUNDS.has_point(at):
		return "Outside the theatre"
	if at.distance_to(OUTPOST) > BUILD_RADIUS:
		return "Too far from the outpost"
	if World.terrain_at(at) not in ["Open","Hills"] or not World.passable(at,"technical"):
		return "Needs open ground"
	for other: Dictionary in buildings.values():
		if other.position.distance_to(at) < SPACING:
			return "Too close to another building"
	return ""

func place(kind: String, at: Vector2, economy) -> String:
	if placement_error(kind,at) != "" or not economy.spend(Data.BUILDINGS[kind].cost):
		return ""
	return add_building(kind,at)

func operational(id: String) -> bool:
	return buildings.has(id) and buildings[id].build_remaining <= EPSILON

func has_operational(kind: String) -> bool:
	return buildings.values().any(func(b): return b.kind == kind and b.build_remaining <= EPSILON)

func requirement_error(kind: String) -> String:
	if not Data.BUILDINGS.has(kind):
		return "Unknown building"
	for needed: String in Data.BUILDINGS[kind].get("requires",[]):
		if not has_operational(needed):
			return "Needs %s" % Data.BUILDINGS[needed].name
	return ""

func progress(id: String) -> float:
	var building: Dictionary = buildings.get(id,{})
	if building.is_empty():
		return 0.0
	return 1.0-building.build_remaining/Data.BUILDINGS[building.kind].seconds

# Why a product cannot be queued at a building ("" if it can).
func queue_error(id: String, product: String, gold: float, stockpiles: Dictionary = {}) -> String:
	if not buildings.has(id) or not Data.PRODUCTS.has(product):
		return "Unknown"
	var building: Dictionary = buildings[id]
	var spec: Dictionary = Data.PRODUCTS[product]
	if building.build_remaining > EPSILON:
		return "Under construction"
	if spec.building != building.kind:
		return "Wrong building"
	if spec.get("pending",false):
		return "Stats pending"
	for needed: String in spec.requires:
		if not has_operational(needed):
			return "Needs %s" % Data.BUILDINGS[needed].name
	if building.queue.size() >= Data.MAX_QUEUE:
		return "Queue full"
	if gold < spec.cost:
		return "Needs %dg" % ceili(spec.cost)
	var material_costs := Diplomacy.production_inputs(building.kind)
	for resource: String in material_costs:
		var required: int = material_costs[resource]
		if int(stockpiles.get(resource,0)) < required:
			return "Needs %d %s" % [required,Diplomacy.SUPPLIERS[resource].resource]
	return ""

func queue(id: String, product: String, economy) -> bool:
	var building: Dictionary = buildings.get(id,{})
	var inputs: Dictionary = Diplomacy.production_inputs(building.get("kind",""))
	if queue_error(id,product,economy.gold,economy.stockpiles) != "" or not economy.spend(Data.PRODUCTS[product].cost):
		return false
	if not economy.spend_stockpile(inputs):
		economy.gold += Data.PRODUCTS[product].cost
		return false
	buildings[id].queue.append({"product":product,"remaining":Data.PRODUCTS[product].seconds,"inputs":inputs})
	return true

func cancel(id: String, index: int, economy) -> bool:
	if not buildings.has(id) or index < 0 or index >= buildings[id].queue.size():
		return false
	var item: Dictionary = buildings[id].queue[index]
	buildings[id].queue.remove_at(index)
	economy.gold += Data.PRODUCTS[item.product].cost
	economy.refund_stockpile(item.get("inputs",{}))
	return true

# Advance every building; returns finished units as {"building","product","at"}.
# `builders` are positions of Bulldozers; null means construction needs no builder.
func step(delta: float, builders: Variant = null) -> Array:
	var finished := []
	if delta <= 0.0 or not is_finite(delta):
		return finished
	for building: Dictionary in buildings.values():
		var left := delta
		building["attended"] = builders == null or builders.any(func(at: Vector2): return at.distance_to(building.position) <= BUILD_REACH)
		if building.build_remaining > EPSILON and not building.attended:
			continue
		if building.build_remaining > EPSILON:
			var built := minf(building.build_remaining,left)
			building.build_remaining -= built
			left -= built
			if building.build_remaining <= EPSILON:
				building.build_remaining = 0.0
		while left > EPSILON and building.build_remaining == 0.0 and not building.queue.is_empty():
			var item: Dictionary = building.queue[0]
			var worked := minf(item.remaining,left)
			item.remaining -= worked
			left -= worked
			if item.remaining > EPSILON:
				break
			building.queue.pop_front()
			finished.append({"building":building.id,"product":item.product,"at":building.position,"inputs":item.get("inputs",{})})
	return finished
