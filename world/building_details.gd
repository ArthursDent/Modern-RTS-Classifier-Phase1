extends RefCounted

# Procedural detail for the placeholder building boxes, so each building reads at a glance:
# pitched roof and windows (Barracks), sawtooth roof, bay doors and chimney (Vehicle Factory),
# radome and mast (UAV Factory), headframe and ore bin (Gold Mine), crane (Construction
# Center), and flag and entry colonnade (Embassy). Everything is a child of the building body,
# so it rises with construction progress.
# The front of every building faces +z, where its production bay sits. Origin: the body's centre.
const DARK := Color("#2b2f2c")
const GLASS := Color("#1d2a33")
const STEEL := Color("#8e949a")
const GOLD := Color("#e0b830")
const HAZARD := Color("#d9a521")
static var _concrete: NoiseTexture2D

static func decorate(body: MeshInstance3D, kind: String, size: Vector3, height: float) -> void:
	var top := height*0.5
	_shell(body,size,top)
	match kind:
		"antiair_battery":
			for x in [-4.0,4.0]:
				for z in [-4.0,4.0]:
					_cylinder(body,1.5,12.0,Vector3(x,top+5.0,z),Color("#879774"),Vector3(0.15,0,0))
			_box(body,Vector3(4,2,3),Vector3(0,top+1.0,0),Color("#333d33"))
		"barracks":
			_barracks(body,size,top)
		"vehicle_factory", "artillery_factory", "munitions_foundry":
			_factory(body,size,top)
		"helo_factory", "air_factory":
			_factory(body,size,top)
			_landing_pad(body,size,top,kind == "helo_factory")
		"uav_factory":
			_uav(body,size,top)
		"gold_mine", "iron_mine", "rare_earth_mine":
			_mine(body,size,top)
		"construction_center":
			_center(body,size,top)
		"embassy":
			_embassy(body,size,top)
		"training_complex":
			_training_complex(body,size,top)
		"oil_well":
			_oil_well(body,size,top)
		"refinery":
			_refinery(body,size,top)
		"steel_mill":
			_steel_mill(body,size,top)
		"chip_factory":
			_chip_factory(body,size,top)

# A painted landing pad beside the hangar: a circled H for helicopters, a runway strip for jets.
static func _landing_pad(body: MeshInstance3D, size: Vector3, top: float, helicopters: bool) -> void:
	var paint := Color("#d8d2c0")
	if helicopters:
		_cylinder(body,5.0,0.12,Vector3(0,top+0.12,size.z*0.5+6.0),Color("#4a4d48"))
		_box(body,Vector3(0.6,0.1,4.0),Vector3(-1.4,top+0.22,size.z*0.5+6.0),paint)
		_box(body,Vector3(0.6,0.1,4.0),Vector3(1.4,top+0.22,size.z*0.5+6.0),paint)
		_box(body,Vector3(3.0,0.1,0.6),Vector3(0,top+0.22,size.z*0.5+6.0),paint)
	else:
		_box(body,Vector3(7.0,0.12,size.z+14.0),Vector3(size.x*0.5+6.0,top+0.12,0),Color("#4a4d48"))
		for z in range(-int(size.z*0.5),int(size.z*0.5)+1,6):
			_box(body,Vector3(0.5,0.1,2.5),Vector3(size.x*0.5+6.0,top+0.22,z),paint)

# The Air Factory's airfield (playtest item 13): an apron with four marked parking slots, matching
# ProductionData.airfield_rect and air_slot. The concrete is the building pad; these are the painted slot lines.
# `ground` maps a local offset in metres to the local height of the pad there.
static func airfield(parent: Node3D, ground: Callable) -> void:
	const Data = preload("res://campaign/production_data.gd")
	var m := 4000.0/960.0
	for slot in Data.AIR_SLOTS:
		var at := Data.air_slot(Vector2.ZERO,slot)*m
		var half := Data.AIR_SLOT_M*0.5-1.0
		for side in [-half,half]:
			_box(parent,Vector3(0.4,0.1,Data.AIR_SLOT_M-2.0),Vector3(at.x+side,ground.call(at+Vector2(side,0))+0.1,at.y),Color("#d8d2c0"))
		_box(parent,Vector3(5.0,0.1,0.4),Vector3(at.x,ground.call(at+Vector2(0,half))+0.1,at.y+half),Color("#d8d2c0"))

