extends SceneTree

# Imported vehicle models: every variant builds, turrets traverse toward the aim point, barrels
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
	for variant: String in VehicleModels.SCENES:
		var model := VehicleModels.build(variant)
		root.add_child(model)
		var body: Node3D = model.get_node("VehicleBody")
		var reference: Node3D = VehicleModels.SCENES[variant].instantiate()
		reference.rotation.y = PI
		root.add_child(reference)
		# Frame conversion changes pivots without moving any approved mesh in world space.
		for mesh: MeshInstance3D in reference.find_children("*","MeshInstance3D",true,false):
			var actual: MeshInstance3D = body.find_child(str(mesh.name),true,false)
			check(actual != null and actual.mesh == mesh.mesh,"Shared imported mesh for "+variant)
			check(actual.global_transform.is_equal_approx(mesh.global_transform),"Geometry placement preserved for "+variant+" / "+str(mesh.name))
			check(actual.material_override == null,"Shared atlas retained for "+variant)
		var hostile := VehicleModels.build(variant,true)
		root.add_child(hostile)
		check(model.hull.get_node("TeamMarking").material_override != hostile.hull.get_node("TeamMarking").material_override,"Enemy team mark differs for "+variant)
		var same_team := VehicleModels.build(variant)
		check(model.hull.get_node("TeamMarking").material_override == same_team.hull.get_node("TeamMarking").material_override,"Team material cached for "+variant)
		same_team.free()
		if model.turret != null:
			model.position = Vector3(15,0,-12)
			model.rotation.y = 0.73
			var shot := 0
			for direction: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				var target_at: Vector3 = model.turret.global_position+direction*100.0
				shot += 1
				model.update_motion(Vector2.ZERO,true,shot,target_at,0.016)
				var forward: Vector3 = -model.slides[0].global_basis.z
				forward.y = 0.0
				check(forward.normalized().dot(direction) > 0.999,"Gun aims in world direction under rotated parent: "+variant)
				check(model.muzzle.get_parent().name == VehicleModels.PREFIXES[variant]+"_Muzzle","Flash attached to authored muzzle: "+variant)
		if variant == "s300":
			var hinge: Node3D = body.find_child("S3_Turret",true,false)
			var rest := hinge.transform
			model.update_motion(Vector2.ZERO,true,1,Vector3(100,0,0),0.1)
			check(model.turret == null and hinge.transform.is_equal_approx(rest),"S-300 erector does not yaw")
		reference.free()
		hostile.free()
		model.free()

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
	check(miner.wheels.size() == 6 and miner.wheels.all(func(w): return absf(w.rotation.x) > 1.0),"All six authored haul truck wheels roll with distance")
	var turned: float = miner.wheels[0].rotation.x
	miner.update_motion(Vector2(3,0),true,0,null,0.1)
	check(miner.wheels[0].rotation.x == turned,"Wheels stop with the truck")

	# A howitzer has no turret but still recoils.
	var gun = VehicleModels.build("heavy_howitzer")
	root.add_child(gun)
	gun.update_motion(Vector2.ZERO,true,0,null,0.0)
	gun.update_motion(Vector2.ZERO,true,1,null,0.016)
	check(gun.turret == null and gun.muzzle.visible and gun.slides[0].position.z > gun.slide_rest[0].z,"Howitzer recoils and flashes")
	var gun_forward: Vector3 = -gun.slides[0].global_basis.z
	check(gun_forward.y > 0.3 and gun_forward.z < -0.9,"Howitzer barrel retains authored upward elevation toward -Z")

	if failures == 0:
		print("PASS: vehicle models and animation")
	quit(1 if failures > 0 else 0)
