extends Node3D

# A procedural aircraft model (world/aircraft_models.gd). Front on -z, resting on y = 0. Rotors are child nodes
# registered with add_rotor(); they spin while the aircraft is airborne and stop when it has landed.
var rotors: Array = [] # [{"node": Node3D, "speed": radians per second}]
var phase := 0.0

func add_rotor(node: Node3D, speed: float) -> void:
	rotors.append({"node":node,"speed":speed})

func animate(delta: float, airborne: bool) -> void:
	if not airborne:
		return
	phase += delta
	for rotor: Dictionary in rotors:
		rotor.node.rotation.y += rotor.speed*delta
