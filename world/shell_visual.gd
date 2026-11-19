extends RefCounted

# Presentation only. The simulation still owns each cloud's radius and lifetime.
const DIR := "res://assets/third_party/kenney_particle_pack/"
const SMOKE = preload(DIR+"smoke_04.png")
const DIRT = preload(DIR+"dirt_02.png")
const FLASH = preload(DIR+"muzzle_02.png")

static func _sprite(texture: Texture2D, color: Color, additive := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func create() -> MeshInstance3D:
	var root := _sprite(DIRT,Color("#b5a181"))
	root.name = "ShellVisual"
	for i in 7:
		var plume := _sprite(SMOKE,Color("#8b8273"))
		plume.name = "Plume%d" % i
		root.add_child(plume)
	var flash := _sprite(FLASH,Color("#ffe7b5"),true)
	flash.name = "Flash"
	root.add_child(flash)
	return root

static func sync(root: MeshInstance3D, effect: Dictionary, ground: Callable, metres: float, he_life: float) -> void:
	var smoke: bool = effect.type == "smoke"
	var radius: float = effect.radius*metres
	var age := maxf(0.0,(8.0 if smoke else he_life)-float(effect.remaining))
	var phase := clampf(age/he_life,0.0,1.0)
	root.position = ground.call(effect.position,0.5)
	# Root stays unscaled: children can spread and rise independently of the dust sheet.
	var quad: QuadMesh = root.mesh
	quad.size = Vector2.ONE*radius*lerpf(0.55,2.3,phase)
	root.transparency = 1.0 if smoke else lerpf(0.12,1.0,phase*phase)
	var fade := clampf(float(effect.remaining)/1.5,0.0,1.0) if smoke else sin(phase*PI)*0.75
	var build := clampf(age/0.45,0.0,1.0) if smoke else phase
	for i in 7:
		var plume: MeshInstance3D = root.get_child(i)
		var angle := float(i)*TAU/6.0
		var spread := 0.0 if i == 6 else radius*0.55*build
		plume.position = Vector3(cos(angle)*spread,radius*(0.18+build*(0.25+float(i%3)*0.12)),sin(angle)*spread)
		plume.scale = Vector3.ONE*radius*(0.85+build*0.65)*(1.2 if i == 6 else 1.0)
		plume.transparency = 1.0-fade*(0.65 if smoke else 0.8)
		var material: StandardMaterial3D = plume.material_override
		material.albedo_color = Color("#d1d0c7") if smoke else Color("#847d71")
	var flash: MeshInstance3D = root.get_child(7)
	flash.visible = not smoke and age < 0.16
	flash.position.y = radius*0.22
	flash.scale = Vector3.ONE*radius*lerpf(1.15,0.35,clampf(age/0.16,0.0,1.0))
	flash.transparency = clampf(age/0.16,0.0,1.0)
