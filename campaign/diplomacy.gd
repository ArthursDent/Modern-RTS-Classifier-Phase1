extends RefCounted

const Data = preload("res://campaign/production_data.gd")
const World = preload("res://shared/world.gd")

const ROAD_ENTRY := Vector2(0,303)
const TRUCK_STAGING := [Vector2(-16,306.7),Vector2(-32,310.4),Vector2(-48,314.1),Vector2(-64,317.8)]
const DEFAULT_SUPPLIERS := {
	"steel": {"name":"Steel Supplier","resource":"Steel","unit":"ton","meeting_fee":300.0,"unit_price":1.0},
	"advanced_munitions": {"name":"Munitions Supplier","resource":"Advanced Munitions","unit":"munition","meeting_fee":500.0,"unit_price":1.0},
	"semiconductor_chips": {"name":"Chip Supplier","resource":"Semiconductor Chips","unit":"chip","meeting_fee":1000.0,"unit_price":1.0},
	# Fuel imports cost twice the normal 1g unit price; meeting fee 50g (user, 2026-11-15).
	"fuel": {"name":"Fuel Supplier","resource":"Fuel","unit":"unit","meeting_fee":50.0,"unit_price":2.0},
	"uas": {"name":"UAS Supplier","resource":"UAS","unit":"drone","meeting_fee":500.0,"unit_price":1.0},
}
const UAS_IMPORT_PRICES := {
	"uas_small_isr":20.0,"uas_small_attack":15.0,
	"uas_medium_isr":40.0,"uas_medium_attack":30.0,
	"uas_large_isr":80.0,"uas_large_attack":60.0,
}
const UAS_IMPORT_NAMES := {
	"uas_small_isr":"Small ISR UAV","uas_small_attack":"Small Attack UAV",
	"uas_medium_isr":"Medium ISR UAV","uas_medium_attack":"Medium Attack UAV",
	"uas_large_isr":"Large ISR UAV","uas_large_attack":"Large Attack UAV",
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
# Continuous Fuel imports (user, 2026-11-15): a standing order of `fuel_subscription` Fuel per minute,
# set in steps of FUEL_STEP (5 Fuel = 10g at the Fuel Supplier's 2g). Each minute it places an ordinary
# import order, paid then and delivered by the trucks; a minute it cannot be paid is skipped.
const FUEL_STEP := 5
const FUEL_PERIOD := 60.0
var fuel_subscription := 0
var _fuel_timer := FUEL_PERIOD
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
		"fuel":
			return "fuel"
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
	return {"agreements":agreements.duplicate(true),"orders":orders.duplicate(true),"next_order":_next_order,
		"fuel_subscription":fuel_subscription,"fuel_timer":_fuel_timer}

func import_state(state: Dictionary) -> void:
	agreements = state.agreements.duplicate(true)
	orders.assign(state.orders.duplicate(true))
	_next_order = state.next_order
	fuel_subscription = state.fuel_subscription
	_fuel_timer = state.fuel_timer

# Change the standing Fuel order by `steps` x FUEL_STEP per minute (never below zero). Error text or "".
func change_fuel_subscription(steps: int) -> String:
	if not agreements.get("fuel",false):
		return "Meet with the Fuel Supplier first"
	var amount := maxi(0,fuel_subscription+steps*FUEL_STEP)
	if amount == fuel_subscription:
		return "No standing Fuel order to reduce"
	if fuel_subscription == 0:
		_fuel_timer = 0.0 # A new standing order places its first delivery straight away.
	fuel_subscription = amount
	return ""

# Gold per minute the standing Fuel order costs.
func fuel_subscription_cost() -> float:
	return fuel_subscription*float(SUPPLIERS.fuel.unit_price)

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

func order_import(supplier: String, quantity: int, economy, forces, resource := "", production = null) -> String:
	if not SUPPLIERS.has(supplier):
		return "Unknown supplier"
	if not agreements.get(supplier,false):
		return "Meet with the supplier first"
	if quantity < 1:
		return "Quantity must be at least one"
	if supplier == "uas":
		if not UAS_IMPORT_PRICES.has(resource):
			return "Choose a UAS type"
		var required_level := 1
		if resource.begins_with("uas_medium_"):
			required_level = 2
		elif resource.begins_with("uas_large_"):
			required_level = 3
		if production == null or production.uav_level() < required_level:
			return "Needs UAV Factory level %d" % required_level
		if not economy.stockpiles.has(resource):
			return "Unknown UAS stock"
	if trucks(forces).is_empty():
		return "No delivery trucks available"
	var terms: Dictionary = SUPPLIERS[supplier]
	var unit_price: float = UAS_IMPORT_PRICES[resource] if supplier == "uas" else float(terms.unit_price)
	var cost := float(quantity)*float(unit_price)
	if not is_finite(cost) or not economy.spend(cost):
		return "Needs %dg" % ceili(cost)
	var id := "IMP-%03d" % _next_order
	_next_order += 1
	var stock_resource := resource if supplier == "uas" else supplier
	var product_name: String = UAS_IMPORT_NAMES[resource] if supplier == "uas" else terms.resource
	orders.append({"id":id,"supplier":supplier,"resource":stock_resource,"product_name":product_name,"quantity":quantity,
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
					notices.append("%d %s delivered to the Construction Center" % [order.quantity,order.get("product_name",terms.resource)])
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
	if fuel_subscription > 0 and agreements.get("fuel",false):
		_fuel_timer -= delta
		if _fuel_timer <= 0.0:
			_fuel_timer += FUEL_PERIOD
			var error := order_import("fuel",fuel_subscription,economy,forces)
			notices.append("Standing Fuel order: %d Fuel ordered" % fuel_subscription if error == "" else "Standing Fuel order skipped: %s" % error)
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
	truck.route = forces.avoid_buildings(truck.position,points)
	truck.destination = target if truck.position != target else null
	return true
