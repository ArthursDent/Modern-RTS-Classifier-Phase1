extends RefCounted

# Vehicle models, each a VehicleVisual so world.gd can animate it:
# front on -z, resting on y = 0, about the real size. Used for variants that shared the technical
# pickup model, the enemy armored raider and the artillery.
const B = preload("res://world/building_details.gd")
const Visual = preload("res://world/vehicle_visual.gd")
const TRACK := Color("#2a2b29")
const GLASS := Color("#1d2a33")
const STEEL := Color("#3d403c")
const YELLOW := Color("#d9a521")

const VARIANTS := ["bulldozer","breacher","miner","cargo_truck","bmp2","apc","bradley","abrams","ew_vehicle","s300"]
const SCENES := {
	"bulldozer":preload("res://assets/models/vehicles/bulldozer.glb"),
	"breacher":preload("res://assets/models/vehicles/breacher.glb"),
	"miner":preload("res://assets/models/vehicles/miner.glb"),
	"cargo_truck":preload("res://assets/models/vehicles/cargo_truck.glb"),
	"bmp2":preload("res://assets/models/vehicles/bmp2.glb"),
	"apc":preload("res://assets/models/vehicles/apc.glb"),
	"bradley":preload("res://assets/models/vehicles/bradley.glb"),
	"abrams":preload("res://assets/models/vehicles/abrams.glb"),
	"ew_vehicle":preload("res://assets/models/vehicles/ew_vehicle.glb"),
	"s300":preload("res://assets/models/vehicles/s300.glb"),
	"howitzer":preload("res://assets/models/vehicles/howitzer.glb"),
	"heavy_howitzer":preload("res://assets/models/vehicles/heavy_howitzer.glb"),
}
const PREFIXES := {"bulldozer":"BD","breacher":"BV","miner":"MN","cargo_truck":"CT","bmp2":"BM","apc":"AP","bradley":"BR","abrams":"AB","ew_vehicle":"EW","s300":"S3","howitzer":"HW","heavy_howitzer":"HH"}
static var team_paints := {}

# `variant` is a product id, or "howitzer" / "heavy_howitzer" for the artillery guns.
static func build(variant: String, hostile := false) -> Node3D:
	var key := variant if SCENES.has(variant) else "bmp2" # Enemy armored raider fallback.
	var prefix: String = PREFIXES[key]
	var v: Visual = Visual.new()
	var body: Node3D = SCENES[key].instantiate()
	body.name = "VehicleBody"
	_face_forward(body)
	v.add_child(body)
	v.hull = body.find_child(prefix+"_Hull",true,false)
	if key in ["abrams","bmp2","bradley","apc"]:
		v.turret = body.find_child(prefix+"_Turret",true,false)
		v.traverse_speed = {"abrams":1.6,"bmp2":2.6,"bradley":2.6,"apc":3.0}[key]
	# S-300's named Turret is an erector hinge, not a yawing gun turret.
	var barrel: Node3D = body.find_child(prefix+"_Barrel",true,false)
	if barrel != null:
		v.add_slide(barrel)
		v.recoil_distance = {"abrams":0.6,"bmp2":0.3,"bradley":0.3,"apc":0.15,"howitzer":0.5,"heavy_howitzer":0.7}[key]
		var tip: Node3D = body.find_child(prefix+"_Muzzle",true,false)
		v.make_muzzle(tip,Vector3.ZERO,{"abrams":0.352,"bmp2":0.198,"bradley":0.198,"apc":0.11,"howitzer":0.33,"heavy_howitzer":0.44}[key])
	if key == "miner" or key == "cargo_truck":
		for side: String in ["L","R"]:
			for i in 3:
				v.wheels.append(body.find_child(prefix+"_Wheel"+side+str(i),true,false))
		v.wheel_radius = 0.7 if key == "miner" else 0.55
	if key == "cargo_truck":
		v.cargo_node = body.find_child("CT_Cargo",true,false)
		if v.cargo_node != null:
			v.cargo_node.visible = false
	if key in ["howitzer","heavy_howitzer"]:
		v.gun_elevation = body.find_child(prefix+"_Elevation",true,false)
		v.gun_elevation_rest = v.gun_elevation.rotation.x
		for side in [-1.0,1.0]:
			var suffix := "L" if side < 0.0 else "R"
			var pivot := Node3D.new()
			pivot.name = "DeploymentBrace"+suffix
			pivot.position = Vector3(side*0.8,0.6,1.1)
			v.hull.add_child(pivot)
			# Imported trails share a single hull mesh; add articulated ground braces.
			B._box(pivot,Vector3(0.2,0.2,2.8),Vector3(0,0,1.4),Color("#555d46"))
			B._box(pivot,Vector3(0.65,0.18,0.6),Vector3(0,0,2.7),STEEL)
			v.gun_trails.append(pivot)
	_team_mark(v,key,hostile)
	return v

