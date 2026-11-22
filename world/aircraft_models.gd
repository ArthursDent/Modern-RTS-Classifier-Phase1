extends RefCounted

# Manned-aircraft models. Imported art keeps the same AircraftVisual interface and metre scale.
const B = preload("res://world/building_details.gd")
const Visual = preload("res://world/aircraft_visual.gd")
const GLASS := Color("#1d2a33")
const DARK := Color("#2a2b29")
const STEEL := Color("#3d403c")

const VARIANTS := ["chinook","apache","f18"]
const SCENES := {
	"chinook": preload("res://assets/models/aircraft/chinook.glb"),
	"apache": preload("res://assets/models/aircraft/apache.glb"),
	"f18": preload("res://assets/models/aircraft/f18.glb"),
}
static var team_paints := {}

static func build(variant: String, hostile := false) -> Node3D:
	var v: Visual = Visual.new()
	var key := variant if SCENES.has(variant) else "f18"
	var body: Node3D = SCENES[key].instantiate()
	body.name = "Airframe"
	body.rotation.y = PI # Exports face +Z; world movement and aiming face -Z.
	v.add_child(body)
	v.set_rotor_animation(body.find_child("AnimationPlayer",true,false))
	# Shared team markings preserve the atlas and its glass/roughness. No per-unit materials.
	if not team_paints.has(hostile):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("#f07869") if hostile else Color("#76d6db")
		paint.roughness = 0.9
		team_paints[hostile] = paint
	var marking := MeshInstance3D.new()
	marking.name = "TeamMarking"
	var shape := BoxMesh.new()
	shape.size = Vector3(0.65,0.04,1.4)
	marking.mesh = shape
	marking.material_override = team_paints[hostile]
	marking.position = {"apache":Vector3(1.7,1.78,0.2),"chinook":Vector3(0,3.94,0),"f18":Vector3(2.3,1.65,1.0)}[key]
	v.add_child(marking)
	return v

# Retained for art comparisons and future rebuilds; gameplay uses the imports above.
static func build_placeholder(variant: String, hostile := false) -> Node3D:
	var v: Visual = Visual.new()
	match variant:
		"chinook":
			_chinook(v,Color("#5b6648") if not hostile else Color("#6a4a44"))
		"apache":
			_apache(v,Color("#4b5240") if not hostile else Color("#6a4a44"))
		_:
			_f18(v,Color("#6c7480") if not hostile else Color("#6a4a44"))
	return v

# A rotor of `blades` flat blades about a hub at `at`; returns the spinning node.
static func _rotor(v: Visual, parent: Node3D, at: Vector3, radius: float, blades: int, speed: float, thickness := 0.12) -> Node3D:
	var hub := Node3D.new()
	hub.position = at
	parent.add_child(hub)
	for i in blades:
		var blade := Node3D.new()
		blade.rotation.y = TAU*float(i)/blades
		hub.add_child(blade)
		B._box(blade,Vector3(radius,thickness,0.45),Vector3(radius*0.5,0,0),DARK)
	v.add_rotor(hub,speed)
	return hub

# Tandem-rotor transport: long boxy fuselage, raised aft pylon, two three-blade rotors, rear ramp.
static func _chinook(v: Visual, color: Color) -> void:
	B._box(v,Vector3(3.6,3.6,13.0),Vector3(0,2.4,0.0),color) # Fuselage.
	var nose := PrismMesh.new()
	nose.size = Vector3(3.6,3.0,2.0)
	B._add(v,nose,Vector3(0,2.7,-7.4),color,Vector3(-PI*0.5,0,0))
	B._box(v,Vector3(2.4,1.0,0.1),Vector3(0,3.2,-6.6),GLASS) # Cockpit glass.
	B._box(v,Vector3(1.6,0.9,4.0),Vector3(0,3.2,1.8),color.darkened(0.12)) # Forward engine fairing.
	B._box(v,Vector3(1.8,3.6,2.2),Vector3(0,5.0,5.8),color.darkened(0.08)) # Aft pylon.
	B._box(v,Vector3(3.2,0.9,2.4),Vector3(0,0.55,0.8),color.darkened(0.2)) # Side sponsons.
	B._box(v,Vector3(0.6,0.9,0.6),Vector3(-1.4,0.45,-4.0),DARK) # Wheels.
	B._box(v,Vector3(0.6,0.9,0.6),Vector3(1.4,0.45,-4.0),DARK)
	B._box(v,Vector3(0.6,0.9,0.6),Vector3(-1.4,0.45,5.0),DARK)
	B._box(v,Vector3(0.6,0.9,0.6),Vector3(1.4,0.45,5.0),DARK)
	_rotor(v,v,Vector3(0,4.4,-5.2),6.8,3,13.0)
	_rotor(v,v,Vector3(0,7.0,5.8),6.8,3,-13.0)

