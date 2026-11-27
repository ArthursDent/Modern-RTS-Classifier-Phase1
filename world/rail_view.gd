extends Node3D

# Presentation, placement preview, and picking for the global rail graph
# (`campaign/rail.gd`), using the authored 5 m intact and broken track modules.

const Rail = preload("res://campaign/rail.gd")
const World = preload("res://shared/world.gd")
const TRACK_SCENE = preload("res://assets/models/rail/rail_track_5m.glb")
const BROKEN_TRACK_SCENE = preload("res://assets/models/rail/rail_track_5m_broken.glb")
const LOCO_SCENE = preload("res://assets/models/rail/locomotive.glb")
const BOXCAR_SCENE = preload("res://assets/models/rail/boxcar.glb")
const TANK_SCENE = preload("res://assets/models/rail/tank_car.glb")
const FLAT_SCENE = preload("res://assets/models/rail/flatcar.glb")

var world
var section_nodes := {} # section_id -> {"root": Node3D, "sig": Array}
var train_nodes := {} # train_id -> {"root": Node3D, "sig": Array, "cars": Array, "axles": Array}
var preview_line := MeshInstance3D.new()
var preview_modules := Node3D.new()
var selection_mesh := MeshInstance3D.new()
var _preview_sig := []
var _ghost_ok_mat: StandardMaterial3D
var _ghost_site_mat: StandardMaterial3D

func _ready() -> void:
	preview_line.mesh = ImmediateMesh.new()
	preview_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(preview_line)
	add_child(preview_modules)
	selection_mesh.mesh = ImmediateMesh.new()
	selection_mesh.material_override = world._flat(Color("#f2d16b"))
	selection_mesh.material_override.no_depth_test = true
	selection_mesh.material_override.render_priority = 104
	selection_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(selection_mesh)
	_ghost_ok_mat = _tint_material(Color(0.3, 0.9, 0.4, 0.65))
	_ghost_site_mat = _tint_material(Color(0.62, 0.63, 0.6, 0.8))

static func _tint_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func _apply_tint(root: Node3D, mat: StandardMaterial3D) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		child.material_override = mat

func reset() -> void:
	for id: String in section_nodes:
		section_nodes[id].root.queue_free()
	section_nodes.clear()
	for id: String in train_nodes:
		train_nodes[id].root.queue_free()
	train_nodes.clear()
	_clear_preview()
	(selection_mesh.mesh as ImmediateMesh).clear_surfaces()

func _station_track_y(station_id: String, fallback_y: float) -> float:
	if station_id == "" or world.production_view == null:
		return fallback_y
	var bnode: Dictionary = world.production_view.nodes.get(station_id, {})
	if bnode.is_empty():
		return fallback_y
	var model: Node3D = bnode.get("model")
	if model != null:
		return bnode.root.position.y + float(model.get_meta("track_y_local", 0.0))
	return fallback_y

func _section_signature(sec: Dictionary) -> Array:
	var st_future := false
	if sec.station_id != "" and world.production_view != null:
		st_future = world.production_view.nodes.get(sec.station_id, {}).get("future", false)
	return [sec.state, sec.station_id, st_future, sec.points.size(), roundi(float(sec.length_m) * 10.0)]

func sync() -> void:
	if world == null or world.forces == null:
		return
	var rail: Rail = world.forces.rail
	for sid: String in section_nodes.keys():
		if not rail.sections.has(sid):
			section_nodes[sid].root.queue_free()
			section_nodes.erase(sid)
	for sid: String in rail.sections:
		var sec: Dictionary = rail.sections[sid]
		var sig := _section_signature(sec)
		if section_nodes.has(sid) and section_nodes[sid].sig == sig:
			if sec.state == "site" and sec.station_id == "":
				var done := 1.0 - float(sec.remaining) / Rail.section_seconds()
				section_nodes[sid].root.scale.y = lerpf(0.3, 1.0, clampf(done, 0.0, 1.0))
			continue
		if section_nodes.has(sid):
			section_nodes[sid].root.queue_free()
			section_nodes.erase(sid)
		var root := Node3D.new()
		root.name = "Rail_" + sid
		add_child(root)
		var scene: PackedScene = BROKEN_TRACK_SCENE if sec.state == "destroyed" else TRACK_SCENE
		for mod: Dictionary in Rail.section_modules(sec):
			var node: Node3D = scene.instantiate()
			var pos: Vector3 = world.ground(mod.center, 0.04)
			if sec.station_id != "":
				pos.y = _station_track_y(sec.station_id, pos.y)
			node.position = pos
			node.rotation.y = atan2(mod.dir.x, mod.dir.y)
			node.scale.z = clampf(float(mod.length_m) / Rail.MODULE_LENGTH_M, 0.1, 1.5)
			if sec.state == "site":
				_apply_tint(node, _ghost_site_mat)
			root.add_child(node)
		if sec.state == "site" and sec.station_id == "":
			var done := 1.0 - float(sec.remaining) / Rail.section_seconds()
			root.scale.y = lerpf(0.3, 1.0, clampf(done, 0.0, 1.0))
		section_nodes[sid] = {"root": root, "sig": sig}
	_sync_trains()
	_sync_selection()
	sync_preview()

