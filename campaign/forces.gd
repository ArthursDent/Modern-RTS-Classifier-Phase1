extends "res://simulation/model.gd"

const Battlefield = preload("res://campaign/battlefield.gd")
const Atlas = preload("res://shared/campaign_atlas.gd")
const World = preload("res://shared/world.gd")
const ProductionData = preload("res://campaign/production_data.gd")
const Fuel = preload("res://campaign/fuel.gd")
const Combat = preload("res://campaign/combat.gd")
const ElectronicWarfare = preload("res://campaign/electronic_warfare.gd")
var ew_reports := {} # Approximate launch areas; never visual contacts or attack targets.
const BATTERIES := {"mortar":190.0,"105mm":300.0,"M777":460.0}
# Import convoys crawl at almost infantry pace (user, 2026-11-15); infantry is 48.
const CONVOY_SPEED := 44.0
const UNIT_SPEED := {"rifle": 48.0, "technical": 92.0, "armored_car": 65.0, "large_drone":120.0, "mortar":35.0,"105mm":28.0,"M777":24.0}
const UNIT_PREFIX := {"rifle": "R", "technical": "T", "armored_car": "AC", "large_drone":"D","mortar":"MOR","105mm":"105","M777":"777"}
const HILL_SIGHT_BONUS := 1.3 # Ground observers standing on a hill see this much farther.
const SIGHT := {"rifle":125.0, "technical":150.0, "armored_car":160.0, "large_drone":230.0,"mortar":100.0,"105mm":100.0,"M777":100.0}
const BURST_RADIUS := 40.0
const JAM_RADIUS := 95.0
var shell_effects: Array[Dictionary] = []
const ATTACHED_SIGHT := 180.0
const BUILDING_SIGHT := 200.0
const FIRE_RANGE := {"rifle": 100.0, "technical": 125.0, "armored_car": 136.0}
const FIRE_DAMAGE := {"rifle": 12.0, "technical": 19.0, "armored_car": 24.0}
const SQUAD_HP := 100.0
const DIG_SECONDS := 4.0
const BREACH_SECONDS := {"minefield": 6.0, "wall": 10.0}
const MINE_DAMAGE := 75.0
const RAID_GOAL := Vector2(216, 258)
const RAID_SPAWNS := [Vector2(900, 250), Vector2(900, 330)]
const FACILITIES := [Rect2(144, 200, 64, 44), Rect2(228, 278, 64, 44)]
const ASSEMBLY_POINTS := [Vector2(183, 260), Vector2(295, 310)]
const MAX_SLICE := 0.125

var field := Battlefield.new()
var terrain_district := "central"
# Theatre mode: positions are in the shared World frame spanning all three
# districts. Encounters keep the default single-district local frame.
var theatre := false
var drone_economy = null
var red_drone_economy = null
# Theatre combat resolves discrete volleys at the same damage per second as the
# continuous encounter model, so each volley is a shot event for presentation.
const FIRE_INTERVAL := 0.8
const ENEMY_DAMAGE := 60.0 # An enemy squad matches an infantry squad: 12 x 4 x 1.25.
const ENEMY_REACH := 95.0 # Before range_scale().
const BUNKER_FACTOR := 0.25
var shots: Array[Dictionary] = []
# Direct-fire projectiles in flight (theatre): damage and suppression land on arrival.
var rounds: Array[Dictionary] = []
var combat_clock := 0.0
var player_kills := 0 # Global enemy formation kills; independent of individual XP eligibility.
var combat_rng := RandomNumberGenerator.new()
var raiding := false
var raid_status := "Ready"
var _enemies: Dictionary = {}
var _neutrals: Dictionary = {}
var _visible: Dictionary = {}
var _visible_buildings: Dictionary = {}
var _remembered: Dictionary = {}
var _world_buildings: Dictionary = {}
var destroyed_buildings: Array[String] = []
var _next_number := 1
var hostile_buildings := {}
const SABOTAGE_SECONDS := 6.0
# Armor classes from the design sheets: the share of incoming damage each blocks.
# A weapon's armor penetration ignores that share of the armor (50% AP halves it).
const ARMOR_BLOCK := {"unarmored":0.0, "light armor":0.25, "medium armor":0.5, "heavy armor":0.75}
const SMOKE_RADIUS := 14.4 # map units (60 m)
const SMOKE_SECONDS := 8.0
const SHELL_LIFE := 0.55
const HE_EDGE := 0.4 # Share of full damage at the edge of the blast.


static func armor_factor(armor: float, penetration: float) -> float:
	return 1.0 - armor * (1.0 - clampf(penetration, 0.0, 1.0))


# Target types (user rule, 2026-11-13): a weapon is fully effective against its
# listed target types and half as effective against anything else. This
# multiplies with armor. Classes: "infantry", "unarmored" (soft vehicles and
# guns) and "armored" (any vehicle with armor).
const OFF_TARGET := 0.5
const ENEMY_TARGETS := ["infantry","unarmored"] # Enemy rifles, as the infantry sheet.


# Sheet wording, one comma-separated item at a time: "Infantry, unarmored targets,
# armored with upgrades" -> infantry and unarmored (items needing upgrades do not
# count yet); "Armor" or "Armored vehicles" -> armored; "All types" -> all.
# Buildings use their armor value to determine their target class.
static func parse_targets(text: String) -> Array:
	var classes := []
	for item: String in text.to_lower().replace(";",",").replace(" and ",",").split(","):
		if item.contains("with upgrade"):
			continue
		if item.contains("all type") or item.strip_edges() == "all":
			return ["all"]
		var found := []
		if item.contains("infantry"):
			found.append("infantry")
		if item.contains("unarmored") or item.contains("soft"):
			found.append("unarmored")
		elif item.contains("armor"):
			found.append("armored")
		for c in found:
			if not classes.has(c):
				classes.append(c)
	return classes


static func target_class(unit: Dictionary) -> String:
	if unit.kind == "rifle":
		return "infantry"
	if unit.get("armor",1.0 if unit.kind == "armored_car" else 0.0) > 0.0:
		return "armored"
	return "unarmored"


# Empty `targets` means a unit without sheet data: no target-type modifier.
static func type_factor(targets: Array, victim: Dictionary) -> float:
	if targets.is_empty() or targets.has("all") or targets.has(target_class(victim)):
		return 1.0
	return OFF_TARGET


func _init() -> void:
	Battlefield.road_cells.clear() # Built roads belong to one game.
	super(false)
	combat_rng.seed = 20261114


func _unit(id: String, kind: String, at: Vector2) -> Dictionary:
	return {
		"id": id, "kind": kind, "position": at, "destination": null,
		"route": PackedVector2Array(), "speed": UNIT_SPEED[kind],
		"hp": SQUAD_HP, "max_hp": SQUAD_HP, "dug_in": false,
		"dig_remaining": 0.0, "cover": "Open", "has_drone": false, "drone_active": false,
		"engineer":false, "breach_cell":null, "breach_remaining":0.0,
		"ew":false, "jamming":false, "reload":0.0,
		"special_forces":false, "spotted":false, "sabotage_cell":null, "sabotage_left":0.0,
		"watch_direction":Vector2.LEFT, "drones":{}, "drone_role":""
	}

# Engagement and observation scale (user, 2026-11-14: "cut all engagement ranges and
# observation windows in half"). Workbook Game Placeholders "Range and observation scale".
# Applies in the theatre to every direct-fire range and every sight radius, both sides,
# buildings and drone sensors. Artillery range and the drone flight leash are unchanged.
func range_scale() -> float:
	return float(ProductionData.SETTINGS.get("range_scale",0.5)) if theatre else 1.0


# Theatre pace (user, 2026-11-14: "everything is a little too fast"): movement of
# every formation except ISR/explosive drones, and the direct-fire rate. Per-hit damage is unchanged,
# so halving the attack speed halves damage per second.
func move_scale() -> float:
	return float(ProductionData.SETTINGS.get("move_scale",0.5)) if theatre else 1.0


func fire_interval() -> float:
	return FIRE_INTERVAL/maxf(float(ProductionData.SETTINGS.get("attack_scale",0.5)),0.01) if theatre else FIRE_INTERVAL

func building_sight() -> float:
	return BUILDING_SIGHT*range_scale()

func attached_sight() -> float:
	return ATTACHED_SIGHT*range_scale()

func base_sight(kind: String) -> float:
	return float(SIGHT.get(kind,100.0))*range_scale()

func set_world_buildings(buildings: Dictionary) -> void:
	_world_buildings = buildings
	_update_observations()

func add_unit(kind: String, at: Vector2) -> String:
	var special := kind == "special_forces"
	if special:
		kind = "rifle"
	if kind == "scout":
		kind = "large_drone"
	if not UNIT_SPEED.has(kind) or not _in_bounds(at):
		return ""
	if kind != "large_drone" and (not _passable(at,kind) or field.structures.get(field.cell_at(at), "") == "wall"):
		return ""
	var id := "%s-%02d" % ["SF" if special else UNIT_PREFIX[kind], _next_number]
	_next_number += 1
	_units[id] = _unit(id, kind, at)
	_units[id]["xp"] = 0.0 # Player companies start at Level 1 (`campaign/combat.gd`).
	_units[id]["training"] = 0.0 # Domestic training accuracy bonus; 0 until Barracks training exists.
	if special:
		_units[id].special_forces = true
		_units[id].max_hp = 40.0
		_units[id].hp = 40.0
	_update_cover()
	_update_observations()
	return id


func add_neutral_truck(id: String, at: Vector2, health: float) -> bool:
	var staged_off_map := theatre and at.x >= -70.0 and at.x < 0.0 \
		and absf((at.y-303.0)+0.232*at.x) <= 3.0
	if id == "" or _neutrals.has(id) or _units.has(id) or _enemies.has(id) \
			or (not _in_bounds(at) and not staged_off_map) or health <= 0.0:
		return false
	_neutrals[id] = {"id":id,"kind":"delivery_truck","move_kind":"technical","position":at,
		"destination":null,"route":PackedVector2Array(),"speed":CONVOY_SPEED,
		"home_position":at,"hp":health,"max_hp":health,"armor":0.0,"reload":0.0,"watch_direction":Vector2.LEFT,
		"delivery_state":"idle","order_id":""}
	_update_observations()
	return true


# A red delivery truck (enemy commander trade, `Diplomacy` with side "red"): a red
# formation that blue can see and shoot. It may wait off the east map edge.
func add_enemy_truck(id: String, at: Vector2, health: float) -> bool:
	if id == "" or _enemies.has(id) or _units.has(id) or health <= 0.0:
		return false
	var truck := _unit(id,"technical",at)
	truck.merge({"kind":"delivery_truck","move_kind":"technical","hp":health,"max_hp":health,"armor":0.0,
		"members":1,"unarmed":true,"home_position":at,"delivery_state":"idle","order_id":"","speed":CONVOY_SPEED},true)
	_enemies[id] = truck
	_update_observations()
	return true


