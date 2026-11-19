extends SceneTree

const Forces = preload("res://campaign/forces.gd")
const Data = preload("res://campaign/production_data.gd")
const Field = preload("res://campaign/battlefield.gd")

class Probe:
	extends "res://campaign/forces.gd"
	var smoke_checks := 0
	func _screened(start: Vector2, end: Vector2) -> bool:
		smoke_checks += 1
		return super._screened(start,end)

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)

func _initialize() -> void:
	Data.reset()
	var f := Probe.new()
	f.theatre = true
	var at := Vector2(120,250)
	var observer := {"id":"blue","kind":"rifle","position":at,"sight":40.0}
	var target := {"id":"red","kind":"technical","position":at+Vector2(40,0)}
	check(f._can_see(observer,target),"Exact flat-ground sight boundary remains visible")
	target.position = at+Vector2(40.01,0)
	check(not f._can_see(observer,target),"Outside flat-ground sight is not granted the permissive hill bound")
	f.smoke_checks = 0
	target.position = at+Vector2(400,0)
	check(not f._can_see(observer,target) and f.smoke_checks == 0,"Distant formations skip expensive smoke/terrain visibility work")
	observer.position = Vector2(210,170)
	target.position = observer.position+Vector2(40.0*Forces.HILL_SIGHT_BONUS,0)
	check(f._can_see(observer,target),"Hill bonus remains available at its exact range boundary")
	target.position.x += 0.01
	check(not f._can_see(observer,target),"Hill sight does not extend past its boundary")
	observer.position = at
	observer.sight = 20.0
	observer["drone_active"] = true
	target.position = at+Vector2(0,f.attached_sight())
	check(f._can_see(observer,target),"An attached drone may see beyond the operator's shorter ground sight")
	target.position.y += 0.01
	check(not f._can_see(observer,target),"Attached sensor range keeps its exact limit")
	var airborne := {"id":"air","kind":"large_drone","position":at,"sight":60.0}
	target.position = at+Vector2(0,60)
	check(f._can_see(airborne,target),"Airborne observer retains its own sight boundary")
	target.position.y += 0.01
	check(not f._can_see(airborne,target),"Airborne sight receives no ground hill bonus")
	target.position = at+Vector2(0,50)
	f._enemies["jammer"] = {"id":"jammer","kind":"technical","position":target.position,"jamming":true}
	check(not f._can_see(airborne,target) and not f._can_see(observer,target),"Jamming still blocks aerial and attached sensors inside range")
	f._enemies.clear()
	f.shell_effects.append({"type":"smoke","position":at+Vector2(0,25),"radius":10.0})
	check(not f._can_see(airborne,target) and not f._can_see(observer,target),"Smoke still blocks in-range ground/air sensors")
	f.shell_effects.clear()
	var woods := Vector2(660,302)
	airborne.position = woods-Vector2(20,0)
	target.position = woods
	target.kind = "rifle"
	check(not f._can_see(airborne,target),"Air sensors do not reveal woodland infantry")
	target.kind = "technical"
	check(f._can_see(airborne,target),"Woodland vehicles retain aerial visibility")
	observer.erase("drone_active")
	observer.sight = 60.0
	observer["watch_direction"] = Vector2.RIGHT
	target = {"id":"stealth","kind":"rifle","position":at+Vector2(0,12),"special_forces":true}
	check(f._can_see(observer,target),"Close-range stealth detection is preserved")
	target.position = at+Vector2(0,20)
	check(not f._can_see(observer,target),"Stealth outside the facing cone remains hidden")
	target.position = at+Vector2(20,0)
	check(f._can_see(observer,target),"Stealth inside the facing cone is still detected")
	var battery := {"id":"battery","kind":"antiair_battery","position":at,"hp":250.0,"sight":20.0,"build_remaining":0.0}
	target = {"id":"uav","kind":"large_drone","position":at+Vector2(0,Forces.AntiAir.sight(battery))}
	check(f._can_see(battery,target),"Operational anti-air battery retains its extended sensor range")
	battery.build_remaining = 1.0
	check(not f._can_see(battery,target),"Unfinished battery does not gain operational sensor range")
	f._units.clear()
	f._world_buildings["barracks"] = {"id":"barracks","kind":"barracks","position":at,"hp":300.0}
	target = {"id":"red","kind":"technical","position":at+Vector2(400,0)}
	f.smoke_checks = 0
	check(not f._observed(target) and f.smoke_checks == 0,"Distant targets skip building smoke checks too")
	target.position = at+Vector2(0,40)
	check(f._observed(target),"In-range building observation remains available")
	f.shell_effects.append({"type":"smoke","position":at+Vector2(0,20),"radius":10.0})
	check(not f._observed(target),"Building observers retain smoke blocking")
	if failures == 0: print("PASS: visibility range rejection preserves hills, drones, smoke, jamming, stealth, battery and building sight")
	quit(1 if failures else 0)
