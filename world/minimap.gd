extends Control

const World := preload("res://shared/world.gd")
const MAP_PIXELS := Vector2i(144,243)
const SURFACE_COLORS := [
	Color("#84966e"), # Meadow
	Color("#a69577"), # Gravel road
	Color("#777d79"), # Mountain rock
	Color("#536449"), # Forest floor
	Color("#68828b"), # Riverbed
]
const PANEL_COLOR := Color("#17231eee")
const FRAME_COLOR := Color("#c1b18c")
const FRIEND_COLOR := Color("#4fc3ad")
const ENEMY_COLOR := Color("#d87566")
const BUILDING_COLOR := Color("#f0d47a")
const VIEW_COLOR := Color("#fff1b2")

var world: Node
var terrain_texture: ImageTexture
var _view_outline := PackedVector2Array()
var _refresh_elapsed := 0.0

# A square in the bottom-right corner of the HUD, at the right end of the bottom bar
# (user, 2026-11-14); the command bar and status footer stop short of it. The theatre
# keeps its true 4:6.75 aspect inside the square.
const SIZE := 168.0
const MARGIN := 8.0 # From the window's right and bottom edges.

func configure(owner: Node) -> Control:
	world = owner
	name = "WorldMinimap"
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -MARGIN-SIZE
	offset_top = -MARGIN-SIZE
	offset_right = -MARGIN
	offset_bottom = -MARGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return self

func _ready() -> void:
	_bake_terrain_texture()

func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < 0.2:
		return
	_refresh_elapsed = 0.0
	_view_outline = camera_outline()
	queue_redraw()

func _bake_terrain_texture() -> void:
	var terrain := world.get("terrain") as Terrain3D
	if terrain == null or terrain.data == null:
		push_error("World minimap requires the baked Terrain3D data.")
		return
	var image := Image.create(MAP_PIXELS.x,MAP_PIXELS.y,false,Image.FORMAT_RGBA8)
	for y in MAP_PIXELS.y:
		for x in MAP_PIXELS.x:
			var point := World.BOUNDS.position+Vector2(
				(float(x)+0.5)/MAP_PIXELS.x*World.BOUNDS.size.x,
				(float(y)+0.5)/MAP_PIXELS.y*World.BOUNDS.size.y)
			var sample := World.to_world3(point)
			var layers: Vector3 = terrain.data.get_texture_id(sample)
			if not layers.is_finite():
				push_error("World minimap found a missing baked terrain sample at %s." % point)
				return
			var base_id := clampi(roundi(layers.x),0,SURFACE_COLORS.size()-1)
			var overlay_id := clampi(roundi(layers.y),0,SURFACE_COLORS.size()-1)
			var base_color: Color = SURFACE_COLORS[base_id]
			var overlay_color: Color = SURFACE_COLORS[overlay_id]
			var surface := base_color.lerp(overlay_color,clampf(layers.z,0.0,1.0))
			var tint: Color = terrain.data.get_color(sample)
			image.set_pixel(x,y,Color(surface.r*tint.r,surface.g*tint.g,surface.b*tint.b,1.0))
	terrain_texture = ImageTexture.create_from_image(image)
	queue_redraw()

func _map_rect() -> Rect2:
	var aspect := World.BOUNDS.size.x/World.BOUNDS.size.y
	var available := size-Vector2(12.0,12.0)
	var map_size := Vector2(minf(available.x,available.y*aspect),0.0)
	map_size.y = map_size.x/aspect
	return Rect2((size-map_size)*0.5,map_size)

func theatre_to_local(point: Vector2) -> Vector2:
	var rect := _map_rect()
	var normalized := (point-World.BOUNDS.position)/World.BOUNDS.size
	return rect.position+normalized*rect.size

func local_to_theatre(point: Vector2) -> Vector2:
	var rect := _map_rect()
	var normalized := (point-rect.position)/rect.size
	normalized = Vector2(clampf(normalized.x,0.0,1.0),clampf(normalized.y,0.0,1.0))
	return World.BOUNDS.position+normalized*World.BOUNDS.size

func friendly_positions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var forces: Variant = world.get("forces")
	for unit: Dictionary in forces.snapshot_for("blue"):
		result.append({"id":unit.id,"position":unit.position})
	return result