# Spawn a produced unit from the design sheet: simulation kind plus its formation
# size and health, engineer flag or attached drone.
func add_product(product: String, at: Vector2) -> String:
	var spec: Dictionary = ProductionData.PRODUCTS.get(product,{})
	if spec.is_empty() or spec.get("pending",false):
		return ""
	var sim: Dictionary = spec.sim
	var id := add_unit(sim.kind,at)
	if id == "":
		return ""
	var unit: Dictionary = _units[id]
	unit.hp = spec.health
	unit.max_hp = spec.health
	unit["variant"] = product
	unit["members"] = spec.members
	# Sheet range and observation use ~4 sheet units per map unit.
	unit["fire_range"] = float(spec.sheet.range)/ProductionData.SHEET_UNITS_PER_MAP_UNIT 		* (1.0 if sim.get("artillery",false) or sim.get("drone",false) else range_scale()) # Drone squads: range is the flight leash.
	# Sheet attack is per member: damage per second = members x attack x shots per second.
	unit["dps"] = spec.members*float(spec.sheet.attack)*float(spec.sheet.shots_per_second)
	unit["sight"] = float(spec.sheet.observation)/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale()
	unit["armor"] = float(ARMOR_BLOCK.get(spec.sheet.armor,0.0))
	unit["armor_pen"] = float(spec.sheet.armor_pen)/100.0
	unit["targets"] = parse_targets(spec.sheet.targets)
	if spec.sheet.has("accuracy"):
		unit["accuracy"] = float(spec.sheet.accuracy)/100.0
	unit["suppress_weight"] = float(spec.sheet.get("suppression",1.0))
	if spec.sheet.has("secondary"):
		var second: Dictionary = spec.sheet.secondary
		unit["secondary"] = {"dps":spec.members*float(second.attack)*float(second.shots_per_second),
			"range":float(second.range)/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale(),"targets":parse_targets(second.targets)}
	if sim.get("artillery",false):
		# One HE salvo from every surviving gun per reload; smoke uses the same reload.
		unit["artillery"] = {"salvo":spec.members*float(spec.sheet.attack),"reload":1.0/float(spec.sheet.shots_per_second),
			"blast":float(sim.blast_m)/World.METRES_PER_UNIT}
	# Sheet movement is [road, open plain, forest] in sheet units per second (same ~4 per map unit
	# as range). It replaces the kind's built-in speed; terrain with no sheet column (rivers,
	# mountains) keeps the old terrain factor applied to the open-plain speed.
	if spec.sheet.has("movement"):
		var move: Array = spec.sheet.movement
		unit["terrain_speed"] = {"Road":float(move[0])/ProductionData.SHEET_UNITS_PER_MAP_UNIT,
			"Woods":float(move[2])/ProductionData.SHEET_UNITS_PER_MAP_UNIT}
		unit.speed = float(move[1])/ProductionData.SHEET_UNITS_PER_MAP_UNIT
	if sim.get("builder",false):
		unit["builder"] = true
	if sim.get("miner",false):
		unit["miner"] = true
	if sim.get("builder",false) or sim.get("miner",false):
		unit["unarmed"] = true
	if sim.get("electronic_warfare",false):
		unit["electronic_warfare"] = true
		unit["unarmed"] = true
	if sim.get("electronic_warfare",false) or sim.has("drone_size"):
		# EW vehicles and UAS Teams match a Technical on every terrain (user, 2026-11-15).
		var technical: Dictionary = ProductionData.PRODUCTS.technical.sheet
		unit.erase("terrain_speed")
		unit.speed = UNIT_SPEED.technical
		if technical.has("movement"):
			unit["terrain_speed"] = {"Road":float(technical.movement[0])/ProductionData.SHEET_UNITS_PER_MAP_UNIT,
				"Woods":float(technical.movement[2])/ProductionData.SHEET_UNITS_PER_MAP_UNIT}
			unit.speed = float(technical.movement[1])/ProductionData.SHEET_UNITS_PER_MAP_UNIT
	if sim.get("anti_armor",false):
		unit["anti_armor"] = true
	if sim.get("engineer",false):
		specialize_engineer(id)
	if sim.get("drone",false):
		# The squad carries an ISR and an explosive drone and flies them with launch_drone(). It has no
		# weapon of its own (the sheet's FPV drone is the explosive drone). Its own sight equals an infantry
		# squad's (user, 2026-11-14); the ISR drone adds sight while it is up.
		unit.has_drone = true
		unit["unarmed"] = true
		if sim.has("drone_size"):
			# A UAS Team (Medium / Long Range) keeps its sheet sight and flies only its own size of UAV; its
			# attack drone does the team's sheet attack, armor penetration and area of effect.
			unit["drone_size"] = sim.drone_size
			unit["drone_attack"] = float(spec.sheet.attack)
			unit["drone_blast"] = float(spec.sheet.get("aoe",0.0))/ProductionData.SHEET_UNITS_PER_MAP_UNIT
		else:
			unit["sight"] = float(ProductionData.PRODUCTS.infantry.sheet.observation)/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale()
	_update_observations() # The sheet's sight applies from the first tick.
	return id

func equip_javelin(id: String) -> bool:
	if not _units.has(id):
		return false
	var unit: Dictionary = _units[id]
	if unit.get("variant","") != "infantry":
		return false
	var upgrade: Dictionary = ProductionData.JAVELIN_UPGRADE
	unit["javelin"] = true
	unit["secondary"] = {
		"dps":float(upgrade.attack)*float(upgrade.shots_per_second),
		"range":float(upgrade.range)/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale()*(1.0+float(unit.get("training",0.0))),
		"targets":parse_targets(upgrade.targets),
		"armor_pen":float(upgrade.armor_pen)/100.0,
	}
	unit["sight"] = maxf(float(unit.get("sight",0.0)),
		float(upgrade.observation)/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale())
	_update_observations()
	return true


# Enemy commander (planning/enemy-commander.md, slice 2): a red formation built from the
# same design sheet as the player's, so it has the sheet's members, health, weapons,
# range, sight, armor and movement. It has no experience level (baseline suppression).
func add_enemy_product(product: String, at: Vector2) -> String:
	var built := add_product(product,at)
	if built == "":
		return ""
	var unit: Dictionary = _units[built]
	_units.erase(built)
	unit.erase("xp")
	unit.erase("training")
	var id := "E-%02d" % _next_number
	_next_number += 1
	unit.id = id
	_enemies[id] = unit
	_update_observations()
	return id


# A red building (shared with the red Production record, so damage shows in both): it
# stands still, has no weapon, and blue can see, target and destroy it like a formation.
func add_enemy_structure(building: Dictionary) -> void:
	building.merge({"destination":null,"route":PackedVector2Array(),"speed":0.0,"reload":0.0,"members":1,
		"dug_in":false,"dig_remaining":0.0,"cover":"Open","has_drone":false,"drone_active":false,"engineer":false,
		"special_forces":false,"spotted":false,"watch_direction":Vector2.LEFT,"drones":{},"drone_role":"",
		"garrison":true,"structure":true,"unarmed":true},false)
	_enemies[building.id] = building
	_update_observations()


# ---------------------------------------------------------------- squad drones
# Drone Infantry (user rule, 2026-11-13): the squad stops to launch, cannot move until every
# drone it launched has landed, and flies at most one ISR and one explosive drone at a time.
# A launched drone is its own unit the player flies; flight time and range from the squad are
# limits; an explosive drone is consumed on impact. Numbers are placeholders to tune.
# ISR and attack (FPV) drone sight is halved on top of the range scale (user, 2026-11-14), at every tier.
const DRONE_SIGHT_SCALE := 0.5
static var DRONE_ROLES := {
	"isr": {"name":"ISR drone", "seconds":90.0, "sight":230.0, "speed":12.0, "cost":30.0},
	"fpv": {"name":"Attack drone", "seconds":45.0, "sight":60.0, "speed":20.0, "cost":50.0},
}
const DRONE_SIZE_SPECS := {
	"small":{"level":1,"range":300.0,"isr_seconds":90.0,"isr_sight":230.0,"isr_speed":12.0,
		"attack_seconds":45.0,"attack_sight":60.0,"attack_speed":20.0,"attack_damage":1.0},
	"medium":{"level":2,"range":400.0,"isr_seconds":120.0,"isr_sight":300.0,"isr_speed":14.0,
		"attack_seconds":60.0,"attack_sight":80.0,"attack_speed":22.0,"attack_damage":1.5},
	"large":{"level":3,"range":500.0,"isr_seconds":150.0,"isr_sight":380.0,"isr_speed":16.0,
		"attack_seconds":75.0,"attack_sight":100.0,"attack_speed":24.0,"attack_damage":2.0},
}
static func apply_settings(settings: Dictionary) -> void:
	for role: String in DRONE_ROLES:
		DRONE_ROLES[role].seconds = settings[role+"_seconds"]
		DRONE_ROLES[role].cost = settings[role+"_cost"]
		DRONE_ROLES[role].speed = settings[role+"_speed"]

func set_drone_economy(economy) -> void:
	drone_economy = economy

static func drone_spec(role: String, size := "small") -> Dictionary:
	if not DRONE_ROLES.has(role) or not DRONE_SIZE_SPECS.has(size):
		return {}
	var spec: Dictionary = DRONE_ROLES[role].duplicate(true)
	var tier: Dictionary = DRONE_SIZE_SPECS[size]
	var role_name := "isr" if role == "isr" else "attack"
	spec.name = "%s %s UAV" % [size.capitalize(),role_name.capitalize()]
	spec.seconds = DRONE_ROLES[role].seconds if size == "small" else tier[role_name+"_seconds"]
	spec.sight = tier[role_name+"_sight"]
	spec.speed = DRONE_ROLES[role].speed if size == "small" else tier[role_name+"_speed"]
	spec.range = tier.range
	spec.damage = tier.get("attack_damage",1.0) if role == "fpv" else 1.0
	spec.level = tier.level
	spec.stock = ProductionData.uav_stock_key(size,role_name)
	return spec
const DRONE_LAND_REACH := 3.0
const STRIKE_REACH := 2.0
const FPV_PENETRATION := 0.5 # Sheet: armor-piercing, 50.

# Empty string when the squad can launch `role` now, otherwise why not.
func launch_error(id: String, role: String, size := "small") -> String:
	var unit: Dictionary = _units.get(id,_enemies.get(id,{}))
	if unit.is_empty() or not unit.get("has_drone",false):
		return "No drones"
	var spec := drone_spec(role,size)
	if spec.is_empty():
		return "Unknown drone"
	if unit.has("drone_size") and unit.drone_size != size:
		return "This team flies %s UAVs" % unit.drone_size.capitalize()
	if unit.drones.has(role):
		return "%s already up" % DRONE_ROLES[role].name
	if unit.destination != null:
		return "Stop the squad to launch"
	var bank = drone_economy if _units.has(id) else red_drone_economy
	if bank != null and int(bank.stockpiles.get(spec.stock,0)) < 1:
		return "No %s in stock" % spec.name
	return ""

