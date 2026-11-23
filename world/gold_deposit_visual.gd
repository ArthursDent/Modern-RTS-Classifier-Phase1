extends RefCounted

# One shared, two-surface outcrop; all geometry stays inside the 28 x 22 m
# interaction footprint. Presentation only: no collision or simulation state.
# Gold, iron and rare earth share the outcrop shape and differ in rock, ore colour and finish (user, 2026-11-22).
const LOOKS := {
	"gold": {"rock":"#706b60","ore":"#e6b94c","metal":0.55},
	"iron": {"rock":"#55504b","ore":"#a9482a","metal":0.3}, # Dark rock with rust-red banded ore.
	"rare_earth": {"rock":"#3f4552","ore":"#8d74e0","metal":0.7}, # Slate with violet crystal veins.
}
static var _meshes := {}

static func build(resource := "gold") -> MeshInstance3D:
	if not _meshes.has(resource):
		_meshes[resource] = _build_mesh(LOOKS[resource])
	var visual := MeshInstance3D.new()
	visual.mesh = _meshes[resource]
	return visual

static func _material(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9 if metallic == 0.0 else 0.48
	material.metallic = metallic
	material.vertex_color_use_as_albedo = true
	return material

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
	surface.set_color(shade)
	# Upward winding; separate vertices retain the chipped, flat rock faces.
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)

static func _build_mesh(look: Dictionary) -> ArrayMesh:
	var rock := SurfaceTool.new()
	var ore := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	ore.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock.set_material(_material(Color(look.rock)))
	ore.set_material(_material(Color(look.ore),look.metal))
	# Offset layered mounds give an exposed ore bed rather than a stockpile of bars.
	var mounds := [Vector4(-6.0,-2.0,7.5,4.0),Vector4(3.5,2.3,8.2,5.0),Vector4(8.0,-5.0,4.6,2.6),Vector4(-8.0,6.0,4.0,2.0)]
	for m in mounds:
		var crown := Vector3(m.x+0.6,m.w,m.y-0.4)
		for i in 9:
			var angle := TAU*float(i)/9.0
			var next := TAU*float(i+1)/9.0
			var a := Vector3(m.x+cos(angle)*m.z,0.12,m.y+sin(angle)*m.z*0.62)
			var b := Vector3(m.x+cos(next)*m.z,0.12,m.y+sin(next)*m.z*0.62)
			var shade := Color.WHITE*(0.78+float(i%4)*0.07)
			shade.a = 1.0
			_triangle(rock,crown,b,a,shade)
			# Broken ribbons lie just above each rock face, following its slope.
			if i%3 != 1:
				var lift := Vector3.UP*0.035
				var p := crown.lerp(a,0.24)+lift
				var q := crown.lerp(b,0.33)+lift
				var r := crown.lerp(a,0.81).lerp(crown.lerp(b,0.81),0.32)+lift
				var s := crown.lerp(a,0.88).lerp(crown.lerp(b,0.88),0.53)+lift
				_triangle(ore,p,q,r,shade)
				_triangle(ore,q,s,r,shade)
	rock.generate_normals()
	ore.generate_normals()
	var mesh := rock.commit()
	ore.commit(mesh)
	return mesh
