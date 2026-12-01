extends RefCounted

# Shared 4-start presets for Original, Two-site and Fronts experiment phases.
# Start 1 is the map's normal start (exact parity). Starts 2-4 are cumulative grants
# applied symmetrically to both sides before the first decision.
const Data = preload("res://campaign/production_data.gd")
const Mining = preload("res://campaign/mining.gd")
const World = preload("res://shared/world.gd")

const NAMES := ["start_1","start_2","start_3","start_4"]

const TIER_GOLD := {2:500.0, 3:500.0, 4:1000.0}
const TIER_BUILDINGS := {
	2:["iron_mine","steel_mill","uav_factory"],
	3:["embassy"],
	4:["rare_earth_mine","chip_factory","munitions_foundry","helo_factory","air_factory","gold_mine"],
}
const TIER_UNITS := {
	2:[["miner",2],["anti_armor",2],["drone_infantry",2],["artillery_105",1]],
	3:[["bmp2",2],["artillery_105",2],["ew_vehicle",1]],
	4:[["abrams",2],["chinook",1],["apache",1],["f18",1],["uas_team_medium",2],["artillery_155",2]],
}
const TIER_STOCKPILES := {
	4:{
		"steel":50,"advanced_munitions":10,
		"uas_small_isr":10,"uas_small_attack":10,
		"uas_medium_isr":10,"uas_medium_attack":10,
		"uas_large_isr":10,"uas_large_attack":10,
	},
}

static func valid(name: String) -> bool:
	return name == "" or name in NAMES

static func tier(name: String) -> int:
	if name == "" or name == "start_1": return 1
	assert(name in NAMES,"Unknown starting point: "+name)
	return int(name.trim_prefix("start_"))

static func apply(controller, start_name: String, game = null) -> void:
	var level := tier(start_name)
	if level <= 1: return
	for side: String in ["blue","red"]:
		_apply_side(controller,side,level,game)
	controller.forces._update_observations()
	if controller.has_method("_red_units"):
		controller._red_ids = controller._red_units().keys()
		controller._blue_ids = controller._red_units("blue").keys() if controller.get("scenario") != "fronts" else controller.forces._units.keys()
		controller._start_counts = {
			"red":controller._red_ids.size(),
			"blue":controller.forces._units.size(),
			"red_hp":controller._hp(controller._red_units()),
			"blue_hp":controller._hp(controller.forces._units),
		}

static func _apply_side(controller, side: String, level: int, game) -> void:
	var red := side == "red"
	var producer = controller.red_production if red else controller.production
	var bank = controller.red_economy if red else controller.blue_economy
	var forces = controller.forces
	var roster: Dictionary = forces._enemies if red else forces._units
	var home := _home_of(controller,side)
	var enemy_home := _home_of(controller,"blue" if red else "red")
	var used: Array = []
	for u: Dictionary in roster.values():
		if not u.get("structure",false): used.append(u.position)

	for step in range(2,level+1):
		bank.gold += float(TIER_GOLD.get(step,0.0))
		for key: String in TIER_STOCKPILES.get(step,{}):
			bank.stockpiles[key] = int(bank.stockpiles.get(key,0))+int(TIER_STOCKPILES[step][key])
		for kind: String in TIER_BUILDINGS.get(step,[]):
			var bid := _place_building(controller,side,kind,home,enemy_home,game)
			if bid != "" and Data.BUILDINGS[kind].get("includes","") == "miner":
				var b: Dictionary = producer.buildings[bid]
				var at := _unit_spot(forces,controller,b.position,enemy_home,used)
				var mid := _spawn_unit(forces,producer,side,"miner",at,used)
				if mid != "":
					roster[mid]["resource"] = Mining.resource_of_mine(kind)
		for spec: Array in TIER_UNITS.get(step,[]):
			var product: String = spec[0]
			var count: int = int(spec[1])
			var pspec: Dictionary = Data.PRODUCTS.get(product,{})
			var landing_kind: String = str(pspec.get("landing",""))
			for _i in count:
				var pad_id := _find_building(producer,landing_kind) if landing_kind != "" else ""
				var at: Vector2 = producer.buildings[pad_id].position if pad_id != "" else _unit_spot(forces,controller,home,enemy_home,used)
				var uid := _spawn_unit(forces,producer,side,product,at,used)
				if uid == "": continue
				if product == "miner":
					roster[uid]["resource"] = "gold"
				if pad_id != "" and forces.needs_slot(roster[uid]):
					forces.assign_home(uid,pad_id)

