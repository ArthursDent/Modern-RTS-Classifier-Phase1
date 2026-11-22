extends RefCounted

# Construction-only presentation. Button text remains the complete control label;
# child labels provide a readable hierarchy without changing its click handling.
const INK := Color("#e5e8df")
const MUTED := Color("#aeb8b0")
const GOLD := Color("#f2d16b")

static func surface(color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_border_width_all(1)
	box.border_color = border
	box.set_content_margin_all(8)
	return box

static func prepare(button: Button, card_size := Vector2(102,88)) -> void:
	button.custom_minimum_size = card_size
	button.add_theme_stylebox_override("normal",surface(Color("#252c2c"),Color("#626c68")))
	button.add_theme_stylebox_override("hover",surface(Color("#35413e"),GOLD))
	button.add_theme_stylebox_override("pressed",surface(Color("#423e2b"),GOLD))
	button.add_theme_stylebox_override("disabled",surface(Color("#222727"),Color("#424b47")))
	# The native label still describes the button; the layout below draws its content.
	for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_outline_color",
		"icon_normal_color","icon_hover_color","icon_pressed_color","icon_disabled_color"]:
		button.add_theme_color_override(state,Color.TRANSPARENT)
	button.add_theme_font_size_override("font_size",1)
	button.add_theme_constant_override("icon_max_width",1)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var icon := TextureRect.new()
	icon.texture = button.icon
	icon.custom_minimum_size = Vector2(14,17)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2
	name_label.custom_minimum_size.y = 32
	name_label.add_theme_font_size_override("font_size",12)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_label)
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation",5)
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(price_row)
	price_row.add_child(icon)
	var price := Label.new()
	price.add_theme_font_size_override("font_size",11)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_row.add_child(price)
	var state := Label.new()
	state.clip_text = true
	state.add_theme_font_size_override("font_size",10)
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(state)
	button.set_meta("construction_content",[name_label,price,state,icon])

static func refresh(button: Button, selected: bool) -> void:
	var content: Array = button.get_meta("construction_content")
	var lines := button.text.split("\n")
	content[0].text = button.get_meta("card_caption",lines[0])
	content[0].modulate = MUTED if button.disabled else INK
	content[1].text = lines[1] if lines.size() > 1 else ""
	content[1].modulate = MUTED if button.disabled else GOLD
	content[2].text = "Selected" if selected else (lines[2] if lines.size() > 2 else ("Ready" if not button.disabled else "Unavailable"))
	content[2].modulate = GOLD if selected or button.disabled else MUTED
	content[3].modulate = Color(1,1,1,0.45) if button.disabled else Color.WHITE
	button.modulate = Color.WHITE
	if not button.has_meta("construction_selected") or button.get_meta("construction_selected") != selected:
		button.add_theme_stylebox_override("normal",surface(Color("#423e2b") if selected else Color("#252c2c"),GOLD if selected else Color("#626c68")))
		button.add_theme_stylebox_override("disabled",surface(Color("#423e2b") if selected else Color("#222727"),GOLD if selected else Color("#424b47")))
		button.set_meta("construction_selected",selected)
