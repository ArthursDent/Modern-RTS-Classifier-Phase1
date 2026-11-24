extends "res://world/world.gd"

# The normal world with counters for tools/target_benchmark.gd. Timers only record while `profiling` is set;
# the parts are inclusive and are called inside a real _sync_units, so they add up to less than the whole.
var profiling := false
var parts := {} # name -> total microseconds
var t_sync := 0
var t_phys := 0
var n_sync := 0
var n_phys := 0
var n_frames := 0

func _part(key: String, started: int) -> void:
	if profiling: parts[key] = int(parts.get(key,0))+Time.get_ticks_usec()-started

func _sync_units(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._sync_units(delta)
	t_sync += Time.get_ticks_usec()-started
	n_sync += 1
	_part("whole sync",started)

func _physics_process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._physics_process(delta)
	t_phys += Time.get_ticks_usec()-started
	n_phys += 1

func _process(delta: float) -> void:
	n_frames += 1
	super._process(delta)

func _pose(view: Dictionary, unit: Dictionary, delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._pose(view,unit,delta)
	_part("_pose (blue units)",started)

func _sync_enemies(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._sync_enemies(delta)
	_part("_sync_enemies",started)

func _sync_neutrals(delta: float) -> void:
	var started := Time.get_ticks_usec()
	super._sync_neutrals(delta)
	_part("_sync_neutrals",started)

func _sync_shells() -> void:
	var started := Time.get_ticks_usec()
	super._sync_shells()
	_part("_sync_shells",started)

func _apply_detail() -> void:
	var started := Time.get_ticks_usec()
	super._apply_detail()
	_part("_apply_detail",started)

func _refresh() -> void:
	var started := Time.get_ticks_usec()
	super._refresh()
	_part("_refresh (HUD, 10 Hz)",started)

func revealers() -> Dictionary:
	var started := Time.get_ticks_usec()
	var result := super.revealers()
	_part("revealers()",started)
	return result
