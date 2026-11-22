extends RefCounted
const EffectOpacity = preload("res://prototype3d/effect_opacity.gd")

# Presentation only. The simulation still owns each cloud's radius and lifetime.
const DIR := "res://assets/third_party/kenney_particle_pack/"
const SMOKE = preload(DIR+"smoke_04.png")
const DIRT = preload(DIR+"dirt_02.png")
const FLASH = preload(DIR+"muzzle_02.png")
static var wave_mesh: TorusMesh
static var paints := {}
static var opacity := EffectOpacity.new()

static func _paint(texture: Texture2D, color: Color, additive := false, billboard := true) -> StandardMaterial3D:
	var key := [texture.get_instance_id() if texture != null else 0,color,additive,billboard]
	if paints.has(key): return paints[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	material.billboard_keep_scale = true
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	paints[key] = material
	return material

static func _sprite(texture: Texture2D, color: Color, additive := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	node.material_override = _paint(texture,color,additive)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func create() -> MeshInstance3D:
	var root := _sprite(DIRT,Color("#b5a181"))
	root.name = "ShellVisual"
	for i in 7:
		var plume := _sprite(SMOKE,Color("#8b8273"))
		plume.name = "Plume%d" % i
		root.add_child(plume)
	var flash := _sprite(FLASH,Color("#ffb05c"),true)
	flash.name = "Flash"
	root.add_child(flash)
	if wave_mesh == null:
		wave_mesh = TorusMesh.new()
		wave_mesh.inner_radius = 0.86
		wave_mesh.outer_radius = 1.0
		wave_mesh.rings = 48
		wave_mesh.ring_segments = 6
	var wave := MeshInstance3D.new()
	wave.name = "Shockwave"
	wave.mesh = wave_mesh
	wave.material_override = _paint(null,Color(0.72,0.61,0.44,0.3),false,false)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wave)
	var core := _sprite(FLASH,Color("#fff4d2"),true)
	core.name = "Core"
	root.add_child(core)
	return root

static func sync(root: MeshInstance3D, effect: Dictionary, ground: Callable, metres: float, he_life: float) -> void:
	var smoke: bool = effect.type == "smoke"
	var radius: float = effect.radius*metres
	var age := maxf(0.0,(8.0 if smoke else he_life)-float(effect.remaining))
	var phase := clampf(age/he_life,0.0,1.0)
	root.position = ground.call(effect.position,0.5)
	# Root stays unscaled: children can spread and rise independently of the dust sheet.
	var quad: QuadMesh = root.mesh
	quad.size = Vector2(radius*lerpf(0.55,2.3,phase),radius*lerpf(0.35,1.4,phase))
	root.transparency = 1.0 if smoke else lerpf(0.12,1.0,phase*phase)
	opacity.apply(root,1.0-root.transparency)
	var fade := clampf(float(effect.remaining)/1.5,0.0,1.0) if smoke else sin(phase*PI)*0.7
	var build := clampf(age/0.45,0.0,1.0) if smoke else phase
	for i in 7:
		var plume: MeshInstance3D = root.get_child(i)
		var angle := float(i)*TAU/6.0
		var spread := 0.0 if i == 6 else radius*0.45*build
		var variation := 0.88+float(i%3)*0.11
		plume.position = Vector3(cos(angle)*spread+sin(age*0.5+i)*radius*0.025,radius*(0.12+build*(0.2+float(i%3)*0.12)),sin(angle)*spread)
		plume.scale = Vector3(radius*(0.7+build*0.4)*variation,radius*(0.65+build*0.65)*variation,1)
		var color: Color = (Color("#d1d0c3") if i%2 == 0 else Color("#aaa99f")) if smoke else (Color("#8c8170") if i%2 == 0 else Color("#6c6459"))
		opacity.apply(plume,fade*(0.65 if smoke else 0.8),_paint(SMOKE,color))
	var flash: MeshInstance3D = root.get_child(7)
	flash.visible = not smoke and age < 0.16
	flash.position.y = radius*0.22
	flash.scale = Vector3.ONE*radius*lerpf(1.15,0.35,clampf(age/0.16,0.0,1.0))
	opacity.apply(flash,1.0-clampf(age/0.16,0.0,1.0))
	var wave: MeshInstance3D = root.get_node("Shockwave")
	wave.visible = not smoke and phase < 0.8
	wave.position.y = 0.2
	wave.scale = Vector3(radius*lerpf(0.25,1.5,phase),0.15,radius*lerpf(0.25,1.5,phase))
	opacity.apply(wave,1.0-clampf(phase/0.8,0,1))
	var core: MeshInstance3D = root.get_node("Core")
	core.visible = not smoke and age < 0.10
	core.position.y = radius*0.24
	core.scale = Vector3.ONE*radius*lerpf(0.6,0.15,clampf(age/0.10,0,1))
	opacity.apply(core,1.0-clampf(age/0.10,0,1))
