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

static func decorate(body: MeshInstance3D, kind: String, size: Vector3, height: float) -> void:
	var top := height*0.5
	match kind:
		"barracks":
			_barracks(body,size,top)
		"vehicle_factory", "artillery_factory", "munitions_foundry":
			_factory(body,size,top)
		"uav_factory":
			_uav(body,size,top)
		"gold_mine", "iron_mine", "rare_earth_mine":
			_mine(body,size,top)
		"construction_center":
			_center(body,size,top)
		"embassy":
			_embassy(body,size,top)
		"oil_well":
			_oil_well(body,size,top)
		"refinery":
			_refinery(body,size,top)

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
		_box(body,Vector3(width,height,0.3),Vector3(x,y,size.z*0.5+0.1),GLASS)

static func _barracks(body: Node3D, size: Vector3, top: float) -> void:
	var roof := PrismMesh.new()
	roof.size = Vector3(size.x+1.2,3.2,size.z+1.2)
	_add(body,roof,Vector3(0,top+1.6,0),Color("#4f5b3f"))
	_windows(body,size,5,top*0.25,2.0,1.8)
	_box(body,Vector3(2.6,3.6,0.4),Vector3(0,-top+1.8+0.1,size.z*0.5+0.1),DARK) # door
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

static func _embassy(body: Node3D, size: Vector3, top: float) -> void:
	var roof := BoxMesh.new()
	roof.size = Vector3(size.x+1.0,1.0,size.z+1.0)
	_add(body,roof,Vector3(0,top+0.5,0),Color("#615b4d"))
	for x in [-size.x*0.32,-size.x*0.16,0.0,size.x*0.16,size.x*0.32]:
		_box(body,Vector3(0.45,top*0.8,0.45),Vector3(x,top*0.4,size.z*0.5+0.15),STEEL)
	_windows(body,size,3,top*0.45,1.4,1.2)
	_cylinder(body,0.1,6.0,Vector3(size.x*0.36,top+3.0,-size.z*0.28),STEEL)
	_box(body,Vector3(2.0,1.2,0.1),Vector3(size.x*0.36+1.0,top+5.0,-size.z*0.28),Color("#3f8f84"))
