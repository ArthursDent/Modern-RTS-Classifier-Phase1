extends RefCounted

# A development fixture built from the same catalogue constructors and scenario
# constants as the existing starts. It never installs simultaneous economies.
const Map = preload("res://shared/two_site_map.gd")
const World = preload("res://shared/world.gd")
const Forces = preload("res://campaign/forces.gd")
const Economy = preload("res://campaign/economy.gd")
const Mining = preload("res://campaign/mining.gd")
const Fuel = preload("res://campaign/fuel.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Production = preload("res://campaign/production.gd")
const Data = preload("res://campaign/production_data.gd")
const Registry = preload("res://world/site_registry.gd")
const REVISION := 1

static func error(site: String, template: String) -> String:
	if site not in ["blue_north","blue_south","red_north","red_south"]:
		return "Unknown development site: "+site
	if template not in ["normal","prepared","prepared_pair"] or (site.begins_with("red") and template == "normal"):
		return "Supported starts: normal Blue, prepared Blue or Red, or a prepared same-team pair"
	return ""

static func setup(game, site: String, template: String) -> void:
	if template == "prepared_pair":
		_setup_pair(game,site)
	else:
		_setup_site(game,site,template)

# Both same-team prepared starts at once, each built by the single-site constructor, then merged into
# one movement simulation with separate site records. `viewed` is the site shown first.
static func _setup_pair(game, viewed: String) -> void:
	var registry := Registry.new()
	var forces = null
	var oil = null
	for site: String in Registry.site_ids(viewed.get_slice("_",0)):
		_setup_site(game,site,"prepared",oil)
		oil = game.production_view.production.oil
		registry.add(site,game.economy,game.production_view.production,game.diplomacy,game.fuel)
		if forces == null:
			forces = game.forces
			continue
		forces._units.merge(game.forces._units)
		forces._enemies.merge(game.forces._enemies)
		forces._neutrals.merge(game.forces._neutrals)
		forces._next_number = maxi(forces._next_number,game.forces._next_number)
	game.forces = forces
	game.map_site_id = viewed
	game.map_template = "prepared_pair"
	registry.attach(forces)
	registry.activate(game,viewed)
	registry.refresh_buildings()
	game.registry = registry
	game.focus = World.to_metres(Map.site_anchor(viewed))
	forces.set_world_buildings(registry.buildings)

static func _setup_site(game, site: String, template: String, oil = null) -> void:
	# First take a pristine source-constructor snapshot in its native frame.
	# No terrain, fog or visual nodes have been initialized at this point.
	Map.configure(false)
	game.map_site_id = site
	game.map_template = template
	game.forces = Forces.new()
	game.forces.theatre = true
	game.economy = Economy.new()
	if template == "prepared": game.economy.income_per_minute = 0.0
	game.economy.stockpiles.fuel = Fuel.STARTING_FUEL
	game.diplomacy = Diplomacy.new()
	var red := site.begins_with("red")
	game.diplomacy.side = "red" if red else "blue"
	var production := Production.new()
	production.id_prefix = "R" if red else ""
	game.production_view.production = production
	var source_anchor := Vector2(940,290) if red else Vector2(212,333)
	var buildings: Array = []
	var products: Array = []
	game.economy.population = float(Data.SETTINGS.get("population_start",300.0))
	game.economy.working_age = float(Data.SETTINGS.get("population_working_start",150.0))
	if template == "normal":
		game.economy.gold = float(Data.SETTINGS.starting_gold)
		buildings = game.STARTING_BUILDINGS.duplicate(true)
		products = [["infantry",Vector2(196,257)],["bulldozer",Vector2(235,330)]]
	elif red:
		game.economy.gold = game.LiveCommander.RED_START_GOLD
		buildings = game.LiveCommander.RED_BUILDINGS.duplicate(true)
		buildings.append_array([["oil_well",Vector2(940,365)],["refinery",Vector2(940,395)]])
		products = game.LiveCommander.RED_FORCE.duplicate(true)
		products.append(["drone_infantry",Vector2(865,290)])
	else:
		game.economy.gold = game.LiveCommander.BLUE_START_GOLD
		buildings = game.LiveCommander.BLUE_BUILDINGS.duplicate(true)
		buildings.append_array(game.LiveCommander.BLUE_ECONOMY_BUILDINGS.duplicate(true))
		buildings.append_array([["uav_factory",Vector2(250,285)],["embassy",Vector2(275,315)],
			["oil_well",Vector2(170,330)],["refinery",Vector2(170,355)]])
		products = [["bulldozer",Vector2(235,330)]]
		products.append_array(game.LiveCommander.BLUE_FORCE.duplicate(true))
		products.append_array(game.LiveCommander.BLUE_ECONOMY_FORCE.duplicate(true))
		products.append(["drone_infantry",Vector2(285,285)])
	for spec: Array in buildings:
		var id := production.add_building(spec[0],spec[1],true)
		if red and spec[0] not in ["oil_well","refinery"]:
			production.buildings[id].rally = game.LiveCommander.RED_HOME
			production.buildings[id].rally_set = true
	for spec: Array in products:
		if red: game.forces.add_enemy_product(spec[0],spec[1])
		else: game.forces.add_product(spec[0],spec[1])
	game.diplomacy.initialize_trucks(game.forces)
	game.map_source_snapshot = {"buildings":production.buildings.duplicate(true),
		"units":(game.forces._enemies if red else game.forces._units).duplicate(true),
		"gold":game.economy.gold,"stocks":game.economy.stockpiles.duplicate(true),
		"population":game.economy.population,"working_age":game.economy.working_age,"anchor":source_anchor}
	Map.configure(true)
	var anchor: Vector2 = Map.site_anchor(site)
	var offset := anchor-source_anchor
	production.home_site_id = site
	production.side = "red" if red else "blue"
	production.id_prefix = site+"_"
	var rekeyed := {}
	for old_id: String in production.buildings:
		var building: Dictionary = production.buildings[old_id]
		building.id = site+"_"+old_id
		building.position += offset
		building.rally += offset
		building["credited_site_id"] = site
		building["home_site_id"] = site
		if red and building.kind == "refinery":
			building.position = anchor+Vector2(-208.3333333333,125.0)/World.METRES_PER_UNIT
			building.rally = Production.default_rally("refinery",building.position)
		rekeyed[building.id] = building
	production.buildings = rekeyed
	var trucks := 0
	for roster: Dictionary in [game.forces._units,game.forces._enemies,game.forces._neutrals]:
		var translated := {}
		for old_id: String in roster:
			var unit: Dictionary = roster[old_id]
			unit.id = site+"_"+old_id
			unit.position += offset
			if unit.has("home_position"): unit.home_position += offset
			unit["home_site_id"] = site
			if unit.kind == "delivery_truck":
				# Wait on the team's rear edge, level with the Center. Just inside: nothing drives off this map.
				unit.position = Vector2(Map.BOUNDS.end.x-1.0 if red else Map.BOUNDS.position.x+1.0,anchor.y+16.0*trucks)
				unit.home_position = unit.position
				trucks += 1
			translated[unit.id] = unit
		roster.clear()
		roster.merge(translated)
	game.forces.controlled_side = "red" if red else "blue"
	game.forces.home_site_id = site
	game.forces.set_drone_economy(game.economy)
	if red: game.forces.red_drone_economy = game.economy
	game.mining = Mining.new()
	production.oil = oil if oil != null else Production.OilNetwork.new()
	if template == "prepared":
		production.oil.prepare_base(production,anchor)
		_add_logistics_center(game,production,anchor)
	_add_export_hub(game,production,site)
	game.fuel = Fuel.new()
	game.focus = World.to_metres(anchor)
	game.forces.set_world_buildings(production.buildings)

# The site's fixed Export Hub (user, 2026-11-26): a finished Rail Station, track east-west, on the ground the map
# marks for it (`export_hubs`), at the middle or the nearest clear spot to it.
static func _add_export_hub(game, production: Production, site: String) -> void:
	for hub: Dictionary in Map.definition().placement.map_edit_20261126.export_hubs:
		if hub.site != site: continue
		var middle: Vector2 = (Map.point([hub.extent_m[0],hub.extent_m[1]])+Map.point([hub.extent_m[2],hub.extent_m[3]]))*0.5
		for ring in range(0,30,3):
			for step in (1 if ring == 0 else 16):
				var at := middle+Vector2.from_angle(TAU*step/16.0)*ring
				if production.placement_error("rail_station",at,null,INF,Vector2i.RIGHT) != "": continue
				var id := production.add_building("rail_station",at,true,Vector2i.RIGHT)
				production.buildings[id]["export_hub"] = true
				production.buildings[id]["workers"] = 0
				game.forces.set_world_buildings(production.buildings)
				return
		push_error("No room for the Export Hub of "+site)

# Prepared starts include a finished Logistics Center on the nearest clear ground behind the base.
static func _add_logistics_center(game, production: Production, anchor: Vector2) -> void:
	for ring in range(10,60,4):
		for step in 24:
			var at: Vector2 = anchor+Vector2.from_angle(TAU*step/24.0+PI*0.5)*ring
			var rect := Production.footprint_rect("logistics_center",at).grow(2.0)
			var crowded: bool = production.buildings.values().any(func(b): return Production.footprint_rect(b.kind,b.position).intersects(rect)) \
				or (game.forces._units.values()+game.forces._enemies.values()).any(func(u): return rect.has_point(u.position))
			if not crowded and production.placement_error("logistics_center",at) == "":
				production.add_building("logistics_center",at,true)
				game.forces.set_world_buildings(production.buildings)
				return
	push_error("No room for the starting Logistics Center")