# Shared architectural finish. Both factions use this helper. These details are
# children of the rising body, so the existing construction ghost can hide them.
static func _shell(body: MeshInstance3D, size: Vector3, top: float) -> void:
	if _concrete == null:
		_concrete = NoiseTexture2D.new()
		_concrete.width = 128
		_concrete.height = 128
		_concrete.seamless = true
		var noise := FastNoiseLite.new()
		noise.seed = 714
		noise.frequency = 0.06
		_concrete.noise = noise
		var ramp := Gradient.new()
		ramp.set_color(0,Color(0.82,0.82,0.80))
		ramp.set_color(1,Color(1.0,1.0,0.98))
		_concrete.color_ramp = ramp
	var wall := body.material_override as StandardMaterial3D
	if wall != null:
		wall.albedo_texture = _concrete
		wall.uv1_triplanar = true
		wall.uv1_scale = Vector3.ONE*0.18
		wall.roughness = 0.95
	var trim := Node3D.new()
	trim.name = "ArchitecturalFinish"
	body.add_child(trim)
	# Raised plinth and recessed dark roof give the box a grounded, layered outline.
	_box(trim,Vector3(size.x+0.35,1.0,size.z+0.35),Vector3(0,-top+0.5,0),Color("#555750"))
	_box(trim,Vector3(size.x+0.7,0.55,size.z+0.7),Vector3(0,top-0.12,0),Color("#a4a498"))
	_box(trim,Vector3(size.x-0.8,0.18,size.z-0.8),Vector3(0,top+0.22,0),DARK)
	for side in [-1.0,1.0]:
		_box(trim,Vector3(size.x+0.8,0.65,0.35),Vector3(0,top+0.45,side*(size.z*0.5+0.12)),Color("#757a71"))
		_box(trim,Vector3(0.35,0.65,size.z+0.8),Vector3(side*(size.x*0.5+0.12),top+0.45,0),Color("#757a71"))
		for end in [-1.0,1.0]:
			_box(trim,Vector3(0.55,top*2.0,0.55),Vector3(side*(size.x*0.5-0.15),0,end*(size.z*0.5-0.15)),Color("#a4a498"))
		# Side-wall panels, separated by structural ribs rather than a flat slab.
		for i in 3:
			_box(trim,Vector3(0.22,top*2.0-1.0,0.28),Vector3(side*(size.x*0.5+0.12),0,size.z*(i-1)/3.0),Color("#656d61"))

static func _roof_vent(body: Node3D, at: Vector3, size := Vector3(3.0,1.4,2.5)) -> void:
	_box(body,size,at,STEEL)
	for i in 4:
		_box(body,Vector3(size.x*0.8,0.08,0.16),at+Vector3(0,size.y*0.5+0.04,(i-1.5)*size.z/5.0),DARK)

static func _side_windows(body: Node3D, size: Vector3, y: float) -> void:
	for side in [-1.0,1.0]:
		for i in 3:
			var at := Vector3(side*(size.x*0.5+0.18),y,(i-1)*size.z*0.24)
			_box(body,Vector3(0.25,2.3,2.8),at,STEEL)
			_box(body,Vector3(0.3,1.8,2.3),at+Vector3(side*0.1,0,0),GLASS)

static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material

static func _add(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = rotation
	node.material_override = _material(color)
	parent.add_child(node)
	return node

static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent,mesh,at,color)

static func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _add(parent,mesh,at,color,rotation)

# A row of dark windows along the front face.
static func _windows(body: Node3D, size: Vector3, count: int, y: float, width: float, height: float) -> void:
	var span := size.x*0.8
	for i in count:
		var x := -span*0.5+span*(i+0.5)/count
		_box(body,Vector3(width+0.45,height+0.4,0.3),Vector3(x,y,size.z*0.5+0.16),STEEL)
		_box(body,Vector3(width,height,0.35),Vector3(x,y,size.z*0.5+0.30),GLASS)

