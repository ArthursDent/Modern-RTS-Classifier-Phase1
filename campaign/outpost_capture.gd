extends RefCounted

# Project 1 slice 3a (user, 2026-11-28): a forward outpost is taken like a capture point. The other side's infantry
# inside its zone (50 m round the trench's middle, covering the trench and both bunkers) for 30 s, with none of the
# holder's infantry or ground combat vehicles inside, takes it; the holder retakes it the same way. A side wins
# holding both of the enemy's forward outposts and loses when the enemy holds both of its own.
const CapturePoints = preload("res://campaign/capture_points.gd")
const World = preload("res://shared/world.gd")
const CAPTURE_SECONDS := 30.0
const RADIUS_M := 50.0

# A fresh record for one outpost: where its zone is and who holds it.
static func outpost(position: Vector2, owner: String) -> Dictionary:
	return {"position":position,"owner":owner,"progress":0.0}

static func other(side: String) -> String:
	return "red" if side == "blue" else "blue"

# Advances every outpost's take timer. Returns the ids that changed hands this step.
static func step(delta: float, forces, outposts: Dictionary) -> Array:
	var flipped := []
	if delta <= 0.0 or not is_finite(delta):
		return flipped
	var radius := RADIUS_M/World.METRES_PER_UNIT
	for id: String in outposts:
		var site: Dictionary = outposts[id]
		var taker := other(site.owner)
		var attackers: Dictionary = forces._enemies if taker == "red" else forces._units
		var holders: Dictionary = forces._units if taker == "red" else forces._enemies
		var taking := _any(attackers,site.position,radius,CapturePoints.is_capturer) and not _any(holders,site.position,radius,CapturePoints.is_contester)
		if not taking:
			site.progress = 0.0
			continue
		site.progress = float(site.progress)+delta
		if site.progress >= CAPTURE_SECONDS-0.000001:
			site.owner = taker
			site.progress = 0.0
			flipped.append(id)
	return flipped

static func _any(roster: Dictionary, centre: Vector2, radius: float, test: Callable) -> bool:
	for unit: Dictionary in roster.values():
		if test.call(unit) and unit.position.distance_to(centre) <= radius:
			return true
	return false

# How many outposts `side` holds.
static func held(outposts: Dictionary, side: String) -> int:
	return outposts.values().filter(func(o): return o.owner == side).size()

# "victory" when `side` holds both enemy outposts, "defeat" when the enemy holds both of `side`'s, else "".
static func result(outposts: Dictionary, side: String) -> String:
	var enemy := other(side)
	var theirs: Array = outposts.keys().filter(func(id): return id.begins_with(enemy+"_"))
	var ours: Array = outposts.keys().filter(func(id): return id.begins_with(side+"_"))
	if not theirs.is_empty() and theirs.all(func(id): return outposts[id].owner == side): return "victory"
	if not ours.is_empty() and ours.all(func(id): return outposts[id].owner == enemy): return "defeat"
	return ""
