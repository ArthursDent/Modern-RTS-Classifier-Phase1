extends RefCounted
const EffectOpacity = preload("res://prototype3d/effect_opacity.gd")

# Shared textured flash for vehicle barrels. Lifetime/shot detection stays with
# each visual adapter; fading changes only the two sprite layers.
const TEXTURE = preload("res://assets/third_party/kenney_particle_pack/muzzle_02.png")
static var materials := {}
static var quad := QuadMesh.new()
static var opacity := EffectOpacity.new()

static func material(core: bool) -> StandardMaterial3D:
	if not materials.has(core):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = TEXTURE
		paint.albedo_color = Color("#fff5d8") if core else Color("#ffb45f")
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		paint.billboard_keep_scale = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[core] = paint
	return materials[core]

static func create(radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "MuzzleFlash"
	node.mesh = quad
	node.material_override = material(false)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("flash_size",Vector3(radius*5,radius*3,1))
	var core := MeshInstance3D.new()
	core.name = "Core"
	core.mesh = quad
	core.material_override = material(true)
	core.scale = Vector3(0.45,0.65,1)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(core)
	node.visible = false
	return node

static func fade(node: MeshInstance3D, remaining_share: float) -> void:
	var phase := clampf(remaining_share,0,1)
	node.scale = node.get_meta("flash_size")*lerpf(0.65,1.25,phase)
	opacity.apply(node,1.0-pow(1-phase,1.5))
	opacity.apply(node.get_node("Core"),clampf(phase*2,0,1))
