extends Node3D

# Adapted from Open RTS FogOfWar.gd and Match.tscn, MIT, Lampe Games.
# Original files and license are retained in assets/third_party/open_rts.
# Keep its accumulated fog viewport + current circles compositing approach,
# supplying explicit fixture revealers instead of global Match/unit dependencies.
const Circle = preload("res://assets/third_party/open_rts/DynamicCircle2D.gd")
var memory: SubViewport
var combined: SubViewport
var overlay: MeshInstance3D
var circles := {}
var _last := {} # id -> [position, radius]
var pixels_per_meter := 4.0
# Set before adding to the tree. Defaults match the 128 m trial fixture.
var size_px := Vector2i(512,512)
var origin_m := Vector2.ZERO
var max_alpha := 1.0 # Below 1, known ground stays visible under the fog.
var fog_outside := true # Darken the space beyond the mapped area.

func _ready() -> void:
	combined = SubViewport.new()
	combined.name = "CombinedVisibility"
	combined.disable_3d = true
	combined.size = size_px
	combined.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(combined)
	var black := ColorRect.new()
	black.size = Vector2(size_px)
	black.color = Color.BLACK
	combined.add_child(black)
	var container := SubViewportContainer.new()
	combined.add_child(container)
	memory = SubViewport.new()
	memory.disable_3d = true
	memory.transparent_bg = true
	memory.size = size_px
	memory.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	memory.render_target_update_mode = SubViewport.UPDATE_ONCE
	container.add_child(memory)
	var material := ShaderMaterial.new()
	material.shader = load("res://prototype3d/fog_overlay.gdshader")
	material.set_shader_parameter("world_visibility_texture",combined.get_texture())
	material.set_shader_parameter("texture_units_per_world_unit",pixels_per_meter)
	material.set_shader_parameter("world_origin",origin_m)
	material.set_shader_parameter("max_alpha",max_alpha)
	material.set_shader_parameter("fog_outside",fog_outside)
	material.render_priority = 100
	overlay = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	quad.flip_faces = true
	overlay.mesh = quad
	overlay.material_override = material
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.extra_cull_margin = 16384
	add_child(overlay)

func sync(units: Dictionary) -> void:
	var changed := false
	for id: String in circles.keys():
		if not units.has(id):
			for circle in circles[id]:
				circle.queue_free()
			circles.erase(id)
			_last.erase(id)
			changed = true
	for id: String in units:
		var fresh := false
		if not circles.has(id):
			var trail = Circle.new()
			trail.color = Color(0.36,0.36,0.36)
			memory.add_child(trail)
			var current = Circle.new()
			current.color = Color.WHITE
			combined.add_child(current)
			circles[id] = [trail,current]
			fresh = true
		var pos: Vector2 = (units[id].at - origin_m) * pixels_per_meter
		var rad: float = units[id].sight * pixels_per_meter
		var prev: Array = _last.get(id,[])
		var pos_changed: bool = fresh or prev.is_empty() or not (prev[0] as Vector2).is_equal_approx(pos)
		var rad_changed: bool = fresh or prev.is_empty() or absf(float(prev[1]) - rad) > 0.001
		if pos_changed or rad_changed:
			_last[id] = [pos,rad]
			for circle in circles[id]:
				circle.position = pos
				if rad_changed:
					circle.radius = rad
					circle.queue_redraw()
			changed = true
	if changed:
		memory.render_target_update_mode = SubViewport.UPDATE_ONCE
		combined.render_target_update_mode = SubViewport.UPDATE_ONCE

func set_enabled(enabled: bool) -> void:
	overlay.visible = enabled
	if enabled and memory != null and combined != null:
		memory.render_target_update_mode = SubViewport.UPDATE_ONCE
		combined.render_target_update_mode = SubViewport.UPDATE_ONCE