# Change the coordinate frame of pivots, preserving hierarchy and shared mesh/atlas resources.
# Mesh vertices remain in export coordinates, so meshes take the turn without its inverse.
# The result faces -Z with neutral hull/turret rest rotations and +Z barrel recoil, just like primitives.
static func _face_forward(node: Node3D) -> void:
	var turn := Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	node.transform = turn*node.transform if node is MeshInstance3D else turn*node.transform*turn.affine_inverse()
	for child in node.get_children():
		if child is Node3D: _face_forward(child)

static func _team_mark(v: Visual, key: String, hostile: bool) -> void:
	if not team_paints.has(hostile):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("#f07869") if hostile else Color("#76d6db")
		paint.roughness = 0.9
		team_paints[hostile] = paint
	var mark := MeshInstance3D.new()
	mark.name = "TeamMarking"
	var box := BoxMesh.new()
	box.size = Vector3(0.4,0.035,0.8)
	mark.mesh = box
	mark.material_override = team_paints[hostile]
	mark.position = {"bulldozer":Vector3(0,3.21,0.8),"breacher":Vector3(0.9,3.17,0.8),"miner":Vector3(0,3.18,-2.6),"cargo_truck":Vector3(0,2.85,-2.0),"bmp2":Vector3(0,1.81,2.0),"apc":Vector3(0,2.53,0.5),"bradley":Vector3(0,2.10,2.0),"abrams":Vector3(0,1.93,2.7),"ew_vehicle":Vector3(0,2.48,-2.1),"s300":Vector3(0.8,2.98,-2.7),"howitzer":Vector3(0,1.18,1.0),"heavy_howitzer":Vector3(0,1.18,1.0)}[key]
	v.hull.add_child(mark)

# Art-comparison fallback; normal world and production previews use build().
static func build_placeholder(variant: String, hostile := false) -> Node3D:
	var v: Visual = Visual.new()
	match variant:
		"bulldozer","breacher":
			_bulldozer(v)
		"miner":
			_miner(v)
		"s300":
			_s300(v)
		"ew_vehicle":
			_ew_vehicle(v)
		"apc":
			_apc(v,Color("#56624a") if not hostile else Color("#6a4a44"))
		"bradley":
			_ifv(v,Color("#6b6f55") if not hostile else Color("#6a4a44"),true)
		"abrams":
			_tank(v,Color("#6f6d4c") if not hostile else Color("#6a4a44"))
		"howitzer":
			_howitzer(v,false)
		"heavy_howitzer":
			_howitzer(v,true)
		_: # "bmp2", and the enemy armored raider.
			_ifv(v,Color("#5f6b4a") if not hostile else Color("#6a4a44"),false)
	return v

# A barrel along -z from `at`, carried on a slide that recoils. Returns the slide.
static func _barrel(v: Visual, parent: Node3D, radius: float, length: float, at: Vector3, color := STEEL) -> Node3D:
	var slide := Node3D.new()
	slide.position = at
	parent.add_child(slide)
	B._cylinder(slide,radius,length,Vector3(0,0,-length*0.5),color,Vector3(PI*0.5,0,0))
	v.add_slide(slide)
	if v.muzzle == null:
		v.make_muzzle(slide,Vector3(0,0,-length-0.15),radius*2.2)
	return slide

