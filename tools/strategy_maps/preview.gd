extends SceneTree

# Render the prepared Original fixture's actual terrain queries and starting objects.
const Original = preload("res://tools/strategy_maps/original.gd")
const World = preload("res://shared/world.gd")
const Balance = preload("res://campaign/balance.gd")

class MapPreview extends Node2D:
	var match_game
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,800),Color("17212a"))
		draw_string(ThemeDB.fallback_font,Vector2(64,40),"Original / mirrored western geography",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("ecf2f3"))
		draw_set_transform(Vector2(64,75),0,Vector2.ONE*1.2)
		var colors := {"Open":Color("586651"),"Mountain":Color("797367"),"River":Color("427c9c"),"Road":Color("b2a17e"),"Woods":Color("2c4738"),"Hills":Color("7b805b")}
		for y in range(0,540,3):
			for x in range(0,960,3):
				var at := Vector2(x+1.5,y+1.5)
				draw_rect(Rect2(x,y,3,3),colors.get(World.terrain_at(at),Color.BLACK))
		draw_line(Vector2(480,0),Vector2(480,540),Color(1,1,1,0.35),1.0)
		for deposit: Dictionary in match_game.mining.deposits:
			if deposit.position.y < 0 or deposit.position.y >= 540: continue
			draw_circle(deposit.position,4.0,{"gold":Color("f7d65d"),"iron":Color("d49771"),"rare_earth":Color("b19acb")}.get(deposit.get("resource","gold"),Color.WHITE))
		for reservoir: Dictionary in match_game.production.oil.reservoirs:
			if reservoir.position.y >= 0 and reservoir.position.y < 540: draw_circle(reservoir.position,3.0,Color("222933"))
		for side: String in ["red","blue"]:
			var producer = match_game.red_production if side == "red" else match_game.production
			var color := Color("ed7f71") if side == "red" else Color("78c9f5")
			for building: Dictionary in producer.buildings.values():
				draw_rect(Rect2(building.position-Vector2(4,4),Vector2(8,8)),color)
			var roster: Dictionary = match_game.forces._enemies if side == "red" else match_game.forces._units.duplicate()
			if side == "blue": roster.merge(match_game.forces._neutrals)
			for unit: Dictionary in roster.values():
				if not unit.get("structure",false): draw_circle(unit.position,2.2,color)
			draw_string(ThemeDB.fallback_font,(Original.Layout.mirror(Original.BASE) if side == "red" else Original.BASE)+Vector2(-20,-45),side.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)
		draw_set_transform(Vector2.ZERO)
		draw_string(ThemeDB.fallback_font,Vector2(64,755),"Prepared scripted start  |  x = 480 mirror axis  |  Gold / Iron / Rare Earth / Oil deposits shown",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("c6d0d6"))

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	Balance.load_workbook()
	root.size = Vector2i(1280,800)
	root.content_scale_size = Vector2i(1280,800)
	var preview := MapPreview.new()
	preview.match_game = Original.new({"red":"infantry_rush","blue":"infantry_rush","seed":1,"time_limit":30.0})
	root.add_child(preview)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://outputs/strategy-batch")
	root.get_texture().get_image().save_png("res://outputs/strategy-batch/original-mirrored-preview.png")
	print("Rendered mirrored Original preview")
	quit(0)