func visible_enemy_positions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var forces: Variant = world.get("forces")
	var visible: Dictionary = forces.get("_visible")
	var enemies: Dictionary = forces.get("_enemies")
	if "spectator_mode" in world and world.spectator_mode:
		for enemy: Dictionary in enemies.values(): result.append({"id":enemy.id,"position":enemy.position})
		return result
	for id: String in visible:
		if not enemies.has(id):
			continue
		var contact: Dictionary = visible[id]
		result.append({"id":id,"position":contact.position})
	return result

func building_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var forces: Variant = world.get("forces")
	var buildings: Dictionary = forces.get("_world_buildings")
	for id: String in buildings:
		var building: Dictionary = buildings[id]
		if building.hp > 0.0:
			result.append(building.position)
	return result

func camera_outline() -> PackedVector2Array:
	var viewport_size: Vector2 = world.get_viewport().get_visible_rect().size
	var outline := PackedVector2Array()
	for screen_point: Vector2 in [
		Vector2.ZERO,Vector2(viewport_size.x,0.0),viewport_size,Vector2(0.0,viewport_size.y)
	]:
		var point: Variant = world.call("screen_to_theatre",screen_point)
		if point == null:
			return PackedVector2Array()
		outline.append(point)
	var bounds := PackedVector2Array([
		World.BOUNDS.position,
		Vector2(World.BOUNDS.end.x,World.BOUNDS.position.y),
		World.BOUNDS.end,
		Vector2(World.BOUNDS.position.x,World.BOUNDS.end.y),
	])
	var intersections := Geometry2D.intersect_polygons(outline,bounds)
	return intersections[0] if not intersections.is_empty() else PackedVector2Array()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),PANEL_COLOR,true)
	var rect := _map_rect()
	if terrain_texture != null:
		draw_texture_rect(terrain_texture,rect,false)
	var converted := PackedVector2Array()
	for point: Vector2 in _view_outline:
		converted.append(theatre_to_local(point))
	if converted.size() >= 3:
		draw_colored_polygon(converted,Color(VIEW_COLOR,0.16))
		converted.append(converted[0])
		draw_polyline(converted,VIEW_COLOR,1.5,true)
	var oil = world.production_view.production.oil
	for reservoir: Dictionary in oil.reservoirs:
		if reservoir.known or world.spectator_mode: _draw_marker(reservoir.position,Color("#e3b35f"),3.2)
	for cell: Vector2i in oil.pipes:
		for direction: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if oil.pipes.has(cell+direction):
				draw_line(theatre_to_local(oil.centre(cell)),theatre_to_local(oil.centre(cell+direction)),Color("#d4af75"),1.5)
	if world.commander != null:
		var red_oil = world.commander.red_production.oil
		var revealers: Dictionary = world.revealers()
		for cell: Vector2i in red_oil.pipes:
			if not world.oil_view.enemy_pipe_visible(cell,revealers): continue
			for direction: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				if red_oil.pipes.has(cell+direction) and world.oil_view.enemy_pipe_visible(cell+direction,revealers):
					draw_line(theatre_to_local(oil.centre(cell)),theatre_to_local(oil.centre(cell+direction)),ENEMY_COLOR,1.5)
	for unit: Dictionary in friendly_positions():
		_draw_marker(unit.position,FRIEND_COLOR,2.4)
	for contact: Dictionary in visible_enemy_positions():
		_draw_marker(contact.position,ENEMY_COLOR,2.8)
	for report: Dictionary in world.forces.ew_reports.values():
		var radius: float = float(report.radius)/World.BOUNDS.size.x*rect.size.x
		draw_arc(theatre_to_local(report.position),maxf(3,radius),0,TAU,32,Color("#dfabed"),1.5)
	for position: Vector2 in building_positions():
		if World.BOUNDS.has_point(position):
			var at := theatre_to_local(position)
			draw_rect(Rect2(at-Vector2(2.5,2.5),Vector2(5.0,5.0)),BUILDING_COLOR,true)
	draw_rect(rect,FRAME_COLOR,false,1.2)
	draw_rect(Rect2(Vector2.ZERO,size),FRAME_COLOR,false,1.0)

func _draw_marker(position: Vector2, color: Color, radius: float) -> void:
	if World.BOUNDS.has_point(position):
		draw_circle(theatre_to_local(position),radius,color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _map_rect().has_point(event.position):
			world.set("focus",World.to_metres(local_to_theatre(event.position)))
			world.call("_update_camera")
		accept_event()