static func _barracks(body: Node3D, size: Vector3, top: float) -> void:
	var roof := PrismMesh.new()
	roof.size = Vector3(size.x+1.2,3.2,size.z+1.2)
	_add(body,roof,Vector3(0,top+1.6,0),Color("#4f5b3f"))
	_windows(body,size,5,top*0.25,2.0,1.8)
	_box(body,Vector3(2.6,3.6,0.4),Vector3(0,-top+1.8+0.1,size.z*0.5+0.1),DARK) # door
	_box(body,Vector3(5.2,0.4,2.6),Vector3(0,-top+4.2,size.z*0.5+0.9),Color("#535f4c")) # entrance canopy
	_side_windows(body,size,top*0.2)
	for x in [-size.x*0.26,size.x*0.26]:
		_roof_vent(body,Vector3(x,top+3.4,0),Vector3(2.3,1.0,2.0))
	_cylinder(body,0.12,7.0,Vector3(size.x*0.5-1.5,top+3.5,size.z*0.5-1.5),STEEL) # flagpole
	_box(body,Vector3(2.2,1.3,0.1),Vector3(size.x*0.5-0.4,top+6.3,size.z*0.5-1.5),Color("#8f2b2b"))

static func _factory(body: Node3D, size: Vector3, top: float) -> void:
	# Sawtooth roof: four prisms along the width.
	for i in 4:
		var tooth := PrismMesh.new()
		tooth.size = Vector3(size.x*0.25-0.3,2.4,size.z-1.0)
		_add(body,tooth,Vector3(-size.x*0.375+i*size.x*0.25,top+1.2,0),Color("#5d5845"))
	# Two large bay doors on the front, hazard-striped sills.
	for x in [-size.x*0.22,size.x*0.22]:
		_box(body,Vector3(size.x*0.34,top*1.3,0.4),Vector3(x,-top*0.3,size.z*0.5+0.12),DARK)
		_box(body,Vector3(size.x*0.34,0.5,0.5),Vector3(x,-top+0.6,size.z*0.5+0.15),HAZARD)
	_cylinder(body,0.9,6.0,Vector3(-size.x*0.5+3.0,top+3.0,-size.z*0.25),Color("#4a4a47")) # chimney
	_box(body,Vector3(size.x*0.5,0.5,0.3),Vector3(0,top-0.4,size.z*0.5+0.1),HAZARD)

static func _uav(body: Node3D, size: Vector3, top: float) -> void:
	var dome := SphereMesh.new()
	dome.radius = 3.0
	dome.height = 6.0
	dome.radial_segments = 16
	dome.rings = 8
	_add(body,dome,Vector3(-size.x*0.2,top+1.5,-size.z*0.1),Color("#dfe6e8"))
	_cylinder(body,0.15,9.0,Vector3(size.x*0.3,top+4.5,-size.z*0.2),STEEL)
	_box(body,Vector3(3.0,0.15,0.15),Vector3(size.x*0.3,top+7.5,-size.z*0.2),STEEL)
	_box(body,Vector3(size.x*0.55,0.12,size.z*0.35),Vector3(0,top+0.1,size.z*0.28),Color("#c9d3d6")) # launch pad
	_box(body,Vector3(size.x*0.5,top*1.0,0.4),Vector3(0,-top*0.2,size.z*0.5+0.12),DARK) # hangar door
	_windows(body,size,3,top*0.55,1.8,1.0)
	_side_windows(body,size,0.0)
	_roof_vent(body,Vector3(size.x*0.28,top+0.9,size.z*0.25),Vector3(2.4,1.4,2.0))
	# Visible ribs on the hangar shutter and a framed approach light.
	for i in 4:
		_box(body,Vector3(size.x*0.48,0.12,0.12),Vector3(0,-top*0.65+i*top*0.23,size.z*0.5+0.38),STEEL)

