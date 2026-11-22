extends PanelContainer

# One card per selected simulation unit. This is a view of the selection, not
# a saved squad or a formation definition. Keep buttons stable across refreshes.
const Icons = preload("res://world/product_icons.gd")
const Data = preload("res://campaign/production_data.gd")
const SteelTheme = preload("res://world/steel_theme.gd")
const CARD_SIZE := Vector2(72,70)
const HEIGHT := 116.0

var world
var commands: Control
var heading := Label.new()
var scroll := ScrollContainer.new()
var row := HBoxContainer.new()
var formation_buttons := {} # formation id -> Button (right-drag shape)
var entries := {} # unit id -> {button, health, icon_key}
var _signature: Array = []

func _init(theatre, command_panel: Control) -> void:
	world = theatre
	commands = command_panel
	name = "SelectedUnits"
	theme = SteelTheme.build()
	add_theme_stylebox_override("panel",SteelTheme.inset(Color("#252c2cf5"),Color("#626c68"),6))
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",3)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	heading.add_theme_font_size_override("font_size",13)
	heading.add_theme_color_override("font_color",Color("#f2d16b"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	heading.tooltip_text = "Click to select one · Shift-click to remove · Scroll for more"
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	var shapes := Label.new()
	shapes.text = "Formation"
	shapes.add_theme_font_size_override("font_size",11)
	shapes.modulate = Color("#aeb8b0")
	header.add_child(shapes)
	for shape: String in world.Formations.ORDER:
		var pick := Button.new()
		pick.name = "Formation_"+shape
		pick.text = world.Formations.SHORT[shape]
		pick.toggle_mode = true
		pick.focus_mode = Control.FOCUS_NONE
		pick.add_theme_font_size_override("font_size",10)
		pick.pressed.connect(func(): world.set_formation(shape))
		header.add_child(pick)
		formation_buttons[shape] = pick
	scroll.custom_minimum_size.y = 84
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(scroll)
	row.add_theme_constant_override("separation",4)
	scroll.add_child(row)

func _process(_delta: float) -> void:
	if visible: _layout()

func _layout() -> void:
	# Keep the roster above the current command panel as its mode/height changes.
	size = Vector2(maxf(200.0,world.get_viewport().get_visible_rect().size.x-world.MINIMAP_RESERVE-8.0),HEIGHT)
	var bottom: float = commands.get_global_rect().position.y-6.0 if commands.visible else world.get_viewport().get_visible_rect().size.y-70.0
	position = Vector2(8,bottom-size.y)

static func icon_key(unit: Dictionary) -> String:
	if unit.get("drone_role","") != "":
		return "fpv_drone" if unit.drone_role == "attack" else "short_range_drone"
	var product: String = unit.get("variant","")
	if product == "infantry":
		if unit.get("sa7",false): return "sa7_infantry"
		if unit.get("javelin",false): return "javelin_infantry"
	if product != "": return product
	return {"rifle":"infantry","tank":"abrams","technical":"technical","artillery":"artillery_105"}.get(unit.get("kind",""),"infantry")

func sync() -> void:
	var ids: Array[String] = []
	for id: String in world.selected_units():
		if world.forces._units.has(id):
			ids.append(id)
	visible = ids.size() > 1 and not world.spectator_mode
	if not visible:
		# Clear the signature so a recalled group starts at its first icon.
		_signature.clear()
		return
	var signature: Array = ids.map(func(id): return [id,icon_key(world.forces._units[id])])
	if signature != _signature:
		_signature = signature
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
		entries.clear()
		for id in ids: _add_card(id)
		scroll.scroll_horizontal = 0
	for shape: String in formation_buttons:
		var locked: String = world.formation_requirement(shape)
		formation_buttons[shape].disabled = locked != ""
		formation_buttons[shape].set_pressed_no_signal(shape == world.formation)
		formation_buttons[shape].tooltip_text = locked if locked != "" else "Right-drag forms the group as a %s%s" % [world.Formations.NAMES[shape]," (needs a Commander in the group)" if world.Formations.needs_commander(shape) else ""]
	heading.text = "SELECTED UNITS · %d" % ids.size()
	for id in ids:
		var unit: Dictionary = world.forces._units[id]
		var entry: Dictionary = entries[id]
		var ratio := clampf(float(unit.hp)/maxf(0.001,float(unit.max_hp)),0.0,1.0)
		entry.health.value = ratio*100.0
		entry.health.modulate = Color("#ff8270") if ratio < 0.34 else Color("#69dfb0")
		var product: String = unit.get("variant","")
		var unit_name: String = Data.PRODUCTS.get(product,{}).get("name",icon_key(unit).replace("_"," ").capitalize())
		if unit.get("drone_role","") != "": unit_name = "%s %s drone" % [unit.get("drone_size","small").capitalize(),unit.drone_role.to_upper()]
		entry.button.tooltip_text = "%s · %s\nHealth %d / %d%s\nClick to select this unit · Shift-click to remove from selection" % [id,unit_name,ceili(unit.hp),ceili(unit.max_hp)," · lead" if id == world.selected_id else ""]
		if unit.has("commander"): entry.button.tooltip_text += "
Commander %s embedded · %d kills" % [unit.commander.id,int(unit.commander.kills)]
	_layout()

func _add_card(id: String) -> void:
	var unit: Dictionary = world.forces._units[id]
	var key := icon_key(unit)
	var button := Button.new()
	button.name = "Unit_"+id
	button.custom_minimum_size = CARD_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.text = id
	button.add_theme_font_size_override("font_size",11)
	button.icon = Icons.icon(key)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",36)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var normal := SteelTheme.inset(Color("#20292b"),Color("#f2d16b") if id == world.selected_id else Color("#626c68"),5)
	if id == world.selected_id: normal.set_border_width_all(2)
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",SteelTheme.inset(Color("#35413e"),Color("#f2d16b"),5))
	button.add_theme_stylebox_override("pressed",SteelTheme.inset(Color("#423e2b"),Color("#f2d16b"),5))
	# Read the modifier from the actual mouse event, including synthetic input.
	var modifiers := {"shift":false}
	button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			modifiers.shift = event.shift_pressed)
	button.pressed.connect(func():
		if modifiers.shift: world.toggle_unit(id)
		else:
			world.select_unit(id)
			world.production_view.selected = ""
			world._sync_units(0.0))
	row.add_child(button)
	var health := ProgressBar.new()
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.show_percentage = false
	health.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	health.offset_left = 5
	health.offset_right = -5
	health.offset_top = 44
	health.offset_bottom = 48
	health.add_theme_stylebox_override("background",StyleBoxEmpty.new())
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color.WHITE
	health.add_theme_stylebox_override("fill",fill)
	button.add_child(health)
	entries[id] = {"button":button,"health":health,"icon_key":key}
