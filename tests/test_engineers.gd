extends SceneTree

const Forces = preload("res://campaign/forces.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _initialize() -> void:
	for kind in ["rifle","technical"]:
		var forces := Forces.new()
		var start := Vector2(310,250)
		var wall := Vector2(330,250)
		var cell := forces.field.fine_key(wall)
		var id := forces.add_unit(kind,start)
		check(forces.construct("wall",wall),"wall placed")
		check(not forces.ground_order(id,wall),"ordinary formation cannot enter wall")
		check(forces.specialize_engineer(id) and not forces.specialize_engineer(id),"specialize once")
		check(forces.ground_order(id,wall),"engineer accepts obstacle order")
		forces.step(5)
		check(forces.field.structures.has(cell),"partial work leaves wall in place")
		check(forces.submit_move(id,Vector2(275,250)),"redirect")
		forces.step(12)
		check(forces.field.structures.has(cell),"cancelled work stays cancelled")
		check(forces.ground_order(id,wall),"repeat order")
		forces.step(14)
		check(not forces.field.structures.has(cell) and forces.submit_move(id,wall),"wall breach opens route")
		forces.step(2)
		check(forces.construct("minefield",Vector2(350,250)),"mine placed")
		check(forces.ground_order(id,Vector2(350,250)),"order mine clearance")
		forces.step(5)
		check(not forces.field.structures.is_empty(),"mine clearance takes time")
		forces.step(2)
		check(forces.field.structures.is_empty(),"mine cleared")
	if not failures:
		print("PASS: both engineer variants, timed breach, cancellation and mine clearance")
	quit(1 if failures else 0)
