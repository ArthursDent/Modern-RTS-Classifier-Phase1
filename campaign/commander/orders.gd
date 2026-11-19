extends RefCounted

# Structured commander orders (planning/enemy-commander.md). The commander addresses
# its own formations by id and names its targets; this file lists what is legal now,
# validates an order, carries it out on the simulation and follows it until it
# completes or is interrupted.
#
# Movement orders: {"type", "units": [ids], "target": name}
# build_unit (slice 2): {"type":"build_unit", "product": id}; it queues one unit at the
# faction's building that makes it, paying its cost now.
# build_work (slice 2): {"type":"build_work", "units": [engineer ids], "work": "wall"|"bunker",
# "site": id}; the engineers build that work at a named defensive site, paying its cost
# when the site starts. Minefields are left out: a minefield hits the first red unit
# to enter it, so red cannot use one yet.
# trade (slice 2): {"type":"trade", "action": "negotiate"|"import", "supplier": id,
# "quantity": n}; the player's Diplomacy rules (meeting fee, price per unit, trucks
# from red's own map edge).
# aircraft and transports (same for both factions): {"type":"return_to_base"|"land","units":[aircraft ids]}; {"type":"board","units":[infantry ids],
# "carrier": id} walks companies to an APC (or a landed Chinook) and boards them; {"type":"unload","units":[carrier ids]} drops everyone.
# build_structure (red): {"type":"build_structure","units":[one Bulldozer id],"kind":building kind} places and pays for an offered building
# (observation economy.structures); {"rejoin": building id} sends a Bulldozer back to an unfinished one.
# trade also offers "negotiate_export" and {"action":"export","supplier":id,"quantity":n,"price":p} (the Embassy export rules).
# Target names: an objective id ("enemy_base"), "home", "contact:<id>" for a dated
# report the faction holds, or "site:<id>" for a named defensive site (defend_position
# at a bunker site puts an infantry company into the bunker).

