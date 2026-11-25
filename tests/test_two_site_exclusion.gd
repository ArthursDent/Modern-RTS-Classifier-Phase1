extends SceneTree

const Map = preload("res://shared/two_site_map.gd")
const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	Map.configure(true)
	var forces := Forces.new()
	forces.theatre = true
	var production := Production.new()
	for centre: Array in Map.definition().layout.capture_points:
		var flag := Map.point(centre)
		check(production.placement_error("barracks",flag+Vector2(64,0)/Map.METRES_PER_UNIT) == "","Actual building footprint just outside flag remains legal")
		check(production.placement_error("barracks",flag+Vector2(62,0)/Map.METRES_PER_UNIT).contains("capture area"),"Building footprint crossing flag is rejected")
		for kind: String in ["wall","trench","minefield","bunker"]:
			for angle in 72:
				var raw := flag+Vector2.from_angle(angle*TAU/72)*52.4/Map.METRES_PER_UNIT
				var snapped: Vector2 = forces.work_position(kind,raw)
				var half := Vector2.ONE*(7.5 if kind == "bunker" else 2.5)/Map.METRES_PER_UNIT
				var closest := flag.clamp(snapped-half,snapped+half)
				var intersects := closest.distance_to(flag)*Map.METRES_PER_UNIT <= 50.001
				var reason: String = forces.work_error(kind,raw,"blue",false)
				check(reason.contains("Capture areas") == intersects,"Snapped "+kind+" footprint matches 50m exclusion at angle "+str(angle))
	Map.configure(false)
	if failures == 0: print("PASS: exact building and snapped defensive-work footprints respect all three 50m flag circles without rejecting clear footprints")
	quit(0 if failures == 0 else 1)