# Launches a drone from the squad; returns the drone's id, or "" (see launch_error).
func launch_drone(id: String, role: String, size := "small") -> String:
	if launch_error(id,role,size) != "":
		return ""
	var spec := drone_spec(role,size)
	var red := _enemies.has(id)
	var bank = red_drone_economy if red else drone_economy
	if bank != null and not bank.spend_stockpile({spec.stock:1}):
		return ""
	var squad: Dictionary = _enemies[id] if red else _units[id]
	var drone_id := add_unit("scout",squad.position)
	if drone_id == "" and bank != null:
		bank.refund_stockpile({spec.stock:1})
	if drone_id == "":
		return ""
	var drone: Dictionary = _units[drone_id]
	if red:
		_units.erase(drone_id)
		_enemies[drone_id] = drone
	drone.drone_role = role
	drone["drone_size"] = size
	drone["drone_stock"] = spec.stock
	drone["operator"] = id
	drone["launch_origin"] = squad.position # Immutable even if the pilot later moves.
	drone["time_left"] = spec.seconds
	drone["mode"] = "out"
	drone["unarmed"] = true
	drone["sight"] = spec.sight*range_scale()*DRONE_SIGHT_SCALE
	drone.speed = spec.speed
	drone["mission_range"] = spec.range
	drone["damage_scale"] = spec.damage
	if squad.has("drone_size"):
		# A UAS Team's drones use the team's leash and, for the attack drone, the team's sheet weapon.
		drone["mission_range"] = squad.fire_range
		drone.speed = DRONE_ROLES[role].speed # Match Drone Infantry drones of the same role.
		if role == "fpv":
			drone["strike_damage"] = squad.drone_attack
			drone["strike_pen"] = squad.armor_pen
			drone["strike_blast"] = squad.drone_blast
	var quality := 1.0+float(squad.get("training",0.0))
	drone.mission_range *= quality
	drone.damage_scale *= quality
	squad.drones[role] = drone_id
	_update_observations()
	return drone_id

# Fly the drone back to its squad and land it.
func recall_drone(id: String) -> bool:
	var drone: Dictionary = _units.get(id,_enemies.get(id,{}))
	if drone.get("drone_role","") == "":
		return false
	drone.mode = "returning"
	drone.erase("target")
	return true

func _land(drone: Dictionary, returned := false) -> void:
	var red := _enemies.has(drone.id)
	var roster: Dictionary = _enemies if red else _units
	var bank = red_drone_economy if red else drone_economy
	var squad: Dictionary = roster.get(drone.get("operator",""),{})
	if not squad.is_empty():
		squad.drones.erase(drone.drone_role)
		if returned and bank != null:
			bank.add_stock(drone.get("drone_stock",""),1)
	roster.erase(drone.id)
	_update_observations()

func lose_drone(id: String) -> bool:
	var drone: Dictionary = _units.get(id,_enemies.get(id,{}))
	if drone.get("drone_role","") == "":
		return false
	_land(drone)
	return true

func _step_drones(delta: float) -> void:
	for drone: Dictionary in _units.values()+_enemies.values():
		if drone.drone_role == "":
			continue
		var red := _enemies.has(drone.id)
		var squad: Dictionary = (_enemies if red else _units).get(drone.operator,{})
		if squad.is_empty():
			_land(drone)
			continue
		drone.time_left -= delta
		if drone.mode == "out" and (drone.time_left <= 0.0 or drone.position.distance_to(squad.position) > float(drone.get("mission_range",squad.get("fire_range",300.0)))):
			recall_drone(drone.id)
		if drone.mode == "returning":
			if drone.position.distance_to(squad.position) <= DRONE_LAND_REACH:
				_land(drone,true)
			else:
				_assign_route(drone,squad.position)
			continue
		var target_id: String = drone.get("target","")
		var target: Dictionary = _units.get(target_id,_world_buildings.get(target_id,{})) if red else _enemies.get(target_id,_neutrals.get(target_id,_world_buildings.get(target_id,{})))
		# Pursue only while the owning faction can still see the target.
		if red and not target.is_empty() and not red_sees(target):
			drone.erase("target")
			target = {}
		if drone.has("target") and target.is_empty():
			drone.erase("target") # Destroyed by someone else: the drone holds where it is.
			drone.destination = null
			drone.route = PackedVector2Array()
		elif not target.is_empty():
			if drone.position.distance_to(target.position) <= STRIKE_REACH:
				_strike(drone,target)
			else:
				_assign_route(drone,target.position)

# The explosive drone detonates: sheet damage, armor-piercing, and the drone is lost.
# A UAS Team's attack drone carries the team's own damage and penetration, and with a blast radius
# (Long Range) also hits every other enemy formation inside it, falling off to HE_EDGE at the rim.
func _strike(drone: Dictionary, target: Dictionary) -> void:
	var base: float = drone.get("strike_damage",float(ProductionData.PRODUCTS.drone_infantry.sheet.attack)*float(drone.get("damage_scale",1.0)))
	var pen: float = drone.get("strike_pen",FPV_PENETRATION)
	var blast: float = drone.get("strike_blast",0.0)
	var at: Vector2 = target.position
	var operator: String = drone.get("operator","")
	_strike_damage(target,base*armor_factor(armor_of(target),pen),operator)
	if blast > 0.0:
		for other: Dictionary in (_units.values() if _enemies.has(drone.id) else _enemies.values()):
			var distance: float = other.position.distance_to(at)
			if other.id == target.id or distance > blast or other.kind == "large_drone":
				continue
			_strike_damage(other,base*(1.0-(1.0-HE_EDGE)*distance/blast)*armor_factor(armor_of(other),pen),operator)
	_land(drone)

func _strike_damage(target: Dictionary, amount: float, source := "") -> void:
	if target.hp <= 0.0:
		return
	target.hp = maxf(0.0,target.hp-amount)
	if target.hp <= 0.0:
		_award_kill_xp(target,source)
		if _world_buildings.has(target.id):
			_remove_world_building(target.id)
		elif _neutrals.has(target.id):
			_neutrals.erase(target.id)
		elif _units.has(target.id):
			_units.erase(target.id)
		else:
			_enemies.erase(target.id)
			_remembered.erase(target.id)

func _shoot_down_drone(drone: Dictionary, roster: Dictionary, operators: Dictionary) -> void:
	var operator: Dictionary = operators.get(drone.get("operator",""),{})
	if not operator.is_empty():
		operator.get("drones",{}).erase(drone.drone_role)
	roster.erase(drone.id)
	_update_observations()

func _step_electronic_warfare(delta: float) -> void:
	ElectronicWarfare.step(delta,self) # Capture the signal before Small-UAV interception.
	for side: String in ["blue","red"]:
		var shooters: Dictionary = _units if side == "blue" else _enemies
		var targets: Dictionary = _enemies if side == "blue" else _units
		for shooter: Dictionary in shooters.values():
			if not shooter.get("electronic_warfare",false):
				continue
			var cooldown := maxf(0.0,float(shooter.get("ew_cooldown",0.0))-delta)
			shooter["ew_cooldown"] = cooldown
			if cooldown > 0.0:
				continue
			var best: Dictionary = {}
			var nearest := INF
			for target: Dictionary in targets.values():
				if target.get("drone_role","") == "" or target.get("drone_size","small") != "small":
					continue
				var distance: float = shooter.position.distance_to(target.position)
				if distance > shooter.fire_range or distance >= nearest:
					continue
				var observed := _visible.has(target.id) if side == "blue" else red_sees(target)
				if not observed:
					continue
				best = target
				nearest = distance
			if best.is_empty():
				continue
			shooter["ew_cooldown"] = 1.0
			if side == "blue":
				best.hp = 0.0
				_award_kill_xp(best,shooter.id)
			_shoot_down_drone(best,targets,targets)

func visible_targets() -> Array:
	var result: Array = _visible.values().duplicate(true)
	result.append_array(_visible_buildings.values().duplicate(true))
	return result

func contacts() -> Array:
	return _visible.values().duplicate(true)


func attach_drone(id: String) -> bool:
	if not _units.has(id):
		return false
	var unit: Dictionary = _units[id]
	if unit.kind == "large_drone" or unit.has_drone:
		return false
	unit.has_drone = true
	return set_drone_active(id,true)


func set_drone_active(id: String, active: bool) -> bool:
	if not _units.has(id) or not _units[id].has_drone:
		return false
	_units[id].drone_active = active
	_update_observations()
	return true


func contacts_last_seen() -> Array:
	var stale := []
	for id in _remembered:
		if not _visible.has(id):
			stale.append(_remembered[id].duplicate())
	return stale

func fit_jammer(id: String) -> bool:
	var unit: Dictionary = _units.get(id,{})
	if unit.get("kind","") != "rifle" or unit.ew:
		return false
	unit.ew = true
	return toggle_jammer(id)

func toggle_jammer(id: String) -> bool:
	var unit: Dictionary = _units.get(id,{})
	if not unit.get("ew",false):
		return false
	unit.jamming = not unit.jamming
	_update_observations()
	return true

func _screened(start: Vector2, end: Vector2) -> bool:
	for effect in shell_effects:
		if effect.type != "smoke":
			continue
		var closest := start if start == end else Geometry2D.get_closest_point_to_segment(effect.position,start,end)
		var radius: float = effect.get("radius",BURST_RADIUS)
		if closest.distance_squared_to(effect.position) <= radius * radius:
			return true
	return false

func fire_shell(id: String, target: Vector2, ammo: String) -> bool:
	var unit: Dictionary = _units.get(id,{})
	if unit.get("kind","") not in BATTERIES or ammo not in ["HE","smoke"]:
		return false
	if not target.is_finite() or not MAP_BOUNDS.has_point(target) or unit.destination != null or unit.reload > 0:
		return false
	if target.distance_to(unit.position) > minf(BATTERIES[unit.kind],unit.get("fire_range",BATTERIES[unit.kind])):
		return false
	unit.reload = 6.0
	shell_effects.append({"type":ammo,"position":target,"remaining":8.0 if ammo == "smoke" else 0.55})
	if ammo == "HE":
		for roster: Dictionary in [_units,_enemies]:
			for victim: Dictionary in roster.values():
				var distance := target.distance_to(victim.position)
				if distance > BURST_RADIUS or victim.kind == "large_drone":
					continue
				var damage := 54.0 * (1.0 - 0.6 * distance / BURST_RADIUS) * ceilf(unit.hp/25.0)/4.0
				if victim.kind == "armored_car" or (victim.kind == "technical" and victim.engineer):
					damage *= 0.12
				victim.hp = maxf(0,victim.hp-damage)
				if victim.hp == 0:
					roster.erase(victim.id)
	_update_observations()
	return true


