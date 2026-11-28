extends "res://campaign/commander/live_commander.gd"

# Project 1 slice 3b (planning/three-projects.md; user 2026-11-28): the scripted commander's personalities, ported to
# the fronts start. Red's rear hub (the slice 3a enemy structures) is its production and economy, which mirrors Blue's
# shared one: the same starting gold and stock, base income, and the flat outpost income for each outpost Red holds.
# Its objectives are the outposts Blue holds, whose positions Red knows without sight (user); everything else it learns
# through its own sight. Its home is a staging point just behind the Red-held outpost nearest the current target, and
# the hub's factories rally there, so new units go forward. The world's outpost rules decide the game (fronts_result).
const Map = preload("res://shared/two_site_map.gd")
const OutpostCapture = preload("res://campaign/outpost_capture.gd")
const OilNetwork = preload("res://campaign/oil_network.gd")
const MapStart = preload("res://world/two_site_start.gd")
const STAGING_BACK := 30.0 # Map units behind a Red outpost's take zone, away from the target.
const ORDER := ["blue_north","blue_south","red_north","red_south"] # Tie order for targets.
# Fronts tuning over the old personalities (my reading of "skirmish according to the personality"): all but turtle
# push the staging outpost's starting army (about 1000 HP of infantry and Technicals) after a minute; turtle keeps its
# armies at their outposts and pushes only late (attack_at 1400 HP, push_after 420 s). The old map's named works sites
# do not exist here, so no works or garrisons yet. Air (slice 3c, user 2026-11-28: an iron deposit at each hub) is the
# old air commander: its Bulldozer builds Iron Mine, Steel Mill and Helo Factory at the hub (the hub has its Oil Well
# and Refinery), and Apaches and a Chinook join a balanced infantry-and-Technical force.
const FRONTS := {
	"balanced": {"name":"balanced","push_after":60.0,"works":[],"garrison":[],"expand":""},
	"infantry_technical": {"name":"infantry_technical","builds":3,"miners":2,"attack_at":600.0,"push_after":60.0,"withdraw_at":0.4,
		"mix":{"infantry":3,"technical":2}},
	"armor": {"name":"armor","focus":"armor","builds":3,"miners":2,"attack_at":800.0,"push_after":60.0,"withdraw_at":0.5},
	"air": {"name":"air","air":true,"builds":3,"miners":2,"attack_at":600.0,"push_after":60.0,"withdraw_at":0.5,
		"mix":{"infantry":3,"technical":1}},
	"turtle": {"name":"turtle","works":[],"garrison":[]},
}

var game
var fronts_name := ""

static func names() -> Array:
	return FRONTS.keys()

static func provider_for(personality: String):
	return Scripted.new(FRONTS[personality].duplicate(true))

# config: {"world", "fronts_name", "loading"}; a load restores the rest through restore_live.
func _init(config: Dictionary) -> void:
	fronts_name = str(config.get("fronts_name","balanced"))
	var settings := {"scenario":"fronts","record":false,"time_limit":float(config.get("time_limit",86400.0)),
		"provider":config.get("provider",provider_for(fronts_name)),"match_id":"fronts"}
	super(config.merged(settings,true))
	game = config.world
	red_production.side = "red"
	red_production.home_site_id = "red_hub"
	red_production.id_prefix = "E_red_hub_R"
	red_production.oil = game.production_view.production.oil # The map's one pipe network; Red's pipes never meet Blue's.
	red_diplomacy.side = "red"
	red_diplomacy.home_site_id = "red_hub"
	forces.red_drone_economy = red_economy
	forces.set_world_buildings(game.registry.buildings) # match.gd pointed it at the viewed site only.
	if config.get("loading",false):
		return
	for unit: Dictionary in forces._enemies.values():
		if unit.get("structure",false) and unit.get("home_site_id","") == "red_hub":
			red_production.buildings[unit.id] = unit # The same dictionaries: damage and production agree.
	red_production._next_number = forces._next_number
	var bank = game.economy # Blue's shared economy at the start.
	red_economy.gold = bank.gold
	red_economy.income_per_minute = bank.income_per_minute
	red_economy._epoch_remaining = bank._epoch_remaining
	red_economy.stockpiles = bank.stockpiles.duplicate(true)
	red_economy.population = bank.population
	red_economy.working_age = bank.working_age
	_pipe_hub()
	# Trade trucks wait on Red's rear map edge level with its hub, as Blue's do (two_site_start._make_outposts).
	for index in Diplomacy.TRUCK_COUNT:
		var id := "red_hub_RTRK-%02d" % (index+1)
		if forces.add_enemy_truck(id,MapStart._hub_truck_home("red",index),Diplomacy.TRUCK_HEALTH):
			forces._enemies[id].home_site_id = "red_hub"
	_set_rallies()
	_red_ids = _red_units().keys()
	_start_counts = {"red":_red_ids.size(),"blue":forces._units.size(),"red_hp":_hp(_red_units()),"blue_hp":_hp(forces._units)}

