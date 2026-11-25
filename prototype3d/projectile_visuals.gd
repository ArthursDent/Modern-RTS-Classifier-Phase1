extends Node3D
const EffectOpacity = preload("res://prototype3d/effect_opacity.gd")

# Render-only gunfire. A shot event with "rounds" (theatre direct fire) draws one
# tracer per simulated projectile, landing where that projectile lands. The trial
# halves visual flight speed: damage resolves on the original simulation clock,
# before the tracer arrives. Older shot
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
# Presentation trial only. 1.0 restores the previous travel time; combat never reads this.
var flight_speed_scale := 0.5
# Visual size multiplier; the world raises it with camera altitude for readability.
var size_scale := 1.0
# Tracers drawn per volley. A battle at RTS height cannot show every round of every company; the world
# lowers this with camera height (visual only: the rounds, hits and damage are simulated in full).
var round_budget := 12
var _seen: Array = []
var _rng := RandomNumberGenerator.new()
var _materials := {}
var _billboards := {} # Base material -> its shared billboard copy.
var _quad_mesh := QuadMesh.new()
var _wave_mesh := TorusMesh.new()
var fading := EffectOpacity.new()

func _ready() -> void:
	name = "ProjectileVisuals"
	_rng.seed = 1996
	_materials.flash = _material(MUZZLE,Color("#ffd27a"),true)
	_materials.tracer_blue = _material(TRACE,Color("#ffe39a"),true)
	_materials.tracer_red = _material(TRACE,Color("#ff9a6a"),true)
	_materials.dirt = _material(DIRT,Color("#c9b48a"),false)
	_materials.smoke = _material(SMOKE,Color("#d8d4cb"),false)
	_materials.blast_smoke = _material(SMOKE,Color("#77726b"),false)
	_materials.fire = _material(SMOKE,Color("#ffbd60"),true)
	_materials.core = _material(MUZZLE,Color("#fff4d2"),true)
	# A soft native gradient gives explosions a readable hot centre; the narrow
	# muzzle texture stays reserved for gun flashes and the outer blast shape.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.2,0.65,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.95),Color(1,1,1,0.35),Color(1,1,1,0)])
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	_materials.blast_core = _material(glow,Color("#fff1c8"),true)
	_materials.spark = _material(TRACE,Color("#ffcf8d"),true)
	_materials.wave = _material(null,Color(0.72,0.61,0.44,0.3),false)
	_wave_mesh.inner_radius = 0.86
	_wave_mesh.outer_radius = 1.0
	_wave_mesh.rings = 48
	_wave_mesh.ring_segments = 6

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

# Cosmetic rounds are transient: loading or restarting must discard the old timeline.
func reset() -> void:
	for effect: Dictionary in effects: effect.node.free()
	effects.clear()
	_seen.clear()
	spawned_volleys = 0
	_rng.seed = 1996

func _flight_life(seconds: float) -> float:
	return maxf(seconds,0.05)/maxf(flight_speed_scale,0.001)

# `shots` is the model's live event list; `observed` filters what the player may see.
func update(shots: Array, observed: Callable, ground: Callable, camera: Camera3D, delta: float) -> void:
	for shot: Dictionary in shots:
		if not _seen.any(func(old): return is_same(old,shot)) and observed.call(shot):
			_spawn_volley(shot,ground)
	_seen = shots.duplicate()
	_advance(delta,ground,camera)

