extends Node3D
const MuzzleFlash = preload("res://prototype3d/muzzle_flash.gd")

# Animation for the procedural vehicle models (vehicle_models.gd): the turret traverses toward
# the target, barrels slide back and flash on each shot, wheels roll with distance travelled, and
# hulls rock slightly while moving. Driven from world.gd's _pose with the same arguments the
# technical pickup visual takes.
var turret: Node3D # Yaws about +y toward the aim point (front is -z).
var hull: Node3D # Rocks while moving.
var slides: Array[Node3D] = [] # Barrel carriers; they slide back along +z on a shot.
var slide_rest: Array[Vector3] = []
var muzzle: MeshInstance3D
var wheels: Array[Node3D] = [] # Roll about x.
var wheel_radius := 0.7
var traverse_speed := 3.0 # Radians per second.
var recoil_distance := 0.5
var previous_position: Variant = null
var last_shot_count := 0
var recoil := 0.0 # 1 just after a shot, back to 0.
var flash := 0.0
var travelled := 0.0
var gun_elevation: Node3D
var gun_elevation_rest := 0.0
var gun_trails: Array[Node3D] = []

func set_gun_deployment(amount: float) -> void:
	var deployed := clampf(amount,0.0,1.0)
	if gun_elevation != null:
		gun_elevation.rotation.x = gun_elevation_rest-deg_to_rad(22.0)*(1.0-deployed)
	for i in gun_trails.size():
		gun_trails[i].rotation.y = (-1.0 if i == 0 else 1.0)*0.7*deployed
		gun_trails[i].rotation.x = lerpf(-0.2,0.15,deployed)

func add_slide(node: Node3D) -> void:
	slides.append(node)
	slide_rest.append(node.position)

func make_muzzle(parent: Node3D, at: Vector3, radius: float) -> void:
	muzzle = MuzzleFlash.create(radius)
	muzzle.position = at
	muzzle.visible = false
	muzzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(muzzle)

func update_motion(at: Vector2, alive: bool, shot_count: int, aim_world: Variant, delta: float) -> void:
	var dt := maxf(delta,0.0)
	var distance := 0.0
	if previous_position != null:
		distance = at.distance_to(previous_position)
	previous_position = at
	var moving := alive and distance > 0.00001
	if moving:
		travelled += distance
		for wheel in wheels:
			wheel.rotation.x -= distance/wheel_radius
	if hull != null:
		var blend := minf(1.0,dt*10.0)
		hull.rotation.z = lerpf(hull.rotation.z,sin(travelled*2.4)*0.012 if moving else 0.0,blend)
		hull.rotation.x = lerpf(hull.rotation.x,sin(travelled*1.7)*0.008 if moving else 0.0,blend)
	var fired := alive and shot_count > last_shot_count
	if turret != null:
		var desired := 0.0
		if aim_world is Vector3:
			var aim: Vector3 = turret.get_parent().to_local(aim_world)-turret.position
			desired = atan2(-aim.x,-aim.z)
		turret.rotation.y = desired if fired else rotate_toward(turret.rotation.y,desired,traverse_speed*dt)
	if fired:
		recoil = 1.0
		flash = 0.12
	last_shot_count = shot_count
	recoil = maxf(0.0,recoil-dt*3.0)
	flash = maxf(0.0,flash-dt)
	for i in slides.size():
		slides[i].position = slide_rest[i]+Vector3(0,0,recoil_distance*recoil)
	if muzzle != null:
		muzzle.visible = alive and flash > 0.0
		MuzzleFlash.fade(muzzle,flash/0.12)
