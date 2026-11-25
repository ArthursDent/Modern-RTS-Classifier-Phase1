extends RefCounted

# Production buildings with construction and a per-building unit queue.
# Gold is charged when a building is placed or a unit is queued and refunded in
# full on cancel (provisional). Imported building inputs are charged per order.
const Data = preload("res://campaign/production_data.gd")
const Training = preload("res://campaign/training.gd")
const World = preload("res://shared/world.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Battlefield = preload("res://campaign/battlefield.gd")
const OilNetwork = preload("res://campaign/oil_network.gd")
const Map = preload("res://shared/two_site_map.gd")
const EPSILON := 0.00000001
const SPACING := 14.0 # Minimum distance between buildings, in map units.
const OUTPOST := Vector2(240,285) # Centre of the build area.
const BUILD_RADIUS := 220.0
const BUILD_REACH := 30.0 # A builder this close (map units) to a site advances its construction.
const BAY_GAP_M := 5.0 # Metres between a building's front and its production bay (the bay pad's centre is 4 m further).
const RALLY_DISTANCE := 16.0 # Map units from the bay to the automatic rally point.
const JAVELIN_RADIUS := 100.0 # Infantry can rearm within this distance of an operational Barracks.

var buildings: Dictionary = {} # id -> {"id","kind","position","hp","max_hp","build_remaining","queue"}
var _next_number := 1
var id_prefix := "" # "R" for the enemy commander's base, so its ids never clash with the player's.
var home_site_id := ""
var side := "blue"
var oil := OilNetwork.new()
var neighbours: Array = [] # Other site registries sharing the map; their buildings also block placement.

func export_state() -> Dictionary:
	return {"buildings":buildings.duplicate(true),"next":_next_number,"oil":oil.export_state(),"home_site_id":home_site_id,"side":side,"id_prefix":id_prefix}

func import_state(state: Dictionary) -> void:
	buildings = state.buildings.duplicate(true)
	_next_number = state.next
	home_site_id = state.get("home_site_id","")
	side = state.get("side","blue")
	id_prefix = state.get("id_prefix",id_prefix)
	oil.import_state(state.oil)

func add_building(kind: String, at: Vector2, built := false) -> String:
	if not Data.BUILDINGS.has(kind):
		return ""
	var spec: Dictionary = Data.BUILDINGS[kind]
	var id := "%s%s-%02d" % [id_prefix,kind.substr(0,3).to_upper(),_next_number]
	_next_number += 1
	buildings[id] = {"id":id,"kind":kind,"position":at,"hp":spec.health,"max_hp":spec.health,
		"armor":0.0,"build_remaining":0.0 if built else spec.seconds,"queue":[], # Buildings have no armor (user, 2026-11-21).
		"rally":default_rally(kind,at),"rally_set":false}
	if Map.enabled:
		buildings[id]["home_site_id"] = home_site_id
		buildings[id]["credited_site_id"] = home_site_id
		buildings[id]["side"] = side
	if kind == "uav_factory":
		buildings[id]["uav_allocation"] = {}
		for role: String in Data.UAV_ROLES:
			buildings[id].uav_allocation[role] = {"small":floori(uav_capacity("small")),"medium":0,"large":0}
	return id

# Where a finished unit appears: the production bay in front of the door (fronts face +y).
static func bay_point(kind: String, at: Vector2) -> Vector2:
	return at+Vector2(0,(Data.BUILDINGS[kind].size.z*0.5+BAY_GAP_M+4.0)/World.METRES_PER_UNIT)

# The automatic rally point a little beyond the bay, clear of the building.
static func default_rally(kind: String, at: Vector2) -> Vector2:
	return bay_point(kind,at)+Vector2(0,RALLY_DISTANCE)

# Player order: new units from building `id` walk to `at`. Returns an error text or "".
func set_rally(id: String, at: Vector2) -> String:
	if not buildings.has(id) or Data.BUILDINGS[buildings[id].kind].products.is_empty():
		return "This building produces no units"
	if not at.is_finite() or not World.BOUNDS.has_point(at):
		return "Outside the theatre"
	buildings[id].rally = at
	buildings[id].rally_set = true
	return ""

# Empty string when `kind` may be placed at `at`, otherwise the reason. A resource mine (a building with
# a "deposit") goes on a free deposit of its resource anywhere a Bulldozer can reach, so it needs `mining`.
func placement_error(kind: String, at: Vector2, mining = null) -> String:
	if not Data.BUILDINGS.has(kind):
		return "Unknown building"
	var requirement: String = requirement_error(kind)
	if requirement != "":
		return requirement
	if not at.is_finite() or not World.BOUNDS.has_point(at):
		return "Outside the theatre"
	if kind == "oil_well":
		var site := oil.site_at(at,true)
		if site.is_empty(): return "Needs a discovered oil reservoir"
		at = site.position
	var resource: String = Data.BUILDINGS[kind].get("deposit","")
	if resource != "":
		if mining == null or mining.free_deposit(resource,at).is_empty():
			return "Needs a free %s deposit" % resource
		at = mining.free_deposit(resource,at).position
	elif not Map.enabled and not Data.BUILDINGS[kind].get("anywhere",false) and at.distance_to(OUTPOST) > BUILD_RADIUS:
		return "Too far from the outpost"
	if Map.enabled:
		var size: Vector3 = Data.BUILDINGS[kind].size
		var half := Vector2(size.x,size.z)*0.5/World.METRES_PER_UNIT
		if Map.excluded_rect(Rect2(at-half,half*2.0)):
			return "Buildings must remain outside the 50 m capture area"
	# A mountain mine (Rare Earth) stands on its mountain deposit; everything else needs open ground.
	if not Data.BUILDINGS[kind].get("mountain",false) and (World.terrain_at(at) not in ["Open","Hills"] or not World.passable(at,"technical")):
		return "Needs open ground"
	for production in [self]+neighbours:
		for other: Dictionary in production.buildings.values():
			if other.position.distance_to(at) < SPACING:
				return "Too close to another building"
	return ""

# Places a building and charges its cost. A resource mine snaps to its deposit and claims it for `side`.
func place(kind: String, at: Vector2, economy, mining = null, side := "blue") -> String:
	if kind == "antiair_battery" and int(economy.stockpiles.get("advanced_munitions",0)) < 1:
		return ""
	if placement_error(kind,at,mining) != "" or not economy.spend(Data.BUILDINGS[kind].cost):
		return ""
	if Data.BUILDINGS[kind].get("deposit","") != "":
		var deposit: Dictionary = mining.free_deposit(Data.BUILDINGS[kind].deposit,at)
		deposit.owner = side
		if Map.enabled: deposit["credited_site_id"] = home_site_id
		at = deposit.position
		if Data.BUILDINGS[kind].get("mountain",false):
			Battlefield.pave_pad(at) # The mine's own pad: vehicles may drive onto it.
	if kind == "oil_well": at = oil.site_at(at,true).position
	if kind == "antiair_battery": economy.spend_stockpile({"advanced_munitions":1})
	return add_building(kind,at)

func operational(id: String) -> bool:
	return buildings.has(id) and buildings[id].build_remaining <= EPSILON

func has_operational(kind: String) -> bool:
	return buildings.values().any(func(b): return b.kind == kind and b.build_remaining <= EPSILON)

func uav_level() -> int:
	var level := 0
	for building: Dictionary in buildings.values():
		if building.kind == "uav_factory" and operational(building.id):
			level = maxi(level,int(building.get("uav_level",1)))
	return level

static func uav_upgrade_cost(level: int) -> float:
	return 500.0 if level == 1 else 1000.0

static func uav_upgrade_seconds(level: int) -> float:
	return 60.0 if level == 1 else 90.0

func upgrade_error(id: String, gold: float) -> String:
	if not buildings.has(id) or buildings[id].kind != "uav_factory":
		return "Not a UAV Factory"
	var building: Dictionary = buildings[id]
	if not operational(id):
		return "Under construction"
	var level := int(building.get("uav_level",1))
	if level >= 3:
		return "Factory is at maximum level"
	if float(building.get("upgrade_remaining",0.0)) > EPSILON:
		return "Upgrade in progress"
	var cost := uav_upgrade_cost(level)
	if gold < cost:
		return "Needs %dg" % ceili(cost)
	return ""

func upgrade(id: String, economy) -> bool:
	if upgrade_error(id,economy.gold) != "":
		return false
	var level := int(buildings[id].get("uav_level",1))
	var cost := uav_upgrade_cost(level)
	if not economy.spend(cost):
		return false
	buildings[id]["upgrade_remaining"] = uav_upgrade_seconds(level)
	return true

# Military Training Complex: level 1 when built, level 2 after its one upgrade (350g, 30s).
func complex_upgrade_cost() -> float:
	return Data.SETTINGS.complex_upgrade_cost

func complex_upgrade_seconds() -> float:
	return Data.SETTINGS.complex_upgrade_seconds

func complex_level() -> int:
	var level := 0
	for building: Dictionary in buildings.values():
		if building.kind == "training_complex" and operational(building.id):
			level = maxi(level,int(building.get("complex_level",1)))
	return level

# Formation unlocks are team-wide (user, 2026-11-25): the best Training Complex of either paired site.
func team_complex_level() -> int:
	var level := complex_level()
	for site in neighbours: level = maxi(level,site.complex_level())
	return level

func complex_upgrade_error(id: String, gold: float) -> String:
	if not buildings.has(id) or buildings[id].kind != "training_complex": return "Not a Military Training Complex"
	var building: Dictionary = buildings[id]
	if not operational(id): return "Under construction"
	if int(building.get("complex_level",1)) >= 2: return "Complex is fully upgraded"
	if float(building.get("complex_upgrade_remaining",0.0)) > EPSILON: return "Upgrade in progress"
	if gold < complex_upgrade_cost(): return "Needs %dg" % ceili(complex_upgrade_cost())
	return ""

func upgrade_complex(id: String, economy) -> bool:
	if complex_upgrade_error(id,economy.gold) != "" or not economy.spend(complex_upgrade_cost()): return false
	buildings[id]["complex_upgrade_remaining"] = complex_upgrade_seconds()
	if complex_upgrade_seconds() <= EPSILON:
		buildings[id]["complex_level"] = 2
	return true

# Names of the operational buildings `kind` still needs, in the sheet's order.
func missing_requirements(kind: String) -> Array[String]:
	var missing: Array[String] = []
	for needed: String in Data.BUILDINGS.get(kind,{}).get("requires",[]):
		if not has_operational(needed):
			missing.append(Data.BUILDINGS[needed].name)
	return missing

func requirement_error(kind: String) -> String:
	if not Data.BUILDINGS.has(kind):
		return "Unknown building"
	var missing := missing_requirements(kind)
	if not missing.is_empty():
		return "Needs %s" % ", ".join(missing)
	if kind == "munitions_foundry" and not munitions_supply_running():
		return "Needs operational Steel, Chips and Fuel supply chains"
	return ""

func progress(id: String) -> float:
	var building: Dictionary = buildings.get(id,{})
	if building.is_empty():
		return 0.0
	return 1.0-building.build_remaining/Data.BUILDINGS[building.kind].seconds

# Why a product cannot be queued at a building ("" if it can).
func queue_error(id: String, product: String, gold: float, stockpiles: Dictionary = {}, population: float = INF) -> String:
	if not buildings.has(id) or not Data.PRODUCTS.has(product):
		return "Unknown"
	var building: Dictionary = buildings[id]
	var spec: Dictionary = Data.PRODUCTS[product]
	if building.build_remaining > EPSILON:
		return "Under construction"
	if building.kind not in spec.get("buildings",[spec.building]):
		return "Wrong building"
	if spec.get("pending",false):
		return "Stats pending"
	for needed: String in spec.requires:
		if not has_operational(needed):
			return "Needs %s" % Data.BUILDINGS[needed].name
	if int(building.get("uav_level",1)) < int(spec.get("uav_level",0)):
		return "Needs Level %d" % spec.uav_level # UAS teams need this UAV Factory upgraded.
	if building.queue.size() >= Data.MAX_QUEUE:
		return "Queue full"
	if gold < spec.cost:
		return "Needs %dg" % ceili(spec.cost)
	var crew := int(spec.get("personnel",0))
	if population < crew:
		return "Needs %d population" % crew
	var material_costs := Diplomacy.production_inputs(building.kind,product)
	for resource: String in material_costs:
		var required: int = material_costs[resource]
		if int(stockpiles.get(resource,0)) < required:
			return "Needs %d %s" % [required,Diplomacy.SUPPLIERS[resource].resource]
	return ""

func queue(id: String, product: String, economy) -> bool:
	var building: Dictionary = buildings.get(id,{})
	var inputs: Dictionary = Diplomacy.production_inputs(building.get("kind",""),product)
	if queue_error(id,product,economy.gold,economy.stockpiles,population_of(economy)) != "" or not economy.spend(Data.PRODUCTS[product].cost):
		return false
	if not economy.spend_stockpile(inputs):
		economy.gold += Data.PRODUCTS[product].cost
		return false
	var crew := _take_crew(product,economy)
	var profile := training_profile(id,product)
	buildings[id].queue.append({"product":product,"remaining":profile.duration,"duration":profile.duration,
		"training":profile.bonus,"inputs":inputs,"personnel":crew})
	return true

# The recruit (war) share of an economy's population; INF for isolated rule callers without population.
static func population_of(economy) -> float:
	return float(economy.war_population()) if economy != null and economy.has_method("war_population") else INF

static func _take_crew(product: String, economy) -> int:
	var crew := int(Data.PRODUCTS[product].get("personnel",0))
	if economy.has_method("spend_population") and economy.spend_population(crew):
		return crew
	return 0

# Snapshot duration/quality when ordered; later selector changes never alter queues.
func training_profile(id: String, product: String) -> Dictionary:
	var building: Dictionary = buildings.get(id,{})
	var factor := 1.0
	if building.get("kind","") == "barracks" and product in Training.PRODUCTS:
		factor = clampf(float(building.get("training_factor",1.0)),1.0,Training.maximum_factor(building))
	return {"duration":float(Data.PRODUCTS[product].seconds)*factor,"bonus":Training.bonus(factor)}

func set_training_factor(id: String, factor: float) -> bool:
	var building: Dictionary = buildings.get(id,{})
	if building.get("kind","") != "barracks" or not operational(id) or not is_finite(factor) or factor < 1.0 or factor > Training.maximum_factor(building):
		return false
	building["training_factor"] = factor
	return true

func javelin_queue_error(id: String, gold: float, stockpiles: Dictionary = {}, population: float = INF) -> String:
	var building: Dictionary = buildings.get(id,{})
	if building.is_empty() or building.kind != "barracks":
		return "Wrong building"
	var base_cost: float = Data.PRODUCTS.infantry.cost
	var error := queue_error(id,"infantry",maxf(gold,base_cost),stockpiles,population)
	if error != "":
		return error
	var total_cost := base_cost+Data.JAVELIN_UPGRADE.cost
	if gold < total_cost:
		return "Needs %dg" % ceili(total_cost)
	return ""

func queue_javelin_infantry(id: String, economy) -> bool:
	if javelin_queue_error(id,economy.gold,economy.stockpiles,population_of(economy)) != "":
		return false
	var base: Dictionary = Data.PRODUCTS.infantry
	var upgrade: Dictionary = Data.JAVELIN_UPGRADE
	var inputs := Diplomacy.production_inputs("barracks","infantry")
	var total_cost := float(base.cost)+float(upgrade.cost)
	if not economy.spend(total_cost):
		return false
	if not economy.spend_stockpile(inputs):
		economy.gold += total_cost
		return false
	var profile := training_profile(id,"infantry")
	var duration := float(profile.duration)+float(upgrade.seconds)
	buildings[id].queue.append({"product":"infantry","upgrade":"javelin","remaining":duration,
		"duration":duration,"training":profile.bonus,"gold_cost":total_cost,"inputs":inputs,"personnel":_take_crew("infantry",economy)})
	return true

func sa7_queue_error(id: String, gold: float, stockpiles: Dictionary = {}, population: float = INF) -> String:
	var building: Dictionary = buildings.get(id,{})
	if building.is_empty() or building.kind != "barracks":
		return "Wrong building"
	var base_cost: float = Data.PRODUCTS.infantry.cost
	var error := queue_error(id,"infantry",maxf(gold,base_cost),stockpiles,population)
	if error != "":
		return error
	if int(stockpiles.get("advanced_munitions",0)) < 1:
		return "Needs 1 Advanced Munitions"
	var total_cost: float = base_cost+Data.SA7_UPGRADE.cost
	if gold < total_cost:
		return "Needs %dg" % ceili(total_cost)
	return ""

func queue_sa7_infantry(id: String, economy) -> bool:
	if sa7_queue_error(id,economy.gold,economy.stockpiles,population_of(economy)) != "":
		return false
	var base: Dictionary = Data.PRODUCTS.infantry
	var upgrade: Dictionary = Data.SA7_UPGRADE
	var inputs := Diplomacy.production_inputs("barracks","infantry")
	inputs["advanced_munitions"] = 1
	var total_cost := float(base.cost)+float(upgrade.cost)
	if not economy.spend(total_cost):
		return false
	if not economy.spend_stockpile(inputs):
		economy.gold += total_cost
		return false
	var profile := training_profile(id,"infantry")
	var duration := float(profile.duration)+float(upgrade.seconds)
	buildings[id].queue.append({"product":"infantry","upgrade":"sa7","remaining":duration,
		"duration":duration,"training":profile.bonus,"gold_cost":total_cost,"inputs":inputs,"personnel":_take_crew("infantry",economy)})
	return true

func cancel(id: String, index: int, economy) -> bool:
	if not buildings.has(id) or index < 0 or index >= buildings[id].queue.size():
		return false
	var item: Dictionary = buildings[id].queue[index]
	buildings[id].queue.remove_at(index)
	economy.gold += float(item.get("gold_cost",Data.PRODUCTS[item.product].cost))
	economy.refund_stockpile(item.get("inputs",{}))
	if economy.has_method("refund_population"):
		economy.refund_population(int(item.get("personnel",0)))
	return true

# Advance every building; returns finished units as {"building","product","at" (the bay),"rally","rally_set","inputs"}.
# World callers pass stopped workers with position/project fields. Isolated rule
# callers may pass positions; null bypasses builder requirements.
const REPAIR_TIME_SHARE := 0.5 # A full repair takes this share of the build time...
const REPAIR_COST_SHARE := 0.5 # ...and this share of the build cost.

# Hit points per second and gold per hit point while a Bulldozer repairs `building`.
static func repair_rates(building: Dictionary) -> Vector2:
	var spec: Dictionary = Data.BUILDINGS[building.kind]
	return Vector2(building.max_hp/maxf(0.001,spec.seconds*REPAIR_TIME_SHARE),spec.cost*REPAIR_COST_SHARE/maxf(0.001,building.max_hp))

func _repair(building: Dictionary, delta: float, economy) -> void:
	var rates := repair_rates(building)
	var hp: float = minf(building.max_hp-building.hp,rates.x*delta)
	if rates.y > 0.0:
		hp = minf(hp,maxf(0.0,economy.gold)/rates.y)
	if hp <= 0.0:
		return
	economy.gold -= hp*rates.y
	building.hp = minf(building.max_hp,building.hp+hp)
	building.repairing = true

# With `economy`, an assigned worker within BUILD_REACH repairs an operational
# building: a full repair takes half the build time and costs half
# the build cost, charged as the HP comes back; it pauses while gold runs out.
func step(delta: float, builders: Variant = null, economy = null) -> Array:
	var finished := []
	if delta <= 0.0 or not is_finite(delta):
		return finished
	Training.step_buildings(delta,self)
	if economy != null:
		_step_munitions(delta,economy)
	# Each stopped worker may attend exactly one assigned project. Vector positions
	# remain supported for isolated rule callers; each is consumed once per tick.
	var available: Array = [] if builders == null else builders.duplicate()
	for building: Dictionary in buildings.values():
		if building.kind == "training_complex" and building.build_remaining <= EPSILON and float(building.get("complex_upgrade_remaining",0.0)) > EPSILON:
			building["complex_upgrade_remaining"] = maxf(0.0,float(building.complex_upgrade_remaining)-delta)
			if building.complex_upgrade_remaining <= EPSILON:
				building["complex_upgrade_remaining"] = 0.0
				building["complex_level"] = 2
		if building.kind == "uav_factory" and building.build_remaining <= EPSILON:
			if economy != null:
				_produce_uavs(building,delta,economy)
			var upgrade_left := float(building.get("upgrade_remaining",0.0))
			if upgrade_left > EPSILON:
				upgrade_left = maxf(0.0,upgrade_left-delta)
				building["upgrade_remaining"] = upgrade_left
				if upgrade_left <= EPSILON:
					building["upgrade_remaining"] = 0.0
					building["uav_level"] = mini(3,int(building.get("uav_level",1))+1)
			elif upgrade_left > 0.0:
				# An already-completed fractional timer must not lock the next upgrade.
				building["upgrade_remaining"] = 0.0
		var left := delta
		building["attended"] = builders == null
		var payer = economy # A visiting Bulldozer's home pays for its repair (user, 2026-11-25).
		for worker in available:
			var at: Vector2 = worker if worker is Vector2 else worker.position
			var assigned: bool = worker is Vector2 or worker.get("project","") == building.id
			if assigned and at.distance_to(building.position) <= BUILD_REACH:
				building.attended = true
				if worker is Dictionary and worker.get("economy") != null: payer = worker.economy
				available.erase(worker)
				break
		building["repairing"] = false
		if economy != null and builders != null and building.attended and building.build_remaining <= EPSILON and building.hp < building.max_hp:
			_repair(building,delta,payer)
		if building.build_remaining > EPSILON and not building.attended:
			continue
		if building.build_remaining > EPSILON:
			var built := minf(building.build_remaining,left)
			building.build_remaining -= built
			left -= built
			if building.build_remaining <= EPSILON:
				building.build_remaining = 0.0
				# A resource mine includes one Miner, free, the moment it is finished.
				var included: String = Data.BUILDINGS[building.kind].get("includes","")
				if included != "":
					finished.append({"building":building.id,"kind":building.kind,"product":included,"at":bay_point(building.kind,building.position),
						"rally":building.rally,"rally_set":false,"inputs":{},"free":true})
		while left > EPSILON and building.build_remaining == 0.0 and not building.queue.is_empty():
			var item: Dictionary = building.queue[0]
			var worked := minf(item.remaining,left)
			item.remaining -= worked
			left -= worked
			if item.remaining > EPSILON:
				break
			building.queue.pop_front()
			finished.append({"building":building.id,"kind":building.kind,"product":item.product,"at":bay_point(building.kind,building.position),
				"rally":building.rally,"rally_set":building.rally_set,"inputs":item.get("inputs",{}),
				"upgrade":item.get("upgrade",""),"training":item.get("training",0.0)})
	return finished

func munitions_supply_running() -> bool:
	# Every local processor and its source facility must be operational.
	if not has_operational("oil_well") or not has_operational("refinery"):
		return false
	if not oil.components(self).any(func(g): return not g.wells.is_empty() and not g.refineries.is_empty()):
		return false
	for chain: Array in [["iron_mine","steel_mill",5.0],["rare_earth_mine","chip_factory",5.0]]:
		if not has_operational(chain[0]):
			return false
		if not has_operational(chain[1]):
			return false
	return true

func _step_munitions(delta: float, economy) -> void:
	var recipe := {"steel":int(Data.SETTINGS.get("munitions_steel",1)),"semiconductor_chips":int(Data.SETTINGS.get("munitions_chips",1)),"fuel":int(Data.SETTINGS.get("munitions_fuel",1))}
	var seconds: float = Data.SETTINGS.get("munitions_seconds",30.0)
	for building: Dictionary in buildings.values():
		if building.kind != "munitions_foundry" or not operational(building.id):
			continue
		building["munitions_running"] = recipe.keys().all(func(key): return economy.stockpiles.get(key,0) >= recipe[key])
		if not building.munitions_running:
			continue
		building["munitions_remaining"] = float(building.get("munitions_remaining",seconds))-delta
		while building.munitions_remaining <= EPSILON and economy.spend_stockpile(recipe):
			economy.add_stock("advanced_munitions",1)
			building.munitions_remaining += seconds
			if not recipe.keys().all(func(key): return economy.stockpiles.get(key,0) >= recipe[key]):
				building.munitions_remaining = seconds
				break

func javelin_training_error(unit_id: String, forces, gold: float) -> String:
	var unit: Dictionary = forces.controlled_units().get(unit_id,{})
	if float(unit.get("training_remaining",0.0)) > EPSILON:
		return "Squad training in progress"
	if unit.is_empty() or unit.get("variant","") != "infantry":
		return "Only standard Infantry can equip Javelin"
	if unit.get("sa7",false) or float(unit.get("sa7_training_remaining",0.0)) > EPSILON:
		return "Cannot combine Javelin with SA-7"
	if unit.get("javelin",false):
		return "Javelin already equipped"
	if float(unit.get("javelin_training_remaining",0.0)) > EPSILON:
		return "Javelin training in progress"
	if unit.get("destination") != null:
		return "Stop the squad to rearm"
	if gold < Data.JAVELIN_UPGRADE.cost:
		return "Needs %dg" % ceili(Data.JAVELIN_UPGRADE.cost)
	if _nearest_javelin_barracks(unit.position) == "":
		return "Needs an operational Barracks within %d" % roundi(JAVELIN_RADIUS)
	return ""

func start_javelin_training(unit_id: String, forces, economy) -> String:
	var error := javelin_training_error(unit_id,forces,economy.gold)
	if error != "":
		return error
	if not economy.spend(Data.JAVELIN_UPGRADE.cost):
		return "Needs %dg" % ceili(Data.JAVELIN_UPGRADE.cost)
	var unit: Dictionary = forces.controlled_units()[unit_id]
	unit["javelin_training_remaining"] = Data.JAVELIN_UPGRADE.seconds
	unit["javelin_barracks"] = _nearest_javelin_barracks(unit.position)
	return ""

func step_javelin_training(delta: float, forces) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	for unit: Dictionary in forces.controlled_units().values():
		var remaining := float(unit.get("javelin_training_remaining",0.0))
		if remaining <= EPSILON:
			continue
		var barracks: Dictionary = buildings.get(unit.get("javelin_barracks",""),{})
		if barracks.is_empty() or barracks.kind != "barracks" or not operational(barracks.id):
			continue
		if unit.get("destination") != null or unit.position.distance_to(barracks.position) > JAVELIN_RADIUS:
			continue
		remaining = maxf(0.0,remaining-delta)
		unit["javelin_training_remaining"] = remaining
		if remaining <= EPSILON:
			unit["javelin_training_remaining"] = 0.0
			unit.erase("javelin_barracks")
			if not forces.equip_javelin(unit.id):
				push_error("Javelin training completed for an ineligible unit: %s" % unit.id)

func sa7_training_error(unit_id: String, forces, gold: float, stockpiles: Dictionary = {}) -> String:
	var unit: Dictionary = forces.controlled_units().get(unit_id,{})
	if float(unit.get("training_remaining",0.0)) > EPSILON:
		return "Squad training in progress"
	if unit.is_empty() or unit.get("variant","") != "infantry":
		return "Only standard Infantry can equip SA-7"
	if unit.get("javelin",false) or float(unit.get("javelin_training_remaining",0.0)) > EPSILON:
		return "Cannot combine SA-7 with other equipment upgrades"
	if int(stockpiles.get("advanced_munitions",0)) < 1:
		return "Needs 1 Advanced Munitions"
	if unit.get("sa7",false):
		return "SA-7 already equipped"
	if float(unit.get("sa7_training_remaining",0.0)) > EPSILON:
		return "SA-7 training in progress"
	if unit.get("destination") != null:
		return "Stop the squad to rearm"
	if gold < Data.SA7_UPGRADE.cost:
		return "Needs %dg" % ceili(Data.SA7_UPGRADE.cost)
	if _nearest_javelin_barracks(unit.position) == "":
		return "Needs an operational Barracks within %d" % roundi(JAVELIN_RADIUS)
	return ""

func start_sa7_training(unit_id: String, forces, economy) -> String:
	var error := sa7_training_error(unit_id,forces,economy.gold,economy.stockpiles)
	if error != "":
		return error
	if not economy.spend(Data.SA7_UPGRADE.cost):
		return "Needs %dg" % ceili(Data.SA7_UPGRADE.cost)
	economy.spend_stockpile({"advanced_munitions":1})
	var unit: Dictionary = forces.controlled_units()[unit_id]
	unit["sa7_training_remaining"] = Data.SA7_UPGRADE.seconds
	unit["sa7_barracks"] = _nearest_javelin_barracks(unit.position)
	return ""

func step_sa7_training(delta: float, forces) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	for unit: Dictionary in forces.controlled_units().values():
		var remaining := float(unit.get("sa7_training_remaining",0.0))
		if remaining <= EPSILON:
			continue
		var barracks: Dictionary = buildings.get(unit.get("sa7_barracks",""),{})
		if barracks.is_empty() or barracks.kind != "barracks" or not operational(barracks.id):
			continue
		if unit.get("destination") != null or unit.position.distance_to(barracks.position) > JAVELIN_RADIUS:
			continue
		remaining = maxf(0.0,remaining-delta)
		unit["sa7_training_remaining"] = remaining
		if remaining <= EPSILON:
			unit["sa7_training_remaining"] = 0.0
			unit.erase("sa7_barracks")
			if not forces.equip_sa7(unit.id):
				push_error("SA-7 training completed for an ineligible unit: %s" % unit.id)

# Any friendly Barracks rearms (user, 2026-11-25); the Barracks' own site steps the rearm.
func _nearest_javelin_barracks(at: Vector2) -> String:
	var best := ""
	var nearest := JAVELIN_RADIUS
	for site in [self]+neighbours:
		for id: String in site.buildings:
			var building: Dictionary = site.buildings[id]
			if building.kind != "barracks" or not site.operational(id):
				continue
			var distance: float = at.distance_to(building.position)
			if distance <= nearest:
				best = id
				nearest = distance
	return best

static func uav_capacity(size: String) -> float:
	return maxf(1.0,Data.SETTINGS.get("uav_%s_per_min" % size,Data.DEFAULT_SETTINGS.get("uav_%s_per_min" % size,1.0)))

# Rates are desired whole UAVs/minute for one independent role pool at this factory.
func uav_allocation(id: String, role: String) -> Dictionary:
	return buildings.get(id,{}).get("uav_allocation",{}).get(role,{"small":0,"medium":0,"large":0}).duplicate()

static func uav_capacity_used(allocation: Dictionary) -> float:
	var used := 0.0
	for size: String in Data.UAV_SIZES:
		used += float(allocation.get(size,0))/uav_capacity(size)
	return used

# Allocation after raising `size` by one UAV/min (user, 2026-11-21): if the pool would overflow, take the
# capacity from the smaller sizes first (Small, then Medium for Large) instead of asking the player to lower
# them by hand. Empty when even that cannot make room.
static func raised_uav_allocation(allocation: Dictionary, size: String) -> Dictionary:
	var next := allocation.duplicate()
	next[size] = int(next.get(size,0))+1
	for smaller: String in Data.UAV_SIZES.slice(0,Data.UAV_SIZES.find(size)):
		while uav_capacity_used(next) > 1.0+EPSILON and int(next.get(smaller,0)) > 0:
			next[smaller] = int(next[smaller])-1
	return next if uav_capacity_used(next) <= 1.0+EPSILON else {}

# Raise one size by a UAV/min, shifting output down from smaller sizes if the pool is full. Error or "".
func raise_uav_allocation(id: String, role: String, size: String) -> String:
	var current := uav_allocation(id,role)
	var next := raised_uav_allocation(current,size)
	if next.is_empty(): return "Not enough %s manufacturing capacity" % ("ISR" if role == "isr" else "Attack")
	return set_uav_allocation(id,role,next)

func set_uav_allocation(id: String, role: String, allocation: Dictionary) -> String:
	if not buildings.has(id) or buildings[id].kind != "uav_factory": return "Not a UAV Factory"
	if not operational(id): return "Under construction"
	if role not in Data.UAV_ROLES: return "Unknown UAV role"
	var previous := uav_allocation(id,role)
	var rates := {"small":0,"medium":0,"large":0}
	for size in allocation:
		if size not in Data.UAV_SIZES: return "Unknown UAV size"
		var rate = allocation[size]
		if typeof(rate) not in [TYPE_INT,TYPE_FLOAT]: return "Use whole non-negative UAVs per minute"
		if not is_finite(float(rate)) or rate < 0 or float(rate) != floorf(float(rate)): return "Use whole non-negative UAVs per minute"
		if rate > maxf(uav_capacity(size),float(previous.get(size,0))): return "Not enough manufacturing capacity"
		if rate > 0 and Data.UAV_SIZES.find(size)+1 > int(buildings[id].get("uav_level",1)): return "Needs UAV Factory level %d" % (Data.UAV_SIZES.find(size)+1)
		rates[size] = int(rate)
	var used := uav_capacity_used(rates)
	if used > 1.0+EPSILON and used >= uav_capacity_used(previous)-EPSILON: return "Not enough %s manufacturing capacity" % ("ISR" if role == "isr" else "Attack")
	buildings[id].uav_allocation[role] = rates
	return ""

# F6 may lower capacity beneath a saved allocation. Scale effective rates together
# until the player adjusts them, so tuning never grants excess manufacturing.
func uav_rates(id: String, role: String) -> Dictionary:
	var rates := uav_allocation(id,role)
	for size: String in Data.UAV_SIZES:
		if Data.UAV_SIZES.find(size)+1 > int(buildings[id].get("uav_level",1)): rates[size] = 0
	var scale := maxf(1.0,uav_capacity_used(rates))
	for size: String in Data.UAV_SIZES: rates[size] = float(rates[size])/scale
	return rates

func _produce_uavs(building: Dictionary, delta: float, economy) -> void:
	for role: String in Data.UAV_ROLES:
		var rates := uav_rates(building.id,role)
		for size: String in Data.UAV_SIZES:
			if rates[size] <= 0.0: continue # Idle capacity earns no credit; partial units stay with their size.
			var key := Data.uav_stock_key(size,role)
			var progress_key := key+"_progress"
			var progress := float(building.get(progress_key,0.0))+delta*float(rates[size])/60.0
			var produced := floori(progress+EPSILON)
			if produced > 0:
				economy.add_stock(key,produced)
				progress -= produced
			building[progress_key] = maxf(0.0,progress)
