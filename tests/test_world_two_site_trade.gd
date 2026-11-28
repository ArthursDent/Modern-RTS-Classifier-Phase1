extends "res://tests/test_world_two_site_pair.gd"

# Each site's trucks wait on its team's rear edge level with its Center; imports arrive and exports
# pay there, through the main scene, with exact mid-route save replay.

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for faction: String in ["blue","red"]:
		await open(faction+"_north","prepared_pair")
		game.auto_haul = false # Trade, Fuel and Center checks count exact stock; hauling is covered by test_logistics_center.
		var old_edge: float = Map.point([4415.0 if faction == "red" else -1585.0,0.0]).x # The rear edge before the hub strips (two_site_start TRADE_EDGE_M).
		var edge: float = old_edge-1.0 if faction == "red" else old_edge+1.0
		for site: String in records():
			var record: Dictionary = records()[site]
			var trucks: Dictionary = record.diplomacy.trucks(game.forces)
			check(trucks.size() == 4,site+" has four trucks")
			for truck: Dictionary in trucks.values():
				check(truck.position.x == edge and truck.home_position == truck.position and World.passable(truck.position,"technical"),site+" truck waits on passable rear-edge ground")
				check(absf(truck.position.y-Map.site_anchor(site).y) <= 48.0,site+" truck is level with its Center")
			record.economy.gold = 1000.0
			record.economy.stockpiles.steel = 20
			record.economy.stockpiles.semiconductor_chips = 0
			# Agreements are team-wide: the first site pays once, the second already has them.
			var first: bool = site == records().keys()[0]
			var expected_error := "" if first else "Already negotiated"
			check(record.diplomacy.negotiate_export("steel",record.economy) == expected_error,site+" export agreement")
			check(record.diplomacy.negotiate("semiconductor_chips",record.economy) == expected_error,site+" chip supplier")
			check(is_equal_approx(record.economy.gold,1000.0-(record.diplomacy.export_fee()+100.0 if first else 0.0)),site+" pays agreement fees only once per team")
			if first:
				check(record.diplomacy.hire_advisors(record.economy) == "",site+" trains advisors")
			else:
				check(record.diplomacy.advisor_level == 1 and record.diplomacy.export_agreements.steel and record.diplomacy.agreements.semiconductor_chips,site+" shares the team's agreements and advisors")
			check(record.diplomacy.order_export("steel",10,record.economy,game.forces) == "",site+" export ordered")
			check(record.diplomacy.order_import("semiconductor_chips",10,record.economy,game.forces) == "",site+" import ordered")
		await step(5)
		check(game.save_game("user://two_site_trade.dat"),faction+" mid-route save")
		await step(5)
		var expected := state()
		check(game.load_game("user://two_site_trade.dat"),faction+" mid-route load")
		await step(5)
		check(state() == expected,faction+" exact mid-route replay")
		var loaded: Array = records().values()
		check(is_same(loaded[0].diplomacy.team,loaded[1].diplomacy.team) and loaded[0].diplomacy.team.advisor_level == 1,faction+" loaded sites still share one team record")
		loaded[0].diplomacy.agreements["fuel"] = true
		check(loaded[1].diplomacy.agreements.get("fuel",false),faction+" a loaded site's new agreement reaches the other site")
		loaded[0].diplomacy.agreements.erase("fuel")
		var gold := {}
		for site: String in records(): gold[site] = records()[site].economy.gold
		await step(240)
		for site: String in records():
			var record: Dictionary = records()[site]
			check(record.diplomacy.orders.is_empty(),site+" both orders finished: "+str(record.diplomacy.orders))
			check(record.economy.stockpiles.steel == 10 and record.economy.stockpiles.semiconductor_chips == 10,site+" goods moved")
			check(record.economy.gold-gold[site] >= 10*record.diplomacy.export_price("steel"),site+" export paid")
			for truck: Dictionary in record.diplomacy.trucks(game.forces).values():
				check(truck.delivery_state == "idle" and truck.position.distance_to(truck.home_position) < 1.0,site+" truck was paid only back at its rear-edge home")
		game.free()
		current_scene = null
		await process_frame
	# Single-site development starts use the same rear-edge staging.
	for start: Array in [["blue_south","normal"],["blue_north","prepared"],["red_south","prepared"]]:
		await open(start[0],start[1])
		game.auto_haul = false # Trade, Fuel and Center checks count exact stock; hauling is covered by test_logistics_center.
		var d = game.diplomacy
		var e = game.economy
		var red: bool = start[0].begins_with("red")
		var edge: float = Map.point([4415.0 if red else -1585.0,0.0]).x+(-1.0 if red else 1.0) # The old rear edge.
		check(d.trucks(game.forces).values().all(func(t): return t.position.x == edge),str(start)+" trucks on the rear edge")
		e.gold = 1000.0
		e.stockpiles.steel = 20
		check(d.negotiate_export("steel",e) == "" and d.order_export("steel",10,e,game.forces) == "",str(start)+" export ordered")
		var before: float = e.gold
		await step(240)
		check(d.orders.is_empty() and e.stockpiles.steel == 10 and e.gold-before >= 10*d.export_price("steel"),str(start)+" export paid")
		game.free()
		current_scene = null
		await process_frame
	Map.configure(false)
	if failures == 0: print("PASS: two-site trade trucks use the rear edge; imports arrive and exports pay")
	quit(0 if failures == 0 else 1)
