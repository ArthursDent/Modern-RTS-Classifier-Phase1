extends SceneTree

# Explicit authoring command, never called by gameplay. Packs ambientCG Foliage007 (a 3x3 atlas of grass
# sprigs) into one RGBA texture: Color RGB + Opacity A. Pixels with no coverage take a plain green so
# texture filtering never pulls a pale fringe into the blades.
#   godot --headless --path . --script res://tools/pack_grass_sprigs.gd -- <folder with the unzipped 1K-PNG set>
const OUT := "res://assets/third_party/ambientcg/grass_sprigs.png"
const FILL := Color(0.30,0.42,0.17)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the Foliage007 folder after --")
		quit(1)
		return
	var color := Image.load_from_file(args[0]+"/Foliage007_1K-PNG_Color.png")
	var opacity := Image.load_from_file(args[0]+"/Foliage007_1K-PNG_Opacity.png")
	color.convert(Image.FORMAT_RGB8)
	var image := Image.create(color.get_width(),color.get_height(),false,Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var a := opacity.get_pixel(x,y).r
			var c := color.get_pixel(x,y) if a > 0.04 else FILL
			image.set_pixel(x,y,Color(c.r,c.g,c.b,a))
	image.save_png(OUT)
	print("packed ",OUT)
	quit()
