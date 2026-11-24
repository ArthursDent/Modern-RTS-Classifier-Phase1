extends RefCounted

# GeometryInstance3D.transparency is ignored by Compatibility. Cache 16 material
# alpha levels instead; each particle retains its immutable source material.
const LEVELS := 15
var buckets := {}

func apply(node: MeshInstance3D, opacity: float, source: StandardMaterial3D = null) -> void:
	if source == null:
		source = node.get_meta("effect_source_material",node.material_override)
	else:
		node.set_meta("effect_source_material",source)
	if not node.has_meta("effect_source_material"): node.set_meta("effect_source_material",source)
	var level := clampi(roundi(clampf(opacity,0,1)*LEVELS),0,LEVELS)
	var key := source.get_instance_id()
	if not buckets.has(key): buckets[key] = {}
	if not buckets[key].has(level):
		var paint: StandardMaterial3D = source.duplicate()
		var color := source.albedo_color
		color.a *= float(level)/LEVELS
		paint.albedo_color = color
		buckets[key][level] = paint
	var material: StandardMaterial3D = buckets[key][level]
	if node.material_override == material and node.transparency == 0.0 and node.has_meta("effect_opacity"):
		return # Same level as last time: nothing to write.
	if node.material_override != material: node.material_override = material
	node.transparency = 0.0 # Avoid applying the fade twice on Forward+.
	node.set_meta("effect_opacity",float(level)/LEVELS)
