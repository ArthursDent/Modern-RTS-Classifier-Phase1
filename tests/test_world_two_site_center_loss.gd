extends "res://tests/test_world_two_site_pair.gd"

# Approved rule (two-site-theatre.md): a site that loses its Center keeps its economy and stock, and trade
# deliveries use its saved anchor until a replacement completes. The other site is unaffected.

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for faction: String in ["blue","red"]:
		await open(faction+"_north","prepared_pair")
		game.auto_haul = false # Trade, Fuel and Center checks count exact stock; hauling is covered by test_logistics_center.
		var north := faction+"_north"
		var south := faction+"_south"
		var N: Dictionary = records()[north]
		var S: Dictionary = records()[south]
		var center: Dictionary = building(north,"construction_center")
		check(center.position.distance_to(Map.site_anchor(north)) < 1.0,faction+" the north Center stands on its saved anchor")
		game.forces._strike_damage(center,float(center.hp)+1.0) # The ordinary kill path, for either side.
		await step(1)
		check(not N.production.buildings.has(center.id) and not game.forces._enemies.has(center.id),faction+" north Center destroyed and not re-added")
		for record: Dictionary in [N,S]:
			record.economy.gold = 1000.0
			record.economy.stockpiles.steel = 20
			record.economy.stockpiles.semiconductor_chips = 0
		check(N.diplomacy.negotiate("semiconductor_chips",N.economy) == "" and N.diplomacy.negotiate_export("steel",N.economy) == "",faction+" agreements")
		for record: Dictionary in [N,S]:
			check(record.diplomacy.order_import("semiconductor_chips",10,record.economy,game.forces) == "",faction+" import ordered")
			check(record.diplomacy.order_export("steel",10,record.economy,game.forces) == "",faction+" export ordered")
		var gold := {north:N.economy.gold,south:S.economy.gold}
		await step(5)
		var sent: Array = N.diplomacy.orders.filter(func(o): return o.truck != "")
		check(sent.size() == 2,faction+" north trucks are dispatched without a Center: "+str(N.diplomacy.orders))
		await step(240)
		for site: String in [north,south]:
			var record: Dictionary = records()[site]
			check(record.diplomacy.orders.is_empty(),site+" orders finished: "+str(record.diplomacy.orders))
			check(record.economy.stockpiles.semiconductor_chips == 10 and record.economy.stockpiles.steel == 10,site+" goods moved")
			check(record.economy.gold-gold[site] >= 10*record.diplomacy.export_price("steel"),site+" export paid")
		game.free()
		current_scene = null
		await process_frame
	Map.configure(false)
	if failures == 0: print("PASS: a site without its Center still imports and exports through its saved anchor")
	quit(0 if failures == 0 else 1)