static func _tracks(r: Node3D, width: float, length: float, height: float, gap: float) -> void:
	for side in [-1.0,1.0]:
		B._box(r,Vector3(width,height,length),Vector3(side*gap,height*0.5,0),TRACK)

static func _hull(v: Visual) -> Node3D:
	var r := Node3D.new()
	v.add_child(r)
	v.hull = r
	return r

static func _bulldozer(v: Visual) -> void:
	var r := _hull(v)
	_tracks(r,0.95,5.0,1.2,1.5)
	B._box(r,Vector3(2.2,1.0,4.2),Vector3(0,1.3,0.2),YELLOW)
	B._box(r,Vector3(1.9,0.9,1.5),Vector3(0,1.55,-1.6),YELLOW) # Engine hood.
	B._box(r,Vector3(1.9,1.6,1.9),Vector3(0,2.6,0.9),YELLOW) # Cab.
	B._box(r,Vector3(1.6,0.9,0.1),Vector3(0,2.8,-0.08),GLASS)
	B._box(r,Vector3(2.0,0.15,2.1),Vector3(0,3.45,0.9),Color("#3b3b38")) # Roof.
	B._cylinder(r,0.12,1.2,Vector3(0.6,2.5,-1.7),Color("#2a2a28")) # Exhaust.
	B._box(r,Vector3(3.9,1.4,0.4),Vector3(0,1.0,-3.3),Color("#8d9097")) # Blade.
	for side in [-1.0,1.0]:
		B._box(r,Vector3(0.25,0.35,1.5),Vector3(side*1.6,0.9,-2.6),Color("#6e7075")) # Push arms.

static func _miner(v: Visual) -> void:
	var r := _hull(v)
	B._box(r,Vector3(2.0,0.6,6.6),Vector3(0,1.0,0),Color("#33342f")) # Chassis.
	for z in [-2.2,1.4,2.6]:
		for side in [-1.0,1.0]:
			var wheel := Node3D.new() # Rolls about x.
			wheel.position = Vector3(side*1.15,0.7,z)
			r.add_child(wheel)
			B._cylinder(wheel,0.7,0.6,Vector3.ZERO,TRACK,Vector3(0,0,PI*0.5))
			B._box(wheel,Vector3(0.7,0.2,0.2),Vector3(side*0.05,0.0,0.0),Color("#7a7a74")) # Hub bar, shows the roll.
			v.wheels.append(wheel)
	v.wheel_radius = 0.7
	B._box(r,Vector3(2.3,1.9,1.9),Vector3(0,2.2,-2.5),Color("#d97a21")) # Cab.
	B._box(r,Vector3(2.0,0.9,0.1),Vector3(0,2.5,-3.46),GLASS)
	var bed := B._box(r,Vector3(2.7,1.5,3.8),Vector3(0,2.1,1.3),Color("#c8631a"))
	bed.rotation.x = 0.08 # Tipper bed, slightly raised at the front.
	var pile := PrismMesh.new()
	pile.size = Vector3(2.4,0.9,3.2)
	B._add(r,pile,Vector3(0,3.2,1.4),B.GOLD) # Gold load.

static func _ew_vehicle(v: Visual) -> void:
	var r := _hull(v)
	var body := Color("#657165")
	B._box(r,Vector3(2.2,0.8,5.2),Vector3(0,1.0,0),body)
	B._box(r,Vector3(1.9,1.2,1.8),Vector3(0,1.8,1.25),Color("#737e71"))
	B._box(r,Vector3(1.7,0.75,2.1),Vector3(0,1.5,-1.25),Color("#4c594f")) # EW equipment rack.
	for side in [-1.0,1.0]:
		for z in [-1.6,1.7]:
			var wheel := Node3D.new()
			wheel.position = Vector3(side*1.2,0.7,z)
			r.add_child(wheel)
			B._cylinder(wheel,0.48,0.35,Vector3.ZERO,TRACK,Vector3(0,0,PI*0.5))
			v.wheels.append(wheel)
	v.wheel_radius = 0.48
	B._cylinder(r,0.06,1.3,Vector3(-0.45,2.45,-1.15),STEEL) # Signal mast.
	B._cylinder(r,0.42,0.12,Vector3(-0.45,3.1,-1.15),Color("#b8c2bb"))
	B._cylinder(r,0.07,0.7,Vector3(0.35,2.4,-1.15),STEEL)