static func _consist_cars(tr: Dictionary) -> Array:
	var cars := [{"kind": "loco", "pitch": 20.0, "prefix": "LO"}]
	var passengers: Array = tr.get("passengers", [])
	for p: Dictionary in passengers:
		cars.append({"kind": "flat", "pitch": 15.2, "prefix": "FL", "unit": p})
	var freight: Dictionary = Rail.clean_freight(tr.get("freight", {}))
	var fuel_qty := int(freight.get("fuel", 0))
	if fuel_qty > 0:
		cars.append({"kind": "tank", "pitch": 14.0, "prefix": "TK"})
	var box_types := 0
	for good: String in ["gold", "steel", "semiconductor_chips", "advanced_munitions"]:
		if int(freight.get(good, 0)) > 0:
			box_types += 1
	var box_count := mini(4, box_types)
	if box_count == 0 and fuel_qty == 0 and passengers.is_empty():
		box_count = 1
	for i in box_count:
		cars.append({"kind": "box", "pitch": 15.2, "prefix": "BX"})
	return cars

func _train_sig(tr: Dictionary) -> Array:
	var p_ids: Array = tr.get("passengers", []).map(func(u): return String(u.get("id", "")))
	return [String(tr.get("side", "blue")), Rail.clean_freight(tr.get("freight", {})), p_ids]

func _build_train_visual(tid: String, tr: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "Train_" + tid
	add_child(root)
	var specs := _consist_cars(tr)
	var cars := []
	var axles := []
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var scene: PackedScene = LOCO_SCENE
		if spec.kind == "box": scene = BOXCAR_SCENE
		elif spec.kind == "tank": scene = TANK_SCENE
		elif spec.kind == "flat": scene = FLAT_SCENE
		var car: Node3D = scene.instantiate()
		car.name = "Car_%d_%s" % [i, spec.kind]
		root.add_child(car)
		var n_ax := 6 if spec.kind == "loco" else 4
		for a_i in n_ax:
			var ax: Node = car.find_child(spec.prefix + "_Axle" + str(a_i), true, false)
			if ax is Node3D:
				axles.append(ax)
		if spec.kind == "loco":
			var mark := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.7, 0.08, 1.4)
			mark.mesh = box
			mark.material_override = world._flat(Color("#f07869") if tr.get("side", "blue") == "red" else Color("#76d6db"))
			mark.position = Vector3(0.0, 4.9, 1.0)
			car.add_child(mark)
		if spec.kind == "flat" and spec.has("unit"):
			var u: Dictionary = spec.unit
			var rider: Node3D = world._make_member(String(u.get("kind", "rifle")), 0, tr.get("side", "blue") == "red", String(u.get("variant", "")))
			rider.position = Vector3(0.0, 1.79, 0.0)
			rider.scale = Vector3.ONE
			car.add_child(rider)
		cars.append({"node": car, "pitch": float(spec.pitch)})
	return {"root": root, "sig": _train_sig(tr), "cars": cars, "axles": axles}