func _can_see(observer: Dictionary, subject: Dictionary) -> bool:
	var point: Vector2 = subject.position
	if _screened(observer.position,point):
		return false
	var distance := point.distance_squared_to(observer.position)
	var airborne: bool = observer.kind == "large_drone"
	var radius: float = observer.get("sight",base_sight(observer.kind))
	if not airborne and World.on_hill(observer.position):
		radius *= HILL_SIGHT_BONUS
	if not airborne and distance <= radius * radius and field.clear_segment(observer.position,point) \
			and not _building_blocks(observer.position,point,subject.get("id","")):
		if not subject.get("special_forces",false) or distance <= 12.0*12.0:
			return true
		var facing: Vector2 = observer.get("watch_direction",Vector2.LEFT)
		if facing.dot(observer.position.direction_to(point)) >= 0.7:
			return true
	if not airborne and not observer.get("drone_active",false):
		return false
	var opposing := _units if _enemies.has(observer.get("id","")) else _enemies
	for jammer: Dictionary in opposing.values():
		if jammer.get("jamming",false) and point.distance_to(jammer.position) <= JAM_RADIUS:
			return false
	var sensor_range := radius if airborne else attached_sight()
	return distance <= sensor_range * sensor_range and (
		subject.kind != "rifle" or _terrain(point) != "Woods")


func _observed(subject: Dictionary) -> bool:
	for observer: Dictionary in _units.values():
		if _can_see(observer, subject):
			return true
	for building: Dictionary in _world_buildings.values():
		if building.hp <= 0.0 or _screened(building.position,subject.position):
			continue
		var distance: float = building.position.distance_squared_to(subject.position)
		if distance > building_sight()*building_sight():
			continue
		if subject.get("special_forces",false) and distance > 12.0*12.0:
			continue
		var from := World.locate(building.position)
		var to := World.locate(subject.position)
		if from.district == "central" and to.district == "central" \
				and not field.clear_segment(from.local,to.local):
			continue
		if _building_blocks(building.position,subject.position,subject.get("id",""),building.id):
			continue
		return true
	return false


func _update_observations() -> void:
	_visible.clear()
	_visible_buildings.clear()
	for enemy: Dictionary in _enemies.values():
		if _observed(enemy):
			var report := {"id":enemy.id, "kind":enemy.kind, "position":enemy.position}
			_remembered[enemy.id] = report
			_visible[enemy.id] = report.merged({"hp":enemy.hp, "max_hp":enemy.max_hp})
	for neutral: Dictionary in _neutrals.values():
		if _in_bounds(neutral.position) and _observed(neutral):
			_visible[neutral.id] = {"id":neutral.id,"kind":neutral.kind,"position":neutral.position,
				"hp":neutral.hp,"max_hp":neutral.max_hp}
	for id: String in _world_buildings:
		var building: Dictionary = _world_buildings[id]
		if building.hp > 0.0:
			_visible_buildings[id] = {"id":id,"kind":building.kind,"position":building.position,
				"hp":building.hp,"max_hp":building.max_hp,"armor":building.armor,"owner":"blue"}
	for id in _remembered.keys():
		if _visible.has(id):
			continue
		var report: Dictionary = _remembered[id]
		for observer: Dictionary in _units.values():
			if observer.kind != "large_drone" and observer.position.distance_to(report.position) <= Sector.PICK_RADIUS and _can_see(observer,report):
				_remembered.erase(id)
				break


func _assign_route(unit: Dictionary, target: Vector2) -> bool:
	var points := PackedVector2Array([target])
	var movement_kind: String = unit.get("move_kind",unit.kind)
	if movement_kind != "large_drone":
		# Outpost and Stonecross share the battlefield router, including built walls.
		if theatre:
			points = World.route(unit.position, target, movement_kind, field)
		elif terrain_district == "central":
			points = field.route(unit.position, target, movement_kind)
		else:
			points = Atlas.route(terrain_district, unit.position, target, movement_kind)
	if points.is_empty() and unit.position != target:
		return false
	if movement_kind != "large_drone":
		points = avoid_buildings(unit.position,points)
	unit.route = points
	unit.destination = target if unit.position != target else null
	return true


# Buildings are solid to ground movement (theatre). Detours a route around every building footprint
# its legs would cross; a building the leg starts at (within a metre or two) or the final target
# stands in does not block, so units leave their bay and miners still enter their mine.
const BUILDING_STOP := 1.0 # Legs may not cross a footprint grown by this much.
const BUILDING_DETOUR := 3.0 # Detour corners sit this far off the footprint.

