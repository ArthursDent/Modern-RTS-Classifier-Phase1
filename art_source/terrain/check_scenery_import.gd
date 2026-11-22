extends SceneTree

# Run only in the isolated outputs/scenery-review project prepared by the validator.
var failures := 0
var textures := {}
var tint_overrides := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
	var models := 0
	for entry: Dictionary in manifest.assets:
		var packed = load("res://"+entry.path)
		check(packed is PackedScene,"Import %s" % entry.id)
		if not packed is PackedScene:
			continue
		var scene: Node = packed.instantiate()
		var meshes := scene.find_children("*","MeshInstance3D",true,false)
		check(meshes.size() == 2,"Exactly two LOD meshes for %s" % entry.id)
		for node: MeshInstance3D in meshes:
			var lod := "near" if str(node.name).ends_with("Near") else "far"
			var expected: Dictionary = entry.lods[lod]
			var mesh: Mesh = node.mesh
			check(mesh.get_faces().size()/3 == int(expected.triangles),"Triangle budget for %s %s" % [entry.id,lod])
			check(mesh.get_surface_count() == int(expected.surfaces),"Surface budget for %s %s" % [entry.id,lod])
			check(mesh.get_aabb().size.y > 0.1 and mesh.get_aabb().size.is_finite(),"Finite positive dimensions after axis conversion")
			for surface in mesh.get_surface_count():
				var material: StandardMaterial3D = mesh.surface_get_material(surface)
				check(material != null,"Standard material retained")
				var arrays := mesh.surface_get_arrays(surface)
				check(arrays[Mesh.ARRAY_COLOR] != null and arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size(),"Authored vertex-tint data retained")
				var tinted := false
				for colour: Color in arrays[Mesh.ARRAY_COLOR]:
					if colour.r < 0.99 or colour.g < 0.99 or colour.b < 0.99:
						tinted = true
						break
				check(tinted,"Actual authored tints survive import, not white placeholders")
				if not material.vertex_color_use_as_albedo:
					tint_overrides += 1 # The later runtime material cache must enable this explicitly.
				var texture: Texture2D = material.albedo_texture
				var water: bool = material.resource_name == "River_Water"
				if not entry.kind in ["ridge","bridge"] and not water:
					check(texture != null,"External albedo imported for %s" % entry.id)
					if texture != null:
						check(texture.resource_path.begins_with("res://assets/third_party/ambientcg/"),"Albedo shares the existing texture path")
						if textures.has(texture.resource_path):
							check(textures[texture.resource_path] == texture,"Shared texture resource reused")
						textures[texture.resource_path] = texture
				if water:
					check(texture == null and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,"River water stays opaque and texture-free")
					for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
						check(normal.y > 0.99,"River water faces upward after axis conversion")
				if entry.kind == "bridge":
					check(texture == null and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,"Bridge uses one opaque texture-free material")
				var foliage: bool = material.resource_name.ends_with("Needles") or material.resource_name.ends_with("Leaves") or material.resource_name.ends_with("Grass")
				if foliage:
					check(material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,"Foliage imports with alpha cutout, avoiding alpha blending")
		models += 1
		scene.free()
	var report := {"models":models,"lod_meshes":models*2,"shared_textures":textures.size(),"vertex_tint_overrides_needed":tint_overrides,"failures":failures}
	var file := FileAccess.open("res://import-results.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("SCENERY_IMPORT ",report)
	print("PASS: staged scenery assets import with budgets, shared textures and cutout materials" if failures == 0 else "FAIL: staged scenery import")
	quit(1 if failures else 0)
