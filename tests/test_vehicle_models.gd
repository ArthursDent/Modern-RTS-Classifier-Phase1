extends SceneTree

# Procedural vehicle models: every variant builds, turrets traverse toward the aim point, barrels
# recoil and flash on a shot, and wheels roll with distance travelled.
const VehicleModels = preload("res://world/vehicle_models.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for variant in ["bulldozer","miner","bmp2","bradley","abrams","ew_vehicle","howitzer","heavy_howitzer"]:
		var model := VehicleModels.build(variant)
		root.add_child(model)
		check(model.find_children("*","MeshInstance3D",true,false).size() > 8,"%s model has parts" % variant)
		model.queue_free()

	# A tank traverses toward a target on its right (+x) and recoils and flashes on a shot.
	var tank = VehicleModels.build("abrams")
	root.add_child(tank)
	tank.update_motion(Vector2.ZERO,true,0,null,0.0)
	check(tank.turret != null and absf(tank.turret.rotation.y) < 0.001,"Turret starts facing front")
	var target := Vector3(30,0,0)
	for i in 120:
		tank.update_motion(Vector2.ZERO,true,0,target,0.05)
	check(absf(tank.turret.rotation.y+PI*0.5) < 0.05,"Turret traversed to face +x: %.2f" % tank.turret.rotation.y)
	var rest: Vector3 = tank.slide_rest[0]
	tank.update_motion(Vector2.ZERO,true,1,target,0.016)
	check(tank.muzzle.visible and tank.slides[0].position.z > rest.z+0.3,"A shot flashes the muzzle and kicks the barrel back")
	for i in 40:
		tank.update_motion(Vector2.ZERO,true,1,target,0.05)
	check(not tank.muzzle.visible and absf(tank.slides[0].position.z-rest.z) < 0.01,"Flash ends and the barrel returns")

	# Wheels turn only while moving.
	var miner = VehicleModels.build("miner")
	root.add_child(miner)
	miner.update_motion(Vector2.ZERO,true,0,null,0.0)
	miner.update_motion(Vector2(3,0),true,0,null,0.1)
	check(not miner.wheels.is_empty() and absf(miner.wheels[0].rotation.x) > 1.0,"Haul truck wheels roll with distance")
	var turned: float = miner.wheels[0].rotation.x
	miner.update_motion(Vector2(3,0),true,0,null,0.1)
	check(miner.wheels[0].rotation.x == turned,"Wheels stop with the truck")

	# A howitzer has no turret but still recoils.
	var gun = VehicleModels.build("heavy_howitzer")
	root.add_child(gun)
	gun.update_motion(Vector2.ZERO,true,0,null,0.0)
	gun.update_motion(Vector2.ZERO,true,1,null,0.016)
	check(gun.turret == null and gun.muzzle.visible and gun.slides[0].position.z > gun.slide_rest[0].z,"Howitzer recoils and flashes")

	if failures == 0:
		print("PASS: vehicle models and animation")
	quit(1 if failures > 0 else 0)
