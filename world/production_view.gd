extends Node

# Presentation and controls for production buildings in the world: the command
# bar along the bottom of the screen, ghost placement on the terrain,
# construction sites, and production bays. The bar shows building cards while a
# Bulldozer is selected, and recruitment cards plus the unit queue while a
# building is selected. All rules live in campaign/production.gd; this script
# only draws state and forwards clicks.
const Data = preload("res://campaign/production_data.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const World = preload("res://shared/world.gd")
const Icons = preload("res://world/product_icons.gd")
const Field = preload("res://campaign/battlefield.gd")
const CELL_METRES := Field.CELL_SIZE*World.METRES_PER_UNIT # One engineer work fills one field cell.
const BUILD_ORDER := ["barracks","vehicle_factory","uav_factory","mining_facility","construction_center"]
const MINE := "gold_mine" # The legacy home gold mine: an economy item, not a placed building.
const SELECT := Color("#f2d16b")
const CARD := Vector2(80,112) # One card per building or product (eight fit beside the queue).
const SLOT := Vector2(44,44) # One queue slot.
const FOOTER := 62.0 # The world's status footer below the bar.

var world # The world scene: camera, ground(), picking, economy and notices.
var production := Production.new()
var nodes := {} # building id -> {"root","body","label","ring"}
var selected := ""
var placing := ""
# The building "picked up" by the Bulldozer while placing: a greyed-out copy of
# the building that follows the cursor, over a footprint that is green on valid
# ground and red where it cannot go.
var ghost := Node3D.new()
var ghost_body := MeshInstance3D.new()
var ghost_footprint := MeshInstance3D.new()
var ghost_label := Label3D.new()
const GHOST_GREY := Color(0.66,0.67,0.64,0.55)
const GHOST_OK := Color(0.3,0.9,0.4,0.5)
const GHOST_BAD := Color(0.95,0.3,0.25,0.5)
var panel := PanelContainer.new() # The command bar.
var panel_box := HBoxContainer.new()
var info := VBoxContainer.new()
var title := Label.new()
var detail := Label.new()
var cards := HBoxContainer.new()
var product_buttons := {} # product -> Button (building selected)
var build_buttons := {} # building kind or MINE -> Button (Bulldozer selected)
var work_buttons := {} # work kind -> Button (engineer selected)
var work_nodes := {} # field cell -> {"root","kind","site","label"}: finished works and sites
var ghost_work: Node3D = null # Grey work model carried while placing a work
var queue_box: VBoxContainer
var queue_title: Label
var queue_slots: Array[Button] = [] # Click a slot to cancel that order.
var queue_labels: Array[Label] = []
var queue_bars: Array[ProgressBar] = []
var hint := Label.new()
var _shape := ""
const BAY_GAP := 5.0 # Metres between a building front and its production bay.

func _ready() -> void:
	# Full width along the bottom, just above the status footer, growing upward.
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_bottom = -FOOTER-4.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#182e2bee")
	style.border_color = Color("#3f8f84")
	style.border_width_top = 2
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel",style)
	panel.visible = false
	panel.add_child(panel_box)
	panel_box.add_theme_constant_override("separation",12)
	info.custom_minimum_size = Vector2(160,0)
	panel_box.add_child(info)
	title.add_theme_color_override("font_color",SELECT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(160,0)
	info.add_child(title)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(160,0)
	detail.add_theme_font_size_override("font_size",13)
	info.add_child(detail)
	panel_box.add_child(VSeparator.new())
	cards.add_theme_constant_override("separation",4)
	panel_box.add_child(cards)
	world.hud.add_child(panel)
	hint.position = Vector2(300,48)
	hint.visible = false
	hint.add_theme_color_override("font_color",SELECT)
	world.hud.add_child(hint)
	ghost_body.mesh = BoxMesh.new()
	ghost_body.material_override = _ghost_material(GHOST_GREY)
	ghost_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(ghost_body)
	ghost_footprint.mesh = PlaneMesh.new()
	ghost_footprint.material_override = _ghost_material(GHOST_OK)
	ghost_footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_footprint.position.y = 0.3
	ghost.add_child(ghost_footprint)
	# Same style as the building labels (screen-sized, above the fog).
	ghost_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost_label.fixed_size = true
	ghost_label.pixel_size = 0.0006
	ghost_label.font_size = 26
	ghost_label.outline_size = 5
	ghost_label.outline_modulate = Color("#16211f")
	ghost_label.no_depth_test = true
	ghost_label.render_priority = 110
	ghost_label.modulate = Color("#d9d7cc")
	ghost.add_child(ghost_label)
	ghost.visible = false
	world.add_child(ghost)
	refresh()

func _ghost_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

# Drop every building view and selection (before a loaded game replaces the buildings).
func reset() -> void:
	for id: String in nodes:
		var view: Dictionary = nodes[id]
		view.root.queue_free()
		view.label.queue_free()
	nodes.clear()
	for cell: Vector2i in work_nodes:
		work_nodes[cell].root.queue_free()
		work_nodes[cell].label.queue_free()
	work_nodes.clear()
	selected = ""
	placing = ""
	ghost.visible = false
	_shape = ""

# ---------------------------------------------------------------- building cards

# A build card was pressed: start placing that building, or start the gold mine.
func choose_building(kind: String) -> void:
	if kind == MINE:
		if world.economy.build_mine():
			world.notify("Gold mine construction started")
		else:
			world.notify("Cannot start a gold mine now")
		refresh()
		return
	if world.economy.gold < Data.BUILDINGS[kind].cost:
		world.notify("Needs %dg for a %s" % [ceili(Data.BUILDINGS[kind].cost),Data.BUILDINGS[kind].name])
		return
	begin_placing(kind)

func _lead() -> Dictionary:
	return world.forces._units.get(world.selected_id,{})

func begin_placing(kind: String) -> void:
	if ghost_work != null:
		ghost_work.queue_free()
		ghost_work = null
	if Data.WORKS.has(kind):
		if not _lead().get("engineer",false):
			world.notify("Select Engineer Infantry or an Engineer Technical to build works")
			return
		var work: Dictionary = Data.WORKS[kind]
		placing = kind
		selected = ""
		ghost_body.visible = false
		ghost_work = _work_model(kind)
		_tint(ghost_work,GHOST_GREY)
		ghost.add_child(ghost_work)
		(ghost_footprint.mesh as PlaneMesh).size = Vector2(CELL_METRES,CELL_METRES)
		ghost_label.text = "%s · %dg" % [work.name,work.cost]
		ghost_label.position.y = 10.0
	else:
		if world.builder_positions().is_empty():
			world.notify("Needs a Bulldozer: produce one at the Construction Center")
			return
		placing = kind
		selected = ""
		var spec: Dictionary = Data.BUILDINGS[kind]
		ghost_body.visible = true
		(ghost_body.mesh as BoxMesh).size = spec.size
		ghost_body.position.y = spec.size.y*0.5
		(ghost_footprint.mesh as PlaneMesh).size = Vector2(spec.size.x+4.0,spec.size.z+4.0)
		ghost_label.text = "%s · %dg" % [spec.name,spec.cost]
		ghost_label.position.y = spec.size.y+5.0
	ghost.visible = false
	refresh()
	# Picked up: the ghost appears under the cursor at once, not on the next mouse move.
	if world.is_inside_tree():
		hover(world.get_viewport().get_mouse_position())

func cancel_placing() -> void:
	placing = ""
	ghost.visible = false
	refresh()

func hover(screen: Vector2) -> void:
	if placing == "":
		return
	var target: Variant = world.screen_to_theatre(screen)
	if target == null:
		ghost.visible = false
		return
	var ok := false
	if Data.WORKS.has(placing):
		target = Field.center_of(Field.cell_at(target)) # Works snap to their cell.
		ok = _work_error(placing,target) == ""
	else:
		ok = production.placement_error(placing,target) == "" and _works_under(placing,target) == ""
	ghost.position = world.ground(target)
	(ghost_footprint.material_override as StandardMaterial3D).albedo_color = GHOST_OK if ok else GHOST_BAD
	ghost.visible = true

# Left click while placing. Returns true if a building was placed.
func try_place(screen: Vector2) -> bool:
	var target: Variant = world.screen_to_theatre(screen)
	if target == null:
		return false
	if Data.WORKS.has(placing):
		return _try_place_work(target)
	var error := production.placement_error(placing,target)
	if error == "":
		error = _works_under(placing,target)
	if error != "":
		world.notify(error)
		return false
	var kind := placing
	var id := production.place(kind,target,world.economy)
	if id == "":
		world.notify("Needs %dg" % ceili(Data.BUILDINGS[kind].cost))
		return false
	# The selected Bulldozer drives to the site, else the nearest one; construction
	# advances only while one is there.
	var builder := ""
	var lead: Dictionary = world.forces._units.get(world.selected_id,{})
	if lead.get("builder",false):
		builder = lead.id
	else:
		var nearest_distance := INF
		for unit: Dictionary in world.forces.snapshot_for("blue"):
			if unit.get("builder",false) and unit.position.distance_to(target) < nearest_distance:
				builder = unit.id
				nearest_distance = unit.position.distance_to(target)
	if builder != "":
		world.forces.submit_move(builder,target)
	world.notify("%s construction started: Bulldozer %s on its way" % [Data.BUILDINGS[kind].name,builder])
	placing = ""
	ghost.visible = false
	world.select_unit("")
	selected = id
	sync(0.0)
	return true

# ---------------------------------------------------------------- engineer works

func _cell_rect(point: Vector2) -> Rect2:
	return Rect2(Vector2(Field.cell_at(point)*Field.CELL_SIZE),Vector2.ONE*Field.CELL_SIZE)

func _building_rect(kind: String, at: Vector2) -> Rect2:
	var size: Vector3 = Data.BUILDINGS[kind].size/World.METRES_PER_UNIT
	return Rect2(at-Vector2(size.x,size.z)*0.5,Vector2(size.x,size.z))

# Empty when a new work site may go at `point` (simulation rules plus buildings).
func _work_error(kind: String, point: Vector2) -> String:
	var site: Dictionary = world.forces.work_site_at(point)
	if not site.is_empty() and site.kind == kind:
		return "" # Rejoining an unfinished site.
	var error: String = world.forces.work_error(kind,point)
	if error != "":
		return error
	for building: Dictionary in production.buildings.values():
		if _building_rect(building.kind,building.position).intersects(_cell_rect(point)):
			return "Too close to the %s" % Data.BUILDINGS[building.kind].name
	return ""

# Empty when a building at `at` overlaps no engineer work or work site.
func _works_under(kind: String, at: Vector2) -> String:
	var rect := _building_rect(kind,at)
	for cell: Vector2i in world.forces.field.structures.keys()+world.forces.work_sites.keys():
		if rect.intersects(Rect2(Vector2(cell*Field.CELL_SIZE),Vector2.ONE*Field.CELL_SIZE)):
			return "Engineer works in the way"
	return ""

# Left click while carrying a work: the selected engineer goes to build it.
func _try_place_work(target: Vector2) -> bool:
	var kind := placing
	var work: Dictionary = Data.WORKS[kind]
	var site: Dictionary = world.forces.work_site_at(target)
	var joining: bool = not site.is_empty() and site.kind == kind
	var error := _work_error(kind,target)
	if error == "" and not joining and world.economy.gold < work.cost:
		error = "Needs %dg for a %s" % [ceili(work.cost),work.name.to_lower()]
	if error == "":
		error = world.forces.order_work(world.selected_id,kind,target)
	if error != "":
		world.notify(error)
		return false
	if not joining:
		world.economy.spend(work.cost)
	world.notify("%s %s: %s on its way" % [work.name,"resumed" if joining else "started",world.selected_id])
	placing = ""
	ghost.visible = false
	sync(0.0)
	return true

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.position = at
	box.material_override = world._flat(color)
	parent.add_child(box)

# Placeholder models filling one field cell (about 83 m), origin at the cell centre.
func _work_model(kind: String) -> Node3D:
	var root := Node3D.new()
	var half := CELL_METRES*0.5
	match kind:
		"wall": # Barrier blocks around the whole cell.
			for side in [-1.0,1.0]:
				_box(root,Vector3(CELL_METRES,3.0,2.4),Vector3(0,1.5,side*(half-1.2)),Color("#8b7f63"))
				_box(root,Vector3(2.4,3.0,CELL_METRES-4.8),Vector3(side*(half-1.2),1.5,0),Color("#8b7f63"))
			for i in 8: # Block joints.
				var x := -half+CELL_METRES*(i+0.5)/8.0
				for side in [-1.0,1.0]:
					_box(root,Vector3(0.3,3.1,2.5),Vector3(x,1.55,side*(half-1.2)),Color("#6f664f"))
		"bunker":
			_box(root,Vector3(18,1.2,18),Vector3(0,0.6,0),Color("#8d8461")) # Sandbag base.
			_box(root,Vector3(14,3.2,14),Vector3(0,1.6,0),Color("#77776f"))
			_box(root,Vector3(16,0.8,16),Vector3(0,3.6,0),Color("#66665f")) # Roof slab.
			for side in [-1.0,1.0]:
				_box(root,Vector3(9,0.6,0.3),Vector3(0,2.4,side*7.05),Color("#1d1f1c")) # Firing slits.
		"minefield":
			var stakes := 6
			for i in stakes:
				var t := -half+CELL_METRES*i/float(stakes-1)
				for at: Vector3 in [Vector3(t,0.65,-half),Vector3(t,0.65,half),Vector3(-half,0.65,t),Vector3(half,0.65,t)]:
					_box(root,Vector3(0.25,1.3,0.25),at,Color("#d9d2b5"))
			for side in [-1.0,1.0]: # Warning tape.
				_box(root,Vector3(CELL_METRES,0.1,0.1),Vector3(0,1.1,side*half),Color("#c0392b"))
				_box(root,Vector3(0.1,0.1,CELL_METRES),Vector3(side*half,1.1,0),Color("#c0392b"))
			for at: Vector3 in [Vector3(0,1.6,-half),Vector3(0,1.6,half),Vector3(-half,1.6,0),Vector3(half,1.6,0)]:
				var facing_z := absf(at.z) > 1.0
				_box(root,Vector3(1.8,1.2,0.15) if facing_z else Vector3(0.15,1.2,1.8),at,Color("#c0392b")) # Signs.
			for i in 14: # Buried mines, just showing.
				var spot := Vector2(fposmod(i*37.0,CELL_METRES-12.0)-half+6.0,fposmod(i*53.0+11.0,CELL_METRES-12.0)-half+6.0)
				_box(root,Vector3(0.9,0.15,0.9),Vector3(spot.x,0.08,spot.y),Color("#3e3a2c"))
	return root

func _tint(model: Node3D, color: Color) -> void:
	for child in model.get_children():
		if child is MeshInstance3D:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			child.material_override = material

# Finished works keep their colours; sites are grey and rise with their progress.
func _sync_works() -> void:
	var forces = world.forces
	var present := {}
	for cell: Vector2i in forces.field.structures:
		present[cell] = {"kind":forces.field.structures[cell],"site":false}
	for cell: Vector2i in forces.work_sites:
		present[cell] = {"kind":forces.work_sites[cell].kind,"site":true}
	for cell: Vector2i in work_nodes.keys():
		var view: Dictionary = work_nodes[cell]
		if not present.has(cell) or present[cell].kind != view.kind or present[cell].site != view.site:
			view.root.queue_free()
			view.label.queue_free()
			work_nodes.erase(cell)
	for cell: Vector2i in present:
		if not work_nodes.has(cell):
			var center := Field.center_of(cell)
			var root := _work_model(present[cell].kind)
			root.name = "Work_%d_%d" % [cell.x,cell.y]
			root.position = world.ground(center)
			if present[cell].site:
				_tint(root,Color(0.62,0.63,0.6,0.8))
			world.add_child(root)
			var label: Label3D = world._label("",world.ground(center,12.0),22,Color("#f6eed4"))
			work_nodes[cell] = {"root":root,"kind":present[cell].kind,"site":present[cell].site,"label":label}
		var view: Dictionary = work_nodes[cell]
		view.label.visible = view.site
		if view.site:
			var site: Dictionary = forces.work_sites[cell]
			var work: Dictionary = Data.WORKS[site.kind]
			var done: float = 1.0-site.remaining/work.seconds
			view.root.scale.y = lerpf(0.15,1.0,done)
			var state := "%d%%" % roundi(done*100) if site.attended else "waiting for an engineer"
			if site.get("blocked",false):
				state = "clear the ground to finish"
			view.label.text = "%s · %s" % [work.name,state]

# ---------------------------------------------------------------- selection

func pick(screen: Vector2) -> String:
	var best := ""
	var best_distance := INF
	for id: String in production.buildings:
		var building: Dictionary = production.buildings[id]
		var at: Vector3 = world.ground(building.position)
		if world.camera.is_position_behind(at):
			continue
		var centre: Vector2 = world.camera.unproject_position(at)
		var half: float = Data.BUILDINGS[building.kind].size.x*0.5
		var reach := maxf(world.PICK_PIXELS,centre.distance_to(world.camera.unproject_position(at+Vector3(half,0,0))))
		var distance := centre.distance_to(screen)
		if distance <= reach and distance < best_distance:
			best = id
			best_distance = distance
	return best

func select(id: String) -> void:
	selected = id
	if id != "":
		world.select_unit("")
	sync(0.0)

# ---------------------------------------------------------------- queue controls

func queue_product(product: String) -> void:
	if selected == "":
		return
	if production.queue(selected,product,world.economy):
		world.notify("%s queued" % Data.PRODUCTS[product].name)
	else:
		world.notify(production.queue_error(selected,product,world.economy.gold))
	refresh()

func cancel_item(index: int) -> void:
	if production.cancel(selected,index,world.economy):
		world.notify("Order cancelled and refunded")
	refresh()

# ---------------------------------------------------------------- views

func sync(_delta: float) -> void:
	for id: String in production.buildings:
		if not nodes.has(id):
			_create(production.buildings[id])
		var building: Dictionary = production.buildings[id]
		var view: Dictionary = nodes[id]
		var spec: Dictionary = Data.BUILDINGS[building.kind]
		var done := 1.0 if production.operational(id) else maxf(0.12,production.progress(id))
		view.body.scale.y = done
		view.body.position.y = spec.size.y*0.5*done
		view.body.material_override.albedo_color = spec.color.darkened(0.35*(1.0-done))
		view.ring.visible = id == selected
		var state := ""
		if not production.operational(id):
			state = " · %d%%" % roundi(production.progress(id)*100) if building.get("attended",true) else " · waiting for Bulldozer"
		elif not building.queue.is_empty():
			state = " · %d queued" % building.queue.size()
		view.label.text = spec.name+state
		_sync_bay(view,building,spec)
	_sync_works()
	refresh()

func _create(building: Dictionary) -> void:
	var spec: Dictionary = Data.BUILDINGS[building.kind]
	var root := Node3D.new()
	root.name = building.id
	# Level pad: the box rests on the lowest ground under its footprint, deep enough to bury slopes.
	var lowest := INF
	var half: Vector3 = spec.size*0.5
	for dx in [-1,0,1]:
		for dz in [-1,0,1]:
			var sample: Vector2 = World.to_metres(building.position)+Vector2(dx*half.x,dz*half.z)
			lowest = minf(lowest,world.height_at(sample))
	var m := World.to_metres(building.position)
	root.position = Vector3(m.x,lowest-0.3,m.y)
	world.add_child(root)
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(spec.size.x,spec.size.y+(world.height_at(m)-lowest)+0.3,spec.size.z)
	body.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = spec.color
	material.roughness = 0.9
	body.material_override = material
	root.add_child(body)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = spec.size.x*0.62
	torus.outer_radius = torus.inner_radius+0.35
	torus.rings = 32
	torus.ring_segments = 6
	ring.mesh = torus
	ring.position.y = 0.45
	ring.material_override = world._flat(SELECT)
	root.add_child(ring)
	var label: Label3D = world._label(spec.name,Vector3(m.x,world.height_at(m)+spec.size.y+7.0,m.y),26,Color("#f6eed4"))
	var bay := Node3D.new()
	bay.position = Vector3(0,0,spec.size.z*0.5+BAY_GAP+4.0)
	# Rest on the terrain at the bay, not on the building's level pad.
	bay.position.y = world.height_at(m+Vector2(0,bay.position.z))-root.position.y+0.25
	bay.visible = false
	root.add_child(bay)
	nodes[building.id] = {"root":root,"body":body,"label":label,"ring":ring,"bay":bay,"bay_product":"","bay_pad":null}

# ---------------------------------------------------------------- command bar

# "building" while a building is selected, "dozer" while a Bulldozer leads the
# unit selection, "engineer" while an engineer does, otherwise "" (bar hidden).
func mode() -> String:
	if selected != "" and production.buildings.has(selected):
		return "building"
	var lead := _lead()
	if lead.get("builder",false):
		return "dozer"
	if lead.get("engineer",false):
		return "engineer"
	return ""

func _structure() -> String:
	match mode():
		"building":
			var building: Dictionary = production.buildings[selected]
			return "building|%s|%s|%s" % [selected,production.operational(selected),building.queue.size() > 0]
		"dozer", "engineer":
			return "%s|%s" % [mode(),world.selected_id]
	return ""

func refresh() -> void:
	hint.visible = placing != ""
	if Data.WORKS.has(placing):
		hint.text = "Place %s (%dg): click ground in the Stonecross district · right-click or Esc cancels" % [Data.WORKS[placing].name,Data.WORKS[placing].cost]
	elif placing != "":
		hint.text = "Place %s (%dg): click open ground near the outpost · right-click or Esc cancels" % [Data.BUILDINGS[placing].name,Data.BUILDINGS[placing].cost]
	if selected != "" and not production.buildings.has(selected):
		selected = ""
	var shape := _structure()
	panel.visible = shape != ""
	if shape != _shape:
		_shape = shape
		_rebuild_bar()
	match mode():
		"building":
			_update_building()
		"dozer":
			_update_dozer()
		"engineer":
			_update_engineer()

func _card(node_name: String, icon: String, on_press: Callable) -> Button:
	var card := Button.new()
	card.name = node_name
	card.icon = Icons.icon(icon)
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.custom_minimum_size = CARD
	card.add_theme_font_size_override("font_size",11)
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(on_press)
	cards.add_child(card)
	return card

func _rebuild_bar() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	if queue_box != null:
		panel_box.remove_child(queue_box)
		queue_box.queue_free()
		queue_box = null
	product_buttons.clear()
	build_buttons.clear()
	work_buttons.clear()
	queue_slots.clear()
	queue_labels.clear()
	queue_bars.clear()
	match mode():
		"dozer":
			for kind: String in BUILD_ORDER:
				build_buttons[kind] = _card("Build_"+kind,kind,choose_building.bind(kind))
			build_buttons[MINE] = _card("Build_"+MINE,MINE,choose_building.bind(MINE))
		"engineer":
			for kind: String in Data.WORK_ORDER:
				work_buttons[kind] = _card("Work_"+kind,kind,begin_placing.bind(kind))
		"building":
			if not production.operational(selected):
				return
			for product: String in Data.BUILDINGS[production.buildings[selected].kind].products:
				product_buttons[product] = _card("Produce_"+product,product,queue_product.bind(product))
			_build_queue()

func _build_queue() -> void:
	queue_box = VBoxContainer.new()
	queue_box.name = "Queue"
	queue_title = Label.new()
	queue_title.modulate = Color("#b9c6b8")
	queue_box.add_child(queue_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	queue_box.add_child(row)
	for i in Data.MAX_QUEUE:
		var slot := VBoxContainer.new()
		slot.name = "Queue_%d" % i
		slot.add_theme_constant_override("separation",2)
		var button := Button.new()
		button.name = "Cancel"
		button.custom_minimum_size = SLOT
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(cancel_item.bind(i))
		slot.add_child(button)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(SLOT.x,6)
		bar.show_percentage = false
		bar.max_value = 1.0
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#8fd16b")
		var back := StyleBoxFlat.new()
		back.bg_color = Color("#0f1411")
		bar.add_theme_stylebox_override("fill",fill)
		bar.add_theme_stylebox_override("background",back)
		slot.add_child(bar)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",11)
		slot.add_child(label)
		row.add_child(slot)
		queue_slots.append(button)
		queue_bars.append(bar)
		queue_labels.append(label)
	panel_box.add_child(queue_box)

func _update_dozer() -> void:
	var lead: Dictionary = world.forces._units[world.selected_id]
	title.text = "Bulldozer  (%s)" % lead.id
	detail.text = ("Placing %s: click open ground · Esc cancels" % Data.BUILDINGS[placing].name) if placing != "" \
		else "Choose a building, then click open ground near the outpost. This Bulldozer drives there and builds it."
	var gold: float = world.economy.gold
	for kind: String in BUILD_ORDER:
		var spec: Dictionary = Data.BUILDINGS[kind]
		var button: Button = build_buttons[kind]
		var short: bool = gold < spec.cost
		button.text = "%s\n%dg · %ds%s" % [spec.name,spec.cost,spec.seconds,"\nNeeds %dg" % ceili(spec.cost) if short else ""]
		button.disabled = short
		button.modulate = SELECT if placing == kind else Color.WHITE
		button.tooltip_text = "%s · %d HP\nMakes: %s" % [spec.name,spec.get("health",0),", ".join(spec.products.map(func(p): return Data.PRODUCTS[p].name))]
	var economy = world.economy
	var mine: Button = build_buttons[MINE]
	if economy.mine_operating:
		mine.text = "Gold mine\n+%dg/min" % Economy.MINE_OUTPUT
	elif economy.mine_remaining > 0:
		mine.text = "Gold mine\nbuilding · %ds" % ceili(economy.mine_remaining)
	else:
		mine.text = "Gold mine\n%dg · %ds" % [Economy.MINE_COST,Economy.MINE_SECONDS]
	mine.disabled = economy.mine_operating or economy.mine_remaining > 0 or gold < Economy.MINE_COST
	mine.tooltip_text = "Home gold mine: +%dg/min once built. Needs no site." % Economy.MINE_OUTPUT

func _update_engineer() -> void:
	var lead := _lead()
	title.text = "%s  (%s)" % [Data.PRODUCTS.get(lead.get("variant",""),{}).get("name","Engineers"),lead.id]
	var site: Dictionary = world.forces.work_sites.get(lead.get("work_cell",Vector2i(-999,-999)),{})
	if Data.WORKS.has(placing):
		detail.text = "Placing %s: click ground · Esc cancels" % Data.WORKS[placing].name
	elif not site.is_empty():
		detail.text = "Building a %s · %ds left%s" % [Data.WORKS[site.kind].name.to_lower(),ceili(site.remaining),"" if site.attended else " (on the way)"]
	else:
		detail.text = "Choose a work, then click ground in the Stonecross district. The engineers build while they stay beside it."
	var gold: float = world.economy.gold
	for kind: String in work_buttons:
		var work: Dictionary = Data.WORKS[kind]
		var button: Button = work_buttons[kind]
		var short: bool = gold < work.cost
		button.text = "%s\n%dg · %ds%s" % [work.name,work.cost,work.seconds,"\nNeeds %dg" % ceili(work.cost) if short else ""]
		button.disabled = short
		button.modulate = SELECT if placing == kind else Color.WHITE
		button.tooltip_text = "%s: %s\n%s" % [work.name,work.blurb,"Placeholder cost and time: not in the balance workbook yet." if work.get("placeholder",false) else "Cost and time from the balance workbook."]

func _update_building() -> void:
	var building: Dictionary = production.buildings[selected]
	var spec: Dictionary = Data.BUILDINGS[building.kind]
	title.text = "%s  (%s)" % [spec.name,selected]
	if not production.operational(selected):
		detail.text = "Under construction · %d%% · %ds left%s\nHP %d/%d" % [roundi(production.progress(selected)*100),ceili(building.build_remaining),"" if building.get("attended",true) else " - waiting for Bulldozer",building.hp,building.max_hp]
		return
	detail.text = "Operational · HP %d/%d\nClick a card to recruit; click a queued unit to cancel it." % [building.hp,building.max_hp]
	for product: String in product_buttons:
		var item: Dictionary = Data.PRODUCTS[product]
		var button: Button = product_buttons[product]
		if item.get("pending",false):
			button.text = "%s\nstats pending" % item.name
			button.disabled = true
			continue
		var error := production.queue_error(selected,product,world.economy.gold)
		button.text = "%s\n%dg · %ds%s" % [item.name,item.cost,item.seconds,"" if error == "" else "\n"+error]
		button.disabled = error != ""
		button.tooltip_text = "%s\n%d members · %d HP · range %d · observation %d · armor-pen %d%%\nTargets: %s\nInputs: %s (gold only for now)" % [
			item.name,item.members,item.health,item.sheet.range,item.sheet.observation,item.sheet.armor_pen,item.sheet.targets,", ".join(spec.inputs)]
	queue_title.text = "Queue (%d/%d)" % [building.queue.size(),Data.MAX_QUEUE]
	for i in queue_slots.size():
		var used: bool = i < building.queue.size()
		var button := queue_slots[i]
		button.disabled = not used
		button.icon = Icons.icon(building.queue[i].product) if used else null
		button.tooltip_text = "%s · click to cancel and refund" % Data.PRODUCTS[building.queue[i].product].name if used else ""
		queue_labels[i].text = ("%ds" % ceili(building.queue[i].remaining)) if used else ""
		queue_bars[i].value = 1.0-building.queue[0].remaining/Data.PRODUCTS[building.queue[0].product].seconds if i == 0 and used else 0.0
		queue_bars[i].modulate.a = 1.0 if i == 0 and used else 0.25

# The unit being produced stands on a pad in front of the building and
# rises with the production progress; it disappears when the queue is empty.
func _sync_bay(view: Dictionary, building: Dictionary, spec: Dictionary) -> void:
	var bay: Node3D = view.bay
	var front: Dictionary = building.queue[0] if production.operational(building.id) and not building.queue.is_empty() else {}
	bay.visible = not front.is_empty()
	if front.is_empty():
		view.bay_product = ""
		return
	if view.bay_product != front.product:
		view.bay_product = front.product
		for child in bay.get_children():
			bay.remove_child(child)
			child.queue_free()
		var item: Dictionary = Data.PRODUCTS[front.product]
		var pad := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(14.0 if item.sim.kind == "technical" else 9.0,0.4,12.0 if item.sim.kind == "technical" else 6.0)
		pad.mesh = slab
		pad.material_override = world._flat(Color("#c9c19a"))
		bay.add_child(pad)
		for i in item.members:
			var member: Node3D = world._make_member(item.sim.kind,i,false,front.product)
			var offset: Vector2 = world._offset(item.sim.kind,i)
			member.position = Vector3(offset.x,0.15,offset.y)
			bay.add_child(member)
	var done: float = 1.0-front.remaining/Data.PRODUCTS[front.product].seconds
	for child in bay.get_children():
		if child is MeshInstance3D:
			continue
		child.scale = Vector3.ONE*lerpf(0.35,1.0,done)
