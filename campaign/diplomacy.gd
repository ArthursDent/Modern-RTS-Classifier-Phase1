extends RefCounted

const Data = preload("res://campaign/production_data.gd")
const World = preload("res://shared/world.gd")

const ROAD_ENTRY := Vector2(0,303)
const TRUCK_STAGING := [Vector2(-16,306.7),Vector2(-32,310.4),Vector2(-48,314.1),Vector2(-64,317.8)]
const DEFAULT_SUPPLIERS := {
	"steel": {"name":"Steel Supplier","resource":"Steel","unit":"ton","meeting_fee":300.0,"unit_price":1.0},
	"advanced_munitions": {"name":"Munitions Supplier","resource":"Advanced Munitions","unit":"munition","meeting_fee":500.0,"unit_price":1.0},
	"semiconductor_chips": {"name":"Chip Supplier","resource":"Semiconductor Chips","unit":"chip","meeting_fee":1000.0,"unit_price":1.0},
}
static var SUPPLIERS: Dictionary = DEFAULT_SUPPLIERS.duplicate(true)
static var TRUCK_COUNT := 4
static var TRUCK_HEALTH := 25.0
# The enemy commander trades under the same rules (planning/enemy-commander.md, slice 2):
# its trucks are red formations that wait off the east edge and drive to the red
# Construction Center, where blue can see and shoot them.
const RED_ROAD_ENTRY := Vector2(959,290)
const RED_TRUCK_STAGING := [Vector2(975,290),Vector2(991,290),Vector2(1007,290),Vector2(1023,290)]

var side := "blue"
var agreements := {}
var orders: Array[Dictionary] = []
var _next_order := 1

static func reset_balance() -> void:
	SUPPLIERS = DEFAULT_SUPPLIERS.duplicate(true)
	TRUCK_COUNT = 4
	TRUCK_HEALTH = 25.0

static func apply_settings(settings: Dictionary) -> void:
	TRUCK_COUNT = clampi(int(settings.get("diplomacy_truck_count",4)),0,TRUCK_STAGING.size())
	TRUCK_HEALTH = maxf(1.0,float(settings.get("diplomacy_truck_health",25.0)))

static func resource_id(value: String) -> String:
	var key := ""
	for character in value.to_lower():
		if character >= "a" and character <= "z" or character >= "0" and character <= "9":
			key += character
	return key

static func supplier_for_resource(value: String) -> String:
	match resource_id(value):
		"steel":
			return "steel"
		"advancedmunitions":
			return "advanced_munitions"
		"semiconductorchips":
			return "semiconductor_chips"
	return ""

# Imported materials one order of `product` at building `kind` consumes. Products in
# Data.NO_MATERIALS (light vehicles and support vehicles) consume none.
static func production_inputs(kind: String, product := "") -> Dictionary:
	var result := {}
	if not Data.BUILDINGS.has(kind) or Data.NO_MATERIALS.has(product):
		return result
	for input: String in Data.BUILDINGS[kind].get("inputs",[]):
		var supplier := supplier_for_resource(input)
		if supplier != "":
			result[supplier] = 1
	return result

func export_state() -> Dictionary:
	return {"agreements":agreements.duplicate(true),"orders":orders.duplicate(true),"next_order":_next_order}

func import_state(state: Dictionary) -> void:
	agreements = state.agreements.duplicate(true)
	orders.assign(state.orders.duplicate(true))
	_next_order = state.next_order

func initialize_trucks(forces) -> void:
	for index in TRUCK_COUNT:
		if side == "red":
			forces.add_enemy_truck("RTRK-%02d" % (index+1),RED_TRUCK_STAGING[index],TRUCK_HEALTH)
		else:
			forces.add_neutral_truck("TRK-%02d" % (index+1),TRUCK_STAGING[index],TRUCK_HEALTH)

# This side's delivery trucks (blue: the neutral trucks; red: red formations).
func trucks(forces) -> Dictionary:
	if side != "red":
		return forces._neutrals
	var out := {}
	for id: String in forces._enemies:
		if forces._enemies[id].kind == "delivery_truck":
			out[id] = forces._enemies[id]
	return out

func entry() -> Vector2:
	return RED_ROAD_ENTRY if side == "red" else ROAD_ENTRY

func edge() -> String:
	return "east" if side == "red" else "west"