static func _mine(body: Node3D, size: Vector3, top: float) -> void:
	# Headframe: two slanted legs and a wheel on top, over a dark shaft entrance.
	for sx in [-1.0,1.0]:
		_box(body,Vector3(0.9,14.0,0.9),Vector3(sx*2.4-size.x*0.15,top+6.6,-size.z*0.1),Color("#2f2517")).rotation.z = -sx*0.22
	_cylinder(body,2.0,0.8,Vector3(-size.x*0.15,top+13.4,-size.z*0.1),STEEL,Vector3(PI*0.5,0,0))
	_box(body,Vector3(size.x*0.3,top*1.1,0.4),Vector3(-size.x*0.15,-top*0.3,size.z*0.5+0.12),DARK) # shaft mouth
	# Ore bin and a gold pile on the side.
	_box(body,Vector3(5.0,3.0,5.0),Vector3(size.x*0.3,top+1.5,size.z*0.1),Color("#6b6a62"))
	var pile := PrismMesh.new()
	pile.size = Vector3(5.5,2.4,4.5)
	_add(body,pile,Vector3(size.x*0.3,top+4.2,size.z*0.1),GOLD)

# Oil Well: a lattice derrick tower with a pumpjack beam beside it.
static func _oil_well(body: Node3D, size: Vector3, top: float) -> void:
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			_box(body,Vector3(0.6,16.0,0.6),Vector3(sx*1.8,top+7.6,sz*1.8),Color("#2f2b26")).rotation = Vector3(sz*0.1,0,-sx*0.1)
	_box(body,Vector3(1.6,0.6,1.6),Vector3(0,top+15.6,0),STEEL)
	_box(body,Vector3(size.x*0.6,0.8,0.8),Vector3(size.x*0.15,top+3.2,size.z*0.32),Color("#8a6a2a")) # Pumpjack beam.
	_box(body,Vector3(0.8,3.0,0.8),Vector3(size.x*0.15,top+1.5,size.z*0.32),DARK)

# Refinery: two storage tanks and a flare stack on the roof.
static func _refinery(body: Node3D, size: Vector3, top: float) -> void:
	for sx in [-1.0,1.0]:
		_cylinder(body,3.4,5.0,Vector3(sx*size.x*0.25,top+2.5,-size.z*0.15),Color("#b9b6aa"))
	_cylinder(body,0.7,14.0,Vector3(size.x*0.38,top+7.0,size.z*0.3),Color("#3a3f45"))
	_box(body,Vector3(1.2,1.2,1.2),Vector3(size.x*0.38,top+14.6,size.z*0.3),Color("#e0742a"))

static func _center(body: Node3D, size: Vector3, top: float) -> void:
	# Tower crane: mast, jib, counterweight and hook line.
	_box(body,Vector3(1.2,13.0,1.2),Vector3(-size.x*0.3,top+6.5,-size.z*0.2),HAZARD)
	_box(body,Vector3(16.0,0.9,0.9),Vector3(-size.x*0.3+3.0,top+13.2,-size.z*0.2),HAZARD)
	_box(body,Vector3(2.6,1.8,1.8),Vector3(-size.x*0.3-4.6,top+12.2,-size.z*0.2),Color("#6e6e68"))
	_cylinder(body,0.06,6.0,Vector3(-size.x*0.3+9.0,top+10.0,-size.z*0.2),DARK)
	_box(body,Vector3(size.x*0.5,top*1.1,0.4),Vector3(size.x*0.1,-top*0.2,size.z*0.5+0.12),DARK) # gate
	_windows(body,size,4,top*0.6,2.0,1.4)
	_side_windows(body,size,top*0.55)
	_side_windows(body,size,-top*0.05)
	_box(body,Vector3(size.x+0.2,0.4,size.z+0.2),Vector3(0,top*0.2,0),STEEL)
	_roof_vent(body,Vector3(size.x*0.25,top+1.2,size.z*0.15),Vector3(5,2.0,3.5))
	_box(body,Vector3(size.x*0.55,0.6,3.0),Vector3(size.x*0.1,top*0.4,size.z*0.5+1.0),Color("#4e554f"))

static func _steel_mill(body: Node3D, size: Vector3, top: float) -> void:
	var plant := Node3D.new()
	plant.name = "SteelMillPlant"
	body.add_child(plant)
	for side in [-1.0,1.0]:
		_cylinder(plant,1.4,11.0,Vector3(side*size.x*0.26,top+5.5,-size.z*0.2),Color("#4c5050"))
		_cylinder(plant,1.8,0.65,Vector3(side*size.x*0.26,top+10.0,-size.z*0.2),STEEL)
		_box(plant,Vector3(6.0,3.8,6.0),Vector3(side*size.x*0.24,top+1.9,size.z*0.18),Color("#8d7360"))
	_box(plant,Vector3(size.x*0.65,4.8,0.4),Vector3(0,-top+2.4,size.z*0.5+0.2),DARK)
	for i in 7:
		_box(plant,Vector3(1.1,0.45,0.45),Vector3((i-3)*size.x*0.09,-top+0.3,size.z*0.5+0.4),HAZARD)

