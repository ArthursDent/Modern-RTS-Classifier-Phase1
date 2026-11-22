extends SceneTree
const EffectOpacity = preload("res://prototype3d/effect_opacity.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	var fading := EffectOpacity.new()
	var source := StandardMaterial3D.new()
	source.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	source.albedo_color = Color(1,0.5,0.2,0.8)
	var a := MeshInstance3D.new()
	var b := MeshInstance3D.new()
	a.material_override = source
	b.material_override = source
	fading.apply(a,0.5)
	fading.apply(b,0.5)
	check(a.material_override == b.material_override,"Particles at the same opacity share a cached material")
	check(is_equal_approx(a.material_override.albedo_color.a,0.8*8.0/15.0),"Material alpha carries the fade, including the original alpha")
	check(is_equal_approx(source.albedo_color.a,0.8),"Fading does not mutate the shared source material")
	check(a.transparency == 0.0,"Instance transparency is neutral so Forward+ does not double-fade")
	for i in 101: fading.apply(a,float(i)/100.0)
	check(fading.buckets.size() == 1 and fading.buckets[source.get_instance_id()].size() <= 16,"Opacity changes allocate at most 16 cached levels per source")
	fading.apply(a,0.0)
	check(a.material_override.albedo_color.a == 0.0,"Fully faded geometry has zero material alpha on every renderer")
	fading.apply(a,1.0)
	check(is_equal_approx(a.material_override.albedo_color.a,0.8),"A reused effect recovers its original opacity")
	var smoke := StandardMaterial3D.new()
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.albedo_color = Color(0.7,0.7,0.7,0.4)
	fading.apply(a,0.5,smoke)
	var smoke_paint: Material = a.material_override
	fading.apply(a,0.5)
	check(a.material_override == smoke_paint and is_equal_approx(smoke_paint.albedo_color.a,0.4*8.0/15.0),"Pooled type changes retain the replacement source material")
	a.free()
	b.free()
	if failures == 0: print("PASS: renderer-independent particle alpha, shared cache, bounded levels and pooled reuse")
	quit(1 if failures else 0)
