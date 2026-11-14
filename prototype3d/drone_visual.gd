extends Node3D

const AIRFRAME = preload("res://assets/third_party/quadcopter/quadcopter.glb")
var role := "scout"
var body: Node3D
var player: AnimationPlayer
var label := Label3D.new()

func _ready() -> void:
	body = AIRFRAME.instantiate()
	body.rotation.y = PI
	add_child(body)
	player = body.find_child("AnimationPlayer",true,false)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_animation("rotor-spin").loop_mode = Animation.LOOP_LINEAR
	player.play("rotor-spin")
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.65
	torus.outer_radius = 0.74
	torus.rings = 20
	torus.ring_segments = 6
	ring.mesh = torus
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#76e1e9") if role == "scout" else Color("#ffc478")
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = paint
	add_child(ring)
	label.font_size = 48
	label.pixel_size = 0.025
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = paint.albedo_color
	label.position.y = 1.2
	add_child(label)

func animate(delta: float, linked: bool) -> void:
	player.advance(maxf(delta,0))
	label.text = ("SCOUT" if role == "scout" else "ATTACK") + ("" if linked else " · LINK LOST")
