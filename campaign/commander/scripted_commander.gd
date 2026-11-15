extends RefCounted

# A scripted red commander. It reads only the observation it is given.
# Personality and difficulty are recorded with every match.
#
# Without an economy (slice 1, "probe"): scout the enemy base with the technical, then
# attack with the rest, and withdraw everyone once strength falls below `withdraw_at`.
# With an economy (slice 2, "waves"): keep `miners` Miner Vehicles working, spend the
# rest on the personality's `mix` of units, scout once, mass at home until the combat
# formations there reach `attack_at` total health, attack the enemy base, withdraw the
# wave below `withdraw_at` of its starting health, regroup and go again.

const ID := "scripted-commander"
const VERSION := "0.2"
const BUILDS_PER_DECISION := 2

var personality := {"name":"probe","withdraw_at":0.55,"miners":2,"attack_at":450.0,
	"mix":{"infantry":3,"technical":1,"bmp2":1,"anti_armor":1}}
var difficulty := "normal"
var phase := "start"
var scout := ""
var wave: Array = []
var _initial_strength := 0.0
var _wave_strength := 0.0

func _init(settings: Dictionary = {}) -> void:
	personality.merge(settings,true)

func describe() -> Dictionary:
	return {"id":ID,"version":VERSION,"personality":personality.duplicate(true),"difficulty":difficulty}

# Returns {"orders": [...], "annotation": "..."}.
func decide(observation: Dictionary, actions: Dictionary, context: Dictionary) -> Dictionary:
	if observation.own.economy.is_empty():
		return _probe(observation,context)
	return _waves(observation,actions,context)

# ---------------------------------------------------------------- slice 1

func _probe(observation: Dictionary, context: Dictionary) -> Dictionary:
	var own: Array = observation.own.units
	var strength := 0.0
	for unit: Dictionary in own:
		strength += unit.hp
	if _initial_strength <= 0.0:
		_initial_strength = strength
	var share := strength/maxf(_initial_strength,0.001)
	var scouts := own.filter(func(u): return u.kind == "technical").map(func(u): return u.id)
	var assault := own.filter(func(u): return u.kind != "technical").map(func(u): return u.id)
	var everyone := own.map(func(u): return u.id)
	var orders := []
	var note := ""
	match phase:
		"start":
			if not scouts.is_empty():
				orders.append({"type":"scout_area","units":scouts,"target":"enemy_base"})
				note = "Scout the enemy base before committing."
			phase = "scouting"
		"scouting":
			var scout_done: bool = context.events.any(func(e): return e.get("type","") == "scout_area")
			var contacts: bool = observation.reports.any(func(r): return r.type == "unit")
			if contacts or scout_done or scouts.is_empty():
				if not assault.is_empty():
					orders.append({"type":"attack_objective","units":assault,"target":"enemy_base"})
				if not scouts.is_empty():
					orders.append({"type":"withdraw","units":scouts,"target":"home"})
				phase = "attacking"
				note = "Defenders located (%d reports); attack the base and pull the scout back." % observation.reports.size()
		"attacking":
			if share < float(personality.withdraw_at) and not everyone.is_empty():
				orders.append({"type":"withdraw","units":everyone,"target":"home"})
				phase = "withdrawing"
				note = "Strength %d%% is below %d%%: withdraw." % [roundi(share*100.0),roundi(float(personality.withdraw_at)*100.0)]
	return {"orders":orders,"annotation":note}

# ---------------------------------------------------------------- slice 2

func _waves(observation: Dictionary, actions: Dictionary, context: Dictionary) -> Dictionary:
	var own: Array = observation.own.units
	var by_id := {}
	for unit: Dictionary in own:
		by_id[unit.id] = unit
	var combat := own.filter(func(u): return u.role == "combat")
	var notes := []
	var orders := _builds(observation,actions,notes)
	# Scout once with the first technical.
	if phase == "start":
		var technicals := combat.filter(func(u): return u.product == "technical")
		if not technicals.is_empty():
			scout = technicals[0].id
			orders.append({"type":"scout_area","units":[scout],"target":"enemy_base"})
			notes.append("Scout the enemy base with %s." % scout)
		phase = "massing"
	elif scout != "" and by_id.has(scout) and by_id[scout].order.get("type","") == "scout_area" \
			and (observation.reports.any(func(r): return r.type == "unit") or context.events.any(func(e): return e.get("order","") == by_id[scout].order.get("order",""))):
		orders.append({"type":"withdraw","units":[scout],"target":"home"})
		notes.append("Scout reported %d contacts: bring it home." % observation.reports.size())
	var at_home := combat.filter(func(u): return u.id != scout and u.position.distance_to(observation.home) <= 60.0 \
		and u.order.get("type","") != "attack_objective")
	var home_strength := 0.0
	for unit: Dictionary in at_home:
		home_strength += unit.hp
	wave = wave.filter(func(id): return by_id.has(id))
	var wave_strength := 0.0
	for id: String in wave:
		wave_strength += by_id[id].hp
	match phase:
		"massing":
			if home_strength >= float(personality.attack_at):
				wave = at_home.map(func(u): return u.id)
				_wave_strength = home_strength
				orders.append({"type":"attack_objective","units":wave.duplicate(),"target":"enemy_base"})
				phase = "attacking"
				notes.append("Wave of %d formations (%d HP) ready: attack the enemy base." % [wave.size(),roundi(home_strength)])
		"attacking":
			if wave.is_empty():
				phase = "massing"
				notes.append("The wave was lost: mass again.")
			elif wave_strength < float(personality.withdraw_at)*_wave_strength:
				orders.append({"type":"withdraw","units":wave.duplicate(),"target":"home"})
				phase = "regrouping"
				notes.append("Wave at %d%% of its strength: withdraw." % roundi(wave_strength/maxf(_wave_strength,0.001)*100.0))
		"regrouping":
			if wave.all(func(id): return by_id[id].order.get("status","") != "accepted"):
				wave.clear()
				phase = "massing"
				notes.append("Wave home: regroup and mass again.")
	return {"orders":orders,"annotation":" ".join(notes)}

# Keep the Miners up, then buy the personality's mix, cheapest gap first.
func _builds(observation: Dictionary, actions: Dictionary, notes: Array) -> Array:
	var legal := {}
	for entry: Dictionary in actions.orders:
		if entry.type == "build_unit":
			for item: Dictionary in entry.products:
				legal[item.product] = float(item.cost.gold)
	var gold: float = observation.own.economy.gold
	var counts := {}
	for unit: Dictionary in observation.own.units:
		counts[unit.product] = int(counts.get(unit.product,0))+1
	for building: Dictionary in observation.own.economy.buildings:
		for item: Dictionary in building.queue:
			counts[item.product] = int(counts.get(item.product,0))+1
	var orders := []
	for i in BUILDS_PER_DECISION:
		var choice := ""
		if int(counts.get("miner",0)) < int(personality.miners) and legal.has("miner"):
			choice = "miner"
		else:
			var best := INF
			var mix: Dictionary = personality.mix
			for product: String in mix:
				var share := float(counts.get(product,0))/maxf(float(mix[product]),0.001)
				if legal.has(product) and share < best:
					best = share
					choice = product
		if choice == "" or legal[choice] > gold:
			break
		orders.append({"type":"build_unit","product":choice})
		gold -= legal[choice]
		counts[choice] = int(counts.get(choice,0))+1
	if not orders.is_empty():
		notes.append("Build %s." % ", ".join(orders.map(func(o): return o.product)))
	return orders