static func _home_of(controller, side: String) -> Vector2:
	if controller.get("scenario") == "fronts":
		return controller.Map.hub_anchor(side)
	if controller.has_method("get") and controller.get("Layout") != null:
		return controller.Layout.mirror(controller.BASE) if side == "red" else controller.BASE
	var producer = controller.red_production if side == "red" else controller.production
	for b: Dictionary in producer.buildings.values():
		if b.kind == "construction_center": return b.position
	if not producer.buildings.is_empty(): return producer.buildings.values()[0].position
	return controller.RED_HOME if side == "red" else controller.BASE

static func _find_building(producer, kind: String) -> String:
	for id: String in producer.buildings:
		if producer.buildings[id].kind == kind: return id
	return ""

static func _place_building(controller, side: String, kind: String, home: Vector2, enemy_home: Vector2, game) -> String:
	var red := side == "red"
	var producer = controller.red_production if red else controller.production
	var forces = controller.forces
	var at := _building_spot(controller,side,kind,home,enemy_home)
	if at == Vector2.INF:
		return ""
	var id: String = producer.add_building(kind,at,true)
	if id == "":
		return ""
	var building: Dictionary = producer.buildings[id]
	building.rally = home
	building.rally_set = true
	var deposit_res: String = Data.BUILDINGS[kind].get("deposit","")
	if deposit_res == "" and kind == "gold_mine": deposit_res = "gold"
	if deposit_res != "" and controller.mining != null:
		var dep: Dictionary = controller.mining.free_deposit(deposit_res,at)
		if not dep.is_empty() and dep.position.distance_to(at) <= 20.0:
			dep.owner = side
	if red:
		forces.add_enemy_structure(building)
	if game != null and game.get("registry") != null:
		game.registry.buildings[id] = building
	return id

static func _building_spot(controller, side: String, kind: String, home: Vector2, enemy_home: Vector2) -> Vector2:
	var producer = controller.red_production if side == "red" else controller.production
	var deposit_res: String = Data.BUILDINGS[kind].get("deposit","")
	if deposit_res != "" and controller.mining != null:
		var free: Array = controller.mining.deposits.filter(func(d):
			return d.get("resource","gold") == deposit_res and d.owner == "" \
				and d.position.distance_to(home) < d.position.distance_to(enemy_home))
		free.sort_custom(func(a,b): return a.position.distance_to(home) < b.position.distance_to(home))
		for dep: Dictionary in free:
			if producer.buildings.values().all(func(b): return b.position.distance_to(dep.position) >= 14.0):
				return dep.position
	if kind == "gold_mine" and controller.mining != null:
		var free_gold: Array = controller.mining.deposits.filter(func(d):
			return d.get("resource","gold") == "gold" and d.owner == "" \
				and d.position.distance_to(home) < d.position.distance_to(enemy_home))
		free_gold.sort_custom(func(a,b): return a.position.distance_to(home) < b.position.distance_to(home))
		for dep: Dictionary in free_gold:
			if producer.buildings.values().all(func(b): return b.position.distance_to(dep.position) >= 14.0):
				return dep.position
	var spot: Dictionary = controller._structure_site(kind,side) if controller.has_method("_structure_site") else {}
	if not spot.is_empty() and spot.has("position"):
		var p: Vector2 = spot.position
		if producer.buildings.values().all(func(b): return b.position.distance_to(p) >= 24.0):
			return p
	var away: Vector2 = enemy_home.direction_to(home)
	for ring in range(1,24):
		for step in 12:
			var at: Vector2 = home+away*35.0+Vector2.from_angle(TAU*step/12.0)*ring*12.0
			if not _in_bounds(at): continue
			if World.terrain_at(at) != "Open" or not World.passable(at,"technical"): continue
			if controller.production.buildings.values().all(func(b): return b.position.distance_to(at) >= 28.0) \
					and controller.red_production.buildings.values().all(func(b): return b.position.distance_to(at) >= 28.0):
				return at
	return home+away*40.0

static func _unit_spot(forces, controller, anchor: Vector2, enemy_home: Vector2, used: Array) -> Vector2:
	var away: Vector2 = enemy_home.direction_to(anchor)
	var base := anchor+away*10.0
	for ring in range(1,28):
		for step in 16:
			var at: Vector2 = base+Vector2.from_angle(TAU*step/16.0)*ring*7.0
			if not _in_bounds(at): continue
			if World.terrain_at(at) in ["Open","Hills"] and World.passable(at,"technical") \
					and used.all(func(p): return p.distance_to(at) >= 6.0) \
					and controller.production.buildings.values().all(func(b): return b.position.distance_to(at) >= 12.0) \
					and controller.red_production.buildings.values().all(func(b): return b.position.distance_to(at) >= 12.0):
				return at
	return anchor

