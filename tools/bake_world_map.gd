extends SceneTree

# Bakes the theatre ground texture from the simulation's own terrain lookup.
# One pixel per map unit (4.17 m). Rerun after changing atlas or landforms:
#   godot --headless --path . --script res://tools/bake_world_map.gd
const World = preload("res://shared/world.gd")
const COLORS := {"Open":Color("#8b9a5e"),"Road":Color("#b8a47c"),"Woods":Color("#4d6a3c"),
	"River":Color("#4f7f98"),"Mountain":Color("#8e877a"),"Hills":Color("#8b9a5e"),"Hill":Color("#9a9a6a"),"Ridge":Color("#8e877a")}
const OUT := "res://world/theatre_map.png"

static func color_for(kind: String) -> Color:
	return COLORS.get(kind,Color("#a29e74"))

func _initialize() -> void:
	var start := Time.get_ticks_msec()
	var size := Vector2i(World.BOUNDS.size)
	var image := Image.create(size.x,size.y,false,Image.FORMAT_RGB8)
	var kinds := {}
	for y in size.y:
		for x in size.x:
			var kind := World.terrain_at(World.BOUNDS.position+Vector2(x+0.5,y+0.5))
			kinds[kind] = kinds.get(kind,0)+1
			image.set_pixel(x,y,color_for(kind))
	print("terrain kinds: ",kinds)
	var error := image.save_png(OUT)
	print("baked %s %dx%d in %d ms (error %d)" % [OUT,size.x,size.y,Time.get_ticks_msec()-start,error])
	quit(error)
