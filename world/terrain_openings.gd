extends RefCounted
# Square holes in the Terrain3D surface for sunken works. The addon's own hole flag is per vertex (4.17 m), too coarse
# for a metre-exact footprint, so the addon's generated shader gets a discard test over a short list of squares. The
# override is only on while at least one opening exists. Visual only: terrain heights and picking are unchanged.
# The two-site map's own ground mesh takes the same test through its ShaderMaterial.
# Bunkers are a short list of squares; trench pieces sit on the 5 m grid and use a one-texel-per-piece mask.
const World = preload("res://shared/world.gd")
const PIECE := 5.0
const MAX := 64
const MARK := "void fragment() {"
const CODE := """uniform vec4 opening_squares[64];
uniform int opening_count = 0;
uniform sampler2D opening_mask : filter_nearest, repeat_disable;
uniform vec4 opening_mask_rect = vec4(0.0);
uniform vec4 opening_slots[64]; // Angled trench runs: centre x, centre z, half length, angle.
uniform int slot_count = 0;
void fragment() {
	vec2 mask_uv = (v_vertex.xz - opening_mask_rect.xy) / max(opening_mask_rect.zw, vec2(1.0));
	if (opening_mask_rect.z > 0.0 && all(greaterThanEqual(mask_uv, vec2(0.0))) && all(lessThan(mask_uv, vec2(1.0)))
			&& texture(opening_mask, mask_uv).r > 0.5) discard;
	for (int i = 0; i < opening_count; i++) {
		if (all(lessThan(abs(v_vertex.xz - opening_squares[i].xy), vec2(opening_squares[i].z)))) discard;
	}
	for (int i = 0; i < slot_count; i++) {
		vec2 along = vec2(cos(opening_slots[i].w), sin(opening_slots[i].w));
		vec2 from = v_vertex.xz - opening_slots[i].xy;
		if (abs(dot(from, along)) < opening_slots[i].z && abs(dot(from, vec2(-along.y, along.x))) < 2.5) discard;
	}
"""

var terrain # Terrain3D, or the two-site ground's ShaderMaterial.
var squares := PackedVector4Array() # (centre x, centre z, half side, unused), metres
var pieces: Array[Vector2i] = [] # Opened 5 m cells: floor(metres / 5).
var slots := PackedVector4Array() # Opened angled runs: (centre x, centre z, half length, angle).

func _init(target) -> void:
	terrain = target

func apply(wanted: PackedVector4Array, cells: Array[Vector2i] = [], angled := PackedVector4Array()) -> void:
	if wanted.size() > MAX:
		push_warning("Only %d terrain openings are drawn" % MAX)
		wanted = wanted.slice(0,MAX)
	if angled.size() > MAX:
		push_warning("Only %d angled trench runs are opened" % MAX)
		angled = angled.slice(0,MAX)
	if wanted == squares and cells == pieces and angled == slots: return
	slots = angled
	squares = wanted
	pieces = cells.duplicate()
	var own: bool = terrain is ShaderMaterial
	var material = terrain if own else terrain.material
	if squares.is_empty() and pieces.is_empty() and slots.is_empty():
		if own:
			material.set_shader_parameter("opening_count",0)
			material.set_shader_parameter("slot_count",0)
			material.set_shader_parameter("opening_mask_rect",Vector4.ZERO)
		else:
			material.shader_override_enabled = false
			material.shader_override = null
		return
	if not own and not material.shader_override_enabled:
		material.shader_override = null
		material.shader_override_enabled = true # The addon generates its current shader into the override.
		var shader: Shader = material.shader_override
		if shader == null or not shader.code.contains(MARK):
			push_error("Terrain shader has no fragment() to open")
			return
		shader.code = shader.code.replace(MARK,CODE)
	var setter := "set_shader_parameter" if own else "set_shader_param"
	var padded := squares.duplicate()
	padded.resize(MAX)
	material.call(setter,"opening_squares",padded)
	material.call(setter,"opening_count",squares.size())
	var runs := slots.duplicate()
	runs.resize(MAX)
	material.call(setter,"opening_slots",runs)
	material.call(setter,"slot_count",slots.size())
	var origin := (World.to_metres(World.BOUNDS.position)/PIECE).floor()
	var size := Vector2i((World.to_metres(World.BOUNDS.size)/PIECE).ceil())+Vector2i.ONE
	var image := Image.create_empty(size.x,size.y,false,Image.FORMAT_R8)
	for cell in pieces:
		var texel := cell-Vector2i(origin)
		if Rect2i(Vector2i.ZERO,size).has_point(texel): image.set_pixelv(texel,Color.WHITE)
	material.call(setter,"opening_mask",ImageTexture.create_from_image(image))
	var corner := origin*PIECE
	material.call(setter,"opening_mask_rect",Vector4(corner.x,corner.y,size.x*PIECE,size.y*PIECE))
