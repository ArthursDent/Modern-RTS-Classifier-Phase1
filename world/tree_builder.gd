extends RefCounted

# Procedural trees from CC0 photo cards (ambientCG PineNeedles001, LeafSet009 and Bark014/Bark012; see
# assets/third_party/ambientcg/SOURCE.md). Every mesh is one unit tall with its trunk base at the origin,
# so a placement scale is the tree's height in metres. `detail` 0 is the near mesh, 1 the far one.
#   conifer   trunk plus whorls of needle sprays
#   broadleaf trunk plus a crown of individual leaves
#   shrub     a low mound of leaves with no trunk
const NEEDLES := "res://assets/third_party/ambientcg/tree_needles.png"
const LEAVES := "res://assets/third_party/ambientcg/tree_leaves.png"
const BARK_FIR := "res://assets/third_party/ambientcg/bark_fir.png"
const BARK_OAK := "res://assets/third_party/ambientcg/bark_oak.png"
const SHADER := "res://world/foliage.gdshader"

# Needle sprays on the atlas as pixel rectangles (x0, y0, x1, y1); each spray's root is its left edge.
const SPRAYS := [[30,35,450,155],[20,235,560,425],[30,505,495,760],[20,835,505,930],[520,80,960,160],
	[600,220,940,320],[595,355,985,445],[575,520,1000,645],[560,655,1000,705],[575,815,975,930]]
const ATLAS := 1024.0

static var _materials := {}

static func _foliage_material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var material := ShaderMaterial.new()
		material.shader = load(SHADER)
		if kind == "needles":
			material.set_shader_parameter("atlas",load(NEEDLES))
			material.set_shader_parameter("tint",Color("#2f4a2c"))
			material.set_shader_parameter("dry_tint",Color("#3a5230"))
			material.set_shader_parameter("grey",0.9)
			material.set_shader_parameter("cutoff",0.3)
		else:
			material.set_shader_parameter("atlas",load(LEAVES))
			material.set_shader_parameter("tint",Color("#33552a"))
			material.set_shader_parameter("dry_tint",Color("#5b6a2a"))
			material.set_shader_parameter("grey",0.25)
			material.set_shader_parameter("cutoff",0.4)
		_materials[kind] = material
	return _materials[kind]

static func _trunk_material(bark: String) -> StandardMaterial3D:
	var key := "trunk_"+bark
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(bark)
		material.albedo_color = Color(0.62,0.58,0.55)
		material.roughness = 1.0
		_materials[key] = material
	return _materials[key]