func _sync_trains() -> void:
	if world == null or world.forces == null:
		return
	var rail: Rail = world.forces.rail
	for tid: String in train_nodes.keys():
		if not rail.trains.has(tid):
			train_nodes[tid].root.queue_free()
			train_nodes.erase(tid)
	for tid: String in rail.trains:
		var tr: Dictionary = rail.trains[tid]
		var sig := _train_sig(tr)
		if train_nodes.has(tid) and train_nodes[tid].sig != sig:
			train_nodes[tid].root.queue_free()
			train_nodes.erase(tid)
		if not train_nodes.has(tid):
			train_nodes[tid] = _build_train_visual(tid, tr)
		var entry: Dictionary = train_nodes[tid]
		var cars: Array = entry.cars
		var trail: PackedVector2Array = tr.get("trail", PackedVector2Array())
		var back_m := 0.0
		for i in cars.size():
			var c: Dictionary = cars[i]
			if i > 0:
				back_m += float(cars[i - 1].pitch) * 0.5 + float(c.pitch) * 0.5
			var sample := {"position": tr.position, "dir": tr.facing} if trail.is_empty() else Rail.sample_trail(trail, back_m)
			var pos: Vector3 = world.ground(sample.position, 0.02)
			var st_id := String(tr.get("station_id", ""))
			if st_id != "":
				pos.y = _station_track_y(st_id, pos.y)
			var node: Node3D = c.node
			node.position = pos
			node.rotation.y = atan2(sample.dir.x, sample.dir.y)
		var rot_x := float(tr.get("travelled_m", 0.0)) / 0.46
		for ax: Node3D in entry.axles:
			ax.rotation.x = rot_x

func pick_train(screen: Vector2) -> String:
	if world == null or world.forces == null:
		return ""
	var best := ""
	var best_dist := 24.0
	for tid: String in train_nodes:
		var tr: Dictionary = world.forces.rail.trains.get(tid, {})
		if tr.is_empty() or String(tr.get("side", "blue")) != world.player_side():
			continue
		for c: Dictionary in train_nodes[tid].cars:
			var p3: Vector3 = c.node.global_position + Vector3(0.0, 2.2, 0.0)
			if world.camera.is_position_behind(p3):
				continue
			var d: float = world.camera.unproject_position(p3).distance_to(screen)
			if d <= best_dist:
				best_dist = d
				best = tid
	return best

func _sync_selection() -> void:
	var mesh: ImmediateMesh = selection_mesh.mesh
	mesh.clear_surfaces()
	var pv = world.production_view
	if pv == null:
		return
	if pv.train_selected():
		var tr: Dictionary = world.forces.rail.trains.get(pv.selected_train, {})
		if tr.is_empty():
			return
		var c: Vector2 = tr.position
		var r := 12.0 / World.METRES_PER_UNIT
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for k in 24:
			var a0 := TAU * float(k) / 24.0
			var a1 := TAU * float(k + 1) / 24.0
			mesh.surface_add_vertex(world.ground(c + Vector2.from_angle(a0) * r, 0.6))
			mesh.surface_add_vertex(world.ground(c + Vector2.from_angle(a1) * r, 0.6))
		mesh.surface_end()
		return
	if not pv.rail_selected():
		return
	var sec: Dictionary = world.forces.rail.sections.get(pv.selected_rail, {})
	if sec.is_empty():
		return
	var pts: PackedVector2Array = sec.points
	if pts.size() < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for offset_side in [-1.5, 1.5]:
		for i in range(1, pts.size()):
			var p0 := pts[i - 1]
			var p1 := pts[i]
			var dir := (p1 - p0).normalized()
			var n: Vector2 = Vector2(-dir.y, dir.x) * (offset_side / World.METRES_PER_UNIT)
			mesh.surface_add_vertex(world.ground(p0 + n, 0.8))
			mesh.surface_add_vertex(world.ground(p1 + n, 0.8))
	mesh.surface_end()

func _clear_preview() -> void:
	(preview_line.mesh as ImmediateMesh).clear_surfaces()
	for child in preview_modules.get_children():
		preview_modules.remove_child(child)
		child.queue_free()
	preview_line.visible = false
	preview_modules.visible = false
	_preview_sig.clear()

