extends Node

# Presentation and controls for production buildings in the world: the Build
# menu with costs, ghost placement on the terrain, construction sites, and a
# panel with the selected building's products and unit queue. All rules live in
# campaign/production.gd; this script only draws state and forwards clicks.
const Data = preload("res://campaign/production_data.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const World = preload("res://shared/world.gd")
const Icons = preload("res://world/product_icons.gd")
const BUILD_ORDER := ["barracks","vehicle_factory","uav_factory","mining_facility","construction_center"]
const MINE_ID := 5 # After the BUILD_ORDER entries.
const SELECT := Color("#f2d16b")

var world # The world scene: camera, ground(), picking, economy and notices.
var production := Production.new()
var nodes := {} # building id -> {"root","body","label","ring"}
var selected := ""
var placing := ""
var ghost := MeshInstance3D.new()
var build_menu := MenuButton.new()
var panel := PanelContainer.new()
var panel_box := VBoxContainer.new()
var title := Label.new()
var detail := Label.new()
var product_buttons := {} # product -> Button
var queue_labels: Array[Label] = []
var queue_icons: Array[TextureRect] = []
var queue_bars: Array[ProgressBar] = []
var queue_title: Label
var hint := Label.new()
var _shape := ""
const BAY_GAP := 5.0 # Metres between a building front and its production bay.

func _ready() -> void:
	var menu := build_menu.get_popup()
	for i in BUILD_ORDER.size():
		menu.add_item(BUILD_ORDER[i],i)
	menu.add_item("Gold mine",MINE_ID)
	menu.id_pressed.connect(_menu_pressed)
	build_menu.position = Vector2(560,3)
	build_menu.size = Vector2(190,34)
	build_menu.flat = false
	world.hud.add_child(build_menu)
	# Anchored to the right edge and growing leftward so long labels never leave the window.
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_right = -8.0
	panel.offset_top = 48.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size = Vector2(290,0)
	panel.visible = false
	panel.add_child(panel_box)
	panel_box.add_child(title)
	panel_box.add_child(detail)
	world.hud.add_child(panel)
	hint.position = Vector2(300,48)
	hint.visible = false
	hint.add_theme_color_override("font_color",SELECT)
	world.hud.add_child(hint)
	var box := BoxMesh.new()
	ghost.mesh = box
	ghost.visible = false
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ghost)
	refresh()

# Drop every building view and selection (before a loaded game replaces the buildings).
func reset() -> void:
	for id: String in nodes:
		var view: Dictionary = nodes[id]
		view.root.queue_free()
		view.label.queue_free()
	nodes.clear()
	selected = ""
	placing = ""
	ghost.visible = false
	_shape = ""

# ---------------------------------------------------------------- building menu

func _menu_pressed(id: int) -> void:
	if id == MINE_ID:
		if world.economy.build_mine():
			world.notify("Gold mine construction started")
		else:
			world.notify("Cannot start a gold mine now")
		refresh()
		return
	var kind: String = BUILD_ORDER[id]
	if world.economy.gold < Data.BUILDINGS[kind].cost:
		world.notify("Needs %dg for a %s" % [ceili(Data.BUILDINGS[kind].cost),Data.BUILDINGS[kind].name])
		return
	begin_placing(kind)

