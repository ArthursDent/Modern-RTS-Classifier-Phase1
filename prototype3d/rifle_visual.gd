extends Node3D

# Render-only adapter for Toolbench's CC0 rig and hand-socket rifle.
# Animation playback never emits combat commands or damage events.
const FIGURE = preload("res://assets/third_party/toolbench_squad/figure.glb")
const RIFLE = preload("res://assets/third_party/toolbench_squad/weapon_rifle.glb")
static var team_materials := {}
var uniform := Color("#596748")
var phase_offset := 0.0
var body: Node3D
var weapon: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D
var motion := "idle_rifle"
var fire_remaining := 0.0
var last_shot_count := 0
var operator_role := false

func _ready() -> void:
	name = "RifleVisual"
	body = FIGURE.instantiate()
	# The source faces +Z; our formation presentation uses -Z forward.
	body.rotation.y = PI
	add_child(body)
	player = body.find_child("AnimationPlayer",true,false)
	skeleton = body.find_child("Skeleton3D",true,false)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip: String in ["idle_rifle","walk_rifle","run_rifle","aim_rifle","idle","run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var key := uniform.to_html()
	for mesh: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var original: Material = mesh.get_active_material(surface)
			if original.resource_name == "TeamColour":
				if not team_materials.has(key):
					var tinted: StandardMaterial3D = original.duplicate()
					tinted.albedo_color = uniform
					tinted.roughness = 0.95
					team_materials[key] = tinted
				mesh.set_surface_override_material(surface,team_materials[key])
	var socket: Node3D = body.find_child("Socket_Hand_R",true,false)
	if operator_role:
		var controller := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.25,0.1,0.16)
		controller.mesh = box
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("#283b43")
		controller.material_override = paint
		socket.add_child(controller)
		motion = "idle"
	else:
		weapon = RIFLE.instantiate()
		weapon.name = "IssuedRifle"
		socket.add_child(weapon)
	player.play(motion)
	player.advance(phase_offset)

func update_motion(moving: bool, alive: bool, shot_count: int, delta: float) -> void:
	if not alive:
		player.stop()
		last_shot_count = shot_count
		return
	var new_shot := not operator_role and shot_count > last_shot_count
	last_shot_count = shot_count
	fire_remaining = maxf(0,fire_remaining-maxf(delta,0))
	if new_shot:
		fire_remaining = player.get_animation("fire_rifle").length
	var desired := "fire_rifle" if fire_remaining > 0 else ("run_rifle" if moving else "idle_rifle")
	if operator_role:
		desired = "run" if moving else "idle"
	if desired != motion or new_shot:
		motion = desired
		player.play(motion,0.08)
		if new_shot:
			player.seek(0,true)
		elif moving:
			player.seek(fmod(phase_offset,player.get_animation(motion).length),true)
	player.advance(maxf(delta,0))