func _spawn_volley(shot: Dictionary, ground: Callable) -> void:
	if shot.get("anti_air",false):
		spawned_volleys += 1
		var start: Vector3 = ground.call(shot.from,4.0)
		var finish: Vector3 = ground.call(shot.to,40.0)
		var flight := _flight_life(0.3)
		_add("aa_missile",_quad(_materials.tracer_blue if shot.side == "blue" else _materials.tracer_red,false),{"from":start,"to":finish,"life":flight,"size":1.5})
		_add("muzzle_smoke",_quad(_materials.smoke,true),{"at":start,"life":0.65,"size":1.2})
		for puff in 5:
			var fraction := (puff+1)/6.0
			_add("trail",_quad(_materials.smoke,true),{"at":start.lerp(finish,fraction),"life":0.5,"age":-flight*fraction,"size":0.65})
		return
	if shot.get("impact","") == "drone":
		_spawn_explosion(ground.call(shot.to,1.0),float(shot.get("visual_radius",10.0)))
		return
	spawned_volleys += 1
	var from: Vector2 = shot.from
	var to: Vector2 = shot.to
	var across := (to-from).orthogonal().normalized()
	_add("flash",_quad(_materials.flash,true),{"at":ground.call(from,MUZZLE_LIFT),"life":FLASH_LIFE,"size":2.5 if shot.has("shell") else 1.0})
	_add("flash_core",_quad(_materials.core,true),{"at":ground.call(from,MUZZLE_LIFT),"life":FLASH_LIFE*0.7,"size":1.3 if shot.has("shell") else 0.55})
	# Shell bursts resolve immediately in the simulation; don't fabricate a rifle
	# volley and a second set of delayed impacts for an artillery event.
	if shot.has("shell"):
		return
	var heavy: bool = shot.get("weapon","light") == "heavy"
	var size := 1.7 if heavy else 0.8
	var direction: Vector3 = (ground.call(to,1.0)-ground.call(from,1.0)).normalized()
	_add("muzzle_smoke",_quad(_materials.smoke,true),{"at":ground.call(from,MUZZLE_LIFT),"life":0.65,"size":size,"drift":direction*3.0})
	var material: StandardMaterial3D = _materials.tracer_blue if shot.side == "blue" else _materials.tracer_red
	var rounds: Array = shot.get("rounds",[])
	for i in mini(rounds.size(),round_budget):
		var start: Vector3 = ground.call(from+across*_rng.randf_range(-6.0,6.0)*spread,MUZZLE_LIFT)
		var land: Vector2 = rounds[i].to
		var finish: Vector3 = ground.call(land,0.4)
		var flight := maxf(float(shot.get("flight",0.0)),0.05)
		var lag := ROUND_STAGGER*i
		# Preserve muzzle stagger, but halve each round's previous visual travel speed.
		var visual_flight := _flight_life(flight-lag)
		_add("tracer",_quad(material,false),{"from":start,"to":finish,"land":land,"life":visual_flight,"age":-lag,"hit":rounds[i].hit,"size":size,"heavy":heavy})
		if heavy:
			for puff in 4:
				var fraction := (puff+1)/5.0
				_add("trail",_quad(_materials.smoke,true),{"at":start.lerp(finish,fraction),"life":0.45,"age":-lag-visual_flight*fraction,"size":0.7})
	if not rounds.is_empty():
		return
	for i in TRACERS_PER_VOLLEY:
		var start: Vector3 = ground.call(from+across*_rng.randf_range(-1.6,1.6)*spread,MUZZLE_LIFT)
		var land := to+Vector2(_rng.randf_range(-2.5,2.5),_rng.randf_range(-2.5,2.5))*spread
		var finish: Vector3 = ground.call(land,0.4)
		var flight := _flight_life(start.distance_to(finish)/tracer_speed)
		_add("tracer",_quad(material,false),{"from":start,"to":finish,"land":land,"life":flight,"age":-STAGGER*i})

func _spawn_explosion(at: Vector3, radius: float) -> void:
	_add("explosion",_quad(_materials.flash,true),{"at":at+Vector3.UP*radius*0.55,"life":0.24,"radius":radius})
	_add("blast_core",_quad(_materials.blast_core,true),{"at":at+Vector3.UP*radius*0.6,"life":0.10,"radius":radius})
	_add("fireball",_quad(_materials.fire,true),{"at":at+Vector3.UP*radius*0.55,"life":0.4,"radius":radius})
	_add("blast_dirt",_quad(_materials.dirt,true),{"at":at,"life":0.65,"radius":radius})
	var wave := MeshInstance3D.new()
	wave.mesh = _wave_mesh
	wave.material_override = _materials.wave
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add("blast_wave",wave,{"at":at,"life":0.4,"radius":radius})
	for i in 6:
		var angle := TAU*i/6.0
		var drift := Vector3(cos(angle)*radius*0.8,radius*(0.6+float(i%2)*0.25),sin(angle)*radius*0.8)
		_add("blast_smoke",_quad(_materials.blast_smoke,true),{"at":at+Vector3.UP*radius*0.6,"life":1.8,"radius":radius,"drift":drift})

