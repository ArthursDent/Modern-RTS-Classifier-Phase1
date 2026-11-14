extends SceneTree

# Explicit authoring command, never called by gameplay. Takes each Poly Haven rock imported from
# assets/third_party/polyhaven_rocks and writes two meshes with Godot's own LOD generator (meshoptimizer):
# `<id>_near.res` (about NEAR_TRIANGLES, used close to the camera) and `<id>_far.res` (about FAR_TRIANGLES,
# used beyond the near range). Both keep the rock's scanned material. A rock already lighter than the
# near target keeps its original triangles for the near mesh.
#   godot --headless --path . --script res://tools/decimate_rocks.gd
const IDS := ["rock_07","rock_09","stone_01","boulder_01"]
const DIR := "res://assets/third_party/polyhaven_rocks/"
const NEAR_TRIANGLES := 9000
const FAR_TRIANGLES := 900

func _initialize() -> void:
	for id: String in IDS:
		var scene: Node = load("%s%s/%s_1k.gltf" % [DIR,id,id]).instantiate()
		var node: MeshInstance3D = scene.find_children("*","MeshInstance3D",true,false)[0]
		var source: Mesh = node.mesh
		var arrays := source.surface_get_arrays(0)
		var material := source.surface_get_material(0)
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},material)
		importer.generate_lods(25.0,25.0,[])
		var count := importer.get_surface_lod_count(0)
		var full: int = arrays[Mesh.ARRAY_INDEX].size()
		var near := _pick(importer,full,NEAR_TRIANGLES*3)
		var far := _pick(importer,full,FAR_TRIANGLES*3)
		_save(arrays,material,near,"%s%s/%s_near.res" % [DIR,id,id])
		_save(arrays,material,far,"%s%s/%s_far.res" % [DIR,id,id])
		print("%s: %d triangles, %d LODs -> near %d, far %d" % [id,full/3,count,near.size()/3,far.size()/3])
		scene.free()
	quit()

# The LOD index buffer closest to (but not above) a target; the full mesh when it is already lighter.
func _pick(importer: ImporterMesh, full: int, target: int) -> PackedInt32Array:
	var best := PackedInt32Array()
	for lod in importer.get_surface_lod_count(0):
		var indices := importer.get_surface_lod_indices(0,lod)
		if indices.size() <= target and indices.size() > best.size():
			best = indices
	if best.is_empty():
		var lightest := importer.get_surface_lod_indices(0,importer.get_surface_lod_count(0)-1) if importer.get_surface_lod_count(0) > 0 else PackedInt32Array()
		return lightest
	return best

func _save(arrays: Array, material: Material, indices: PackedInt32Array, path: String) -> void:
	var copy := arrays.duplicate()
	copy[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,copy)
	mesh.surface_set_material(0,material)
	ResourceSaver.save(mesh,path)