# Build one tree variant. `seed_value` makes the shape reproducible.
static func build(kind: String, seed_value: int, detail: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value*7919+detail
	var mesh := ArrayMesh.new()
	match kind:
		"conifer":
			_trunk(mesh,rng,0.022,0.002,0.97,6 if detail == 0 else 4,BARK_FIR,0.0)
			_conifer_foliage(mesh,rng,detail)
		"broadleaf":
			var lean := rng.randf_range(-0.03,0.03)
			_trunk(mesh,rng,0.04,0.01,0.62,7 if detail == 0 else 4,BARK_OAK,lean)
			_leaf_crown(mesh,rng,Vector3(lean,0.68,0.0),Vector3(0.30,0.28,0.30),320 if detail == 0 else 70,0.075 if detail == 0 else 0.17)
		_:
			_leaf_crown(mesh,rng,Vector3(0.0,0.45,0.0),Vector3(0.5,0.4,0.5),90 if detail == 0 else 18,0.12 if detail == 0 else 0.26)
	return mesh

static func _trunk(mesh: ArrayMesh, rng: RandomNumberGenerator, base_radius: float, top_radius: float, height: float, sides: int, bark: String, lean: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 3
	for ring in rings:
		var y0 := height*float(ring)/rings
		var y1 := height*float(ring+1)/rings
		var r0 := lerpf(base_radius,top_radius,float(ring)/rings)
		var r1 := lerpf(base_radius,top_radius,float(ring+1)/rings)
		var x0 := lean*y0/height
		var x1 := lean*y1/height
		for side in sides:
			var a0 := TAU*float(side)/sides
			var a1 := TAU*float(side+1)/sides
			var p := [Vector3(x0+cos(a0)*r0,y0,sin(a0)*r0),Vector3(x0+cos(a1)*r0,y0,sin(a1)*r0),
				Vector3(x1+cos(a1)*r1,y1,sin(a1)*r1),Vector3(x1+cos(a0)*r1,y1,sin(a0)*r1)]
			var uv := [Vector2(float(side)/sides,y0*5.0),Vector2(float(side+1)/sides,y0*5.0),
				Vector2(float(side+1)/sides,y1*5.0),Vector2(float(side)/sides,y1*5.0)]
			for k: int in [0,2,1,0,3,2]:
				tool.set_uv(uv[k])
				tool.set_normal(Vector3(p[k].x-x0,0.0,p[k].z).normalized())
				tool.add_vertex(p[k])
	tool.index() # Reuse identical triangle corners.
	tool.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count()-1,_trunk_material(bark))

# Whorls of needle sprays: each branch is a few cards fanned around its axis.
static func _conifer_foliage(mesh: ArrayMesh, rng: RandomNumberGenerator, detail: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 14 if detail == 0 else 8
	var per_tier := 9 if detail == 0 else 6
	var fans := 3 if detail == 0 else 2
	for tier in tiers:
		var t := float(tier)/float(tiers-1)
		var y := lerpf(0.13,0.97,t)
		var reach := 0.3*pow(1.0-t,0.85)+0.03
		var count := maxi(4,roundi(per_tier*(1.0-0.45*t)))
		var around := rng.randf()*TAU
		for branch in count:
			var yaw := around+TAU*float(branch)/count+rng.randf_range(-0.2,0.2)
			var droop := lerpf(-0.5,0.2,t)+rng.randf_range(-0.1,0.1)
			var axis := Vector3(cos(yaw)*cos(droop),sin(droop),sin(yaw)*cos(droop))
			var length := reach*rng.randf_range(0.95,1.35)*(1.0 if detail == 0 else 1.5)
			var origin := Vector3(0.0,y+rng.randf_range(-0.012,0.012),0.0)
			var side := axis.cross(Vector3.UP).normalized()
			var up := side.cross(axis).normalized()
			var spray: Array = SPRAYS[rng.randi()%SPRAYS.size()]
			var u0: float = spray[0]/ATLAS
			var v0: float = spray[1]/ATLAS
			var u1: float = spray[2]/ATLAS
			var v1: float = spray[3]/ATLAS
			var width := length*float(spray[3]-spray[1])/float(spray[2]-spray[0])*1.5
			for fan in fans:
				var roll := PI*float(fan)/fans+rng.randf_range(-0.2,0.2)
				var lateral := (side*cos(roll)+up*sin(roll))*width*0.5
				var corners := [origin-lateral,origin+axis*length-lateral,origin+axis*length+lateral,origin+lateral]
				var uvs := [Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0),Vector2(u0,v0)]
				var reds := [0.0,1.0,1.0,0.0]
				var ao := lerpf(0.55,1.0,t)
				for k: int in [0,1,2,0,2,3]:
					tool.set_color(Color(reds[k],ao,0.0))
					tool.set_uv(uvs[k])
					tool.add_vertex(corners[k])
	# A leader spike so the top is not bare.
	tool.index() # Reuse identical triangle corners.
	tool.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count()-1,_foliage_material("needles"))

# Individual leaf cards scattered through an ellipsoid, mostly toward its surface.
static func _leaf_crown(mesh: ArrayMesh, rng: RandomNumberGenerator, centre: Vector3, radii: Vector3, count: int, size: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for leaf in count:
		var dir := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var radius := pow(rng.randf(),0.33)*rng.randf_range(0.65,1.0)
		var pos := centre+dir*radii*radius
		if pos.y < centre.y-radii.y*0.55:
			pos.y = centre.y-radii.y*0.55+rng.randf()*0.03
		var normal := (dir+Vector3(rng.randf_range(-0.6,0.6),0.5,rng.randf_range(-0.6,0.6))).normalized()
		var side := normal.cross(Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(normal).normalized()
		var scale := size*rng.randf_range(0.8,1.25)
		var cell := rng.randi()%6
		var u0 := float(cell%3)/3.0
		var v0 := float(cell/3)/2.0
		var corners := [pos-side*scale*0.5-up*scale*0.5,pos+side*scale*0.5-up*scale*0.5,pos+side*scale*0.5+up*scale*0.5,pos-side*scale*0.5+up*scale*0.5]
		var uvs := [Vector2(u0,v0+0.5),Vector2(u0+1.0/3.0,v0+0.5),Vector2(u0+1.0/3.0,v0),Vector2(u0,v0)]
		var red := clampf((pos.y-centre.y+radii.y)/(2.0*radii.y),0.0,1.0)
		var ao := lerpf(0.5,1.0,red)
		for k: int in [0,1,2,0,2,3]:
			tool.set_color(Color(red,ao,0.0))
			tool.set_uv(uvs[k])
			tool.add_vertex(corners[k])
	tool.index() # Reuse identical triangle corners.
	tool.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count()-1,_foliage_material("leaves"))