func _add(kind: String, node: MeshInstance3D, data: Dictionary) -> void:
	if effects.size() >= MAX_EFFECTS:
		node.free()
		return
	data.kind = kind
	data.node = node
	data.age = data.get("age",0.0)
	data.variation = _rng.randf_range(0.85,1.15)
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
				_add("dirt",_quad(_materials.dirt,true),{"at":ground.call(effect.land,0.5),"life":DIRT_LIFE,"size":effect.get("size",1.0)})
				_add("smoke",_quad(_materials.smoke,true),{"at":ground.call(effect.land,0.8),"life":SMOKE_LIFE,"size":float(effect.get("size",1.0))*0.65})
				if effect.get("heavy",false):
					_add("flash",_quad(_materials.fire,true),{"at":ground.call(effect.land,1.0),"life":0.12,"size":1.5})
					for spark in 3:
						var angle := TAU*spark/3.0+float(effect.variation)
						_add("impact_spark",_quad(_materials.spark,false),{"at":ground.call(effect.land,0.8),"life":0.18,
							"drift":Vector3(cos(angle)*9,8+spark*2,sin(angle)*9)})
			node.queue_free()
			effects.remove_at(i)
			continue
		if effect.age < 0:
			continue
		var t: float = effect.age/effect.life
		var scale_factor := minf(size_scale,4.0)*float(effect.get("size",1.0))*float(effect.variation)
		match effect.kind:
			"flash", "flash_core":
				node.scale = Vector3.ONE*lerpf(5.0,2.0,t)*size_scale*float(effect.get("size",1.0))
				node.transparency = t*t
			"tracer", "aa_missile":
				_orient_tracer(node,effect.from.lerp(effect.to,t),effect.to-effect.from,camera)
				node.scale *= float(effect.get("size",1.0))
			"dirt":
				node.position = effect.at+Vector3.UP*1.4*t*scale_factor
				node.scale = Vector3(lerpf(2.5,5.5,t),lerpf(2.0,4.0,t),1)*scale_factor
				node.transparency = t*t
			"smoke":
				node.position = effect.at+Vector3(0.9*t,2.5*t,-0.35*t)*scale_factor
				node.scale = Vector3.ONE*lerpf(3.0,7.0,t)*scale_factor
				node.transparency = lerpf(0.1,1.0,t*t)
			"muzzle_smoke", "trail":
				node.position = effect.at+effect.get("drift",Vector3.ZERO)*t+Vector3.UP*t*2.0
				node.scale = Vector3(lerpf(2.0,5.5,t),lerpf(1.5,4.0,t),1)*scale_factor
				node.transparency = lerpf(0.45,1.0,t)
			"impact_spark":
				_orient_tracer(node,effect.at+effect.drift*t,effect.drift,camera)
				node.scale *= 0.18
				node.transparency = t
			"explosion":
				node.scale = Vector3.ONE*float(effect.radius)*lerpf(1.6,2.6,t)
				node.transparency = t*t
			"blast_core":
				node.scale = Vector3.ONE*float(effect.radius)*lerpf(1.15,0.35,t)
				node.transparency = t*t
			"fireball":
				node.position = effect.at+Vector3.UP*float(effect.radius)*t*0.6
				node.scale = Vector3.ONE*float(effect.radius)*lerpf(1.0,2.0,t)
				node.transparency = t
			"blast_wave":
				var extent: float = float(effect.radius)*lerpf(0.3,2.1,t)
				node.scale = Vector3(extent,0.15,extent)
				node.transparency = t
			"blast_dirt":
				node.scale = Vector3.ONE*float(effect.radius)*lerpf(0.6,2.5,t)
				node.transparency = t*t
			"blast_smoke":
				node.position = effect.at+effect.drift*t
				node.scale = Vector3.ONE*float(effect.radius)*lerpf(1.6,3.8,t)*float(effect.variation)
				var opacity := clampf(float(effect.age)/0.18,0,1)*lerpf(0.75,0.0,t*t)
				node.transparency = 1.0-opacity
		fading.apply(node,1.0-node.transparency)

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
