extends SceneTree

const Supplier = preload("res://campaign/supplier.gd")
const Economy = preload("res://campaign/economy.gd")
const Route = preload("res://shared/trade_route.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		printerr(message)
		failures += 1

func _initialize() -> void:
	for country: String in Supplier.COUNTRIES:
		var envoy := Supplier.new()
		var treasury := Economy.new()
		check(not envoy.sign_offer("spot", treasury, "unknown") and treasury.gold == 300,"Reject unknown counterpart")
		check(envoy.sign_offer("spot", treasury, country) and envoy.country == country,"Sign with " + country)
		check(not envoy.sign_offer("partner", treasury, "greece") and treasury.gold == 280,"Exclusive supplier")
		check(treasury.import_vehicle(envoy) and treasury.orders[0].supplier_country == country,"Order retains source")
	for key: String in Supplier.OFFERS:
		var terms: Dictionary = Supplier.OFFERS[key]
		var supplier := Supplier.new()
		var economy := Economy.new()
		economy.gold = terms.fee + 2 * terms.price
		check(not economy.import_vehicle(supplier),"Access required")
		check(supplier.sign_offer(key,economy),"Ratify offer")
		check(not supplier.sign_offer(key,economy),"Reject duplicate fee")
		check(economy.import_vehicle(supplier) and economy.import_vehicle(supplier),"Concurrent paid orders")
		check(economy.gold == 0 and not economy.import_vehicle(supplier),"Charge exact price")
		check(economy.advance_imports(4,false) == 0,"Travel before raid")
		economy.advance_imports(60,true)
		check(economy.orders[0].remaining == terms.transit - 4,"Cargo holds position")
		economy.advance_imports(terms.transit-4,false)
		check(economy.orders[0].stage == "Crew training","Dock at workshop")
		check(economy.advance_imports(8,true) == 2 and economy.orders.is_empty(),"Independent crews complete under blockade")
	check(Route.at_fraction(0) == Route.DEPOT and Route.at_fraction(1).is_equal_approx(Route.WORKSHOP),"Route endpoints")
	if not failures:
		print("PASS: supplier terms, parallel orders, trade route and crew readiness")
	quit(1 if failures else 0)
