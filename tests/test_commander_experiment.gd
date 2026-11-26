extends SceneTree

# Matched experiment conditions (experiments/model-variance/plan.json): both sides start identically in each condition,
# blue can be commanded by a provider with the same order catalogue and cadence as red (including construction),
# decisions come only every 10 s of game time, and destroying a Construction Center ends the match.
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func side_summary(m, side: String) -> Dictionary:
	var producer = m.red_production if side == "red" else m.production
	var kinds: Array = producer.buildings.values().map(func(b): return b.kind)
	kinds.sort()
	var products := {}
	for unit: Dictionary in m._red_units(side).values():
		if unit.kind == "delivery_truck":
			continue
		products[unit.get("variant","")] = int(products.get(unit.get("variant",""),0))+1
	var bank = m.red_economy if side == "red" else m.blue_economy
	var gold_deposits: int = m.mining.deposits.filter(func(d): return d.get("resource","gold") == "gold" and d.owner == side).size()
	return {"buildings":kinds,"units":products,"gold":bank.gold,"income":bank.income_per_minute,"population":bank.population,"gold_deposits":gold_deposits}

func make(condition: String, seconds: float):
	return Match.new({"scenario":"economy","seed":101,"record":false,"time_limit":seconds,"condition":condition,
		"fixed_interval":true,"win":"construction_center","provider":Scripted.new({"name":"balanced"}),
		"blue_provider":Scripted.new({"name":"balanced"})})

func _run() -> void:
	var expected := {
		"current":{"buildings":["construction_center"],"units":{"infantry":1,"bulldozer":1},"gold":500.0},
		"accelerated":{"buildings":["barracks","construction_center","gold_mine","vehicle_factory"],
			"units":{"miner":1,"bulldozer":2,"technical":2,"infantry":2},"gold":1000.0},
		"advanced":{"buildings":["barracks","chip_factory","construction_center","gold_mine","oil_well","rare_earth_mine","refinery","uav_factory"],
			"units":{"miner":2,"bulldozer":2,"drone_infantry":4,"infantry":4,"technical":2,"engineer_technical":2},"gold":2000.0},
	}
	for condition: String in expected:
		var m = make(condition,60.0)
		var blue := side_summary(m,"blue")
		var red := side_summary(m,"red")
		check(blue == red,"%s: both sides start identically\n  blue %s\n  red  %s" % [condition,blue,red])
		check(blue.buildings == expected[condition].buildings,"%s buildings %s" % [condition,blue.buildings])
		check(blue.units == expected[condition].units,"%s units %s" % [condition,blue.units])
		check(blue.gold == expected[condition].gold,"%s gold %s" % [condition,blue.gold])
		check(blue.gold_deposits == 3,"%s: each side owns three gold deposits (%d)" % [condition,blue.gold_deposits])
		var seen: Dictionary = m.observation("blue",m.blue_knowledge,m.blue_orders)
		check(not seen.own.economy.structures.is_empty() and m.Orders.available(seen).orders.any(func(o): return o.type == "build_structure"),
			"%s: blue is offered build_structure like red" % condition)
		if condition == "advanced":
			check(m.production.oil.components(m.production).any(func(g): return not g.wells.is_empty() and not g.refineries.is_empty())
				and m.red_production.oil.components(m.red_production).any(func(g): return not g.wells.is_empty() and not g.refineries.is_empty()),
				"advanced: each side's Oil Well is piped to its Refinery")
			check(m.mining.deposits.filter(func(d): return d.get("resource","") == "rare_earth" and d.owner == "blue").size() == 1
				and m.mining.deposits.filter(func(d): return d.get("resource","") == "rare_earth" and d.owner == "red").size() == 1,
				"advanced: each Rare Earth Mine claims one deposit")

	# Current start, three minutes (at today's building costs a base war can end it before five): both scripted commanders build a base from the bare Construction Center, at the same cadence.
	var m = make("current",180.0)
	var result: Dictionary = m.run()
	check(result.result == "timeout","Three quiet minutes end in a timeout (%s)" % result.result)
	check(m.decision == 19 and m.blue_decision == 19,"Fixed 10 s cadence for both sides: red %d, blue %d decisions" % [m.decision,m.blue_decision])
	for side: String in ["blue","red"]:
		var kinds: Array = side_summary(m,side).buildings
		check(kinds.has("barracks") and kinds.has("gold_mine"),"%s's Bulldozer built a Barracks and Gold Mine from the bare start: %s" % [side,kinds])

	# Destroying a Construction Center ends the match for that side.
	var w = make("accelerated",600.0)
	for id: String in w.production.buildings.keys():
		if w.production.buildings[id].kind == "construction_center":
			w.production.buildings.erase(id)
	w._check_end()
	check(w.result == "red_won","Blue's Construction Center gone: red wins (%s)" % w.result)
	if failures == 0: print("PASS: matched conditions identical on both sides, blue provider with construction, fixed 10 s cadence, scripted base building from a bare start, Construction Center win rule")
	quit(1 if failures else 0)