static func _ifv(v: Visual, color: Color, boxy: bool) -> void:
	var r := _hull(v)
	_tracks(r,0.55,5.6,1.0,1.55)
	B._box(r,Vector3(2.8,1.1 if not boxy else 1.4,5.6),Vector3(0,1.2 if not boxy else 1.35,0),color)
	var nose := PrismMesh.new()
	nose.size = Vector3(2.8,0.9,1.0)
	B._add(r,nose,Vector3(0,1.15,-3.0),color,Vector3(PI*0.5,0,0)) # Sloped glacis.
	var top := 1.75 if not boxy else 2.05
	var turret := Node3D.new()
	turret.position = Vector3(-0.3,top+0.35,0.3)
	r.add_child(turret)
	v.turret = turret
	v.traverse_speed = 2.6
	B._box(turret,Vector3(1.8,0.8,2.2),Vector3.ZERO,color.darkened(0.12))
	_barrel(v,turret,0.09,3.0,Vector3(0,0.1,-1.0))
	v.recoil_distance = 0.3
	if boxy: # Bradley: TOW launcher box on the turret side.
		B._box(turret,Vector3(0.7,0.7,1.2),Vector3(1.2,0.25,0.0),STEEL)
	else: # BMP-2: ATGM rail on top.
		B._box(turret,Vector3(0.25,0.25,1.4),Vector3(0.8,0.6,-0.1),STEEL)
	B._box(turret,Vector3(0.5,0.3,0.5),Vector3(1.2,-0.2,0.6),color.darkened(0.25)) # Hatch.

# Armored Personnel Carrier: tall slab-sided troop compartment, sloped nose, a small machine-gun turret
# (the Technical's gun) and a rear ramp with roof hatches for the twelve riders.
static func _apc(v: Visual, color: Color) -> void:
	var r := _hull(v)
	_tracks(r,0.55,5.8,1.0,1.55)
	B._box(r,Vector3(2.9,1.9,5.8),Vector3(0,1.5,0.0),color) # Troop compartment.
	var nose := PrismMesh.new()
	nose.size = Vector3(2.9,1.1,1.1)
	B._add(r,nose,Vector3(0,1.35,-3.2),color,Vector3(PI*0.5,0,0))
	B._box(r,Vector3(2.5,0.12,3.4),Vector3(0,2.5,0.9),color.darkened(0.15)) # Roof plate.
	B._box(r,Vector3(0.9,0.12,0.9),Vector3(-0.8,2.58,1.7),color.darkened(0.3)) # Roof hatches.
	B._box(r,Vector3(0.9,0.12,0.9),Vector3(0.8,2.58,1.7),color.darkened(0.3))
	B._box(r,Vector3(2.2,1.5,0.15),Vector3(0,1.5,2.95),color.darkened(0.25)) # Rear ramp.
	var turret := Node3D.new()
	turret.position = Vector3(0.6,2.85,-0.9)
	r.add_child(turret)
	v.turret = turret
	v.traverse_speed = 3.0
	B._box(turret,Vector3(1.0,0.5,1.1),Vector3.ZERO,color.darkened(0.12))
	_barrel(v,turret,0.05,1.6,Vector3(0,0.08,-0.6))
	v.recoil_distance = 0.15