# Red's hub Oil Well on its own reservoir, piped to its Refinery, as Blue's hub is (two_site_start._add_rear_hub).
func _pipe_hub() -> void:
	var well: Dictionary = {}
	for building: Dictionary in red_production.buildings.values():
		if building.kind == "oil_well": well = building
	if well.is_empty(): return
	if not red_production.oil.reservoirs.any(func(r): return r.get("home_site_id","") == "red_hub"):
		red_production.oil.reservoirs.append({"id":"red_hub:OIL","source_id":"HUB-OIL","home_site_id":"red_hub","credited_site_id":"red_hub",
			"position":well.position,"known":true})
	red_production.oil.prepare_base(red_production,Map.hub_anchor("red"))

func outposts() -> Dictionary:
	return game.registry.outposts if game.registry != null else {}

# Outposts Blue holds (a lost Red one included), the current target first: nearest a Red-held outpost, ties in ORDER.
func targets() -> Array:
	var all := outposts()
	var held := ORDER.filter(func(s): return all.has(s) and all[s].owner == "red")
	var out := ORDER.filter(func(s): return all.has(s) and all[s].owner != "red")
	var reach := func(site: String) -> float:
		var best := INF
		for own: String in held: best = minf(best,all[own].position.distance_to(all[site].position))
		return best if not held.is_empty() else all[site].position.distance_to(Map.hub_anchor("red"))
	out.sort_custom(func(a,b): return reach.call(a) < reach.call(b) or (is_equal_approx(reach.call(a),reach.call(b)) and ORDER.find(a) < ORDER.find(b)))
	return out

# Just behind the Red-held outpost nearest the current target; the hub when Red holds none.
func staging() -> Vector2:
	var all := outposts()
	var list := targets()
	var hub := Map.hub_anchor("red")
	var held := ORDER.filter(func(s): return all.has(s) and all[s].owner == "red")
	if held.is_empty(): return hub
	var aim: Vector2 = all[list[0]].position if not list.is_empty() else hub
	held.sort_custom(func(a,b): return all[a].position.distance_to(aim) < all[b].position.distance_to(aim))
	var zone: Vector2 = all[held[0]].position
	return _open_ground(zone+aim.direction_to(zone)*STAGING_BACK)

func observation(side := "red", faction_knowledge = null, faction_orders = null) -> Dictionary:
	var view := super(side,faction_knowledge,faction_orders)
	if side != "red": return view
	var all := outposts()
	view.objectives = targets().map(func(s): return {"id":"outpost:"+s,"kind":"outpost","position":all[s].position})
	view.home = staging()
	return view

func _set_rallies() -> void:
	var point := staging()
	for building: Dictionary in red_production.buildings.values():
		building.rally = point
		building.rally_set = true

func _decide(trigger: String) -> void:
	if targets().is_empty(): return # Red holds every outpost: the world has ended the game.
	_set_rallies()
	super(trigger)

func _step_economy(delta: float) -> void:
	super(delta)
	red_economy.step_outposts(delta,OutpostCapture.held(outposts(),"red"),red_production)

func _end_result() -> String:
	return "" # The world's outpost rule (fronts_result) ends the fronts game.

# Bulldozer sites: a free deposit near the hub for a mine, otherwise open ground behind the hub.
func _structure_site(kind: String, side := "red") -> Dictionary:
	if side != "red": return super(kind,side)
	var hub := Map.hub_anchor("red")
	var resource: String = Data.BUILDINGS[kind].get("deposit","")
	if resource != "":
		var best := {}
		for deposit: Dictionary in mining.deposits:
			if deposit.get("resource","gold") == resource and deposit.owner == "" and deposit.position.distance_to(hub) < 300.0 \
					and (best.is_empty() or deposit.position.distance_to(hub) < best.position.distance_to(hub)):
				best = deposit
		return {} if best.is_empty() else {"position":best.position}
	if kind == "oil_well": return {}
	return {"position":_open_near(red_production,hub+Vector2(60,0))}

func export_live() -> Dictionary:
	var data := super()
	data["fronts"] = fronts_name
	data.red_production.erase("oil") # The world saves the shared pipe network.
	return data

func restore_live(data: Dictionary) -> void:
	var shared = red_production.oil
	red_production.oil = OilNetwork.new() # A scratch network takes the import; Red keeps the map's.
	data = data.duplicate(true)
	data.red_production["oil"] = red_production.oil.export_state()
	super(data)
	red_production.oil = shared
	fronts_name = str(data.get("fronts",fronts_name))
