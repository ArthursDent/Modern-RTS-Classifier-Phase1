extends SceneTree

const Orders = preload("res://campaign/commander/orders.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var near := {"id":"near","position":Vector2(60,0)}
	var far := {"id":"far","position":Vector2(550,0)}
	var old := {"id":"old","position":Vector2(70,0)}
	var friendly := {"id":"friendly","position":Vector2(20,0)}
	var gun := {"id":"gun-a","role":"artillery","position":Vector2.ZERO,"fire_range":100.0,
		"blast_radius":10.0,"gun_deployment":1.0,"hp":100.0}
	var other := gun.duplicate(true)
	other.id = "gun-b"
	other.position = Vector2(500,0)
	var operator := {"id":"operator","role":"support","position":Vector2(0,20),"hp":100.0,
		"has_drone":true,"uav_launch_errors":{"isr":"","fpv":""}}
	var obs := {"home":Vector2.ZERO,"objectives":[{"id":"enemy_base","position":Vector2(1000,0)}],
		"reports":[near,far,old,friendly],"contacts":["near","far","friendly"],
		"own":{"units":[gun,other,operator,{"id":"friend","role":"combat","hp":100.0,"position":Vector2(20,0)}],"economy":{}}}
	var legal: Dictionary = Orders.available(obs)
	var fire: Array = legal.orders.filter(func(o): return o.type == "fire_mission")
	check(fire.size() >= 2,"Ready batteries receive individual ammunition/target offers")
	for entry: Dictionary in fire:
		var battery: Dictionary = gun if entry.units[0] == gun.id else other
		for target: String in entry.targets:
			check(battery.position.distance_to(Orders.resolve(target,obs)) <= 100.0,"Every offered fire target is in that battery's range")
			if entry.ammunition[0] == "HE":
				check(target.begins_with("contact:") and target != "contact:friendly","HE excludes non-contacts and friendly blast space")
	check(fire.any(func(o): return o.units == [gun.id] and o.ammunition == ["HE"] and "contact:old" in o.targets),"Stale known contacts remain legal HE choices")
	check(not fire.any(func(o): return o.units == [gun.id] and "contact:far" in o.targets),"A target offered to another battery is not offered to this one")
	var fpv: Array = legal.orders.filter(func(o): return o.type == "launch_uav" and o.roles == ["fpv"])
	check(fpv.size() == 1 and "contact:near" in fpv[0].targets and "contact:old" not in fpv[0].targets and "contact:far" not in fpv[0].targets,"FPV offers only current in-range contacts")
	check(Orders.validate({"type":"launch_uav","units":[operator.id],"role":"fpv","size":"small","target":"contact:near"},obs) == "","Current FPV target validates")
	check(Orders.validate({"type":"launch_uav","units":[operator.id],"role":"fpv","size":"small","target":"contact:old"},obs) == "Attack UAV needs a currently observed target","Stale FPV target is rejected even though HE can use it")
	gun.reload_s = 5.0
	other.gun_deployment = 0.0
	operator.uav_launch_errors = {"isr":"ISR drone already up","fpv":"No Small FPV UAV in stock"}
	legal = Orders.available(obs)
	check(not legal.orders.any(func(o): return o.type == "fire_mission"),"Packed/reloading batteries have no fire mission offers")
	check(not legal.orders.any(func(o): return o.type == "launch_uav"),"Unavailable UAV roles have no launch offers")
	check(legal.unavailable.filter(func(o): return o.type == "launch_uav").size() == 2,"Launch availability reasons remain visible")
	await _check_world_economy_offers()
	if failures == 0: print("PASS: per-battery ammunition/range/friendly safety, stale HE, current in-range FPV, and unavailable launch/readiness offers")
	quit(0 if failures == 0 else 1)

func _check_world_economy_offers() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts","red":"armor","blue":"armor"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var commander = game.commander
	for side: String in ["blue","red"]:
		var production = commander.production if side == "blue" else commander.red_production
		var bank = game.economy if side == "blue" else commander.red_economy
		var diplomacy = commander.blue_diplomacy if side == "blue" else commander.red_diplomacy
		var orders = commander.blue_orders if side == "blue" else commander.orders
		var context := {"production":production,"economy":bank,"diplomacy":diplomacy}
		var roster: Dictionary = game.forces._units if side == "blue" else game.forces._enemies
		var truck: String = game.forces.add_product("cargo_truck",Vector2(250,250)) if side == "blue" else game.forces.add_enemy_product("cargo_truck",Vector2(250,250))
		roster[truck].freight = {"steel":1}
		var truck_seen: Dictionary = commander.observation(side)
		check(truck_seen.own.units.any(func(u): return u.id == truck and u.carrying_goods),side+" observes truck goods")
		check(not Orders.available(truck_seen).orders.any(func(o): return o.type == "board" and truck in o.carriers),side+" excludes goods-loaded trucks from boarding offers")
		roster[truck].freight = {}
		truck_seen = commander.observation(side)
		check(Orders.available(truck_seen).orders.any(func(o): return o.type == "board" and truck in o.carriers),side+" offers an empty truck for boarding")
		bank.gold = 10000.0
		bank.population = 10000.0
		bank.working_age = 10000.0
		var first: Dictionary = production.buildings.values().filter(func(b): return b.kind == "barracks")[0]
		for i in 5: check(production.queue(first.id,"infantry",bank),side+" fills the first Barracks")
		var second: String = production.add_building("barracks",first.position+Vector2(30,0),true)
		var seen: Dictionary = commander.observation(side)
		var build_offer: Dictionary = Orders.available(seen).orders.filter(func(o): return o.type == "build_unit")[0]
		check(build_offer.queue_slots.barracks == 5,side+" shares the second Barracks' five free slots across products")
		check(build_offer.products.any(func(p): return p.product == "engineer" and p.building == "barracks"),side+" identifies Engineers as sharing the Barracks queue")
		check(Orders.available(seen).orders.any(func(o): return o.type == "build_unit" and o.products.any(func(p): return p.product == "infantry")),side+" offers infantry from the second Barracks")
		var result: Dictionary = orders.execute({"type":"build_unit","product":"infantry"},seen,game.forces,0.0,context)
		check(result.status == "accepted" and production.buildings[second].queue.size() == 1,side+" queues infantry at the available second Barracks")
		for i in 3: check(production.queue(second,"infantry",bank),side+" fills the second Barracks")
		seen = commander.observation(side)
		build_offer = Orders.available(seen).orders.filter(func(o): return o.type == "build_unit")[0]
		check(build_offer.queue_slots.barracks == 1,side+" exposes one remaining shared slot")
		result = orders.execute({"type":"build_unit","product":"engineer"},seen,game.forces,0.0,context)
		check(result.status == "accepted",side+" can spend the last shared slot on an Engineer")
		seen = commander.observation(side)
		check(Orders.validate({"type":"build_unit","product":"infantry"},seen) == "Queue full",side+" still blocks infantry when both queues are full")
		production.buildings[second].queue.clear()
		production.buildings[second].build_remaining = 10.0
		seen = commander.observation(side)
		check(Orders.validate({"type":"build_unit","product":"infantry"},seen) != "",side+" does not use an unfinished second Barracks")
		production.buildings[second].build_remaining = 0.0
		var factory: String = production.add_building("uav_factory",first.position+Vector2(0,40),true)
		production.uav_import_locked = true
		seen = commander.observation(side)
		var legal := Orders.available(seen)
		var allocation: Dictionary = legal.orders.filter(func(o): return o.type == "allocate_uav")[0]
		check(allocation.sizes_by_role.isr.is_empty() and allocation.sizes_by_role.attack == ["small"],side+" shows ISR locked and Attack available")
		check(Orders.option_count(legal).by_type.allocate_uav == Orders.allocations(["small"],allocation.capacity_per_minute)-1,side+" choice count excludes locked ISR allocations")
		var request := {"type":"allocate_uav","role":"isr","allocation":{"small":5,"medium":0,"large":0}}
		check(Orders.validate(request,seen) == "Meet the UAS Supplier first",side+" explains the locked ISR allocation")
		request.role = "attack"
		check(orders.execute(request,seen,game.forces,0.0,context).status == "accepted",side+" still allows Attack production")
		production.add_building("embassy",first.position+Vector2(0,80),true)
		seen = commander.observation(side)
		result = orders.execute({"type":"trade","action":"negotiate","supplier":"uas"},seen,game.forces,0.0,context)
		check(result.status == "accepted",side+" negotiates the UAS agreement")
		production.uav_import_locked = false # The world refreshes this flag on its next economy step.
		for level in range(1,4):
			production.buildings[factory].uav_level = level
			seen = commander.observation(side)
			legal = Orders.available(seen)
			var trades: Array = legal.orders.filter(func(o): return o.type == "trade")[0].actions.filter(func(a): return a.supplier == "uas" and a.action == "import")
			check(trades.size() == level*2,side+" offers only unlocked UAS import types at level "+str(level))
			if level == 1:
				var before: float = bank.gold
				result = orders.execute({"type":"trade","action":"import","supplier":"uas","product":"uas_medium_isr","quantity":10},seen,game.forces,0.0,context)
				check(result.status == "rejected" and bank.gold == before,side+" cannot import locked Medium UAVs")
				result = orders.execute({"type":"trade","action":"import","supplier":"uas","product":"uas_small_isr","quantity":15},seen,game.forces,0.0,context)
				check(result.status == "rejected" and bank.gold == before,side+" UAS imports still require groups of ten")
			for deal: Dictionary in trades:
				var before: float = bank.gold
				result = orders.execute({"type":"trade","action":"import","supplier":"uas","product":deal.product,"quantity":10},seen,game.forces,0.0,context)
				check(result.status == "accepted" and is_equal_approx(before-bank.gold,10.0*deal.cost.gold_per_unit),side+" queues and charges the typed UAS import: "+deal.product)
				check(diplomacy.orders[-1].resource == deal.product,side+" keeps the requested UAS cargo type")
		seen = commander.observation(side)
		allocation = Orders.available(seen).orders.filter(func(o): return o.type == "allocate_uav")[0]
		check("small" in allocation.sizes_by_role.isr,side+" exposes ISR after unlock")
		request.role = "isr"
		check(orders.execute(request,seen,game.forces,0.0,context).status == "accepted",side+" starts unlocked ISR production")
		for bad: Variant in [null,"not_a_uav",5]:
			result = orders.execute({"type":"trade","action":"import","supplier":"uas","product":bad,"quantity":10},seen,game.forces,0.0,context)
			check(result.status == "rejected",side+" rejects a malformed UAS type")
		diplomacy.agreements.steel = true
		result = orders.execute({"type":"trade","action":"import","supplier":"steel","product":null,"quantity":10},seen,game.forces,0.0,context)
		check(result.status == "accepted",side+" ordinary imports ignore the unused nullable product field")
	game.queue_free()
	await process_frame
