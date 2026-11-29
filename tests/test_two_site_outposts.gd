extends SceneTree

# Project 1 slice 2b (planning/three-projects.md): in the fronts start each forward site is an outpost, not a base:
# a 50 m trench across the front with a bunker at each end, and a Logistics Center. Only defensive works can be
# built there. Trade moves to the rear hub: its trucks wait on the map's true rear edge level with the hub.
const Map = preload("res://shared/two_site_map.gd")
const World = preload("res://shared/world.gd")
const Field = preload("res://campaign/battlefield.gd")
const Save = preload("res://world/world_save.gd")
const FRONT_ARMY := ["engineer","engineer_technical","infantry","infantry","technical","technical"]
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func near(site: String, cell: Vector2i) -> bool:
	return Field.key_center(cell).distance_to(Map.site_anchor(site))*World.METRES_PER_UNIT < 400.0

func outpost_checks(label: String) -> void:
	var field = game.forces.field
	for site: String in ["blue_north","blue_south"]:
		var production = game.registry.records[site].production
		var kinds: Array = production.buildings.values().map(func(b): return b.kind)
		check(kinds == ["logistics_center"],label+" "+site+": the outpost's only building is a Logistics Center: %s" % [kinds])
		check(production.buildings.values().all(func(b): return production.operational(b.id)),label+" "+site+": its Logistics Center is finished")
		var trench: Array = field.structures.keys().filter(func(c): return field.structures[c] == "trench" and near(site,c))
		var bunkers: Array = field.structures.keys().filter(func(c): return field.structures[c] == "bunker" and near(site,c))
		check(trench.size() == 10,label+" "+site+": a 50 m trench, ten 5 m pieces (%d)" % trench.size())
		check(bunkers.size() == 2,label+" "+site+": two bunkers (%d)" % bunkers.size())
		if trench.size() != 10 or bunkers.size() != 2: continue
		var ys: Array = trench.map(func(c): return c.y)
		check(trench.all(func(c): return c.x == trench[0].x) and ys.max()-ys.min() == 9,label+" "+site+": the trench is one straight north-south line")
		var ends := [Field.key_center(Vector2i(trench[0].x,ys.min())),Field.key_center(Vector2i(trench[0].x,ys.max()))]
		var placed: Array = bunkers.map(func(c): return field.structure_position(c))
		for end: Vector2 in ends:
			check(placed.any(func(p): return p.distance_to(end)*World.METRES_PER_UNIT < 15.0),label+" "+site+": a bunker at each end of the trench")
		var army: Array = game.forces._units.values().filter(func(u): return u.get("home_site_id","") == site and u.get("variant","") != "cargo_truck").map(func(u): return u.get("variant",u.kind))
		army.sort()
		check(army == FRONT_ARMY,label+" "+site+": only the starting army is at the outpost: %s" % [army])
		check(game.forces._neutrals.values().all(func(t): return t.get("home_site_id","") != site),label+" "+site+": no trade trucks at the outpost")
		check(production.oil.pipes.keys().all(func(c): return production.oil.centre(c).distance_to(Map.site_anchor(site))*World.METRES_PER_UNIT > 400.0),label+" "+site+": the old base's pipeline is gone")
	var trucks: Dictionary = game.registry.records.blue_hub.diplomacy.trucks(game.forces)
	check(trucks.size() == 4,label+": the hub has the four trade trucks (%d)" % trucks.size())
	# Since 2026-11-28 they wait beside the Export Hub, which stands on the rear edge.
	for truck: Dictionary in trucks.values():
		check(truck.position.x - Map.BOUNDS.position.x < 20.0 and truck.home_position == truck.position and World.passable(truck.position,"technical"),label+": hub truck waits on the map's rear edge")
		check(absf(truck.position.y-Map.hub_anchor("blue").y)*World.METRES_PER_UNIT < 400.0,label+": hub truck is level with the hub")

func building_rules(label: String) -> void:
	var forward = game.registry.records.blue_north.production
	var hub = game.registry.records.blue_hub.production
	var at: Vector2 = Map.site_anchor("blue_north")+Vector2(-30,30)
	check("defensive works" in forward.placement_error("barracks",at),label+": no ordinary building at an outpost: "+forward.placement_error("barracks",at))
	check("defensive works" in forward.placement_error("logistics_center",at),label+": not even a second Logistics Center")
	check("defensive works" not in hub.placement_error("barracks",Map.hub_anchor("blue")+Vector2(0,40)),label+": the hub still builds")
	check(game.forces.work_error("wall",at+Vector2(0,10)) == "",label+": defensive works can still go at an outpost: "+game.forces.work_error("wall",at+Vector2(0,10)))

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.auto_haul = false
	outpost_checks("Start")
	building_rules("Start")
	# Trade is run from the hub; an outpost has no trucks to send.
	var front = game.registry.records.blue_north.diplomacy
	var hub = game.registry.records.blue_hub.diplomacy
	var economy = game.economy
	economy.gold = 1000.0
	economy.stockpiles.steel = 20
	check(hub.negotiate_export("steel",economy) == "","Export agreement at the hub")
	check(front.order_export("steel",10,economy,game.forces) == "No delivery trucks available","An outpost cannot send trade: "+front.order_export("steel",10,economy,game.forces))
	check(hub.order_export("steel",10,economy,game.forces) == "","The hub orders an export")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "","A fronts game with outposts restores")
	outpost_checks("Restored")
	building_rules("Restored")
	hub = game.registry.records.blue_hub.diplomacy
	economy = game.economy
	var before: float = economy.gold
	for i in 6000:
		game._physics_process(0.05)
		if hub.orders.is_empty(): break
	check(hub.orders.is_empty() and economy.stockpiles.steel == 10,"The hub's export finished: %s" % [hub.orders])
	check(economy.gold-before >= 10*hub.export_price("steel")-0.01,"The hub's export paid (%.1f)" % (economy.gold-before))
	game.free()
	current_scene = null
	await process_frame
	if failures == 0:
		print("PASS: forward outposts (trench, two bunkers, Logistics Center), defensive works only, trade at the hub")
	quit(1 if failures > 0 else 0)
