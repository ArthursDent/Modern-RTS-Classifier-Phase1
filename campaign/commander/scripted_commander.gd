extends RefCounted

# A simple scripted red commander (slice 1): scout the enemy base with its fastest
# formation, then attack it with the rest, and withdraw everyone once its strength
# falls below `withdraw_at`. It reads only the observation it is given.
# Personality and difficulty are recorded with every match.

const ID := "scripted-probe"
const VERSION := "0.1"

var personality := {"name":"probe","withdraw_at":0.55}
var difficulty := "normal"
var phase := "start"
var _initial_strength := 0.0

func _init(settings: Dictionary = {}) -> void:
	personality.merge(settings,true)

func describe() -> Dictionary:
	return {"id":ID,"version":VERSION,"personality":personality.duplicate(),"difficulty":difficulty}

# Returns {"orders": [...], "annotation": "..."}.
func decide(observation: Dictionary, _actions: Dictionary, context: Dictionary) -> Dictionary:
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
				phase = "scouting"
				note = "Scout the enemy base before committing."
			else:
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
