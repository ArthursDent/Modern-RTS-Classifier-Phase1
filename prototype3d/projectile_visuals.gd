extends Node3D

# Render-only gunfire. A shot event with "rounds" (theatre direct fire) draws one
# tracer per simulated projectile, landing where that projectile lands after the
# simulated flight time; the simulation applies its damage on arrival. Older shot
# events without rounds draw TRACERS_PER_VOLLEY tracers with a random spread. Nothing here is read
# back by the model, so hits, timers and AI are unchanged.
const DIR := "res://assets/third_party/kenney_particle_pack/"
const MUZZLE := preload(DIR + "muzzle_02.png")
const TRACE := preload(DIR + "trace_01.png")
const DIRT := preload(DIR + "dirt_02.png")
const SMOKE := preload(DIR + "smoke_04.png")
const TRACERS_PER_VOLLEY := 3
const TRACER_SPEED := 140.0 # m/s; visual only, slowed so tracers read at RTS distance.
const TRACER_SIZE := Vector2(3.2,10.0) # trace_01 core is ~1/10 of the sprite width.
const STAGGER := 0.045
const FLASH_LIFE := 0.07
const DIRT_LIFE := 0.35
const SMOKE_LIFE := 1.0
const MAX_EFFECTS := 900
const ROUND_STAGGER := 0.012 # Members of one volley fire a few milliseconds apart.
const MUZZLE_LIFT := 1.3

var effects: Array[Dictionary] = []
var spawned_volleys := 0
# Shot coordinates per metre: 1 for the metre-based trial, 0.24 for theatre map units.
var spread := 1.0
var tracer_speed := TRACER_SPEED
# Visual size multiplier; the world raises it with camera altitude for readability.
var size_scale := 1.0
var _seen: Array = []
var _rng := RandomNumberGenerator.new()
var _materials := {}
var _billboards := {} # Base material -> its shared billboard copy.
var _quad_mesh := QuadMesh.new()

func _ready() -> void:
	name = "ProjectileVisuals"
	_rng.seed = 1996
	_materials.flash = _material(MUZZLE,Color("#ffd27a"),true)
	_materials.tracer_blue = _material(TRACE,Color("#ffe39a"),true)
	_materials.tracer_red = _material(TRACE,Color("#ff9a6a"),true)
	_materials.dirt = _material(DIRT,Color("#c9b48a"),false)
	_materials.smoke = _material(SMOKE,Color("#d8d4cb"),false)

func _material(texture: Texture2D, tint: Color, additive: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	return material

func count(kind: String) -> int:
	return effects.filter(func(effect): return effect.kind == kind).size()

# `shots` is the model's live event list; `observed` filters what the player may see.
func update(shots: Array, observed: Callable, ground: Callable, camera: Camera3D, delta: float) -> void:
	for shot: Dictionary in shots:
		if not _seen.any(func(old): return is_same(old,shot)) and observed.call(shot):
			_spawn_volley(shot,ground)
	_seen = shots.duplicate()
	_advance(delta,ground,camera)

func _spawn_volley(shot: Dictionary, ground: Callable) -> void:
	spawned_volleys += 1
	var from: Vector2 = shot.from
	var to: Vector2 = shot.to
	var across := (to-from).orthogonal().normalized()
	_add("flash",_quad(_materials.flash,true),{"at":ground.call(from,MUZZLE_LIFT),"life":FLASH_LIFE})
	var material: StandardMaterial3D = _materials.tracer_blue if shot.side == "blue" else _materials.tracer_red
	var rounds: Array = shot.get("rounds",[])
	for i in rounds.size():
		var start: Vector3 = ground.call(from+across*_rng.randf_range(-1.6,1.6)*spread,MUZZLE_LIFT)
		var land: Vector2 = rounds[i].to
		var finish: Vector3 = ground.call(land,0.4)
		var flight := maxf(float(shot.get("flight",0.0)),0.05)
		var lag := ROUND_STAGGER*i
		# Each tracer starts late by its stagger and flies shorter, so it still lands on time.
		_add("tracer",_quad(material,false),{"from":start,"to":finish,"land":land,"life":maxf(flight-lag,0.05),"age":-lag,"hit":rounds[i].hit})
	if not rounds.is_empty():
		return
	for i in TRACERS_PER_VOLLEY:
		var start: Vector3 = ground.call(from+across*_rng.randf_range(-1.6,1.6)*spread,MUZZLE_LIFT)
		var land := to+Vector2(_rng.randf_range(-2.5,2.5),_rng.randf_range(-2.5,2.5))*spread
		var finish: Vector3 = ground.call(land,0.4)
		var flight := maxf(start.distance_to(finish)/tracer_speed,0.05)
		_add("tracer",_quad(material,false),{"from":start,"to":finish,"land":land,"life":flight,"age":-STAGGER*i})

func _add(kind: String, node: MeshInstance3D, data: Dictionary) -> void:
	if effects.size() >= MAX_EFFECTS:
		node.free()
		return
	data.kind = kind
	data.node = node
	data.age = data.get("age",0.0)
	node.visible = data.age >= 0
	if data.has("at"):
		node.position = data.at
	add_child(node)
	effects.append(data)

func _quad(material: StandardMaterial3D, billboard: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _quad_mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if billboard:
		if not _billboards.has(material):
			var own: StandardMaterial3D = material.duplicate()
			own.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			own.billboard_keep_scale = true
			_billboards[material] = own
		node.material_override = _billboards[material]
	return node

func _advance(delta: float, ground: Callable, camera: Camera3D) -> void:
	for i in range(effects.size()-1,-1,-1):
		var effect: Dictionary = effects[i]
		effect.age += delta
		var node: MeshInstance3D = effect.node
		node.visible = effect.age >= 0
		if effect.age >= effect.life:
			if effect.kind == "tracer":
				_add("dirt",_quad(_materials.dirt,true),{"at":ground.call(effect.land,0.5),"life":DIRT_LIFE})
				_add("smoke",_quad(_materials.smoke,true),{"at":ground.call(effect.land,0.8),"life":SMOKE_LIFE})
			node.queue_free()
			effects.remove_at(i)
			continue
		if effect.age < 0:
			continue
		var t: float = effect.age/effect.life
		match effect.kind:
			"flash":
				node.scale = Vector3.ONE*lerpf(3.5,5.0,t)*size_scale
				node.transparency = t
			"tracer":
				_orient_tracer(node,effect.from.lerp(effect.to,t),effect.to-effect.from,camera)
			"dirt":
				node.scale = Vector3.ONE*lerpf(2.5,5.0,t)*size_scale
				node.transparency = t*t
			"smoke":
				node.position = effect.at+Vector3.UP*2.5*t*size_scale
				node.scale = Vector3.ONE*lerpf(3.0,7.0,t)*size_scale
				node.transparency = lerpf(0.1,1.0,t*t)

# Long axis along the flight path, flat side turned toward the camera.
func _orient_tracer(node: MeshInstance3D, at: Vector3, travel: Vector3, camera: Camera3D) -> void:
	var along := travel.normalized()
	var view := (camera.global_position-at).normalized() if camera and camera.is_inside_tree() else Vector3.UP
	var side := along.cross(view)
	if side.length_squared() < 0.0001:
		side = along.cross(Vector3.FORWARD)
	side = side.normalized()
	var facing := side.cross(along).normalized()
	node.transform = Transform3D(Basis(side*TRACER_SIZE.x*size_scale,along*TRACER_SIZE.y*size_scale,facing),at)
