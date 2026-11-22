extends Node3D

# Aircraft model (world/aircraft_models.gd). Front on -z, resting on y = 0.
# Imported rotor clips are advanced manually, so authored axes remain correct and landing stops them.
var rotors: Array = [] # [{"node": Node3D, "speed": radians per second}]
var phase := 0.0
var rotor_animation: AnimationPlayer

func set_rotor_animation(player: AnimationPlayer) -> void:
	rotor_animation = player
	if player == null or not player.has_animation("Animation"):
		return
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_animation("Animation").loop_mode = Animation.LOOP_LINEAR
	player.play("Animation")
	player.advance(0.0)

func add_rotor(node: Node3D, speed: float) -> void:
	rotors.append({"node":node,"speed":speed})

func animate(delta: float, airborne: bool) -> void:
	if not airborne:
		return
	phase += delta
	if rotor_animation != null:
		rotor_animation.advance(maxf(delta,0.0))
	for rotor: Dictionary in rotors:
		rotor.node.rotation.y += rotor.speed*delta
