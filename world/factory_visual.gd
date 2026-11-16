extends RefCounted

# Render-only Kenney industrial-shell trial. Production still owns footprint,
# selection, construction progress, health and queues.
const SHELL = preload("res://assets/third_party/kenney_city_industrial/building-p.glb")

static func create(parent: Node3D, footprint: Vector3, ground_offset: float) -> Node3D:
	var root := Node3D.new()
	root.name = "FactoryVisual"
	parent.add_child(root)
	var shell: Node3D = SHELL.instantiate()
	shell.name = "IndustrialShell"
	root.add_child(shell)
	var bounds := _bounds(shell,Transform3D.IDENTITY)
	var factor := minf(footprint.x/bounds.size.x,footprint.z/bounds.size.z)
	factor = minf(factor,footprint.y/bounds.size.y)
	shell.scale = Vector3.ONE*factor
	shell.rotation.y = PI # Source bays face -Z; production bays face +Z.
	shell.position = Vector3(bounds.get_center().x*factor,ground_offset+0.15-bounds.position.y*factor,bounds.get_center().z*factor)
	var pad := MeshInstance3D.new()
	pad.name = "LevelFoundation"
	var box := BoxMesh.new()
	box.size = Vector3(footprint.x,maxf(0.4,ground_offset+0.15),footprint.z)
	pad.mesh = box
	pad.position.y = ground_offset+0.15-box.size.y*0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#686963")
	material.roughness = 0.95
	pad.material_override = material
	root.add_child(pad)
	return root

static func _bounds(node: Node3D, inherited: Transform3D) -> AABB:
	var local := inherited*node.transform
	var result := AABB()
	if node is MeshInstance3D:
		result = local*(node as MeshInstance3D).get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var next := _bounds(child,local)
			if next.size != Vector3.ZERO:
				result = next if result.size == Vector3.ZERO else result.merge(next)
	return result
