extends RefCounted

const Sector := preload("res://shared/sector.gd")
const MAP_BOUNDS := Rect2(Vector2.ZERO, Sector.WORLD_SIZE)

var _units: Dictionary = {}

func _init(seed_drones: bool = true) -> void:
	if seed_drones:
		_units = {
			"A": {"id": "A", "position": Sector.START_A, "destination": null},
			"B": {"id": "B", "position": Sector.START_B, "destination": null},
		}


func snapshot_for(faction_id: String) -> Array:
	if faction_id != Sector.PLAYER:
		return []
	return _units.values().duplicate(true)


func submit_move(unit_id: String, target: Vector2) -> bool:
	if not _units.has(unit_id) or not target.is_finite() or not MAP_BOUNDS.has_point(target):
		return false
	_units[unit_id].destination = target
	return true


func step(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	for id in _units:
		var unit: Dictionary = _units[id]
		if unit.destination == null:
			continue
		var position: Vector2 = unit.position
		var speed: float = unit.get("speed", Sector.SPEED)
		unit.position = position.move_toward(unit.destination, speed * delta)
		if unit.position == unit.destination:
			unit.destination = null