func avoid_buildings(start: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	if not theatre or points.is_empty() or _world_buildings.is_empty():
		return points
	var goal := points[points.size()-1]
	var rects: Array[Rect2] = []
	for id: String in _world_buildings:
		var rect := _footprint(_world_buildings[id])
		if not rect.grow(BUILDING_STOP).has_point(goal):
			rects.append(rect)
	if rects.is_empty():
		return points
	var result := PackedVector2Array()
	var from := start
	for point: Vector2 in points:
		_detour_leg(from,point,rects,result,0)
		from = point
	return result


func _leg_blocked_by(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var stop := rect.grow(BUILDING_STOP)
	if stop.has_point(a):
		return false # Leaving the building's own yard is always allowed.
	if stop.has_point(b):
		return true
	var corners := [stop.position,Vector2(stop.end.x,stop.position.y),stop.end,Vector2(stop.position.x,stop.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4]) != null:
			return true
	return false


func _detour_leg(a: Vector2, b: Vector2, rects: Array[Rect2], out: PackedVector2Array, depth: int) -> void:
	var blocker := -1
	var best := INF
	for i in rects.size():
		if _leg_blocked_by(a,b,rects[i]):
			var near := a.distance_squared_to(rects[i].get_center())
			if near < best:
				best = near
				blocker = i
	if blocker < 0 or depth >= 6:
		out.append(b)
		return
	var ring := rects[blocker].grow(BUILDING_DETOUR)
	var c := [ring.position,Vector2(ring.end.x,ring.position.y),ring.end,Vector2(ring.position.x,ring.end.y)]
	var choice: Array = []
	var shortest := INF
	for i in 4:
		for pair: Array in [[c[i]],[c[i],c[(i+1)%4]],[c[i],c[(i+3)%4]]]:
			var length := 0.0
			var prev := a
			var clear := true
			for node: Vector2 in pair+[b]:
				length += prev.distance_to(node)
				if _leg_blocked_by(prev,node,rects[blocker]):
					clear = false
					break
				prev = node
			if clear and length < shortest:
				shortest = length
				choice = pair
	if choice.is_empty():
		out.append(b) # Boxed in: let the unit through rather than stranding it.
		return
	var prev := a
	for node: Vector2 in choice+[b]:
		_detour_leg(prev,node,rects,out,depth+1)
		prev = node


func submit_move(id: String, target: Vector2) -> bool:
	if not _units.has(id) or not _in_bounds(target):
		return false
	var unit: Dictionary = _units[id]
	if not unit.drones.is_empty():
		return false # A squad with drones up holds its position until they land.
	if not _assign_route(unit, target):
		return false
	if unit.drone_role != "":
		unit.mode = "out" # A move order takes over a returning drone.
		unit.erase("target")
	unit.breach_cell = null
	unit.sabotage_cell = null
	unit.sabotage_left = 0.0
	unit.breach_remaining = 0.0
	unit.erase("focus") # A move order cancels the player's chosen target...
	unit.erase("suppress_at") # ...and a suppress order.
	if unit.destination != null:
		unit.dug_in = false
		unit.dig_remaining = 0.0
		_update_cover()
	return true

func specialize_engineer(id: String) -> bool:
	var unit: Dictionary = _units.get(id,{})
	if unit.is_empty() or unit.kind not in ["rifle","technical"] or unit.engineer:
		return false
	unit.engineer = true
	return true

func ground_order(id: String, point: Vector2) -> bool:
	if not point.is_finite() or not MAP_BOUNDS.has_point(point):
		return false
	var unit: Dictionary = _units.get(id,{})
	var cell := field.cell_at(point)
	var obstacle: String = field.structures.get(cell,"")
	var sabotage: bool = unit.get("special_forces",false) and hostile_buildings.has(cell) and obstacle == "bunker"
	if not sabotage and (not unit.get("engineer",false) or not BREACH_SECONDS.has(obstacle)):
		return submit_move(id,point)
	if unit.breach_cell == cell or unit.sabotage_cell == cell:
		return true
	var center := field.center_of(cell)
	var access: Array[Vector2] = []
	for direction: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		access.append(center + direction * Battlefield.CELL_SIZE)
	access.sort_custom(func(a:Vector2,b:Vector2): return a.distance_squared_to(unit.position) < b.distance_squared_to(unit.position))
	for at in access:
		if field.structures.has(field.cell_at(at)) or not submit_move(id,at):
			continue
		if sabotage:
			unit.sabotage_cell = cell
			unit.sabotage_left = SABOTAGE_SECONDS
		else:
			unit.breach_cell = cell
			unit.breach_remaining = BREACH_SECONDS[obstacle]
		return true
	return false

func _infiltrate(unit: Dictionary, delta: float) -> void:
	unit.spotted = false
	for guard: Dictionary in _enemies.values():
		if _can_see(guard,unit):
			unit.spotted = true
			break
	if unit.sabotage_cell == null:
		return
	var cell: Vector2i = unit.sabotage_cell
	if not hostile_buildings.has(cell) or field.structures.get(cell) != "bunker":
		unit.sabotage_cell = null
		unit.sabotage_left = 0.0
		return
	if unit.spotted or unit.destination != null or unit.position.distance_to(field.center_of(cell)) > Battlefield.CELL_SIZE+0.1:
		return
	unit.sabotage_left = maxf(0.0,unit.sabotage_left-delta)
	if unit.sabotage_left <= 0.000001:
		field.structures.erase(cell)
		hostile_buildings.erase(cell)
		unit.sabotage_cell = null
		unit.sabotage_left = 0.0

func _work_obstacle(unit: Dictionary, delta: float) -> void:
	if unit.breach_cell == null:
		return
	var cell: Vector2i = unit.breach_cell
	if not BREACH_SECONDS.has(field.structures.get(cell,"")):
		unit.breach_cell = null
		unit.breach_remaining = 0.0
		return
	if unit.destination != null or unit.position.distance_to(field.center_of(cell)) > Battlefield.CELL_SIZE+0.1:
		return
	unit.breach_remaining = maxf(0,unit.breach_remaining-delta)
	if unit.breach_remaining <= 0.000001:
		field.structures.erase(cell)
		unit.breach_cell = null
		unit.breach_remaining = 0.0
		_update_observations()


func dig_in(id: String) -> bool:
	if not _units.has(id):
		return false
	var unit: Dictionary = _units[id]
	if unit.kind != "rifle" or unit.destination != null or unit.cover == "Bunker":
		return false
	if unit.dug_in or unit.dig_remaining > 0:
		return false
	unit.dig_remaining = DIG_SECONDS
	return true


func construct(kind: String, point: Vector2) -> bool:
	if not point.is_finite() or not MAP_BOUNDS.has_point(point):
		return false
	var cell := field.cell_at(point)
	var center := field.center_of(cell)
	if preload("res://shared/trade_route.gd").DEPOT_PICK.intersects(Rect2(center - Vector2(10,10),Vector2(20,20))):
		return false
	for facility: Rect2 in FACILITIES:
		if facility.grow(10.0).has_point(center):
			return false
	for reserved: Vector2 in ASSEMBLY_POINTS + RAID_SPAWNS + [RAID_GOAL]:
		if field.cell_at(reserved) == cell:
			return false
	var units := _units.values() + _enemies.values()
	if kind == "wall":
		for unit: Dictionary in units:
			if unit.kind != "large_drone" and field.cell_at(unit.position) == cell:
				return false
	if not field.place(kind, point):
		return false
	if kind == "wall":
		# Keep an assault lane open and replan orders made before this wall existed.
		for origin: Vector2 in RAID_SPAWNS:
			if field.route(origin, RAID_GOAL).is_empty():
				field.structures.erase(cell)
				return false
		for raider: Dictionary in _enemies.values():
			if field.route(raider.position, RAID_GOAL).is_empty():
				field.structures.erase(cell)
				return false
		for unit: Dictionary in units:
			if unit.destination != null and not _assign_route(unit, unit.destination):
				unit.destination = null
				unit.route = PackedVector2Array()
	_update_cover()
	_update_observations()
	return true


# Armored raider (user backlog, 2026-11-13): an enemy armored vehicle with medium armor, more
# health and a heavier gun that penetrates some armor. Rifles and machine guns deal only a
# fraction of their damage to it (armor, and half again off their target types); anti-armor
# and explosive weapons are the answer.
const ARMORED_RAIDER := {"hp":180.0, "armor":0.5, "speed":38.0, "damage_scale":1.6, "armor_pen":0.3}

# Starts the standard raid; with `armored` an enemy armored vehicle rides in with the riflemen.
func raid(armored := false) -> bool:
	if raiding:
		return false
	for index in RAID_SPAWNS.size():
		var id := "E-%02d" % (index + 1)
		var enemy := _unit(id, "rifle", RAID_SPAWNS[index])
		enemy["raider"] = true
		enemy.has_drone = index == 0
		enemy.drone_active = enemy.has_drone
		enemy["pursues_reports"] = enemy.has_drone
		enemy.speed = 32.0
		if not _assign_route(enemy, RAID_GOAL):
			for raider: String in _enemies.keys():
				if _enemies[raider].get("raider",false):
					_enemies.erase(raider)
			return false
		_enemies[id] = enemy
	if armored:
		var vehicle := _unit("E-%02d" % (RAID_SPAWNS.size() + 1), "armored_car", Vector2(RAID_SPAWNS[0].x, (RAID_SPAWNS[0].y + RAID_SPAWNS[1].y) * 0.5))
		vehicle["raider"] = true
		vehicle.hp = ARMORED_RAIDER.hp
		vehicle.max_hp = ARMORED_RAIDER.hp
		vehicle["armor"] = ARMORED_RAIDER.armor
		vehicle["armor_pen"] = ARMORED_RAIDER.armor_pen
		vehicle["damage_scale"] = ARMORED_RAIDER.damage_scale
		vehicle.speed = ARMORED_RAIDER.speed
		if _assign_route(vehicle, RAID_GOAL):
			_enemies[vehicle.id] = vehicle
	raiding = true
	raid_status = "Armored raid inbound" if armored else "Raid inbound"
	_update_observations()
	return true


# ---------------------------------------------------------------- engineer works (theatre)
# An engineer (Engineer Infantry or Engineer Technical) orders a wall, bunker or
# minefield on one field cell of the central district. The site builds only while
# an engineer stands within WORK_REACH of it and is not moving, like a building
# with its Bulldozer. Gold is the caller's business (charged per new site).
const WORK_REACH := Battlefield.CELL_SIZE*0.5+6.0
const ROAD_REACH := 30.0 # A stopped Bulldozer this close (map units) to a road cell builds it.
var work_sites := {} # Vector2i cell -> {"kind","remaining","attended","blocked"}


# Empty string when a new site of `kind` may go at `point`, otherwise why not.
# `side` "red" is the enemy commander's engineers (the opposing roster is then blue).
func work_error(kind: String, point: Vector2, side := "blue") -> String:
	if not ProductionData.WORKS.has(kind):
		return "Unknown work"
	if not point.is_finite() or not Battlefield.BOUNDS.has_point(point):
		return "Engineer works are limited to the Stonecross district"
	var cell := field.cell_at(point)
	var center := field.center_of(cell)
	if kind == "road":
		if work_sites.has(cell):
			return "A road is already under way here"
		return Battlefield.road_error(cell)
	if field.structures.has(cell):
		return "This ground already has a %s" % field.structures[cell]
	if work_sites.has(cell):
		return "A %s is already under way here" % ProductionData.WORKS[work_sites[cell].kind].name.to_lower()
	if not _passable(center,"rifle"):
		return "Needs passable ground"
	var opposing := _units if side == "red" else _enemies
	if opposing.values().any(func(e): return field.cell_at(e.position) == cell):
		return "Enemy in the way"
	if kind == "wall" and side == "blue":
		# Keep the raid lane open: the wall may not seal the outpost.
		field.structures[cell] = "wall"
		var sealed: bool = RAID_SPAWNS.any(func(origin): return field.route(origin,RAID_GOAL).is_empty())
		field.structures.erase(cell)
		if sealed:
			return "A wall here would seal the outpost"
	return ""


# The engineer `id` starts (or rejoins) a site. Empty string on success. A red
# engineer (enemy commander) builds the same works under the same rules.
func order_work(id: String, kind: String, point: Vector2) -> String:
	var team := "red" if _enemies.has(id) else "blue"
	var unit: Dictionary = _enemies.get(id,_units.get(id,{}))
	if unit.is_empty() or not unit.get("engineer",false) and not (kind == "road" and unit.get("builder",false)):
		return "Only Bulldozers build roads" if kind == "road" else "Only engineers build works"
	if kind != "road" and not unit.get("engineer",false):
		return "Only engineers build works"
	var cell := field.cell_at(point)
	var site: Dictionary = work_sites.get(cell,{})
	if not site.is_empty() and site.get("side","blue") != team:
		return "The enemy is building here"
	if site.is_empty() or site.kind != kind:
		var error := work_error(kind,point,team)
		if error != "":
			return error
	# Work from just outside the cell, on the engineer's side, so a finished wall
	# never closes over its builder.
	var center := field.center_of(cell)
	var side: Vector2 = center.direction_to(unit.position) if unit.position != center else Vector2.LEFT
	var stand := center+side*(Battlefield.CELL_SIZE*0.5+3.0)
	if kind == "road":
		stand = _road_stand(cell,unit.position)
	var moved := (_assign_route(unit,stand) or _assign_route(unit,center)) if team == "red" \
		else (submit_move(id,stand) or submit_move(id,center))
	if not moved:
		return "No route to the site"
	if site.is_empty():
		work_sites[cell] = {"kind":kind,"remaining":float(ProductionData.WORKS[kind].seconds),"attended":false,"blocked":false,"side":team}
	unit["work_cell"] = cell
	return ""


# Where a Bulldozer waits to build a road in `cell`: the centre of the nearest neighbouring cell
# a vehicle can drive across (open ground or a finished road), within BUILD_REACH of the site.
func _road_stand(cell: Vector2i, from: Vector2) -> Vector2:
	var best := field.center_of(cell)
	var best_distance := INF
	for dy in range(-1,2):
		for dx in range(-1,2):
			var other := cell+Vector2i(dx,dy)
			if other == cell or not (Battlefield.road_cells.has(other) or Battlefield.is_open_cell(other)):
				continue
			var spot := field.center_of(other)
			if from.distance_to(spot) < best_distance:
				best = spot
				best_distance = from.distance_to(spot)
	return best


func work_site_at(point: Vector2) -> Dictionary:
	return work_sites.get(field.cell_at(point),{})


func _engineers_at(cell: Vector2i, side := "blue", kind := "") -> bool:
	var center := field.center_of(cell)
	if kind == "road":
		return (_enemies if side == "red" else _units).values().any(func(u): return u.get("builder",false) and u.destination == null and u.position.distance_to(center) <= ROAD_REACH)
	return (_enemies if side == "red" else _units).values().any(func(u): return u.get("engineer",false) and u.destination == null and u.position.distance_to(center) <= WORK_REACH)


func _step_works(delta: float) -> void:
	for cell: Vector2i in work_sites.keys():
		var site: Dictionary = work_sites[cell]
		site.attended = _engineers_at(cell,site.get("side","blue"),site.kind)
		if site.attended:
			site.remaining = maxf(0.0,site.remaining-delta)
		if site.remaining > 0.000001:
			continue
		# A wall waits until nobody stands inside its cell.
		site.blocked = site.kind == "wall" and (_units.values()+_enemies.values()).any(func(u): return u.kind != "large_drone" and field.cell_at(u.position) == cell)
		if site.blocked:
			continue
		work_sites.erase(cell)
		if site.kind == "road":
			Battlefield.road_cells[cell] = true
		else:
			field.structures[cell] = site.kind
		for unit: Dictionary in _units.values()+_enemies.values():
			if unit.get("work_cell") == cell:
				unit.erase("work_cell")
		if site.kind == "wall":
			for unit: Dictionary in _units.values()+_enemies.values():
				if unit.destination != null and not _assign_route(unit, unit.destination):
					unit.destination = null
					unit.route = PackedVector2Array()
		_update_cover()
		_update_observations()


func step(delta: float) -> void:
	if not is_finite(delta) or delta <= 0:
		return
	destroyed_buildings.clear()
	_replan_for_new_buildings()
	var remaining := delta
	while remaining > 0.0000001:
		var slice := minf(remaining, MAX_SLICE)
		_step_once(slice)
		remaining -= slice


# When the set of buildings changes (one placed or destroyed), every ground formation still on the
# move re-detours the rest of its route, so a building placed across its path is walked around.
# Routes that are already clear come back unchanged, so this is safe to repeat (e.g. after a load).
var _building_keys_hash := 0

# Fuel (campaign/fuel.gd): weighted blue vehicle formation-seconds since the world last collection, and
# whether the shared Fuel stockpile is empty, which slows blue vehicles to `empty_fuel_speed`.
const FUEL_KINDS := ["technical","armored_car","105mm","M777"]
var vehicle_fuel_seconds := 0.0 # Formation time weighted by its moving/stationary Fuel/min rate.
var fuel_empty := false
var red_fuel_empty := false
var red_vehicle_fuel_seconds := 0.0
var empty_fuel_speed := 0.5

func burns_fuel(unit: Dictionary) -> bool:
	return unit.get("kind","") in FUEL_KINDS and unit.get("drone_role","") == ""

func _replan_for_new_buildings() -> void:
	if not theatre:
		return
	var keys_hash := _world_buildings.keys().hash()
	if keys_hash == _building_keys_hash:
		return
	_building_keys_hash = keys_hash
	for roster: Dictionary in [_units,_enemies,_neutrals]:
		for unit: Dictionary in roster.values():
			if unit.get("destination") == null or unit.get("move_kind",unit.kind) == "large_drone":
				continue
			var route: PackedVector2Array = unit.get("route",PackedVector2Array())
			if not route.is_empty():
				unit.route = avoid_buildings(unit.position,route)


func _step_once(delta: float) -> void:
	for i in range(shell_effects.size()-1,-1,-1):
		shell_effects[i].remaining -= delta
		if shell_effects[i].remaining <= 0:
			shell_effects.remove_at(i)
	_step_drones(delta)
	for unit: Dictionary in _units.values():
		unit.reload = maxf(0.0,unit.reload-delta)
		_work_obstacle(unit,delta)
		var was: Vector2 = unit.position
		_advance(unit, delta)
		if burns_fuel(unit):
			vehicle_fuel_seconds += delta*(Fuel.FUEL_PER_MIN if not was.is_equal_approx(unit.position) else Fuel.FUEL_IDLE_PER_MIN)
		if unit.special_forces:
			_infiltrate(unit,delta)
		if unit.dig_remaining > 0.0:
			unit.dig_remaining = maxf(0, unit.dig_remaining - delta)
			if unit.dig_remaining <= 0.000001:
				unit.dig_remaining = 0.0
				unit.dug_in = true
	_update_cover()
	if theatre:
		_step_works(delta)
		_theatre_combat(delta)
		return
	if not raiding:
		return
	var damage := {}
	var breached := false
	for enemy: Dictionary in _enemies.values():
		var target := _nearest(enemy, _units, 95.0)
		if target.is_empty():
			if enemy.get("pursues_reports",false) and enemy.drone_active:
				for candidate: Dictionary in _units.values():
					if candidate.kind != "large_drone" and _can_see(enemy,candidate):
						_assign_route(enemy,candidate.position)
						break
			_advance(enemy, delta)
			if enemy.get("pursues_reports",false) and enemy.destination == null and enemy.position.distance_to(RAID_GOAL) > 1.0:
				_assign_route(enemy,RAID_GOAL)
		elif target.kind != "armored_car":
			var multiplier := 1.0
			if target.kind == "technical" and target.engineer:
				multiplier = 0.5
			if target.cover == "Bunker":
				multiplier = 0.25
			elif target.dug_in:
				multiplier = 0.5
			_hit(damage, target.id, 13.0 * multiplier * delta)
		var cell := field.cell_at(enemy.position)
		if field.structures.get(cell, "") == "minefield":
			field.structures.erase(cell)
			_hit(damage, enemy.id, MINE_DAMAGE)
	for unit: Dictionary in _units.values():
		if unit.special_forces and not unit.spotted:
			continue
		if not FIRE_RANGE.has(unit.kind):
			continue
		var target := _nearest(unit, _enemies, FIRE_RANGE[unit.kind])
		if not target.is_empty():
			_hit(damage, target.id, FIRE_DAMAGE[unit.kind] * delta)
	for id: String in damage:
		var roster := _enemies if _enemies.has(id) else _units
		var victim: Dictionary = roster[id]
		victim.hp = maxf(0, victim.hp - float(damage[id]))
		if victim.hp <= 0.0:
			if _enemies.has(id) and _observed(victim):
				_remembered.erase(id)
			roster.erase(id)
	for enemy: Dictionary in _enemies.values():
		if enemy.position.distance_to(RAID_GOAL) <= 1.0:
			breached = true
	if breached or _enemies.is_empty():
		raiding = false
		raid_status = "Outpost breached" if breached else "Raid repelled"
		_enemies.clear()
		_remembered.clear()
	_update_observations()


func _advance(unit: Dictionary, delta: float) -> void:
	if unit.destination == null:
		return
	if not unit.get("drones",{}).is_empty():
		return # Either faction's operator must stay stopped until its UAVs land.
	var points: PackedVector2Array = unit.route
	var remaining := delta
	while remaining > 0.0 and not points.is_empty():
		var point: Vector2 = unit.position
		var speed: float = unit.speed
		var movement_kind: String = unit.get("move_kind",unit.kind)
		if movement_kind != "large_drone":
			var factor := 1.0 if unit.kind == "delivery_truck" and not World.BOUNDS.has_point(point) \
				else _speed_factor(point,movement_kind)
			var by_terrain: Dictionary = unit.get("terrain_speed",{})
			var ground := _terrain(point)
			if factor > 0.0 and by_terrain.has(ground):
				speed = by_terrain[ground]
			else:
				speed *= factor
		speed *= 1.0-Combat.penalty(unit) # Suppression slows a formation (up to 50%).
		if unit.get("drone_role","") == "": # ISR/explosive drones keep their own workbook speeds.
			speed *= move_scale()
		if fuel_empty and _units.has(unit.get("id","")) and burns_fuel(unit):
			speed *= empty_fuel_speed # Out of Fuel: blue vehicles crawl.
		if red_fuel_empty and _enemies.has(unit.get("id","")) and burns_fuel(unit):
			speed *= empty_fuel_speed
		var distance := point.distance_to(points[0])
		if distance > 0:
			unit.watch_direction = point.direction_to(points[0])
		if distance > remaining * speed:
			unit.position = point.move_toward(points[0], remaining * speed)
			break
		remaining -= distance / speed
		unit.position = points[0]
		points.remove_at(0)
	unit.route = points
	if points.is_empty():
		unit.destination = null


# One infantry company per bunker, either side. Red sheet formations (enemy commander)
# occupy bunkers by the same rule; older raiders do not.
func _update_cover() -> void:
	var occupied := {}
	for unit: Dictionary in _units.values()+_enemies.values().filter(func(e): return e.has("dps") and e.kind == "rifle"):
		unit.cover = "Dug in" if unit.dug_in else "Open"
		if unit.kind != "rifle" or unit.destination != null:
			continue
		var cell := field.cell_at(unit.position)
		if field.structures.get(cell, "") == "bunker" and not occupied.has(cell):
			occupied[cell] = unit.id
			unit.cover = "Bunker"
			unit.dig_remaining = 0.0


func _can_engage(unit: Dictionary, other: Dictionary, reach: float) -> bool:
	if other.kind == "large_drone":
		return false
	if other.get("special_forces",false) and not _can_see(unit,other):
		return false
	return unit.position.distance_squared_to(other.position) <= reach * reach \
		and field.clear_segment(unit.position,other.position) and not _screened(unit.position,other.position) \
		and not _building_blocks(unit.position,other.position,other.id)


func _nearest(unit: Dictionary, candidates: Dictionary, reach: float) -> Dictionary:
	var closest := {}
	var best := INF
	for other: Dictionary in candidates.values():
		var squared: float = unit.position.distance_squared_to(other.position)
		if squared < best and _can_engage(unit, other, reach):
			best = squared
			closest = other
	return closest


# Targeting (user rule, 2026-11-13): units shoot the enemy the player chose,
# whenever they can, and otherwise the nearest enemy they can engage.
# Empty string on success, otherwise why not.
func submit_attack(id: String, enemy_id: String) -> String:
	var unit: Dictionary = _units.get(id,{})
	if unit.is_empty():
		return "No unit selected"
	if unit.drone_role != "":
		if not _visible.has(enemy_id) and not _visible_buildings.has(enemy_id):
			return "Target not observed"
		var target: Dictionary = _enemies.get(enemy_id,
			_neutrals.get(enemy_id,_world_buildings.get(enemy_id,{})))
		if target.is_empty():
			return "Target no longer available"
		unit.mode = "out"
		if unit.drone_role == "fpv":
			unit["target"] = enemy_id
		else:
			unit.erase("target")
			_assign_route(unit,target.position) # An ISR drone goes to watch it.
		return ""
	if unit.get("unarmed",false) or not (FIRE_RANGE.has(unit.kind) or unit.has("artillery")):
		return "%s has no weapon" % id
	if not _visible.has(enemy_id) and not _visible_buildings.has(enemy_id):
		return "Target not observed"
	unit["focus"] = enemy_id
	unit.erase("suppress_at")
	return ""


# Suppress order (user, 2026-11-14): fire continuously at a ground point, seen or not,
# until another order. It follows aimed fire's line-of-fire rules (user, 2026-11-14) but
# needs no observed target. Rounds land within SUPPRESS_RADIUS_M of the point; each one
# is a suppression event on a random enemy in that area it has a line of fire to, and
# hits it at AREA_HIT_SHARE of the normal hit chance (light damage). Fires only while
# stopped, in range and with a clear line to the point.
const SUPPRESS_RADIUS_M := 40.0
const AREA_HIT_SHARE := 0.5

func direct_reach(unit: Dictionary) -> float:
	return unit.get("fire_range",FIRE_RANGE.get(unit.kind,0.0)*range_scale())+bunker_range_bonus(unit)


func submit_suppress(id: String, point: Vector2) -> String:
	var unit: Dictionary = _units.get(id,{})
	if unit.is_empty():
		return "No unit selected"
	if unit.get("unarmed",false) or not FIRE_RANGE.has(unit.kind) or unit.has("artillery") or unit.drone_role != "":
		return "%s cannot fire suppression" % id
	if not _in_bounds(point):
		return "Outside the theatre"
	if unit.position.distance_to(point) > direct_reach(unit):
		return "Out of range (%d m)" % roundi(direct_reach(unit)*World.METRES_PER_UNIT)
	if not _line_of_fire(unit.position,point):
		return "No line of fire to that point"
	if unit.destination != null:
		submit_move(id,unit.position) # Stop to fire.
	unit.erase("focus")
	unit["suppress_at"] = point
	return ""


# The line-of-fire part of `_can_engage`: hills, walls and woods, smoke, and buildings.
func _line_of_fire(from: Vector2, to: Vector2, subject := "") -> bool:
	return field.clear_segment(from,to) and not _screened(from,to) and not _building_blocks(from,to,subject)


func _fire_area(shooter: Dictionary, point: Vector2) -> void:
	if not _line_of_fire(shooter.position,point):
		return # Something now blocks the aim point (smoke, a new wall): hold fire, keep the order.
	var radius := SUPPRESS_RADIUS_M/World.METRES_PER_UNIT
	# Same line-of-fire rules as aimed fire (terrain, walls, smoke, buildings); only seeing the enemy is not needed.
	var inside: Array = _enemies.values().filter(func(e): return e.position.distance_to(point) <= radius and _line_of_fire(shooter.position,e.position,e.id))
	var base: float = shooter.get("dps",FIRE_DAMAGE.get(shooter.kind,0.0))
	var per_hit := Combat.damage_per_hit(shooter,base,FIRE_INTERVAL)
	var weight: float = shooter.get("suppress_weight",1.0)
	var flight: float = shooter.position.distance_to(point)*World.METRES_PER_UNIT/Combat.PROJECTILE_SPEED_M
	var landed := []
	for i in Combat.alive_members(shooter):
		var land: Vector2 = point+Vector2.from_angle(combat_rng.randf()*TAU)*sqrt(combat_rng.randf())*radius
		var hit := false
		if not inside.is_empty():
			var target: Dictionary = inside[combat_rng.randi()%inside.size()]
			var cover := cover_of(target)
			var strength: float = Combat.COVER.get(cover,0.0)
			var covered := strength if cover in Combat.BUILT_COVER or combat_rng.randf() < Combat.cover_use(target) else 0.0
			hit = combat_rng.randf() < Combat.hit_chance(shooter,target.get("destination") != null,covered,terrain_accuracy(shooter,target))*AREA_HIT_SHARE
			var multiplier: float = armor_factor(armor_of(target),shooter.get("armor_pen",0.0))*type_factor(shooter.get("targets",[]),target)
			rounds.append({"shooter":shooter.id,"blue_credit":true,"target":target.id,"remaining":flight,"per_hit":per_hit*multiplier,
				"damage":per_hit*multiplier if hit else 0.0,"suppress":weight*(1.0-covered)})
			if hit:
				land = target.position
		landed.append({"to":land,"hit":hit})
	_volley(shooter,{"position":point},"blue",landed,flight)


# The player's chosen target, or {} once it is destroyed (the order then lapses).
func _focus(unit: Dictionary) -> Dictionary:
	if not unit.has("focus"):
		return {}
	if _enemies.has(unit.focus):
		return _enemies[unit.focus]
	if _neutrals.has(unit.focus):
		return _neutrals[unit.focus]
	if _world_buildings.has(unit.focus):
		return _world_buildings[unit.focus]
	unit.erase("focus")
	return {}


func _artillery_can_hit(battery: Dictionary, enemy: Dictionary) -> bool:
	if (not _visible.has(enemy.id) and not _visible_buildings.has(enemy.id)) \
			or battery.position.distance_to(enemy.position) > battery.fire_range:
		return false
	var blast: float = battery.artillery.blast
	return not _units.values().any(func(u): return u.kind != "large_drone" and u.position.distance_to(enemy.position) <= blast) # Danger close: hold fire.


# The chosen target if the battery can shell it, else the nearest observed enemy
# in range whose blast would not reach a friendly unit.
func _artillery_target(battery: Dictionary) -> Dictionary:
	var focus := _focus(battery)
	if not focus.is_empty() and _artillery_can_hit(battery, focus):
		return focus
	var best := {}
	var best_distance := INF
	for id: String in _visible:
		var enemy: Dictionary = _enemies.get(id,_neutrals.get(id,{}))
		if enemy.is_empty():
			continue
		var distance: float = battery.position.distance_to(enemy.position)
		if distance < best_distance and _artillery_can_hit(battery, enemy):
			best = enemy
			best_distance = distance
	return best


# Red artillery: the nearest blue formation or building in range that some red unit
# sees now, with no red formation inside the blast (danger close).
const RED_ARTILLERY_LOOK := 0.5

func red_sees(subject: Dictionary) -> bool:
	return _enemies.values().any(func(observer): return _can_see(observer,subject))


func _red_artillery_target(battery: Dictionary) -> Dictionary:
	var blast: float = battery.artillery.blast
	var best := {}
	var best_distance := INF
	for target: Dictionary in _units.values()+_world_buildings.values():
		if target.kind == "large_drone" or float(target.get("hp",0.0)) <= 0.0:
			continue
		var distance: float = battery.position.distance_to(target.position)
		if distance > battery.fire_range or distance >= best_distance:
			continue
		if _enemies.values().any(func(e): return not e.get("structure",false) and e.position.distance_to(target.position) <= blast):
			continue
		if red_sees(target):
			best = target
			best_distance = distance
	return best


func _shell(battery: Dictionary, target: Vector2, type: String, radius: float, life: float) -> void:
	battery.reload = artillery_reload(battery)
	battery["volleys"] = int(battery.get("volleys",0))+1
	battery["aim"] = target
	shots.append({"id":battery.id,"from":battery.position,"to":target,"side":"red" if _enemies.has(battery.id) else "blue","remaining":0.16,"shell":type})
	shell_effects.append({"type":type,"position":target,"remaining":life,"radius":radius})

func artillery_reload(battery: Dictionary) -> float:
	var scale: float = ProductionData.SETTINGS.get("artillery_rate_scale",0.5) if theatre else 1.0
	return float(battery.artillery.reload)/maxf(0.01,scale)

# Ground observers on a hill fire more accurately downhill, on both sides.
func terrain_accuracy(shooter: Dictionary, target: Dictionary) -> float:
	var high: bool = World.on_hill(shooter.position) if theatre else _terrain(shooter.position) == "Hills"
	var low: bool = not World.on_hill(target.position) if theatre else _terrain(target.position) != "Hills"
	return Combat.HILL_ACCURACY if high and low and shooter.kind != "large_drone" and target.get("kind","") != "large_drone" else 1.0


func _he_salvo(battery: Dictionary, target: Vector2, damage: Dictionary, credit: Dictionary = {}, blue_credit: Dictionary = {}) -> void:
	var blast: float = battery.artillery.blast
	_shell(battery, target, "HE", blast, SHELL_LIFE)
	var salvo: float = battery.artillery.salvo * battery.hp / battery.max_hp
	for roster: Dictionary in [_units,_enemies,_neutrals,_world_buildings]:
		for victim: Dictionary in roster.values():
			var distance: float = victim.position.distance_to(target)
			if distance > blast or victim.kind == "large_drone":
				continue
			var falloff := 1.0 - (1.0-HE_EDGE) * distance / blast
			var amount: float = salvo * falloff * armor_factor(armor_of(victim),battery.get("armor_pen",0.0)) * type_factor(battery.get("targets",[]),victim)
			_hit(damage, victim.id, amount)
			if amount > 0.0:
				credit[victim.id] = battery.id
				blue_credit[victim.id] = _units.has(battery.id)


# Manual smoke mission (theatre mode). Empty string on success, otherwise why not.
func fire_smoke(id: String, target: Vector2) -> String:
	var battery: Dictionary = _units.get(id,{})
	if not battery.has("artillery"):
		return "Not an artillery battery"
	if not _in_bounds(target):
		return "Outside the theatre"
	if battery.destination != null:
		return "Battery must be stationary"
	if battery.reload > 0.000001:
		return "Reloading (%ds)" % ceili(battery.reload)
	if battery.position.distance_to(target) > battery.fire_range:
		return "Out of range (%d m)" % roundi(battery.fire_range*World.METRES_PER_UNIT)
	_shell(battery, target, "smoke", SMOKE_RADIUS, SMOKE_SECONDS)
	_update_observations()
	return ""


func _hit(damage: Dictionary, id: String, amount: float) -> void:
	damage[id] = float(damage.get(id, 0.0)) + amount

func _remove_world_building(id: String) -> void:
	var building: Dictionary = _world_buildings.get(id,{})
	if building.is_empty():
		return
	destroyed_buildings.append(building.get("kind","building"))
	_world_buildings.erase(id)
	_visible_buildings.erase(id)


func _in_bounds(point: Vector2) -> bool:
	return point.is_finite() and (World.BOUNDS if theatre else MAP_BOUNDS).has_point(point)


func _terrain(point: Vector2) -> String:
	return World.terrain_at(point) if theatre else Atlas.terrain_at(terrain_district,point)


func _speed_factor(point: Vector2, kind: String) -> float:
	return World.speed_factor(point,kind) if theatre else Atlas.speed_factor(terrain_district,point,kind)


func _passable(point: Vector2, kind: String) -> bool:
	return World.passable(point,kind) if theatre else Atlas.passable(terrain_district,point,kind)


# A stationary enemy formation holding a town or post (theatre mode). Inside a
# bunker cell it takes the same protection as friendly infantry.
func add_garrison(id: String, at: Vector2, health: float) -> bool:
	if _enemies.has(id) or _units.has(id) or not _in_bounds(at):
		return false
	var guard := _unit(id, "rifle", at)
	guard.hp = health
	guard.max_hp = health
	guard["garrison"] = true
	_enemies[id] = guard
	_update_observations()
	return true


func _volley(shooter: Dictionary, target: Dictionary, side: String, landed: Array = [], flight := 0.0) -> void:
	shooter.reload = fire_interval()
	shooter["volleys"] = int(shooter.get("volleys",0))+1
	shooter["aim"] = target.position
	shots.append({"id":shooter.id,"from":shooter.position,"to":target.position,"side":side,"remaining":0.16,
		"rounds":landed,"flight":flight})


# One direct-fire volley: a projectile per living member, each rolled against the
# shooter's hit chance (`campaign/combat.gd`). Damage and suppression land when the
# projectile arrives. Buildings are big enough that every round hits them.
func _fire(shooter: Dictionary, target: Dictionary, side: String, per_hit: float) -> void:
	var building := _world_buildings.has(target.id)
	if building:
		per_hit *= Combat.accuracy(shooter) # Every round hits, so the volley stays the sheet's damage.
	var moving: bool = target.get("destination") != null
	var cover := "" if building else cover_of(target)
	var strength: float = Combat.COVER.get(cover,0.0)
	var built: bool = cover in Combat.BUILT_COVER
	var use := Combat.cover_use(target)
	var weight: float = shooter.get("suppress_weight",1.0)
	var flight: float = shooter.position.distance_to(target.position)*World.METRES_PER_UNIT/Combat.PROJECTILE_SPEED_M
	var landed := []
	for i in Combat.alive_members(shooter):
		var covered := strength if built or combat_rng.randf() < use else 0.0
		var hit := building or combat_rng.randf() < Combat.hit_chance(shooter,moving,covered,terrain_accuracy(shooter,target))
		var miss_m := 0.0 if hit else combat_rng.randf_range(0.0,Combat.MISS_SCATTER_M)
		var spread_m := combat_rng.randf_range(0.0,Combat.HIT_SPREAD_M) if hit else miss_m
		var near := not hit and miss_m <= Combat.NEAR_MISS_M
		var land: Vector2 = target.position+Vector2.from_angle(combat_rng.randf()*TAU)*spread_m/World.METRES_PER_UNIT
		rounds.append({"shooter":shooter.id,"blue_credit":side == "blue","target":target.id,"remaining":flight,"per_hit":per_hit,
			"damage":per_hit if hit else 0.0,"suppress":weight*(1.0-covered) if hit or near else 0.0})
		landed.append({"to":land,"hit":hit})
	_volley(shooter,target,side,landed,flight)


# Bunker occupancy (user, 2026-11-14): one infantry company standing still in a bunker
# cell occupies it (`_update_cover`). Inside it takes Bunker cover (hit chance and
# suppression received cut by Combat.COVER.Bunker), at least the bunker's medium armor,
# and +100 sheet units of range (scaled by the theatre range scale). A move order leaves.
const BUNKER_ARMOR := 0.5 # Medium armor, like buildings.
const BUNKER_RANGE_SHEET := 100.0

func in_bunker(unit: Dictionary) -> bool:
	return cover_of(unit) == "Bunker"


func armor_of(unit: Dictionary, default := 0.0) -> float:
	var armor: float = unit.get("armor",default)
	return maxf(armor,BUNKER_ARMOR) if unit.has("kind") and in_bunker(unit) else armor


func bunker_range_bonus(unit: Dictionary) -> float:
	return BUNKER_RANGE_SHEET/ProductionData.SHEET_UNITS_PER_MAP_UNIT*range_scale() if in_bunker(unit) else 0.0


# The cover a formation gets from where it stands, by name (Combat.COVER), or "".
func cover_of(unit: Dictionary) -> String:
	var cell := Battlefield.cell_at(unit.position)
	var structure: String = field.structures.get(cell,"")
	if unit.get("cover","") == "Bunker" or (unit.get("garrison",false) and structure == "bunker"):
		return "Bunker"
	var best := ""
	var candidates: Array[String] = []
	if unit.get("dug_in",false):
		candidates.append("Dug in")
	for offset: Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if field.structures.get(cell+offset,"") == "wall":
			candidates.append("Wall")
			break
	var ground := _terrain(unit.position)
	if ground in ["Hills","Woods","Mountain"]:
		candidates.append(ground)
	for building: Dictionary in _world_buildings.values():
		var rect := _footprint(building)
		var nearest := Vector2(clampf(unit.position.x,rect.position.x,rect.end.x),clampf(unit.position.y,rect.position.y,rect.end.y))
		if nearest.distance_to(unit.position) <= Combat.BUILDING_COVER_REACH:
			candidates.append("Building")
			break
	for name: String in candidates:
		if best == "" or Combat.COVER[name] > Combat.COVER[best]:
			best = name
	return best


func _footprint(building: Dictionary) -> Rect2:
	var size: Vector3 = ProductionData.BUILDINGS.get(building.get("kind",""),{}).get("size",Vector3(20,8,16))
	var half := Vector2(size.x,size.z)*0.5/World.METRES_PER_UNIT
	return Rect2(building.position-half,half*2.0)


# Buildings are hard blockers to sight and fire (theatre). A building that either
# end stands on, or that is itself the subject, does not block.
func _building_blocks(from: Vector2, to: Vector2, subject := "", observer := "") -> bool:
	if not theatre:
		return false
	for id: String in _world_buildings:
		if id == subject or id == observer:
			continue
		var rect := _footprint(_world_buildings[id])
		if rect.has_point(from) or rect.has_point(to):
			continue
		var corners := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(from,to,corners[i],corners[(i+1)%4]) != null:
				return true
	return false


func _combatant(id: String) -> Dictionary:
	if _enemies.has(id):
		return _enemies[id]
	if _units.has(id):
		return _units[id]
	if _neutrals.has(id):
		return _neutrals[id]
	return _world_buildings.get(id,{})

# Only a defeated enemy formation grants XP, to its surviving blue attacker.
# Attack UAVs pass their operator id before the expendable drone is removed.
func _award_kill_xp(victim: Dictionary, source: String, blue_credit := false) -> void:
	var killer: Dictionary = _units.get(source,{})
	if not _enemies.has(victim.id) or victim.hp > 0.0 or victim.get("kill_credited",false) or (killer.is_empty() and not blue_credit):
		return
	victim["kill_credited"] = true
	player_kills += 1
	if Combat.has_level(killer) and float(killer.get("hp",0.0)) > 0.0:
		killer.xp = float(killer.xp)+Combat.KILL_XP[target_class(victim)]


func _theatre_combat(delta: float) -> void:
	_step_electronic_warfare(delta)
	for i in range(shots.size()-1,-1,-1):
		shots[i].remaining -= delta
		if shots[i].remaining <= 0:
			shots.remove_at(i)
	combat_clock += delta
	var damage := {}
	var credit := {} # victim id -> last damaging attacker this tick (direct fire or HE)
	var blue_credit := {} # Provenance survives the shooter; global kills do not require surviving XP recipients.
	for i in range(rounds.size()-1,-1,-1):
		var flying: Dictionary = rounds[i]
		flying.remaining -= delta
		if flying.remaining > 0.0:
			continue
		rounds.remove_at(i)
		var victim := _combatant(flying.target)
		if victim.is_empty():
			continue
		if flying.damage > 0.0:
			_hit(damage,flying.target,flying.damage)
			credit[flying.target] = flying.shooter
			blue_credit[flying.target] = flying.get("blue_credit",_units.has(flying.shooter))
		Combat.add_event(victim,combat_clock,flying.suppress)
	for roster: Dictionary in [_units,_enemies,_neutrals]:
		for unit: Dictionary in roster.values():
			Combat.step_suppression(unit,combat_clock,delta,fire_interval()*1.25)
	if _enemies.is_empty() and _neutrals.is_empty() and _world_buildings.is_empty() and damage.is_empty():
		return
	var red_targets := _units.duplicate()
	for id: String in _neutrals:
		if _in_bounds(_neutrals[id].position):
			red_targets[id] = _neutrals[id]
	for id: String in _world_buildings:
		red_targets[id] = _world_buildings[id]
	for enemy: Dictionary in _enemies.values():
		enemy.reload = maxf(0.0,enemy.reload-delta)
		if burns_fuel(enemy):
			red_vehicle_fuel_seconds += delta*(Fuel.FUEL_PER_MIN if enemy.destination != null else Fuel.FUEL_IDLE_PER_MIN)
		if enemy.kind == "delivery_truck":
			continue # Diplomacy drives red trucks.
		if enemy.has("artillery"):
			# Red artillery (enemy commander): the player's rules, on what red sees now.
			if enemy.destination == null and enemy.reload <= 0.000001 and not enemy.get("disengage",false):
				var aim := _red_artillery_target(enemy)
				if not aim.is_empty():
					_he_salvo(enemy, aim.position, damage, credit, blue_credit)
				else:
					enemy.reload = RED_ARTILLERY_LOOK # Look again shortly, not every tick.
			_advance(enemy, delta)
			continue
		# A commander's scout or withdraw order (campaign/commander/): keep moving, do not stop to fire.
		# Red sheet formations (enemy commander) use their own range; unarmed ones and red
		# buildings do not fire.
		var holds_fire: bool = enemy.get("disengage",false) or enemy.get("unarmed",false)
		var reach: float = ENEMY_REACH*range_scale()
		if enemy.has("dps"):
			reach = maxf(enemy.fire_range+bunker_range_bonus(enemy),enemy.get("secondary",{}).get("range",0.0))
		var target := {} if holds_fire else _nearest(enemy, red_targets, reach)
		if target.is_empty():
			if enemy.get("garrison",false):
				continue
			if enemy.get("pursues_reports",false) and enemy.drone_active:
				for candidate: Dictionary in _units.values():
					if candidate.kind != "large_drone" and _can_see(enemy,candidate):
						_assign_route(enemy,candidate.position)
						break
			_advance(enemy, delta)
			if enemy.get("pursues_reports",false) and enemy.destination == null and enemy.position.distance_to(RAID_GOAL) > 1.0:
				_assign_route(enemy,RAID_GOAL)
		elif enemy.reload <= 0.000001 and enemy.has("dps"):
			# A sheet formation fires like a player formation of the same type.
			var distance: float = enemy.position.distance_to(target.position)
			var second: Dictionary = enemy.get("secondary",{})
			var rate: float = enemy.dps*type_factor(enemy.get("targets",[]),target) if distance <= enemy.fire_range+bunker_range_bonus(enemy) else 0.0
			rate *= armor_factor(armor_of(target,1.0 if target.kind == "armored_car" and not target.has("armor") else 0.0),enemy.get("armor_pen",0.0))
			if not second.is_empty() and distance <= second.range:
				rate += second.dps*type_factor(second.targets,target)*armor_factor(
					armor_of(target,1.0 if target.kind == "armored_car" and not target.has("armor") else 0.0),
					second.get("armor_pen",enemy.get("armor_pen",0.0)))
			if rate > 0.0:
				_fire(enemy, target, "red", Combat.damage_per_hit(enemy, rate, FIRE_INTERVAL))
		elif enemy.reload <= 0.000001:
			# Enemy rifles have no armor penetration. Imported armored cars keep their old immunity.
			var multiplier: float = armor_factor(armor_of(target,1.0 if target.kind == "armored_car" else 0.0),enemy.get("armor_pen",0.0)) * type_factor(ENEMY_TARGETS,target) * enemy.get("damage_scale",1.0)
			if target.kind == "technical" and target.engineer and not target.has("armor"): # Old imported engineer technicals only; sheet units use their armor.
				multiplier = 0.5
			# Bunkers and dug-in positions now act through cover (Combat.COVER) on each round.
			if multiplier > 0.0: # Immune targets draw no fire (the minefield check below still runs).
				_fire(enemy, target, "red", Combat.damage_per_hit(enemy, ENEMY_DAMAGE * multiplier, FIRE_INTERVAL))
		var cell := field.cell_at(enemy.position)
		if field.structures.get(cell, "") == "minefield":
			field.structures.erase(cell)
			_hit(damage, enemy.id, MINE_DAMAGE)
			blue_credit[enemy.id] = true
	for unit: Dictionary in _units.values():
		if unit.special_forces and not unit.spotted:
			continue
		if not FIRE_RANGE.has(unit.kind) or unit.reload > 0.000001 or unit.get("unarmed",false):
			continue
		var primary: float = unit.get("fire_range",FIRE_RANGE[unit.kind]*range_scale())+bunker_range_bonus(unit)
		if unit.has("suppress_at"):
			if unit.destination == null and unit.position.distance_to(unit.suppress_at) <= primary:
				_fire_area(unit,unit.suppress_at)
			continue
		var second: Dictionary = unit.get("secondary",{})
		var reach := maxf(primary,second.get("range",0.0))
		var target := _focus(unit)
		if target.is_empty() or not _can_engage(unit, target, reach):
			target = _nearest(unit, _enemies, reach)
		if target.is_empty():
			continue
		var rate: float = FIRE_DAMAGE[unit.kind]
		if unit.has("dps"):
			var distance: float = unit.position.distance_to(target.position)
			rate = (unit.dps * type_factor(unit.get("targets",[]),target) if distance <= primary else 0.0)
			rate *= armor_factor(armor_of(target),unit.get("armor_pen",0.0))
			if not second.is_empty() and distance <= second.range:
				rate += second.dps*type_factor(second.targets,target)*armor_factor(
					armor_of(target),second.get("armor_pen",unit.get("armor_pen",0.0)))
		# Casualties thin the volley: one round per living member. A garrison bunker is cover.
		_fire(unit, target, "blue", Combat.damage_per_hit(unit, rate, FIRE_INTERVAL))
	for unit: Dictionary in _units.values():
		if unit.has("artillery") and unit.destination == null and unit.reload <= 0.000001:
			var aim := _artillery_target(unit)
			if not aim.is_empty():
				_he_salvo(unit, aim.position, damage, credit, blue_credit)
	for id: String in damage:
		var victim := _combatant(id)
		if victim.is_empty():
			continue
		victim.hp = maxf(0, victim.hp - float(damage[id]))
		if victim.hp <= 0.0:
			_award_kill_xp(victim,credit.get(id,""),blue_credit.get(id,false))
			if _world_buildings.has(id):
				_remove_world_building(id)
			elif _enemies.has(id):
				if _observed(victim):
					_remembered.erase(id)
				_enemies.erase(id)
			elif _units.has(id):
				_units.erase(id)
			else:
				_neutrals.erase(id)
	if raiding:
		var raiders := _enemies.values().filter(func(e): return e.get("raider",false))
		var breached := raiders.any(func(e): return e.position.distance_to(RAID_GOAL) <= 1.0)
		if breached or raiders.is_empty():
			raiding = false
			raid_status = "Outpost breached" if breached else "Raid repelled"
			for raider: Dictionary in raiders:
				_enemies.erase(raider.id)
				_remembered.erase(raider.id)
	_update_observations()
