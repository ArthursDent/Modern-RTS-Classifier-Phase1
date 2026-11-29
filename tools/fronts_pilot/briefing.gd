extends RefCounted

# The fronts map briefing for a model commander (user 2026-11-29): a few factual lines on the map's layout, the outpost
# rule and the non-combat roles, generated from the loaded world so they follow the map. No advice: the experiment
# measures the model, not hints. The pilot appends it to the match rules, so it is in every decision's system prompt
# (the helper sends rules each call) and does not have to survive in the model's notes. It names only what this side
# may know at the start: its own hub and units, and every outpost (all four are public objectives); not the enemy hub.
const Map = preload("res://shared/two_site_map.gd")
const OutpostCapture = preload("res://campaign/outpost_capture.gd")

static func text(game, side: String) -> String:
	var enemy := OutpostCapture.other(side)
	var all: Dictionary = game.registry.outposts
	var hub := Map.hub_anchor(side)
	var own: Array = [side+"_north",side+"_south"].filter(func(id): return all.has(id))
	var theirs: Array = [enemy+"_north",enemy+"_south"].filter(func(id): return all.has(id))
	var roster: Dictionary = game.commander.forces._units if side == "blue" else game.commander.forces._enemies
	var infantry := _speed(roster,"infantry")
	var technical := _speed(roster,"technical")
	var east := hub.x < Map.BOUNDS.get_center().x
	var lines := ["MAP BRIEFING (facts at t=0; positions in map units as in your observation, 1 unit = %.1f m):" % Map.METRES_PER_UNIT]
	lines.append("- The map is %d x %d units (%.0f x %.0f km). Your rear hub is at %s near the %s edge; the enemy is to the %s." %
		[Map.BOUNDS.size.x,Map.BOUNDS.size.y,Map.BOUNDS.size.x*Map.METRES_PER_UNIT/1000.0,Map.BOUNDS.size.y*Map.METRES_PER_UNIT/1000.0,
		_at(hub),"west" if east else "east","east" if east else "west"])
	for id: String in own:
		lines.append("- Your outpost %s is at %s, %s from your hub; a road links them." % [id,_at(all[id].position),_leg(hub.distance_to(all[id].position),infantry,technical)])
	for id: String in theirs:
		var near := _nearest(all,own,all[id].position)
		lines.append("- Enemy outpost %s is at %s, %s from your %s." % [id,_at(all[id].position),_leg(all[near].position.distance_to(all[id].position),infantry,technical),near] if near != "" else
			"- Enemy outpost %s is at %s." % [id,_at(all[id].position)])
	if own.size() == 2:
		lines.append("- Your two outposts are %.1f km apart." % (all[own[0]].position.distance_to(all[own[1]].position)*Map.METRES_PER_UNIT/1000.0))
	lines.append("- Victory: you win when you hold both enemy outposts and lose when the enemy holds both of yours. Hubs cannot be captured.")
	lines.append("- Capture: units with product \"infantry\" take an outpost by staying within %d m of its centre (the middle of its trench) for %d s in a row. Any opposing infantry or armed ground vehicle inside that circle stops the capture and resets it to zero. A lost outpost is retaken the same way." %
		[roundi(OutpostCapture.RADIUS_M),roundi(OutpostCapture.CAPTURE_SECONDS)])
	lines.append("- Roles: \"builder\" (Bulldozer) constructs buildings and works; \"miner\" works resource deposits; neither fights, captures or blocks a capture. \"engineer\" units build field works and breach obstacles; they block a capture but cannot capture.")
	lines.append("- Notes: at t=0, write your opening plan and the outposts you are working toward in notes; later decisions see your notes, not your earlier reasoning.")
	return "\n".join(lines)

# Open-ground speed in map units per second of this side's first unit of that product; 0 when it has none.
static func _speed(roster: Dictionary, product: String) -> float:
	for unit: Dictionary in roster.values():
		if unit.get("variant","") == product and float(unit.get("hp",0.0)) > 0.0: return float(unit.get("speed",0.0))
	return 0.0

static func _nearest(all: Dictionary, ids: Array, at: Vector2) -> String:
	var best := ""
	for id: String in ids:
		if best == "" or all[id].position.distance_to(at) < all[best].position.distance_to(at): best = id
	return best

static func _at(p: Vector2) -> String:
	return "(%d, %d)" % [roundi(p.x),roundi(p.y)]

# "3.6 km (about 140 s for infantry, 50 s for a Technical across open ground)": straight-line, so a lower bound.
static func _leg(units: float, infantry: float, technical: float) -> String:
	var times := []
	if infantry > 0.0: times.append("%d s for infantry" % (roundi(units/infantry/10.0)*10))
	if technical > 0.0: times.append("%d s for a Technical" % (roundi(units/technical/10.0)*10))
	return "%.1f km straight-line%s" % [units*Map.METRES_PER_UNIT/1000.0,(" (at least about "+", ".join(times)+" across open ground)") if not times.is_empty() else ""]