const Data = preload("res://campaign/production_data.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const World = preload("res://shared/world.gd")

const TYPES := ["scout_area","attack_objective","defend_position","withdraw","hold","build_unit","build_work","trade","launch_uav","return_to_base","land","board","unload","build_structure"]
const MOVES := ["scout_area","attack_objective","defend_position","withdraw","hold"]
const UNAVAILABLE := {} # Order types the faction cannot use at all.
const RED_WORKS := ["wall","bunker"]
const BUILDER_ROLES := ["engineer","builder"] # Engineers and Bulldozers build works.
const ARRIVED := 8.0 # Map units: a unit this close to its order's point has arrived.
const ARTILLERY_STANDOFF := 0.8 # Artillery sent at a target stops this share of its range short.

var next_id := 1
var faction := "red"

func _roster(forces) -> Dictionary:
	return forces._enemies if faction == "red" else forces._units

var orders := {} # order id -> {"id","type","units","target","point","status","issued","ended","reason"}
var assigned := {} # unit id -> order id
var events: Array[Dictionary] = [] # {"order","status","reason","time"} since the last drain
var queued := {} # building id -> [order ids], in its production queue's order

static func _movable(observation: Dictionary) -> Array:
	return observation.own.units.filter(func(u): return u.role != "truck").map(func(u): return u.id)

# The legal orders now: eligible units, valid targets, costs and constraints.
static func available(observation: Dictionary) -> Dictionary:
	var units := _movable(observation)
	var targets: Array = observation.objectives.map(func(o): return o.id)+["launch_line"]
	var contacts: Array = observation.reports.map(func(r): return "contact:"+r.id)
	var sites: Array = observation.own.get("sites",[])
	var site_targets: Array = sites.map(func(s): return "site:"+s.id)
	var legal := []
	if not units.is_empty():
		legal.append({"type":"scout_area","units":units,"targets":targets+contacts,"cost":{},"constraints":"Moves without firing"})
		legal.append({"type":"attack_objective","units":units,"targets":targets+contacts,"cost":{},"constraints":"Moves and fires at enemies in reach; artillery stops in range, prioritizes a named contact if currently observed and safe, otherwise fires at the nearest eligible enemy"})
		legal.append({"type":"defend_position","units":units,"targets":targets+contacts+["home"]+site_targets,"cost":{},"constraints":"Moves there firing at enemies in reach, then holds; infantry at a built bunker site occupies it (one company)"})
		legal.append({"type":"withdraw","units":units,"targets":["home"],"cost":{},"constraints":"Returns home without firing"})
		legal.append({"type":"hold","units":units,"targets":[],"cost":{},"constraints":"Stops and fires at anything in reach"})
	var aircraft: Array = observation.own.units.filter(func(u): return u.get("aircraft",false)).map(func(u): return u.id)
	if not aircraft.is_empty():
		legal.append({"type":"return_to_base","units":aircraft,"targets":[],"cost":{},"constraints":"Flies to the nearest operational Helo/Air Factory pad, lands, repairs and rearms; any move order takes off"})
	var helicopters: Array = observation.own.units.filter(func(u): return u.get("helicopter",false)).map(func(u): return u.id)
	if not helicopters.is_empty():
		legal.append({"type":"land","units":helicopters,"targets":[],"cost":{},"constraints":"Sets a helicopter down where it is (needed to load or unload); only a factory pad repairs and rearms"})
	var carriers: Array = observation.own.units.filter(func(u): return int(u.get("capacity",0)) > 0)
	if not carriers.is_empty():
		var riders: Array = observation.own.units.filter(func(u): return u.kind == "rifle" and not u.get("has_drone",false)).map(func(u): return u.id)
		if not riders.is_empty():
			legal.append({"type":"board","units":riders,"carriers":carriers.map(func(u): return u.id),"cost":{},"constraints":"Infantry walk to the carrier and board while capacity lasts; a Chinook must be landed"})
		legal.append({"type":"unload","units":carriers.filter(func(u): return float(u.get("cargo_load",0)) > 0.0).map(func(u): return u.id),"cost":{},"constraints":"Drops every rider beside the carrier; a Chinook must be landed"})
	var unavailable := []
	for unit: Dictionary in observation.own.units:
		if unit.get("has_drone",false):
			legal.append({"type":"launch_uav","units":[unit.id],"roles":["isr","fpv"],"sizes":["small"],
				"targets":targets+contacts,"constraints":"Stopped operator; one of each role airborne; consumes own UAV stock; attacks require current contacts within flight range"})
	for type: String in UNAVAILABLE:
		unavailable.append({"type":type,"reason":UNAVAILABLE[type]})
	var economy: Dictionary = observation.own.economy
	var catalogue: Array = economy.get("catalogue",[])
	if catalogue.is_empty():
		unavailable.append({"type":"build_unit","reason":"No economy"})
	else:
		var products := []
		for item: Dictionary in catalogue:
			if item.error == "":
				products.append({"product":item.product,"building":item.building,"cost":{"gold":item.cost},"seconds":item.seconds})
			else:
				unavailable.append({"type":"build_unit","product":item.product,"reason":item.error})
		if not products.is_empty():
			legal.append({"type":"build_unit","products":products,"constraints":"One unit per order; paid when queued; up to 5 per building queue"})
	# Engineer works at named sites.
	var engineers: Array = observation.own.units.filter(func(u): return u.role in BUILDER_ROLES).map(func(u): return u.id)
	if sites.is_empty():
		unavailable.append({"type":"build_work","reason":"No defensive sites"})
	elif engineers.is_empty():
		unavailable.append({"type":"build_work","reason":"No engineers"})
	else:
		var open := []
		for site: Dictionary in sites:
			if site.state == "built":
				continue
			var works: Array = site.works.filter(func(w): return RED_WORKS.has(w) and (site.state == "empty" or site.work == w))
			open.append({"site":site.id,"works":works,"cost":works.map(func(w): return {"work":w,"gold":0.0 if site.state == "under_way" else float(Data.WORKS[w].cost),"seconds":float(Data.WORKS[w].seconds)})})
		if open.is_empty():
			unavailable.append({"type":"build_work","reason":"Every site is built"})
		else:
			legal.append({"type":"build_work","units":engineers,"sites":open,"constraints":"Paid when the site starts; builds only while an engineer stands at the site"})
	# Aircraft factories (the only buildings a commander constructs itself; the rest of the chain is set up with the scenario).
	var structures: Array = economy.get("structures",[])
	var buildable := structures.filter(func(s): return s.error == "")
	for blocked: Dictionary in structures.filter(func(s): return s.error != ""):
		unavailable.append({"type":"build_structure","kind":blocked.kind,"reason":blocked.error})
	if not buildable.is_empty():
		legal.append({"type":"build_structure","structures":buildable.map(func(s): return {"kind":s.kind,"cost":{"gold":s.cost},"seconds":s.seconds}),
			"targets":[],"units":observation.own.units.filter(func(u): return u.role == "builder").map(func(u): return u.id),"constraints":"Paid when placed; one Bulldozer in \"units\" walks to the site and builds while it stands there"})
	# Trade.
	var trade: Dictionary = economy.get("trade",{})
	if trade.is_empty():
		unavailable.append({"type":"trade","reason":"No economy"})
	elif not trade.embassy:
		unavailable.append({"type":"trade","reason":"Needs an Embassy"})
	else:
		var deals := []
		for supplier: Dictionary in trade.suppliers:
			if supplier.agreed:
				deals.append({"action":"import","supplier":supplier.supplier,"cost":{"gold_per_unit":supplier.unit_price},"resource":supplier.resource})
			else:
				deals.append({"action":"negotiate","supplier":supplier.supplier,"cost":{"gold":supplier.meeting_fee},"resource":supplier.resource})
			if supplier.get("export_prices",[]).is_empty():
				continue
			if supplier.get("export_agreed",false):
				deals.append({"action":"export","supplier":supplier.supplier,"prices":supplier.export_prices,"free_stock":supplier.get("free_stock",0),"resource":supplier.resource})
				deals.append({"action":"cancel_export","supplier":supplier.supplier,"cost":{},"resource":supplier.resource})
			else:
				deals.append({"action":"negotiate_export","supplier":supplier.supplier,"cost":{"gold":float(supplier.get("export_fee",0.0))},"resource":supplier.resource})
		legal.append({"type":"trade","actions":deals,"constraints":"Import needs an agreement and a delivery truck; paid cargo is lost if blue destroys the truck"})
	return {"orders":legal,"unavailable":unavailable}

static func site_of(id: String, observation: Dictionary) -> Dictionary:
	for site: Dictionary in observation.own.get("sites",[]):
		if site.id == id:
			return site
	return {}

# The point a target name stands for, or null.
static func resolve(target: String, observation: Dictionary) -> Variant:
	if target == "home":
		return observation.home
	if target == "launch_line":
		var base: Vector2 = observation.objectives[0].position
		return base+base.direction_to(observation.home)*220.0
	for objective: Dictionary in observation.objectives:
		if objective.id == target:
			return objective.position
	if target.begins_with("contact:"):
		var id := target.substr(8)
		for report: Dictionary in observation.reports:
			if report.id == id:
				return report.position
	if target.begins_with("site:"):
		var site := site_of(target.substr(5),observation)
		if not site.is_empty():
			return site.position
	return null

# Empty string when the order is legal against `observation`, otherwise why not.
static func validate(order: Dictionary, observation: Dictionary) -> String:
	var type: String = order.get("type","")
	if UNAVAILABLE.has(type):
		return UNAVAILABLE[type]
	if not TYPES.has(type):
		return "Unknown order type %s" % type
	if type == "build_unit":
		for item: Dictionary in observation.own.economy.get("catalogue",[]):
			if item.product == order.get("product",""):
				return item.error
		return "Cannot build %s" % order.get("product","")
	if type == "build_structure":
		var given: Array = order.get("units",[]) if order.get("units",[]) is Array else []
		if given.size() != 1:
			return "build_structure needs exactly one Bulldozer in units"
		var builders: Array = observation.own.units.filter(func(u): return u.id == given[0] and u.role == "builder")
		if builders.is_empty():
			return "A Bulldozer must build it"
		if order.get("rejoin","") != "":
			var open: Array = observation.own.economy.buildings.filter(func(b): return b.id == order.rejoin and b.build_remaining > 0.0)
			return "" if not open.is_empty() else "%s is not under construction" % order.rejoin
		for item: Dictionary in observation.own.economy.get("structures",[]):
			if item.kind == order.get("kind",""):
				return item.error
		return "Cannot build %s" % order.get("kind","")
	if type == "trade":
		var trade: Dictionary = observation.own.economy.get("trade",{})
		if trade.is_empty():
			return "No economy"
		if not trade.embassy:
			return "Needs an Embassy"
		if not Diplomacy.SUPPLIERS.has(order.get("supplier","")):
			return "Unknown supplier"
		if not order.get("action","") in ["negotiate","import","negotiate_export","export","cancel_export"]:
			return "Trade action is negotiate, import, negotiate_export, export or cancel_export"
		if order.action in ["import","export"] and int(order.get("quantity",0)) < 1:
			return "Quantity must be at least one"
		return ""
	var units: Array = order.get("units",[])
	if units.is_empty():
		return "No units assigned"
	if type in ["return_to_base","land","board","unload"]:
		var known := {}
		for unit: Dictionary in observation.own.units:
			known[unit.id] = unit
		for id in units:
			if not known.has(id):
				return "Unit %s is not available" % id
			var unit: Dictionary = known[id]
			if type in ["return_to_base","land"] and not unit.get("aircraft",false):
				return "%s is not an aircraft" % id
			if type == "land" and not unit.get("helicopter",false):
				return "%s cannot land in the field" % id
			if type == "unload" and int(unit.get("capacity",0)) <= 0:
				return "%s carries nobody" % id
			if type == "board" and unit.kind != "rifle":
				return "Only infantry can board"
		if type == "board":
			var carrier: Dictionary = known.get(order.get("carrier",""),{})
			if carrier.is_empty() or int(carrier.get("capacity",0)) <= 0:
				return "Unknown carrier %s" % order.get("carrier","")
		return ""
	var own := _movable(observation)
	for id in units:
		if not own.has(id):
			return "Unit %s is not available" % id
	if type == "launch_uav":
		if units.size() != 1 or order.get("role","") not in ["isr","fpv"] or order.get("size","small") != "small":
			return "Launch needs one operator, a role and Small size"
		var operators: Array = observation.own.units.filter(func(u): return u.id == units[0] and u.get("has_drone",false))
		if operators.is_empty():
			return "No drone operator"
		if resolve(order.get("target",""),observation) == null:
			return "Unknown UAV target"
		if order.role == "fpv":
			var target: String = order.get("target","")
			if not target.begins_with("contact:") or not observation.contacts.has(target.substr(8)):
				return "Attack UAV needs a currently observed target"
			if operators[0].position.distance_to(resolve(target,observation)) > 270.0:
				return "Target beyond attack mission range"
		return ""
	if type == "build_work":
		var roles := {}
		for unit: Dictionary in observation.own.units:
			roles[unit.id] = unit.role
		if units.any(func(u): return not BUILDER_ROLES.has(roles.get(u,""))):
			return "Only engineers and Bulldozers build works"
		var site := site_of(order.get("site",""),observation)
		if site.is_empty():
			return "Unknown site %s" % order.get("site","")
		var work: String = order.get("work","")
		if not RED_WORKS.has(work) or not site.works.has(work):
			return "A %s cannot go at %s" % [work,site.id]
		if site.state == "built":
			return "%s is already built" % site.id
		if site.state == "under_way" and site.work != work:
			return "A %s is under way at %s" % [site.work,site.id]
		return ""
	if type == "hold":
		return ""
	if type == "withdraw" and order.get("target","home") != "home":
		return "Withdraw goes home"
	if resolve(order.get("target",""),observation) == null:
		return "Unknown target %s" % order.get("target","")
	return ""

# Validate and carry out. Returns the execution record ("accepted" or "rejected").
# `side` {"production","economy","diplomacy"} carries out build_unit, build_work and trade.
func execute(order: Dictionary, observation: Dictionary, forces, time: float, side: Dictionary = {}) -> Dictionary:
	var error := validate(order,observation)
	var id := "O-%03d" % next_id
	next_id += 1
	if error == "":
		match order.type:
			"build_unit":
				error = _queue(id,order.product,side,time)
			"trade":
				error = _trade(id,order,side,forces,time)
			"build_structure":
				error = _structure(id,order,observation,side,forces,time)
			"build_work":
				error = _work(id,order,observation,side,forces,time)
			"return_to_base", "land", "board", "unload":
				error = _air_and_transport(order,forces,time)
			"launch_uav":
				error = forces.launch_error(order.units[0],order.role,"small")
				if error == "":
					var aircraft: String = forces.launch_drone(order.units[0],order.role,"small")
					if aircraft == "":
						error = "Could not launch UAV"
					else:
						var drone: Dictionary = _roster(forces)[aircraft]
						var point: Vector2 = resolve(order.target,observation)
						point = drone.position.move_toward(point,270.0)
						forces._assign_route(drone,point)
						if order.role == "fpv":
							drone["target"] = order.target.substr(8)
	if error != "":
		return {"order":id,"status":"rejected","reason":error,"time":time}
	if not MOVES.has(order.type):
		return {"order":id,"status":"accepted","reason":"","time":time}
	var type: String = order.type
	var target: String = order.get("target","home" if type == "withdraw" else "")
	var point: Variant = null if type == "hold" else resolve(target,observation)
	var goals := {}
	for unit_id: String in order.units:
		_release(unit_id,time)
		assigned[unit_id] = id
		var unit: Dictionary = _roster(forces)[unit_id]
		unit.erase("focus")
		unit.erase("suppress_at")
		unit["disengage"] = type in ["scout_area","withdraw"]
		var goal: Variant = point
		if point != null and type == "attack_objective" and unit.has("artillery"):
			# A named contact is the preferred target, subject to live sight and safety.
			if target.begins_with("contact:"):
				unit["focus"] = target.substr(8)
			var distance: float = unit.position.distance_to(point)
			goal = point+point.direction_to(unit.position)*minf(distance,float(unit.fire_range)*ARTILLERY_STANDOFF)
		goals[unit_id] = goal
		if goal == null:
			unit.destination = null
			unit.route = PackedVector2Array()
		elif not forces._assign_route(unit,goal):
			unit.destination = null
			unit.route = PackedVector2Array()
	orders[id] = {"id":id,"type":type,"units":order.units.duplicate(),"target":target,"point":point,"goals":goals,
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

# Follow every open order: completed when its surviving units have arrived (a work:
# when it stands), interrupted when they are all lost.
func track(forces, time: float) -> void:
	for id: String in orders:
		var order: Dictionary = orders[id]
		if order.status != "accepted" or order.type in ["build_unit","trade","build_structure"]:
			continue
		var alive: Array = order.units.filter(func(u): return _roster(forces).has(u))
		if order.type == "build_work":
			if forces.field.structures.get(forces.field.cell_at(order.point),"") == order.work:
				_end(id,"completed","",time)
			elif alive.is_empty():
				_end(id,"interrupted","units lost",time)
			continue
		if alive.is_empty():
			_end(id,"interrupted","units lost",time)
			continue
		if order.point == null:
			continue
		var goals: Dictionary = order.get("goals",{})
		var stopped: bool = alive.all(func(u): return _roster(forces)[u].destination == null)
		var arrived: bool = alive.all(func(u): return _roster(forces)[u].position.distance_to(goals.get(u,order.point)) <= ARRIVED)
		if stopped and arrived:
			_end(id,"completed","",time)
		elif stopped and alive.all(func(u): return _roster(forces)[u].position.distance_to(goals.get(u,order.point)) > ARRIVED):
			_end(id,"interrupted","no route",time)

# Queue one unit at the building that makes it. Returns an error text or "".
func _queue(id: String, product: String, side: Dictionary, time: float) -> String:
	var production = side.get("production")
	if production == null:
		return "No economy"
	for building: Dictionary in production.buildings.values():
		if production.queue_error(building.id,product,side.economy.gold,side.economy.stockpiles,production.population_of(side.economy)) == "":
			if not production.queue(building.id,product,side.economy):
				return "Could not queue %s" % product
			if not queued.has(building.id):
				queued[building.id] = []
			queued[building.id].append(id)
			orders[id] = {"id":id,"type":"build_unit","units":[],"target":product,"point":null,"building":building.id,
				"status":"accepted","issued":time,"ended":-1.0,"reason":""}
			return ""
	return "No building can queue %s now" % product

# Place a building at the site the observation offers, pay for it and send a Bulldozer to build it: construction advances only
# while the Bulldozer stands within reach (Match passes red's stopped builders to the production step).
func _structure(id: String, order: Dictionary, observation: Dictionary, side: Dictionary, forces, time: float) -> String:
	var production = side.get("production")
	if production == null or side.get("economy") == null:
		return "No economy"
	var unit: Dictionary = _roster(forces).get(order.units[0],{})
	var building: Dictionary
	if order.get("rejoin","") != "":
		building = production.buildings.get(order.rejoin,{})
		if building.is_empty():
			return "%s is gone" % order.rejoin
	else:
		var item: Dictionary = {}
		for candidate: Dictionary in observation.own.economy.get("structures",[]):
			if candidate.kind == order.kind:
				item = candidate
		if production.requirement_error(order.kind) != "":
			return production.requirement_error(order.kind)
		if not side.economy.spend(Data.BUILDINGS[order.kind].cost):
			return "Needs %dg" % ceili(Data.BUILDINGS[order.kind].cost)
		building = production.buildings[production.add_building(order.kind,item.position)]
		building.rally = observation.home
		building.rally_set = true
		var mining = side.get("mining")
		if mining != null and Data.BUILDINGS[order.kind].get("deposit","") != "":
			var deposit: Dictionary = mining.free_deposit(Data.BUILDINGS[order.kind].deposit,item.position)
			if not deposit.is_empty():
				deposit.owner = faction
		forces.add_enemy_structure(building)
	_release(unit.id,time)
	var stand: Vector2 = building.position+Vector2(0,Data.BUILDINGS[building.kind].size.z*0.5/World.METRES_PER_UNIT+6.0)
	forces._assign_route(unit,stand)
	unit["red_project"] = building.id
	unit["disengage"] = false
	orders[id] = {"id":id,"type":"build_structure","units":[unit.id],"target":"structure:"+building.id,"point":null,"building":building.id,
		"status":"accepted","issued":time,"ended":-1.0,"reason":""}
	assigned[unit.id] = id
	return ""

# Match calls this once a placed building is finished, destroyed or abandoned.
func structure_ended(building: String, status: String, reason: String, time: float) -> void:
	for id: String in orders:
		if orders[id].type == "build_structure" and orders[id].status == "accepted" and orders[id].building == building:
			_end(id,status,reason,time)

# Negotiate with a supplier or order an import, as the player does at the Embassy.
func _trade(id: String, order: Dictionary, side: Dictionary, forces, time: float) -> String:
	var diplomacy = side.get("diplomacy")
	if diplomacy == null:
		return "No economy"
	var error := ""
	match order.action:
		"negotiate":
			error = diplomacy.negotiate(order.supplier,side.economy)
		"negotiate_export":
			error = diplomacy.negotiate_export(order.supplier,side.economy)
		"cancel_export":
			if diplomacy.cancel_export_pickups(order.supplier,forces) == 0:
				error = "No waiting export pickups"
		"export":
			if order.has("price"):
				error = diplomacy.select_export_price(order.supplier,float(order.price))
			if error == "":
				error = diplomacy.order_export(order.supplier,int(order.quantity),side.economy,forces)
		_:
			error = diplomacy.order_import(order.supplier,int(order.quantity),side.economy,forces)
	if error != "":
		return error
	orders[id] = {"id":id,"type":"trade","units":[],"target":order.supplier,"action":order.action,"quantity":int(order.get("quantity",0)),
		"point":null,"status":"accepted","issued":time,"ended":-1.0,"reason":""}
	_end(id,"completed","",time)
	return ""

# Aircraft and transport orders: carried out unit by unit; accepted when at least one unit obeys.
func _air_and_transport(order: Dictionary, forces, time: float) -> String:
	var done := 0
	var last_error := ""
	for unit_id: String in order.units:
		var error := ""
		match order.type:
			"return_to_base":
				error = forces.return_to_base(unit_id)
			"land":
				error = forces.land_here(unit_id)
			"board":
				error = forces.submit_board(unit_id,order.carrier)
			"unload":
				error = forces.unload(unit_id)
		if error == "":
			done += 1
			_release(unit_id,time)
			_roster(forces)[unit_id]["disengage"] = false
		else:
			last_error = error
	return "" if done > 0 else last_error

# Send engineers to build (or rejoin) a work at a named site, paying when it starts.
func _work(id: String, order: Dictionary, observation: Dictionary, side: Dictionary, forces, time: float) -> String:
	if side.get("economy") == null:
		return "No economy"
	var site := site_of(order.site,observation)
	var point: Vector2 = site.position
	var cost := 0.0
	if site.state == "empty":
		var blocked: String = forces.work_error(order.work,point,faction)
		if blocked != "":
			return blocked
		cost = float(Data.WORKS[order.work].cost)
		if not side.economy.spend(cost):
			return "Needs %dg" % ceili(cost)
	var started := 0
	var last_error := ""
	for unit_id: String in order.units:
		var error: String = forces.order_work(unit_id,order.work,point)
		if error != "":
			last_error = error
			continue
		_release(unit_id,time)
		assigned[unit_id] = id
		_roster(forces)[unit_id]["disengage"] = false
		started += 1
	if started == 0:
		side.economy.gold += cost
		return last_error
	orders[id] = {"id":id,"type":"build_work","units":order.units.filter(func(u): return assigned.get(u,"") == id),"target":"site:"+site.id,
		"site":site.id,"work":order.work,"point":point,"status":"accepted","issued":time,"ended":-1.0,"reason":"","cost":cost}
	return ""

# A unit came out of `building`: the oldest build order there is completed.
func unit_built(building: String, unit_id: String, time: float) -> void:
	var waiting: Array = queued.get(building,[])
	if waiting.is_empty():
		return
	var id: String = waiting.pop_front()
	orders[id]["unit"] = unit_id
	_end(id,"completed","",time)

# A destroyed building takes its unfinished build orders with it.
func building_lost(building: String, time: float) -> void:
	for id: String in queued.get(building,[]):
		_end(id,"interrupted","building destroyed",time)
	queued.erase(building)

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
	return {"next_id":next_id,"orders":orders.duplicate(true),"assigned":assigned.duplicate(),"queued":queued.duplicate(true)}
