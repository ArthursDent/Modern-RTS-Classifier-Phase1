extends RefCounted
# Metre-scale field works. All meshes are direct children so placement-ghost
# tinting and construction progress continue to use the normal world path.

static func make(kind: String, cell_metres: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Defense_" + kind
	match kind:
		"wall": _wall(root, cell_metres)
		"trench", "dug_in": _trench(root, cell_metres)
		"minefield": _minefield(root, cell_metres)
	return root

static func _material(color: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.94
	return mat

static func _box(root: Node3D, label: String, size: Vector3, at: Vector3, color: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.set_meta("detail", label)
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	root.add_child(node)
	return node

static func _disc(root: Node3D, label: String, radius: float, height: float, at: Vector3, color: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.set_meta("detail", label)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.9
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	root.add_child(node)

static func _wall(root: Node3D, cell: float) -> void:
	var half := cell * 0.5 - 0.55
	var bays := maxi(2, int(cell / 5.0))
	var bay := half * 2.0 / bays
	for edge in 4:
		for i in bays:
			var along := -half + bay * (i + 0.5)
			var at := Vector3(along, 1.3, -half)
			var size := Vector3(bay - 0.045, 2.6, 0.4)
			if edge == 1: at.z = half
			if edge >= 2:
				at = Vector3(-half if edge == 2 else half, 1.3, along)
				size = Vector3(0.4, 2.6, bay - 0.045)
			_box(root, "ConcretePanel", size, at, "#96958a" if i % 3 else "#84867c")
			var foot := Vector3(size.x, 0.22, 0.55) if edge < 2 else Vector3(0.55, 0.22, size.z)
			_box(root, "Footing", foot, Vector3(at.x, 0.11, at.z), "#77796f")
			var cap := Vector3(size.x + 0.025, 0.12, 0.48) if edge < 2 else Vector3(0.48, 0.12, size.z + 0.025)
			_box(root, "Coping", cap, Vector3(at.x, 2.66, at.z), "#b0afa1")
		# Fine wire on slender angled brackets, with two strands.
		for j in bays + 1:
			var along := -half + j * bay
			var at := Vector3(along, 2.95, -half if edge == 0 else half)
			if edge >= 2: at = Vector3(-half if edge == 2 else half, 2.95, along)
			_box(root, "WireBracket", Vector3(0.045, 0.62, 0.045), at, "#494d47")
		for y in [2.87, 3.16]:
			var at := Vector3(0, y, -half if edge == 0 else half)
			var size := Vector3(half * 2.0, 0.025, 0.025)
			if edge >= 2:
				at = Vector3(-half if edge == 2 else half, y, 0)
				size = Vector3(0.025, 0.025, half * 2.0)
			_box(root, "Wire", size, at, "#55584f")

static func _trench(root: Node3D, cell: float) -> void:
	# Terrain is not excavated: a dark floor and low revetments imply depth.
	# Three traverses break the silhouette of a straight, exposed ditch.
	var length := minf(cell - 8.0, 72.0) / 3.0
	for segment in 3:
		var x := (segment - 1) * length
		var z := 0.0 if segment % 2 == 0 else 2.5
		_box(root, "TrenchFloor", Vector3(length + 0.1, 0.06, 2.1), Vector3(x, 0.045, z), "#24241b")
		for side in [-1.0, 1.0]:
			_box(root, "EarthParapet", Vector3(length, 0.38, 0.85), Vector3(x, 0.19, z + side * 1.65), "#665a3f")
			_box(root, "TimberRevetment", Vector3(length, 0.48, 0.12), Vector3(x, 0.25, z + side * 1.07), "#766548")
			var count := maxi(2, int(length / 1.25))
			for i in count:
				var bx := x - length * 0.5 + (i + 0.5) * length / count
				var bag := _box(root, "Sandbag", Vector3(length / count - 0.08, 0.28, 0.55), Vector3(bx, 0.49, z + side * 1.48), "#9a906d" if i % 3 else "#887e5f")
				bag.rotation.y = sin(i * 2.1) * 0.045
				if i % 3 == 0:
					_box(root, "RevetmentStake", Vector3(0.12, 0.64, 0.13), Vector3(bx, 0.32, z + side * 0.98), "#4e4633")
		for i in maxi(2, int(length / 2.0)):
			_box(root, "Duckboard", Vector3(1.55, 0.06, 1.5), Vector3(x - length * 0.5 + 1.0 + i * 2.0, 0.10, z), "#625a42")
	# Dark connecting passages at the two doglegs.
	for x in [-length * 0.5, length * 0.5]:
		_box(root, "Traverse", Vector3(1.8, 0.07, 4.6), Vector3(x, 0.06, 1.25), "#29281e")

static func _minefield(root: Node3D, cell: float) -> void:
	var half := cell * 0.5 - 0.6
	for side in [-1.0, 1.0]:
		for i in 7:
			var along := lerpf(-half, half, i / 6.0)
			for at: Vector3 in [Vector3(along, 0.55, side * half), Vector3(side * half, 0.55, along)]:
				_box(root, "MarkerStake", Vector3(0.065, 1.1, 0.065), at, "#93866b")
		_box(root, "WarningCord", Vector3(half * 2.0, 0.035, 0.025), Vector3(0, 0.92, side * half), "#c5b98d")
		_box(root, "WarningCord", Vector3(0.025, 0.035, half * 2.0), Vector3(side * half, 0.92, 0), "#c5b98d")
		for axis in 2:
			var at := Vector3(0, 0.83, side * half) if axis == 0 else Vector3(side * half, 0.83, 0)
			_box(root, "WarningSign", Vector3(0.9, 0.6, 0.035) if axis == 0 else Vector3(0.035, 0.6, 0.9), at, "#a74432")
			# Pale X is readable from both sides without fonts or textures.
			for angle in [-0.65, 0.65]:
				var mark := _box(root, "WarningCross", Vector3(0.55, 0.075, 0.05) if axis == 0 else Vector3(0.05, 0.075, 0.55), at, "#e2d8b3")
				if axis == 0: mark.rotation.z = angle
				else: mark.rotation.x = angle
	for row in 4:
		for column in 5:
			var x := (column - 2) * cell * 0.155 + sin(row * 7.0 + column) * 1.2
			var z := (row - 1.5) * cell * 0.20 + cos(column * 4.0 + row) * 1.2
			_disc(root, "DisturbedSoil", 0.68, 0.035, Vector3(x, 0.025, z), "#665b41")
			_disc(root, "BuriedMine", 0.23, 0.07, Vector3(x, 0.065, z), "#5a6044")
			_disc(root, "PressurePlate", 0.12, 0.025, Vector3(x, 0.108, z), "#717357")
