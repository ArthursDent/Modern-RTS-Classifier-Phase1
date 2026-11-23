extends "res://prototype3d/fog.gd"

var sampling := false
var sync_ms := []

func sync(units: Dictionary) -> void:
	var started := Time.get_ticks_usec()
	super.sync(units)
	if sampling: sync_ms.append((Time.get_ticks_usec()-started)/1000.0)