# Attack helicopter: slim fuselage, tandem canopy, tail boom with fin, stub wings with pods, chin gun.
static func _apache(v: Visual, color: Color) -> void:
	B._box(v,Vector3(1.6,1.7,6.0),Vector3(0,1.7,-0.4),color) # Fuselage.
	var nose := PrismMesh.new()
	nose.size = Vector3(1.6,1.4,1.6)
	B._add(v,nose,Vector3(0,1.7,-4.1),color,Vector3(-PI*0.5,0,0))
	B._box(v,Vector3(1.0,0.7,1.4),Vector3(0,2.7,-2.4),GLASS) # Gunner canopy.
	B._box(v,Vector3(1.0,0.7,1.4),Vector3(0,3.1,-0.7),GLASS) # Pilot canopy, raised.
	B._box(v,Vector3(0.5,0.6,6.4),Vector3(0,2.0,5.4),color.darkened(0.08)) # Tail boom.
	B._box(v,Vector3(0.25,2.0,1.4),Vector3(0,3.0,8.3),color.darkened(0.15)) # Tail fin.
	B._box(v,Vector3(4.6,0.18,1.1),Vector3(0,1.6,0.2),color.darkened(0.2)) # Stub wings.
	for x in [-2.0,2.0]:
		B._cylinder(v,0.22,1.6,Vector3(x,1.35,0.2),STEEL,Vector3(PI*0.5,0,0)) # Missile/rocket pods.
	B._cylinder(v,0.07,1.3,Vector3(0,0.9,-3.9),STEEL,Vector3(PI*0.5,0,0)) # Chin gun.
	B._box(v,Vector3(0.18,0.8,0.18),Vector3(-0.8,0.4,-1.4),DARK) # Skid struts.
	B._box(v,Vector3(0.18,0.8,0.18),Vector3(0.8,0.4,-1.4),DARK)
	B._box(v,Vector3(0.2,0.2,0.2),Vector3(0,0.4,3.2),DARK)
	_rotor(v,v,Vector3(0,3.1,0.3),7.0,4,16.0,0.1)
	var tail := _rotor(v,v,Vector3(0.35,3.0,8.4),1.3,2,28.0,0.1)
	tail.rotation.z = PI*0.5

# Twin-tail strike fighter: tapered fuselage and nose, swept wings, twin canted fins, intakes, bubble canopy.
static func _f18(v: Visual, color: Color) -> void:
	B._box(v,Vector3(2.2,1.7,9.0),Vector3(0,1.5,0.5),color) # Fuselage.
	var nose := PrismMesh.new()
	nose.size = Vector3(2.0,1.4,3.6)
	B._add(v,nose,Vector3(0,1.4,-5.8),color,Vector3(-PI*0.5,0,0))
	B._box(v,Vector3(1.0,0.7,2.2),Vector3(0,2.5,-2.0),GLASS) # Canopy.
	B._box(v,Vector3(1.0,0.5,3.0),Vector3(-1.1,1.0,-0.8),color.darkened(0.25)) # Intakes.
	B._box(v,Vector3(1.0,0.5,3.0),Vector3(1.1,1.0,-0.8),color.darkened(0.25))
	for side in [-1.0,1.0]:
		var wing := PrismMesh.new()
		wing.size = Vector3(4.4,0.2,3.8)
		B._add(v,wing,Vector3(side*3.2,1.35,2.0),color.darkened(0.1),Vector3(0,PI*0.5*side,0)) # Swept wing.
		B._box(v,Vector3(0.18,2.0,2.0),Vector3(side*1.0,3.0,4.3),color.darkened(0.15)) # Twin fin.
		B._box(v,Vector3(2.0,0.15,1.4),Vector3(side*1.8,1.4,5.0),color.darkened(0.1)) # Stabilator.
		B._cylinder(v,0.3,1.2,Vector3(side*0.55,1.4,5.4),DARK,Vector3(PI*0.5,0,0)) # Exhaust.
	B._box(v,Vector3(0.2,0.7,2.0),Vector3(-0.6,0.2,-2.8),DARK) # Landing gear.
	B._box(v,Vector3(0.2,0.7,0.2),Vector3(-0.9,0.35,2.6),DARK)
	B._box(v,Vector3(0.2,0.7,0.2),Vector3(0.9,0.35,2.6),DARK)
