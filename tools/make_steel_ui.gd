extends SceneTree

# Explicit authoring command, never called by gameplay. Builds the steel HUD skin from ambientCG
# CC0 metal colour maps: one 9-slice panel frame and four 9-slice button states.
#   godot --headless --path . --script res://tools/make_steel_ui.gd -- <folder with the unzipped 1K-JPG sets>
# The folder holds Metal038/, Metal046A/ and DiamondPlate008C/ (the *_1K-JPG_Color.jpg files).
const OUT := "res://assets/ui/steel"
const PANEL := 96
const PANEL_EDGE := 12
const BUTTON := 48
const BUTTON_EDGE := 6
const TRIM := Color("#c8a24a") # Amber accent on hover.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the folder with the ambientCG sets after --")
		quit(1)
		return
	var folder: String = args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	var plate := _source(folder,"Metal038",256)
	var dark := _source(folder,"Metal046A",256)
	var diamond := _source(folder,"DiamondPlate008C",256)
	_panel(plate,diamond).save_png(OUT+"/panel.png")
	_button(dark,0.62,0.0,false).save_png(OUT+"/button_normal.png")
	_button(dark,0.9,0.0,false).save_png(OUT+"/button_hover.png")
	_button(dark,0.4,0.0,true).save_png(OUT+"/button_pressed.png")
	_button(dark,0.3,0.7,false).save_png(OUT+"/button_disabled.png")
	print("steel UI written to ",OUT)
	quit()

func _source(folder: String, id: String, size: int) -> Image:
	var image := Image.load_from_file("%s/%s/%s_1K-JPG_Color.jpg" % [folder,id,id])
	image.convert(Image.FORMAT_RGB8)
	image.resize(size,size,Image.INTERPOLATE_LANCZOS)
	return image

func _shade(color: Color, k: float) -> Color:
	return Color(clampf(color.r*k,0,1),clampf(color.g*k,0,1),clampf(color.b*k,0,1),1.0)

func _panel(plate: Image, diamond: Image) -> Image:
	var image := Image.create(PANEL,PANEL,false,Image.FORMAT_RGBA8)
	for y in PANEL:
		for x in PANEL:
			var edge := mini(mini(x,y),mini(PANEL-1-x,PANEL-1-y))
			var color: Color
			if edge < 9:
				color = _shade(diamond.get_pixel(x+40,y+40),0.75)
			else:
				color = _shade(plate.get_pixel(x+60,y+60),0.55)
			# Bevels: outline, light top-left, dark bottom-right on the frame; recess line inside it.
			if edge == 0:
				color = Color(0.03,0.03,0.03)
			elif edge == 1 or edge == 2:
				color = _shade(color,1.5) if (x < PANEL/2 and x <= y or y < PANEL/2 and y < x) else _shade(color,0.55)
			elif edge == 9:
				color = Color(0.04,0.04,0.04)
			elif edge == 10:
				color = _shade(color,0.7)
			image.set_pixel(x,y,color)
	for corner in [Vector2i(5,5),Vector2i(PANEL-6,5),Vector2i(5,PANEL-6),Vector2i(PANEL-6,PANEL-6)]:
		_rivet(image,corner)
	return image

func _rivet(image: Image, at: Vector2i) -> void:
	for dy in range(-3,4):
		for dx in range(-3,4):
			var d := Vector2(dx,dy).length()
			var p := at+Vector2i(dx,dy)
			if d <= 2.2:
				var lit := 1.0+0.5*(-dx-dy)/4.0
				image.set_pixel(p.x,p.y,_shade(Color(0.55,0.56,0.55),lit))
			elif d <= 3.2:
				image.set_pixel(p.x,p.y,Color(0.05,0.05,0.05))

func _button(dark: Image, brightness: float, desaturate: float, inset: bool) -> Image:
	var image := Image.create(BUTTON,BUTTON,false,Image.FORMAT_RGBA8)
	var hover := brightness > 0.8
	for y in BUTTON:
		for x in BUTTON:
			var edge := mini(mini(x,y),mini(BUTTON-1-x,BUTTON-1-y))
			var color := _shade(dark.get_pixel(x+90,y+90),brightness)
			var grey := (color.r+color.g+color.b)/3.0
			color = color.lerp(Color(grey,grey,grey),desaturate)
			if edge == 0:
				color = TRIM if hover else Color(0.02,0.02,0.02)
			elif edge <= 2:
				var top_left := x < BUTTON/2 and x <= y or y < BUTTON/2 and y < x
				var lit := top_left != inset
				color = _shade(color,1.6 if lit else 0.45)
			image.set_pixel(x,y,color)
	return image
