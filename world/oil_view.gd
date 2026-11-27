extends Node3D

const Oil = preload("res://campaign/oil_network.gd")
const World = preload("res://shared/world.gd")
var world
var markers := {}
var pipe_nodes := {}
var red_pipe_nodes := {}
var _red_key := ""
var _revision := -1
var _network
var _buildings := ""
var preview := MeshInstance3D.new()

func _ready() -> void:
	preview.mesh = ImmediateMesh.new()
	preview.material_override = world._flat(Color("#c5f39c"))
	add_child(preview)

func _tube(parent: Node3D, from: Vector3, to: Vector3, built := true) -> void:
	var direction := to-from
	if direction.length() < 0.01: return
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.85
	mesh.bottom_radius = 0.85
	mesh.height = direction.length()
	mesh.radial_segments = 8
	node.mesh = mesh
	node.position = (from+to)*0.5
	node.quaternion = Quaternion(Vector3.UP,direction.normalized())
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#b99764") if built else Color(0.72,0.76,0.8,0.55) # Pale and see-through until built.
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if built else BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.45
	material.roughness = 0.65
	node.material_override = material
	parent.add_child(node)

func sync() -> void:
	var network = world.production_view.production.oil
	var present := {}
	for reservoir: Dictionary in network.reservoirs: present[reservoir.id] = true
	for id: String in markers.keys():
		if not present.has(id):
			remove_child(markers[id])
			markers[id].queue_free()
			markers.erase(id)
	network.discover(world.revealers())
	for reservoir: Dictionary in network.reservoirs:
		if not markers.has(reservoir.id):
			var root := Node3D.new()
			add_child(root)
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 9.0
			torus.outer_radius = 10.0
			torus.rings = 32
			torus.ring_segments = 6
			ring.mesh = torus
			ring.material_override = world._flat(Color("#d6a957"))
			root.add_child(ring)
			# A seep: a glossy black crude pool with a darker stained apron and two tar mounds, inside the marker ring.
			var apron := MeshInstance3D.new()
			var apron_mesh := CylinderMesh.new()
			apron_mesh.top_radius = 8.2
			apron_mesh.bottom_radius = 8.8
			apron_mesh.height = 0.12
			apron_mesh.radial_segments = 20
			apron.mesh = apron_mesh
			var stain := StandardMaterial3D.new()
			stain.albedo_color = Color("#2d281f")
			stain.roughness = 1.0
			apron.material_override = stain
			apron.position.y = -0.5
			root.add_child(apron)
			var pool := MeshInstance3D.new()
			var pool_mesh := CylinderMesh.new()
			pool_mesh.top_radius = 5.4
			pool_mesh.bottom_radius = 5.8
			pool_mesh.height = 0.14
			pool_mesh.radial_segments = 20
			pool.mesh = pool_mesh
			var crude := StandardMaterial3D.new()
			crude.albedo_color = Color("#0e0d0b")
			crude.metallic = 0.6
			crude.roughness = 0.12
			pool.material_override = crude
			pool.position = Vector3(-0.6,-0.38,0.4)
			root.add_child(pool)
			for mound: Vector3 in [Vector3(5.5,0,-4.0),Vector3(-4.6,0,-5.0)]:
				var tar := MeshInstance3D.new()
				var tar_mesh := SphereMesh.new()
				tar_mesh.radius = 1.7
				tar_mesh.height = 1.6
				tar.mesh = tar_mesh
				tar.material_override = crude
				tar.position = mound+Vector3(0,-0.4,0)
				root.add_child(tar)
			var label: Label3D = world._label("Oil reservoir",Vector3.ZERO,24,Color("#e9c889"))
			label.name = "Amount"
			label.visible = false # Hover only (world._sync_hover_labels).
			world.remove_child(label)
			root.add_child(label)
			label.position.y = 8.0
			markers[reservoir.id] = root
		markers[reservoir.id].position = world.ground(reservoir.position,0.6)
		var left: float = network.remaining(reservoir)
		var text := "Oil reservoir · mined out" if left <= 0.0 else "Oil reservoir · %d" % ceili(left)
		var label: Label3D = markers[reservoir.id].get_node("Amount")
		if label.text != text: label.text = text
		markers[reservoir.id].visible = reservoir.known or world.spectator_mode
	var buildings: Array = world.all_buildings().values().filter(func(b): return b.kind in ["oil_well","refinery"])
	var building_key := str(buildings.map(func(b): return [b.id,b.position]))
	if _network != network or _revision != network.revision or _buildings != building_key:
		_network = network
		_revision = network.revision
		_buildings = building_key
		for node: Node3D in pipe_nodes.values(): node.queue_free()
		pipe_nodes.clear()
		for cell: Vector2i in network.pipes:
			var root := Node3D.new()
			add_child(root)
			var at := Oil.centre(cell)
			var directions: Array = Oil.SIDES.filter(func(d): return network.pipes.has(cell+d))
			if directions.is_empty(): directions = [Vector2i.UP,Vector2i.DOWN]
			for direction: Vector2i in directions:
				var end := at+Vector2(direction)*Oil.SECTION*0.5
				_tube(root,world.ground(at,1.4),world.ground(end,1.4))
			pipe_nodes[cell] = root
		var planned: Dictionary = network.pipes.merged(network.sites)
		for cell: Vector2i in network.sites:
			var root := Node3D.new()
			add_child(root)
			var at := Oil.centre(cell)
			var directions: Array = Oil.SIDES.filter(func(d): return planned.has(cell+d))
			if directions.is_empty(): directions = [Vector2i.UP,Vector2i.DOWN]
			for direction: Vector2i in directions:
				_tube(root,world.ground(at,1.4),world.ground(at+Vector2(direction)*Oil.SECTION*0.5,1.4),false)
			pipe_nodes[cell] = root
		for building: Dictionary in buildings:
			var cell: Variant = Oil.tie_in(building,network.pipes)
			if cell != null:
				_tube(pipe_nodes[cell],world.ground(building.position,1.4),world.ground(Oil.centre(cell),1.4))
	_sync_red()
	var line: ImmediateMesh = preview.mesh
	line.clear_surfaces()
	var sections: Array = world.production_view.pipe_preview
	if world.production_view.placing == "pipeline" and sections.size() > 1:
		line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for cell: Vector2i in sections: line.surface_add_vertex(world.ground(Oil.centre(cell),3.0))
		line.surface_end()

