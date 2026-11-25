@tool
extends EditorScenePostImport

# Keep GLB images inside the imported scene, with the same mipmaps as the
# previous extracted PNG imports. Never write duplicate texture source files.
func _post_import(scene: Node) -> Object:
	var seen := {}
	for node: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		for surface in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null: continue
			for slot in ["albedo_texture","roughness_texture","metallic_texture","normal_texture","ao_texture","emission_texture"]:
				var texture := material.get(slot) as ImageTexture
				if texture == null or seen.has(texture.get_instance_id()): continue
				seen[texture.get_instance_id()] = true
				var image := texture.get_image()
				if not image.has_mipmaps():
					image.generate_mipmaps()
					texture.set_image(image)
	return scene
