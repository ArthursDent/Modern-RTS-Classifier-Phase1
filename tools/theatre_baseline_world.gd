extends "res://world/world.gd"

# Profiling only: the production world and services still do all the work.
var sampling := false
var samples := {"physics_cpu_ms":[],"view_cpu_ms":[]}

func _physics_process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._physics_process(delta)
	if sampling: samples.physics_cpu_ms.append((Time.get_ticks_usec()-started)/1000.0)

func _sync_units(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._sync_units(delta)
	if sampling: samples.view_cpu_ms.append((Time.get_ticks_usec()-started)/1000.0)
