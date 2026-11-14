extends SceneTree

# Explicit authoring command, never called by gameplay. Packs the ambientCG foliage and bark maps the
# procedural trees use (world/scenery.gd) into world-ready PNGs under assets/third_party/ambientcg:
#   tree_needles.png  PineNeedles001: Color RGB + Opacity A, empty pixels filled with plain green
#   tree_leaves.png   LeafSet009:     the same
#   bark_fir.png      Bark014 Color, 512 px      bark_oak.png  Bark012 Color, 512 px
#   godot --headless --path . --script res://tools/pack_tree_textures.gd -- <folder holding the unzipped 1K-PNG sets>
const OUT := "res://assets/third_party/ambientcg/"
const FILL := Color(0.25,0.38,0.15)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the folder with the ambientCG sets after --")
		quit(1)
		return
	var root_dir: String = args[0]
	_atlas(root_dir,"PineNeedles001","tree_needles.png",3)
	_atlas(root_dir,"LeafSet009","tree_leaves.png",0)
	_bark(root_dir,"Bark014","bark_fir.png")
	_bark(root_dir,"Bark012","bark_oak.png")
	quit()

# `grow` thickens the opacity by that many pixels (needle strands are hairlines that would otherwise
# vanish in the distance).
func _atlas(folder: String, id: String, out: String, grow: int) -> void:
	var color := Image.load_from_file("%s/%s/%s_1K-PNG_Color.png" % [folder,id,id])
	var opacity := Image.load_from_file("%s/%s/%s_1K-PNG_Opacity.png" % [folder,id,id])
	color.convert(Image.FORMAT_RGBA8)
	var image := Image.create(color.get_width(),color.get_height(),false,Image.FORMAT_RGBA8)
	var w := image.get_width()
	var h := image.get_height()
	for y in h:
		for x in w:
			var a := opacity.get_pixel(x,y).r
			if grow > 0 and a < 0.5:
				for dy in range(-grow,grow+1):
					for dx in range(-grow,grow+1):
						if dx*dx+dy*dy <= grow*grow and opacity.get_pixel(clampi(x+dx,0,w-1),clampi(y+dy,0,h-1)).r > 0.5:
							a = 1.0
			var c := color.get_pixel(x,y) if opacity.get_pixel(x,y).r > 0.04 else FILL
			image.set_pixel(x,y,Color(c.r,c.g,c.b,a))
	image.save_png(OUT+out)
	print("packed ",out)

func _bark(folder: String, id: String, out: String) -> void:
	var image := Image.load_from_file("%s/%s/%s_1K-PNG_Color.png" % [folder,id,id])
	image.convert(Image.FORMAT_RGB8)
	image.resize(512,512,Image.INTERPOLATE_LANCZOS)
	image.save_png(OUT+out)
	print("packed ",out)
