extends "res://campaign/forces.gd"

var sampling := false
var route_ms := []

func _assign_route(unit: Dictionary, target: Vector2) -> bool:
	var started := Time.get_ticks_usec()
	var accepted := super._assign_route(unit,target)
	if sampling: route_ms.append((Time.get_ticks_usec()-started)/1000.0)
	return accepted
