extends "res://campaign/commander/match.gd"

# Reuse the recorded decision/validation interface, never Match's economy loop.
const Map = preload("res://shared/two_site_map.gd")
var review_game

func _init(game, red, blue, id: String, seconds: float, collection: Dictionary = {}) -> void:
	super({"scenario":"probe","provider":red,"record":false,"seed":2711})
	review_game = game
	forces = game.forces
	production = game.review_sites.blue_south.production
	blue_economy = game.review_sites.blue_south.economy
	blue_diplomacy = game.review_sites.blue_south.diplomacy
	red_production = game.review_sites.red_south.production
	red_economy = game.review_sites.red_south.economy
	red_diplomacy = game.review_sites.red_south.diplomacy
	mining = game.mining
	scenario = "economy"
	condition = "two-site-review"
	match_id = id
	provider = red
	blue_provider = blue
	if "match_id" in provider: provider.match_id = id+"/red"
	if "match_id" in blue_provider: blue_provider.match_id = id+"/blue"
	blue_knowledge.side = "blue"
	blue_orders.faction = "blue"
	capture_spatial = true
	fixed_interval = true
	win_rule = "construction_center"
	time_limit_ticks = roundi(seconds*TICKS_PER_SECOND)
	_red_ids = _red_units().keys()
	_blue_ids = _red_units("blue").keys()
	_start_counts = {"red":_red_ids.size(),"blue":_blue_ids.size(),"red_hp":_hp(_red_units()),"blue_hp":_hp(_red_units("blue"))}
	recorder = Recorder.new()
	var data := manifest({})
	data.merge({"map":"two-site updated map","map_revision":Map.REVISION,"mode":"world-review-pilot",
		"balance":"loaded workbook","collection":collection,"pilot":true,
		"sites":["blue_south","red_south"],"grants":"one Commander, one packed 105 mm battery, three Small ISR each",
		"timing":"normal world fixed ticks, paused for synchronous provider replies"},true)
	assert(recorder.open(id,data))

func observation(side := "red", faction_knowledge = null, faction_orders = null) -> Dictionary:
	var seen := super.observation(side,faction_knowledge,faction_orders)
	seen.home = Map.site_anchor(side+"_south")
	seen.objectives = [{"id":"enemy_base","kind":"base","position":Map.site_anchor(("blue" if side == "red" else "red")+"_south")}]
	return seen

func _red_sites(_side := "red") -> Array:
	return [] # No authored defensive-work sites in this first integration fixture.

func _structure_site(kind: String, side := "red") -> Dictionary:
	var producer = red_production if side == "red" else production
	var home: Vector2 = Map.site_anchor(side+"_south")
	var resource: String = Data.BUILDINGS[kind].get("deposit","")
	if resource != "":
		for deposit: Dictionary in mining.deposits:
			if deposit.get("resource","gold") == resource and deposit.owner == "" and deposit.position.distance_to(home) < 300.0:
				return {"position":deposit.position} if producer.placement_error(kind,deposit.position,mining) == "" else {}
		return {}
	for ring in range(20,150,8):
		for step in 16:
			var at := home+Vector2.from_angle(TAU*step/16.0)*ring
			if producer.placement_error(kind,at,mining) == "": return {"position":at}
	return {}

func advance_review() -> void:
	for side: String in ["blue","red"]:
		var bank = production if side == "blue" else red_production
		bank.commander_check = func(): return (forces._enemies if side == "red" else forces._units).values().any(func(u): return u.get("commander_officer",false) and u.get("home_site_id","") == side+"_south")
	_red_turn()
	_blue_turn()

func finish_review() -> void:
	if recorder != null:
		_outcome(true)
		recorder.close()

func review_end() -> bool:
	var blue_cc: bool = production.buildings.values().any(func(b): return b.kind == "construction_center" and b.hp > 0)
	var red_cc: bool = red_production.buildings.values().any(func(b): return b.kind == "construction_center" and b.hp > 0)
	if not blue_cc: result = "red_won"
	elif not red_cc: result = "blue_won"
	elif tick >= time_limit_ticks: result = "timeout"
	return result != ""