func sync_preview() -> void:
	var pv = world.production_view
	if pv == null or pv.placing != "rail_track":
		if not _preview_sig.is_empty() or preview_modules.get_child_count() > 0 or (preview_line.mesh as ImmediateMesh).get_surface_count() > 0 or preview_modules.visible or preview_line.visible:
			_clear_preview()
		return
	var anchor: Variant = pv.rail_anchor
	var snap: Dictionary = pv.rail_hover_snap
	var plan: Dictionary = pv.rail_plan
	var ok := false
	if anchor == null:
		ok = not snap.is_empty() and world.forces.rail._point_error(snap.point, world.height_at, world.all_buildings(), snap.get("kind", "free") != "free") == ""
	else:
		var builder_id: String = pv._rail_builder()
		var pay_econ: Variant = world.economy if builder_id == "" or not world.player_units().has(builder_id) else world.forces.unit_economy(world.player_units()[builder_id], world.economy)
		ok = plan.get("error", "") == "" and pay_econ.gold >= float(plan.get("gold", 0.0)) and int(pay_econ.stockpiles.get("steel", 0)) >= int(plan.get("steel", 0))
	var sig := [anchor, snap.get("point", Vector2.INF), plan.get("error", ""), plan.get("points", PackedVector2Array()).size(), ok]
	if sig == _preview_sig:
		return
	_clear_preview()
	_preview_sig = sig
	preview_line.visible = true
	preview_modules.visible = true
	var color := Color(0.3, 0.9, 0.4) if ok else Color(0.95, 0.3, 0.25)
	preview_line.material_override = world._flat(color)
	preview_line.material_override.no_depth_test = true
	preview_line.material_override.render_priority = 105
	var mesh: ImmediateMesh = preview_line.mesh
	if anchor == null:
		if snap.is_empty():
			return
		var c: Vector2 = snap.point
		var r := (4.0 if snap.get("kind", "free") != "free" else 2.5) / World.METRES_PER_UNIT
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for k in 24:
			var a0 := TAU * float(k) / 24.0
			var a1 := TAU * float(k + 1) / 24.0
			mesh.surface_add_vertex(world.ground(c + Vector2.from_angle(a0) * r, 0.8))
			mesh.surface_add_vertex(world.ground(c + Vector2.from_angle(a1) * r, 0.8))
		mesh.surface_end()
		return

	var pts: PackedVector2Array = plan.get("points", PackedVector2Array())
	if ok and pts.size() >= 2:
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for side in [-0.75, 0.75]:
			for i in range(1, pts.size()):
				var p0 := pts[i - 1]
				var p1 := pts[i]
				var dir := (p1 - p0).normalized()
				var n: Vector2 = Vector2(-dir.y, dir.x) * (side / World.METRES_PER_UNIT)
				mesh.surface_add_vertex(world.ground(p0 + n, 0.7))
				mesh.surface_add_vertex(world.ground(p1 + n, 0.7))
		mesh.surface_end()
		if float(plan.get("length_m", 0.0)) <= 400.0:
			var mod_sec := {"points": pts}
			for mod: Dictionary in Rail.section_modules(mod_sec):
				var node: Node3D = TRACK_SCENE.instantiate()
				node.position = world.ground(mod.center, 0.06)
				node.rotation.y = atan2(mod.dir.x, mod.dir.y)
				node.scale.z = clampf(float(mod.length_m) / Rail.MODULE_LENGTH_M, 0.1, 1.5)
				_apply_tint(node, _ghost_ok_mat)
				preview_modules.add_child(node)
	elif not snap.is_empty():
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		mesh.surface_add_vertex(world.ground(anchor, 0.8))
		mesh.surface_add_vertex(world.ground(snap.point, 0.8))
		mesh.surface_end()

# Returns the ID of the non-station track section under `screen`, or "".
func pick_section(screen: Vector2) -> String:
	if world == null or world.forces == null:
		return ""
	var point: Variant = world.screen_to_theatre(screen)
	if point == null:
		return ""
	var best := ""
	var best_dist_m := 6.0
	for sid: String in world.forces.rail.sections:
		var sec: Dictionary = world.forces.rail.sections[sid]
		if sec.station_id != "":
			continue
		var d_m := Rail.distance_to_section(sec, point) * World.METRES_PER_UNIT
		if d_m <= best_dist_m:
			best_dist_m = d_m
			best = sid
	if best != "":
		return best
	for sid: String in world.forces.rail.sections:
		var sec: Dictionary = world.forces.rail.sections[sid]
		if sec.station_id != "":
			continue
		var center3: Vector3 = world.ground(Rail.section_center(sec), 0.3)
		if world.camera.is_position_behind(center3):
			continue
		if world.camera.unproject_position(center3).distance_to(screen) <= 14.0:
			return sid
	return ""