static func _tank(v: Visual, color: Color) -> void:
	var r := _hull(v)
	_tracks(r,0.75,7.6,1.2,1.7)
	B._box(r,Vector3(3.4,1.0,7.4),Vector3(0,1.4,0),color)
	B._box(r,Vector3(0.2,0.8,6.6),Vector3(-1.9,1.5,0),color.darkened(0.2)) # Side skirts.
	B._box(r,Vector3(0.2,0.8,6.6),Vector3(1.9,1.5,0),color.darkened(0.2))
	var wedge := PrismMesh.new()
	wedge.size = Vector3(3.2,0.8,1.8)
	B._add(r,wedge,Vector3(0,1.4,-4.0),color,Vector3(PI*0.5,0,0))
	var turret := Node3D.new()
	turret.position = Vector3(0,2.4,0.4)
	r.add_child(turret)
	v.turret = turret
	v.traverse_speed = 1.6
	B._box(turret,Vector3(3.0,1.0,3.6),Vector3.ZERO,color.lightened(0.04))
	B._box(turret,Vector3(2.0,0.6,1.2),Vector3(0,0.5,1.6),color.darkened(0.15)) # Bustle rack.
	_barrel(v,turret,0.16,5.4,Vector3(0,0.15,-1.8))
	v.recoil_distance = 0.6
	B._cylinder(turret,0.4,0.45,Vector3(0.9,0.65,0.5),STEEL) # Commander's cupola.
	B._cylinder(turret,0.05,1.1,Vector3(-1.2,1.0,1.2),STEEL) # Antenna.

# Towed howitzer: wheels, shield, cradle with an elevated barrel, split trails. Fires over the
# front (-z); the whole gun yaws to its target (world.gd), so there is no separate turret.
static func _howitzer(v: Visual, heavy: bool) -> void:
	var olive := Color("#55603f")
	var r := _hull(v)
	B._box(r,Vector3(2.0,0.5,2.6),Vector3(0,0.9,0.2),olive.darkened(0.1)) # Carriage.
	for side in [-1.0,1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(side*1.35,0.65,0.3)
		r.add_child(wheel)
		B._cylinder(wheel,0.65,0.35,Vector3.ZERO,TRACK,Vector3(0,0,PI*0.5))
		B._box(wheel,Vector3(0.45,0.2,0.2),Vector3(side*0.1,0,0),Color("#7a7a74"))
		v.wheels.append(wheel)
		# Split trail legs, splayed rearward, with a spade on the end.
		var leg := B._box(r,Vector3(0.35,0.3,4.2 if heavy else 3.4),Vector3(side*0.9,0.45,3.6 if heavy else 3.2),olive.darkened(0.2))
		leg.rotation.y = -side*0.28
		B._box(r,Vector3(0.6,0.5,0.25),Vector3(side*(1.9 if heavy else 1.6),0.35,5.5 if heavy else 4.7),STEEL)
	v.wheel_radius = 0.65
	B._box(r,Vector3(2.6,1.5,0.15),Vector3(0,1.9,-0.7),olive) # Gun shield.
	var elevation := Node3D.new() # Trunnion: tilts the barrel up about x.
	elevation.position = Vector3(0,1.6,-0.4)
	elevation.rotation.x = deg_to_rad(22.0)
	r.add_child(elevation)
	B._box(elevation,Vector3(0.7,0.6,1.8),Vector3(0,0,0.2),olive.darkened(0.15)) # Cradle.
	var length := 6.2 if heavy else 4.4
	_barrel(v,elevation,0.2 if heavy else 0.15,length,Vector3(0,0,-0.9),Color("#2f342c"))
	v.recoil_distance = 0.7 if heavy else 0.5

static func _s300(v: Visual) -> void:
	var r := _hull(v)
	B._box(r,Vector3(2.6,0.8,7.4),Vector3(0,1.2,0),Color("#59694d"))
	B._box(r,Vector3(2.5,1.6,1.9),Vector3(0,2.1,-2.6),Color("#6c7a60"))
	B._box(r,Vector3(2.1,0.7,0.1),Vector3(0,2.3,-3.58),GLASS)
	for side in [-1.0,1.0]:
		for z in [-2.5,-1.2,1.4,2.7]:
			B._cylinder(r,0.65,0.45,Vector3(side*1.4,0.7,z),TRACK,Vector3(0,0,PI*0.5))
	for x in [-0.55,0.55]:
		for z in [0.0,1.1]:
			B._cylinder(r,0.48,4.5,Vector3(x,3.7,z+0.4),Color("#849272"),Vector3(0.25,0,0))