static func _chip_factory(body: Node3D, size: Vector3, top: float) -> void:
	var plant := Node3D.new()
	plant.name = "ChipFactoryCleanroom"
	body.add_child(plant)
	for x in [-size.x*0.25,size.x*0.25]:
		_roof_vent(plant,Vector3(x,top+1.4,-size.z*0.12),Vector3(6.0,2.2,7.0))
	_box(plant,Vector3(size.x*0.85,0.5,0.4),Vector3(0,top*0.4,size.z*0.5+0.2),Color("#90b6bc"))
	_windows(plant,size,5,0.0,2.3,1.6)
	_side_windows(plant,size,0.0)
	_box(plant,Vector3(3.2,3.6,0.4),Vector3(0,-top+1.8,size.z*0.5+0.3),GLASS)

# Open drill ground: low berm around it, target stakes on a firing line, a helipad, a few trees and a hill, plus a hut.
static func _training_complex(body: Node3D, size: Vector3, top: float) -> void:
	var berm := Color("#5d6648")
	for z in [-size.z*0.5,size.z*0.5]:
		_box(body,Vector3(size.x,1.0,1.0),Vector3(0,top+0.5,z),berm)
	for x in [-size.x*0.5,size.x*0.5]:
		_box(body,Vector3(1.0,1.0,size.z),Vector3(x,top+0.5,0),berm)
	for x in range(-24,25,12):
		_box(body,Vector3(0.4,2.4,0.4),Vector3(x,top+1.2,-size.z*0.38),STEEL)
		_box(body,Vector3(2.0,2.0,0.2),Vector3(x,top+2.6,-size.z*0.38),Color("#d9573e"))
	_cylinder(body,5.0,0.12,Vector3(size.x*0.28,top+0.12,size.z*0.22),Color("#4a4d48"))
	_box(body,Vector3(0.6,0.1,4.0),Vector3(size.x*0.28-1.4,top+0.22,size.z*0.22),Color("#d8d2c0"))
	_box(body,Vector3(0.6,0.1,4.0),Vector3(size.x*0.28+1.4,top+0.22,size.z*0.22),Color("#d8d2c0"))
	_box(body,Vector3(3.0,0.1,0.6),Vector3(size.x*0.28,top+0.22,size.z*0.22),Color("#d8d2c0"))
	for at in [Vector2(-0.38,0.3),Vector2(-0.3,0.38),Vector2(-0.42,0.15)]:
		_cylinder(body,0.3,3.0,Vector3(size.x*at.x,top+1.5,size.z*at.y),Color("#4b3a27"))
		_cylinder(body,2.0,2.5,Vector3(size.x*at.x,top+4.2,size.z*at.y),Color("#355a34"))
	_cylinder(body,8.0,2.0,Vector3(size.x*0.02,top+1.0,size.z*0.3),Color("#6a7554"))
	_box(body,Vector3(8.0,3.5,5.0),Vector3(-size.x*0.4,top+1.75,-size.z*0.12),Color("#7b8a63"))

static func _embassy(body: Node3D, size: Vector3, top: float) -> void:
	var roof := BoxMesh.new()
	roof.size = Vector3(size.x+1.0,1.0,size.z+1.0)
	_add(body,roof,Vector3(0,top+0.5,0),Color("#615b4d"))
	for x in [-size.x*0.32,-size.x*0.16,0.0,size.x*0.16,size.x*0.32]:
		_box(body,Vector3(0.45,top*0.8,0.45),Vector3(x,top*0.4,size.z*0.5+0.15),STEEL)
	_windows(body,size,3,top*0.45,1.4,1.2)
	_cylinder(body,0.1,6.0,Vector3(size.x*0.36,top+3.0,-size.z*0.28),STEEL)
	_box(body,Vector3(2.0,1.2,0.1),Vector3(size.x*0.36+1.0,top+5.0,-size.z*0.28),Color("#3f8f84"))
