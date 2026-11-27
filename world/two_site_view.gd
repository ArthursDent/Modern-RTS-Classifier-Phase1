extends Node3D

# Development-map presentation only. Coordinates/height/classification come from
# the same definition as picking and movement; these nodes add no collision.
const Map = preload("res://shared/two_site_map.gd")
const Assets = preload("res://world/scenery_assets.gd")
const Openings = preload("res://world/terrain_openings.gd")
# Vertex-coloured ground that can be cut open over trenches and bunkers.
const GROUND_SHADER := """shader_type spatial;
varying vec3 v_vertex;
void vertex() {
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
var ground_material: ShaderMaterial
const METRES_PER_UNIT := 4000.0/960.0
const SHIFT := Vector2(1585,1250)
const GRID_M := 20.0
const GROUND_COLORS := {"Open": Color(0.32,0.39,0.22), "Woods": Color(0.18,0.29,0.14), "Hills": Color(0.43,0.44,0.27), "Mountain": Color(0.43,0.41,0.36)}
var tree_positions := PackedVector2Array()
var terrain_vertices := PackedVector3Array()
var active_site := ""
var capture_visuals := {}

func setup(game) -> void:
	name = "TwoSiteView"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	tree_positions.clear()
	capture_visuals.clear()
	active_site = str(game.map_site_id)
	var definition: Dictionary = Map.definition()
	var layout: Dictionary = definition.layout
	_build_ground(layout,definition.placement)
	_build_references(layout)
	_build_trees(layout)

func _position(m: Vector2, lift := 0.0) -> Vector3:
	return Vector3(m.x,Map.height_at(m)+lift,m.y)

func _material(color: Color, unshaded := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return material

# The regular grid is augmented at every hill crest and mountain edge. This
# preserves the exact 15m peaks and prevents triangles spanning an entire outcrop.
func _axes(layout: Dictionary, placement: Dictionary) -> Array:
	var xs: Array[float] = []
	var zs: Array[float] = []
	for i in range(301):
		xs.append(i*GRID_M)
		zs.append(i*GRID_M)
	for area in layout.capture_area_terrain:
		for hill in area.hilltops:
			xs.append(float(hill.center[0])+SHIFT.x)
			zs.append(float(hill.center[1])+SHIFT.y)
	_collect_edges(placement,xs,zs)
	xs.sort()
	zs.sort()
	var unique_x: Array[float] = []
	var unique_z: Array[float] = []
	for x in xs:
		if unique_x.is_empty() or absf(x-unique_x[-1]) > 0.001: unique_x.append(x)
	for z in zs:
		if unique_z.is_empty() or absf(z-unique_z[-1]) > 0.001: unique_z.append(z)
	return [unique_x,unique_z]

func _collect_edges(value, xs: Array[float], zs: Array[float]) -> void:
	if value is Dictionary:
		if value.has("proposed_mountain_extent_m"):
			var extent: Array = value.proposed_mountain_extent_m
			# Canonical extents are [xmin,ymin,xmax,ymax].
			for edge in [float(extent[0])+SHIFT.x,float(extent[2])+SHIFT.x]:
				for offset in [-1.0,0.0,1.0]: xs.append(clampf(edge+offset,0,6000))
			for edge in [float(extent[1])+SHIFT.y,float(extent[3])+SHIFT.y]:
				for offset in [-1.0,0.0,1.0]: zs.append(clampf(edge+offset,0,6000))
		for child in value.values(): _collect_edges(child,xs,zs)
	elif value is Array:
		for child in value: _collect_edges(child,xs,zs)

func _build_ground(layout: Dictionary, placement: Dictionary) -> void:
	var axes := _axes(layout,placement)
	var xs: Array = axes[0]
	var zs: Array = axes[1]
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for z in zs:
		for x in xs:
			var m := Vector2(x,z)
			vertices.append(_position(m))
			colors.append(GROUND_COLORS.get(Map.terrain_at(m/METRES_PER_UNIT),GROUND_COLORS.Open))
	for row in range(zs.size()-1):
		for col in range(xs.size()-1):
			var a: int = row*xs.size()+col
			var b: int = a+xs.size()
			# Godot's front faces use clockwise winding from above.
			indices.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface := SurfaceTool.new()
	surface.create_from(source,0)
	surface.generate_normals()
	var ground := MeshInstance3D.new()
	ground.name = "ContinuousGround"
	ground.mesh = surface.commit()
	var shader := Shader.new()
	shader.code = GROUND_SHADER.replace(Openings.MARK,Openings.CODE)
	ground_material = ShaderMaterial.new()
	ground_material.shader = shader
	ground.material_override = ground_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	terrain_vertices = vertices
	set_meta("ground_extent_m",Vector2(6000,6000))

func _line(id: String, points: PackedVector2Array, color: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	for i in range(points.size()-1):
		var steps := maxi(1,ceili(points[i].distance_to(points[i+1])/10.0))
		for j in steps:
			surface.add_vertex(_position(points[i].lerp(points[i+1],float(j)/steps),0.7))
			surface.add_vertex(_position(points[i].lerp(points[i+1],float(j+1)/steps),0.7))
	var line := MeshInstance3D.new()
	line.name = id
	line.mesh = surface.commit()
	line.material_override = _material(color,true)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	return line

func _square(id: String, center: Vector2, side: float, color: Color) -> void:
	var r := side*0.5
	_line(id,PackedVector2Array([center+Vector2(-r,-r),center+Vector2(r,-r),center+Vector2(r,r),center+Vector2(-r,r),center+Vector2(-r,-r)]),color).set_meta("side_m",side)

func _label(id: String, text: String, at: Vector2, color: Color) -> void:
	var label := Label3D.new()
	label.name = id
	label.text = text
	label.position = _position(at,12)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.8
	label.font_size = 32
	label.modulate = color
	label.no_depth_test = true
	add_child(label)

func _build_references(layout: Dictionary) -> void:
	for site in layout.sites:
		var id := str(site.id)
		var center := Map.site_anchor(id)*METRES_PER_UNIT
		var selected := id == active_site
		var color := Color(0.35,0.65,1.0) if site.faction == "blue" else Color(1.0,0.4,0.35)
		if selected: color = Color(1.0,0.88,0.25)
		_square(id+"Territory",center,float(layout.fixed_territory_side),color.darkened(0.25))
		_square(id+"Clearing",center,float(layout.build_area_side),color)
		_label(id+"Label",id.replace("_"," ").capitalize()+ (" • ACTIVE" if selected else " • reference"),center+Vector2(0,-340),color)
	for hub: Dictionary in Map.definition().placement.map_edit_20261126.export_hubs:
		var from := Map.point([hub.extent_m[0],hub.extent_m[1]])*METRES_PER_UNIT
		var to := Map.point([hub.extent_m[2],hub.extent_m[3]])*METRES_PER_UNIT
		var hub_color := Color(0.4,0.65,1.0)
		_line(str(hub.site)+"ExportHub",PackedVector2Array([from,Vector2(to.x,from.y),to,Vector2(from.x,to.y),from]),hub_color)
		_label(str(hub.site)+"ExportHubLabel","Export Hub",(from+to)*0.5+Vector2(0,-90),hub_color)
	for point in layout.capture_sites:
		var center := Map.point(point.center)*METRES_PER_UNIT
		var circle := PackedVector2Array()
		var radius: float = layout.capture_rules.radius_m
		for i in range(65): circle.append(center+Vector2.from_angle(TAU*i/64.0)*radius)
		_line(str(point.id)+"Exclusion",circle,Color(0.95,0.82,0.35)).set_meta("radius_m",radius)
		var pole := MeshInstance3D.new()
		pole.name = str(point.id)+"Flag"
		var mesh := CylinderMesh.new()
		mesh.height = 15
		mesh.top_radius = 0.45
		mesh.bottom_radius = 0.45
		pole.mesh = mesh
		pole.material_override = _material(Color(0.8,0.8,0.77))
		pole.position = _position(center,7.5)
		add_child(pole)
		var flag := MeshInstance3D.new()
		var cloth := BoxMesh.new()
		cloth.size = Vector3(8,4,0.12)
		flag.mesh = cloth
		flag.material_override = _material(Color(0.93,0.93,0.85))
		flag.position = Vector3(4,4.5,0)
		pole.add_child(flag)
		var label := Label3D.new()
		label.name = str(point.id)+"Label"
		label.text = "Neutral • "+str(point.id).replace("_"," ")
		label.position = _position(center+Vector2(0,65),12)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.8
		label.font_size = 32
		label.modulate = Color(0.95,0.9,0.65)
		label.no_depth_test = true
		add_child(label)
		capture_visuals[str(point.id)] = {"cloth":flag,"label":label}

func sync_capture_points(points: Array) -> void:
	for point: Dictionary in points:
		var id := str(point.id)
		if not capture_visuals.has(id):
			continue
		var visual: Dictionary = capture_visuals[id]
		var cloth: MeshInstance3D = visual.cloth
		var label: Label3D = visual.label
		var owner: String = point.get("owner","")
		var cloth_color := Color(0.93,0.93,0.85)
		var label_color := Color(0.95,0.9,0.65)
		var owner_text := "Neutral"
		if owner == "blue":
			cloth_color = Color(0.28,0.65,0.95)
			label_color = Color(0.55,0.84,1.0)
			var site_id: String = point.get("credited_site_id","")
			owner_text = site_id.replace("_"," ").capitalize() if site_id != "" else "Blue"
		elif owner == "red":
			cloth_color = Color(0.9,0.35,0.3)
			label_color = Color(1.0,0.58,0.52)
			var site_id: String = point.get("credited_site_id","")
			owner_text = site_id.replace("_"," ").capitalize() if site_id != "" else "Red"
		var mat := cloth.material_override as StandardMaterial3D
		if mat != null and mat.albedo_color != cloth_color:
			mat.albedo_color = cloth_color
		var text := "%s • %s" % [owner_text,id.replace("_"," ")]
		if point.get("contested",false):
			text += " · Contested"
		elif point.get("capturing_side","") != "":
			text += " · %s %d%%" % [String(point.capturing_side).capitalize(),roundi(float(point.get("progress",0.0))/30.0*100.0)]
		if label.text != text:
			label.text = text
		if label.modulate != label_color:
			label.modulate = label_color

func _build_trees(layout: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2251126
	var transforms: Array[Transform3D] = []
	for area in layout.capture_area_terrain:
		for patch in area.woodland_patches:
			var center := Map.point(patch.center)*METRES_PER_UNIT
			var radii := Vector2(patch.radii[0],patch.radii[1])
			for i in range(128):
				var offset := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*0.98
				var m := center+offset*radii
				if Map.terrain_at(m/METRES_PER_UNIT) != "Woods": continue
				tree_positions.append(m)
				var size := rng.randf_range(13,22)
				transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),_position(m)))
	# The drawn woods: one tree to about 400 square metres.
	for outline: Array in Map.definition().placement.map_edit_20261126.woods_m:
		var box := Rect2(Map.point(outline[0])*METRES_PER_UNIT,Vector2.ZERO)
		for vertex: Array in outline: box = box.expand(Map.point(vertex)*METRES_PER_UNIT)
		for i in int(box.get_area()/400.0):
			var m := box.position+Vector2(rng.randf(),rng.randf())*box.size
			if Map.terrain_at(m/METRES_PER_UNIT) != "Woods": continue
			tree_positions.append(m)
			var size := rng.randf_range(13,22)
			transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),_position(m)))
	var instances := MultiMeshInstance3D.new()
	instances.name = "ApprovedWoodlandTrees"
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Assets.tree(4).far
	multimesh.instance_count = transforms.size()
	for i in transforms.size(): multimesh.set_instance_transform(i,transforms[i])
	instances.multimesh = multimesh
	add_child(instances)
