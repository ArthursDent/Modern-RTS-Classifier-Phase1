extends SceneTree

# Explicit authoring command, never called by gameplay. Packs ambientCG PBR maps into the two
# textures Terrain3D wants per surface: albedo RGB + height A ("_alb_ht") and normal (OpenGL) RGB +
# roughness A ("_nrm_rgh"), resized to SIZE so every surface matches.
#   godot --headless --path . --script res://tools/pack_terrain_textures.gd -- <folder with the JPGs>
# The folder holds the unzipped <Id>_2K-JPG_{Color,Displacement,NormalGL,Roughness}.jpg files.
const SIZE := 1024
const IDS := ["Grass004","Ground078","Ground110","Rock051","Ground054"]
const OUT := "res://assets/third_party/ambientcg"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass the folder with the ambientCG JPGs after --")
		quit(1)
		return
	var folder: String = args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	for id: String in IDS:
		var color := _load(folder,id,"Color")
		var height := _load(folder,id,"Displacement")
		var normal := _load(folder,id,"NormalGL")
		var rough := _load(folder,id,"Roughness")
		var alb := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
		var nrm := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				var c := color.get_pixel(x,y)
				alb.set_pixel(x,y,Color(c.r,c.g,c.b,height.get_pixel(x,y).r))
				var n := normal.get_pixel(x,y)
				nrm.set_pixel(x,y,Color(n.r,n.g,n.b,rough.get_pixel(x,y).r))
		alb.save_png("%s/%s_alb_ht.png" % [OUT,id.to_lower()])
		nrm.save_png("%s/%s_nrm_rgh.png" % [OUT,id.to_lower()])
		print("packed ",id)
	quit()

func _load(folder: String, id: String, map: String) -> Image:
	var image := Image.load_from_file("%s/%s_2K-JPG_%s.jpg" % [folder,id,map])
	image.convert(Image.FORMAT_RGB8)
	image.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
	return image