func begin_placing(kind: String) -> void:
	if world.builder_positions().is_empty():
		world.notify("Needs a Bulldozer: produce one at the Construction Center")
		return
	placing = kind
	selected = ""
	ghost.mesh.size = Data.BUILDINGS[kind].size
	ghost.visible = false
	refresh()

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
	var ok: bool = production.placement_error(placing,target) == ""
	var size: Vector3 = Data.BUILDINGS[placing].size
	var at: Vector3 = world.ground(target)
	ghost.position = at+Vector3(0,size.y*0.5,0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3,0.9,0.4,0.45) if ok else Color(0.95,0.3,0.25,0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override = material
	ghost.visible = true

# Left click while placing. Returns true if a building was placed.
func try_place(screen: Vector2) -> bool:
	var target: Variant = world.screen_to_theatre(screen)
	if target == null:
		return false
	var error := production.placement_error(placing,target)
	if error != "":
		world.notify(error)
		return false
	var kind := placing
	var id := production.place(kind,target,world.economy)
	if id == "":
		world.notify("Needs %dg" % ceili(Data.BUILDINGS[kind].cost))
		return false
	# The nearest Bulldozer drives to the site; construction advances only while one is there.
	var nearest := ""
	var nearest_distance := INF
	for unit: Dictionary in world.forces.snapshot_for("blue"):
		if unit.get("builder",false) and unit.position.distance_to(target) < nearest_distance:
			nearest = unit.id
			nearest_distance = unit.position.distance_to(target)
	if nearest != "":
		world.forces.submit_move(nearest,target)
	world.notify("%s construction started: Bulldozer %s on its way" % [Data.BUILDINGS[kind].name,nearest])
	placing = ""
	ghost.visible = false
	selected = id
	sync(0.0)
	return true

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

# ---------------------------------------------------------------- panel

func _structure() -> String:
	if selected == "" or not production.buildings.has(selected):
		return ""
	var building: Dictionary = production.buildings[selected]
	return "%s|%s|%s" % [selected,production.operational(selected),building.queue.map(func(i): return i.product)]

func refresh() -> void:
	_refresh_menu()
	hint.visible = placing != ""
	if placing != "":
		hint.text = "Place %s (%dg): click open ground near the outpost · right-click or Esc cancels" % [Data.BUILDINGS[placing].name,Data.BUILDINGS[placing].cost]
	if selected != "" and not production.buildings.has(selected):
		selected = ""
	panel.visible = selected != ""
	if selected == "":
		_shape = ""
		return
	var shape := _structure()
	if shape != _shape:
		_shape = shape
		_rebuild_panel()
	_update_panel()

func _refresh_menu() -> void:
	var gold: float = world.economy.gold
	build_menu.text = "%dg · Build" % floori(gold)
	var menu := build_menu.get_popup()
	for i in BUILD_ORDER.size():
		var spec: Dictionary = Data.BUILDINGS[BUILD_ORDER[i]]
		menu.set_item_text(i,"%s · %dg · %ds" % [spec.name,spec.cost,spec.seconds])
		menu.set_item_disabled(i,gold < spec.cost)
	var economy = world.economy
	if economy.mine_operating:
		menu.set_item_text(MINE_ID,"Gold mine · +%dg/min" % Economy.MINE_OUTPUT)
	elif economy.mine_remaining > 0:
		menu.set_item_text(MINE_ID,"Gold mine · %ds" % ceili(economy.mine_remaining))
	else:
		menu.set_item_text(MINE_ID,"Gold mine · %dg · %ds" % [Economy.MINE_COST,Economy.MINE_SECONDS])
	menu.set_item_disabled(MINE_ID,economy.mine_operating or economy.mine_remaining > 0 or gold < Economy.MINE_COST)

func _rebuild_panel() -> void:
	for child in panel_box.get_children():
		if child != title and child != detail:
			panel_box.remove_child(child)
			child.queue_free()
	product_buttons.clear()
	queue_labels.clear()
	queue_icons.clear()
	queue_bars.clear()
	var building: Dictionary = production.buildings[selected]
	var spec: Dictionary = Data.BUILDINGS[building.kind]
	if not production.operational(selected):
		return
	var produce := Label.new()
	produce.text = "Produce"
	produce.modulate = Color("#b9c6b8")
	panel_box.add_child(produce)
	for product: String in spec.products:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = Icons.icon(product)
		button.name = "Produce_"+product
		button.pressed.connect(queue_product.bind(product))
		panel_box.add_child(button)
		product_buttons[product] = button
	queue_title = Label.new()
	queue_title.modulate = Color("#b9c6b8")
	panel_box.add_child(queue_title)
	for i in Data.MAX_QUEUE:
		var row := HBoxContainer.new()
		row.name = "Queue_%d" % i
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(32,32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(54,12)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = 1.0
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#8fd16b")
		var back := StyleBoxFlat.new()
		back.bg_color = Color("#0f1411")
		bar.add_theme_stylebox_override("fill",fill)
		bar.add_theme_stylebox_override("background",back)
		row.add_child(bar)
		var cancel := Button.new()
		cancel.text = "✕"
		cancel.name = "Cancel"
		cancel.pressed.connect(cancel_item.bind(i))
		row.add_child(cancel)
		panel_box.add_child(row)
		queue_labels.append(label)
		queue_icons.append(icon)
		queue_bars.append(bar)

func _update_panel() -> void:
	var building: Dictionary = production.buildings[selected]
	var spec: Dictionary = Data.BUILDINGS[building.kind]
	title.text = "%s  (%s)" % [spec.name,selected]
	if not production.operational(selected):
		detail.text = "Under construction · %d%% · %ds left%s\nHP %d/%d" % [roundi(production.progress(selected)*100),ceili(building.build_remaining),"" if building.get("attended",true) else " - waiting for Bulldozer",building.hp,building.max_hp]
		return
	detail.text = "Operational · HP %d/%d" % [building.hp,building.max_hp]
	for product: String in product_buttons:
		var item: Dictionary = Data.PRODUCTS[product]
		var button: Button = product_buttons[product]
		if item.get("pending",false):
			button.text = "%s · stats pending" % item.name
			button.disabled = true
			continue
		var error := production.queue_error(selected,product,world.economy.gold)
		button.text = "%s · %dg · %ds%s" % [item.name,item.cost,item.seconds,"" if error == "" else "  — "+error]
		button.disabled = error != ""
		button.tooltip_text = "%d members · %d HP · range %d · observation %d · armor-pen %d%%\nTargets: %s\nInputs: %s (gold only for now)" % [
			item.members,item.health,item.sheet.range,item.sheet.observation,item.sheet.armor_pen,item.sheet.targets,", ".join(spec.inputs)]
	queue_title.text = "Queue (%d/%d)" % [building.queue.size(),Data.MAX_QUEUE]
	for i in queue_labels.size():
		var row := queue_labels[i].get_parent()
		row.visible = i < building.queue.size()
		if i < building.queue.size():
			var entry: Dictionary = building.queue[i]
			var name_: String = Data.PRODUCTS[entry.product].name
			queue_labels[i].text = "%d. %s · %ds%s" % [i+1,name_,ceili(entry.remaining),"" if i > 0 else " ▶"]
			queue_icons[i].texture = Icons.icon(entry.product)
			queue_bars[i].value = 1.0-entry.remaining/Data.PRODUCTS[entry.product].seconds if i == 0 else 0.0
			queue_bars[i].modulate.a = 1.0 if i == 0 else 0.35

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