func negotiate(supplier: String, economy) -> String:
	if not SUPPLIERS.has(supplier):
		return "Unknown supplier"
	if agreements.get(supplier,false):
		return "Already negotiated"
	var fee: float = SUPPLIERS[supplier].meeting_fee
	if not economy.spend(fee):
		return "Needs %dg" % ceili(fee)
	agreements[supplier] = true
	return ""

func order_import(supplier: String, quantity: int, economy, forces) -> String:
	if not SUPPLIERS.has(supplier):
		return "Unknown supplier"
	if not agreements.get(supplier,false):
		return "Meet with the supplier first"
	if quantity < 1:
		return "Quantity must be at least one"
	if trucks(forces).is_empty():
		return "No delivery trucks available"
	var terms: Dictionary = SUPPLIERS[supplier]
	var cost := float(quantity)*float(terms.unit_price)
	if not is_finite(cost) or not economy.spend(cost):
		return "Needs %dg" % ceili(cost)
	var id := "IMP-%03d" % _next_order
	_next_order += 1
	orders.append({"id":id,"supplier":supplier,"resource":supplier,"quantity":quantity,
		"cost":cost,"truck":"","route_error":false})
	return ""

func step(delta: float, forces, economy, production) -> Array[String]:
	var notices: Array[String] = []
	if delta <= 0.0 or not is_finite(delta):
		return notices
	var completed_orders := []
	for index in range(orders.size()-1,-1,-1):
		var order: Dictionary = orders[index]
		if order.truck != "" and not trucks(forces).has(order.truck):
			notices.append("%s destroyed; paid cargo lost" % order.id)
			completed_orders.append(index)
	for index in completed_orders:
		orders.remove_at(index)
	if trucks(forces).is_empty():
		for index in range(orders.size()-1,-1,-1):
			var order: Dictionary = orders[index]
			if order.truck == "":
				economy.gold += float(order.cost)
				notices.append("%s canceled; no delivery trucks remain, import payment refunded" % order.id)
				orders.remove_at(index)
	for truck: Dictionary in trucks(forces).values():
		match truck.get("delivery_state",""):
			"outbound":
				var order_index := orders.find_custom(func(order: Dictionary): return order.truck == truck.id)
				if order_index < 0:
					truck.delivery_state = "stranded"
					truck.order_id = ""
					notices.append("%s has no matching cargo order" % truck.id)
					continue
				forces._advance(truck,delta)
				if truck.destination == null:
					var order: Dictionary = orders[order_index]
					economy.add_stock(order.resource,order.quantity)
					var terms: Dictionary = SUPPLIERS[order.supplier]
					notices.append("%d %s delivered to the Construction Center" % [order.quantity,terms.resource])
					orders.remove_at(order_index)
					truck.order_id = ""
					if _route_truck(forces,truck,truck.home_position):
						truck.delivery_state = "returning" if truck.destination != null else "idle"
					else:
						truck.delivery_state = "stranded"
						notices.append("%s cannot return to the %s-edge road" % [truck.id,edge()])
			"returning":
				forces._advance(truck,delta)
				if truck.destination == null:
					truck.delivery_state = "idle"
	_dispatch(forces,production,notices)
	return notices

func _dispatch(forces, production, notices: Array[String]) -> void:
	var centers: Array = production.buildings.values().filter(func(b): return b.kind == "construction_center" and production.operational(b.id))
	if centers.is_empty():
		return
	var center: Dictionary = centers[0]
	for order: Dictionary in orders:
		if order.truck != "":
			continue
		var available: Dictionary = {}
		for truck: Dictionary in trucks(forces).values():
			if truck.get("delivery_state","") == "idle":
				available = truck
				break
		if available.is_empty():
			break
		if not _route_truck(forces,available,center.position):
			if not order.route_error:
				notices.append("No route from the %s-edge road to the Construction Center" % edge())
				order.route_error = true
			continue
		order.truck = available.id
		available.delivery_state = "outbound"
		available.order_id = order.id

func _route_truck(forces, truck: Dictionary, target: Vector2) -> bool:
	var start: Vector2 = truck.position if World.BOUNDS.has_point(truck.position) else entry()
	var finish: Vector2 = target if World.BOUNDS.has_point(target) else entry()
	var route := World.route(start,finish,"technical",forces.field)
	if route.is_empty() and start != finish:
		return false
	var points := PackedVector2Array()
	if truck.position != start:
		points.append(start)
	points.append_array(route)
	if target != finish:
		points.append(target)
	if points.is_empty() and truck.position != target:
		return false
	truck.route = points
	truck.destination = target if truck.position != target else null
	return true