# Enemy infrastructure uses current player sight, or full visibility in a model duel.
func enemy_pipe_visible(cell: Vector2i, revealers: Dictionary) -> bool:
	if world.spectator_mode: return true
	var at := World.to_metres(Oil.centre(cell))
	for revealer: Dictionary in revealers.values():
		if at.distance_to(revealer.at) <= float(revealer.sight): return true
	return false

func _sync_red() -> void:
	var production = world.commander.red_production if world.commander != null else null
	var key := "" if production == null else str([production.get_instance_id(),production.oil.revision])
	if key != _red_key:
		_red_key = key
		for node: Node3D in red_pipe_nodes.values(): node.queue_free()
		red_pipe_nodes.clear()
		if production != null:
			var network = production.oil
			for cell: Vector2i in network.pipes:
				var root := Node3D.new()
				add_child(root)
				var at := Oil.centre(cell)
				var directions: Array = Oil.SIDES.filter(func(d): return network.pipes.has(cell+d))
				if directions.is_empty(): directions = [Vector2i.UP,Vector2i.DOWN]
				for direction: Vector2i in directions:
					_tube(root,world.ground(at,1.4),world.ground(at+Vector2(direction)*Oil.SECTION*0.5,1.4))
				red_pipe_nodes[cell] = root
	if red_pipe_nodes.is_empty(): return
	var revealers: Dictionary = world.revealers()
	for cell: Vector2i in red_pipe_nodes:
		red_pipe_nodes[cell].visible = enemy_pipe_visible(cell,revealers)
