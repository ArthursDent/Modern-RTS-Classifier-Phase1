extends SceneTree

const Map = preload("res://shared/two_site_map.gd")
const Mining = preload("res://campaign/mining.gd")
const Production = preload("res://campaign/production.gd")
const Balance = preload("res://campaign/balance.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	Map.configure(true)
	var mining := Mining.new()
	check(mining.deposits.size() == 42,"24 copied starting minerals plus 18 neutral minerals")
	check(Mining.rare_earth_cells().size() == 14,"Explicit fourteen mountain-edge candidates")
	var ids := {}
	for deposit: Dictionary in mining.deposits:
		check(not ids.has(deposit.id),"Unique deposit "+deposit.id)
		ids[deposit.id] = true
	for site: String in ["blue_north","blue_south","red_north","red_south"]:
		var resources: Array = mining.deposits.filter(func(d): return d.home_site_id == site)
		check(resources.size() == 6,"Six minerals at "+site)
		check(resources.filter(func(d): return d.resource == "iron").size() == 1,"One Iron at "+site)
		for deposit: Dictionary in resources:
			if deposit.resource != "rare_earth": check(Map.terrain_at(deposit.position) in ["Open","Hills"],"Base mineral left buildable "+deposit.id)
		check(resources.filter(func(d): return d.resource == "gold").size() == 3,"Three Gold at "+site)
		var production := Production.new()
		production.home_site_id = site
		production.side = site.get_slice("_",0)
		var cluster: Array = production.oil.reservoirs.filter(func(r): return r.home_site_id == site)
		check(cluster.size() == 6 and production.oil.reservoirs.size() == 30,"Six base reservoirs and six neutrals")
		for reservoir: Dictionary in cluster:
			check(Map.terrain_at(reservoir.position) in ["Open","Hills"],"Base well left buildable "+reservoir.id)
		var well := production.add_building("oil_well",Map.site_anchor(site),true)
		var refinery := production.add_building("refinery",Map.site_anchor(site)+Vector2(0,35),true)
		production.oil.prepare_base(production,Map.site_anchor(site))
		check(production.oil.connected(production,well) and production.oil.connected(production,refinery),"Prepared local oil connected "+site)
		check(production.oil.site_at(production.buildings[well].position).home_site_id == site,"Prepared well uses own site")
		var restored := Production.new()
		restored.import_state(production.export_state())
		check(restored.export_state() == production.export_state(),"Complete production/oil state round trip")
	var state := mining.export_state()
	mining.deposits[0].owner = "red"
	mining.import_state(state)
	check(mining.export_state() == state,"Complete mineral definition/state round trip")
	Map.configure(false)
	check(Mining.new().deposits.size() == 17,"Disabled scenario preserves legacy mineral count")
	if failures == 0: print("PASS: explicit scenario resource identity, inventories, local prepared oil and complete state")
	quit(0 if failures == 0 else 1)
