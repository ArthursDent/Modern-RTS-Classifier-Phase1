extends RefCounted

# The scripted blue defender used as a fixed opponent in commander matches
# (planning/enemy-commander.md). Every BLUE_SECONDS its armed units hold their posts;
# when blue observes a red formation within ALERT of the base, each armed unit
# targets the nearest one and closes to firing range. It reads only blue's
# observations (`forces._visible`).

const ID := "scripted-defender"
const VERSION := "0.1"
const ALERT := 160.0 # Map units from the base centre.
const RETURN := 25.0 # Map units from its post before a unit walks back.

var base := Vector2.ZERO
var posts := {} # unit id -> starting position
var _last := {} # unit id -> last order key (only changes are issued)

func _init(base_centre: Vector2, forces) -> void:
	base = base_centre
	for unit: Dictionary in forces._units.values():
		posts[unit.id] = unit.position

func describe() -> Dictionary:
	return {"id":ID,"version":VERSION}

func decide(forces) -> Array:
	var orders := []
	var threats := []
	for id: String in forces._visible:
		if forces._enemies.has(id) and forces._visible[id].position.distance_to(base) <= ALERT:
			threats.append(forces._visible[id])
	for unit: Dictionary in forces._units.values():
		if unit.get("unarmed",false) or unit.get("builder",false) or not forces.FIRE_RANGE.has(unit.kind):
			continue
		if threats.is_empty():
			var post: Vector2 = posts.get(unit.id,unit.position)
			if unit.position.distance_to(post) > RETURN and _last.get(unit.id,"") != "post":
				orders.append({"type":"move","unit":unit.id,"point":post})
				_last[unit.id] = "post"
			continue
		var nearest: Dictionary = threats[0]
		for threat: Dictionary in threats:
			if threat.position.distance_to(unit.position) < nearest.position.distance_to(unit.position):
				nearest = threat
		if _last.get(unit.id,"") != "attack:"+nearest.id:
			orders.append({"type":"attack","unit":unit.id,"target":nearest.id})
			_last[unit.id] = "attack:"+nearest.id
		var reach: float = forces.direct_reach(unit)
		if unit.position.distance_to(nearest.position) > reach and unit.destination == null:
			orders.append({"type":"move","unit":unit.id,"point":nearest.position+nearest.position.direction_to(unit.position)*reach*0.8})
	return orders

# Carry out one blue order (live or replayed). Returns an error text or "".
static func apply(order: Dictionary, forces) -> String:
	match order.get("type",""):
		"attack":
			return forces.submit_attack(order.unit,order.target)
		"move":
			var point: Variant = order.point
			if typeof(point) == TYPE_ARRAY:
				point = Vector2(point[0],point[1])
			return "" if forces.submit_move(order.unit,point) else "No route"
	return "Unknown blue order"