static func _spawn_unit(forces, producer, side: String, product: String, at: Vector2, used: Array) -> String:
	var red := side == "red"
	var id: String = forces.add_enemy_product(product,at) if red else forces.add_product(product,at)
	if id == "":
		return ""
	used.append(at)
	var roster: Dictionary = forces._enemies if red else forces._units
	if producer.home_site_id != "":
		roster[id]["home_site_id"] = producer.home_site_id
	return id

static func _in_bounds(at: Vector2) -> bool:
	return World.BOUNDS.grow(-20.0).has_point(at)

static func audit(controller, start_name: String, game = null) -> Dictionary:
	var level := tier(start_name)
	var out := {"start":start_name if start_name != "" else "start_1","tier":level,"ok":true,"sides":{},"errors":[]}
	var req_buildings: Array = []
	var req_units := {}
	var req_stockpiles := {}
	for step in range(2,level+1):
		for kind: String in TIER_BUILDINGS.get(step,[]):
			req_buildings.append(kind)
		for spec: Array in TIER_UNITS.get(step,[]):
			req_units[spec[0]] = int(req_units.get(spec[0],0))+int(spec[1])
		for key: String in TIER_STOCKPILES.get(step,{}):
			req_stockpiles[key] = int(req_stockpiles.get(key,0))+int(TIER_STOCKPILES[step][key])
	for side: String in ["blue","red"]:
		var red := side == "red"
		var producer = controller.red_production if red else controller.production
		var bank = controller.red_economy if red else controller.blue_economy
		var forces = controller.forces
		var roster: Dictionary = forces._enemies if red else forces._units
		var buildings := {}
		var operational := {}
		var side_errors: Array = []
		for bid: String in producer.buildings:
			var b: Dictionary = producer.buildings[bid]
			buildings[b.kind] = int(buildings.get(b.kind,0))+1
			if producer.operational(bid):
				operational[b.kind] = int(operational.get(b.kind,0))+1
			if not World.BOUNDS.has_point(b.position):
				side_errors.append("building_out_of_bounds:%s:%s" % [b.kind,bid])
			if not red and game != null and game.get("registry") != null and not game.registry.buildings.has(bid):
				side_errors.append("building_unregistered:%s:%s" % [b.kind,bid])
		var units := {}
		for uid: String in roster:
			var u: Dictionary = roster[uid]
			if u.get("structure",false) or u.get("kind","") == "delivery_truck": continue
			var kind: String = str(u.get("variant","")) if str(u.get("variant","")) != "" else str(u.get("kind","?"))
			units[kind] = int(units.get(kind,0))+1
			if not World.BOUNDS.has_point(u.position):
				side_errors.append("unit_out_of_bounds:%s:%s" % [kind,uid])
			if forces.needs_slot(u):
				var pad: String = str(u.get("home_pad",""))
				if pad == "" or not producer.buildings.has(pad):
					side_errors.append("aircraft_unhomed:%s:%s" % [kind,uid])
		var stockpiles := {}
		for key: String in ["steel","advanced_munitions","uas_small_isr","uas_small_attack","uas_medium_isr","uas_medium_attack","uas_large_isr","uas_large_attack"]:
			stockpiles[key] = int(bank.stockpiles.get(key,0))
		for kind: String in req_buildings:
			if int(buildings.get(kind,0)) < 1:
				side_errors.append("missing_building:"+kind)
			elif int(operational.get(kind,0)) < 1:
				side_errors.append("building_not_operational:"+kind)
		for kind: String in req_units:
			if int(units.get(kind,0)) < int(req_units[kind]):
				side_errors.append("missing_unit:%s:%d<%d" % [kind,int(units.get(kind,0)),int(req_units[kind])])
		for key: String in req_stockpiles:
			if int(stockpiles.get(key,0)) < int(req_stockpiles[key]):
				side_errors.append("missing_stockpile:%s:%d<%d" % [key,int(stockpiles.get(key,0)),int(req_stockpiles[key])])
		out.sides[side] = {"gold":snappedf(float(bank.gold),0.01),"buildings":buildings,"operational":operational,"units":units,"stockpiles":stockpiles,"errors":side_errors}
		for err: String in side_errors:
			out.errors.append(side+":"+err)
	out.ok = out.errors.is_empty()
	return out
