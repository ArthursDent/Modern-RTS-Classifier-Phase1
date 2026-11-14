extends Node3D

# Render-only adapter. The original CC0 GLB is retained; the runtime GLB has
# quantized attributes expanded for Godot compatibility.
const PICKUP = preload("res://assets/third_party/technical_pickup/technical_pickup.glb")
var body: Node3D
var gun: Node3D
var player: AnimationPlayer
var muzzle: MeshInstance3D
var gun_rest := Vector3.ZERO
var previous_position: Variant = null
var last_shot_count := 0
var fire_remaining := 0.0
var travelled := 0.0
var source_bounds := AABB()

func _ready() -> void:
	name = "TechnicalVisual"
	body = PICKUP.instantiate()
	body.rotation.y = PI # Source +Z front -> formation -Z front.
	add_child(body)
	var first_mesh := true
	for mesh: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		var local := body.global_transform.affine_inverse()*mesh.global_transform
		var bounds: AABB = local*mesh.get_aabb()
		source_bounds = bounds if first_mesh else source_bounds.merge(bounds)
		first_mesh = false
	gun = body.find_child("gun",true,false)
	gun_rest = gun.position
	player = body.find_child("AnimationPlayer",true,false)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_animation("wheel-roll").loop_mode = Animation.LOOP_LINEAR
	var gun_bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in gun.find_children("*","MeshInstance3D",true,false):
		var local := gun.global_transform.affine_inverse()*mesh.global_transform
		var bounds: AABB = local*mesh.get_aabb()
		gun_bounds = bounds if first else gun_bounds.merge(bounds)
		first = false
	muzzle = MeshInstance3D.new()
	muzzle.name = "MuzzleFlash"
	var flash := SphereMesh.new()
	flash.radius = 0.18
	flash.height = 0.36
	flash.radial_segments = 8
	flash.rings = 4
	muzzle.mesh = flash
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#ffe59a")
	muzzle.material_override = glow
	muzzle.position = Vector3(gun_bounds.get_center().x,gun_bounds.get_center().y,gun_bounds.end.z+0.07)
	muzzle.visible = false
	muzzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun.add_child(muzzle)

func update_motion(at: Vector2, alive: bool, shot_count: int, aim_world: Variant, delta: float) -> void:
	var distance := 0.0
	if previous_position != null:
		distance = at.distance_to(previous_position)
	previous_position = at
	if alive and distance > 0.00001:
		if not player.is_playing():
			player.play("wheel-roll")
		travelled += distance
		# Source wheel radius is 0.462m. One authored clip is one revolution.
		player.advance(distance/(TAU*0.462)*player.get_animation("wheel-roll").length)
	else:
		player.pause()
	var desired := 0.0
	if aim_world is Vector3:
		var aim: Vector3 = gun.get_parent().to_local(aim_world)-gun_rest
		desired = atan2(aim.x,aim.z)
	var new_shot := alive and shot_count > last_shot_count
	gun.rotation.y = desired if new_shot else rotate_toward(gun.rotation.y,desired,maxf(delta,0)*7.0)
	fire_remaining = maxf(0,fire_remaining-maxf(delta,0))
	if new_shot:
		fire_remaining = 0.14
	last_shot_count = shot_count
	muzzle.visible = alive and fire_remaining > 0
