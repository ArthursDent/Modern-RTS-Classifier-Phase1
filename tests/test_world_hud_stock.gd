extends SceneTree

# HUD follow-ups to the economy hand-check (user, 2026-11-15) through the world entry point:
# named stockpile squares, Embassy agreements only once it is built, the UAV Factory's six stock
# cards, the Bulldozer cycle button above the minimap and the unit hover card.
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var production = view.production
	var forces = game.forces

	# Named stockpile squares.
	var names: Array = []
	for key in ["steel","chips","munitions","drones"]:
		names.append(game.stock_labels[key].get_parent().get_node("Name").text)
	check(names == ["Steel","Chips","Munitions","UAV stock"],"Stock squares are named: %s" % [names])
	game.economy.stockpiles.uas_small_isr = 3
	game.economy.stockpiles.uas_large_attack = 2
	game._refresh()
	check(game.stock_labels.drones.text == "5","UAV stock counts every UAV size and role: %s" % game.stock_labels.drones.text)

	# Embassy: no agreements while it is a construction site.
	var embassy: String = production.add_building("embassy",Vector2(240,300))
	view.selected = embassy
	game.select_unit("")
	view.refresh()
	check(view.diplomacy_controls.is_empty() and view.drone_buttons.has("cancel_site"),"An unfinished Embassy offers only Cancel site")
	var gold: float = game.economy.gold
	production.buildings[embassy].build_remaining = 0.0
	production.step(0.1,[],game.economy)
	view.refresh()
	check(production.operational(embassy) and view.diplomacy_controls.size() > 0,"A finished Embassy offers its agreements")
	check(game.economy.gold == gold,"No gold changed hands while switching")

	# UAV Factory: six stock cards with their counts.
	var factory: String = production.add_building("uav_factory",Vector2(280,330),true)
	view.selected = factory
	view.refresh()
	check(view.uav_stock_cards.size() == 6,"The UAV Factory shows six UAV stocks (%d)" % view.uav_stock_cards.size())
	var small_isr: Button = view.uav_stock_cards.get("uas_small_isr")
	var large_attack: Button = view.uav_stock_cards.get("uas_large_attack")
	check(small_isr != null and small_isr.text.begins_with("Small ISR\n3 in stock"),"Small ISR card: %s" % (small_isr.text if small_isr else "missing"))
	check(large_attack != null and large_attack.text.contains("Large Attack\n2") and large_attack.text.contains("Needs Level 3"),"Large Attack card: %s" % (large_attack.text if large_attack else "missing"))

	# Bulldozer cycle button.
	var first: String = forces._units.values().filter(func(u): return u.get("builder",false))[0].id
	var second: String = forces.add_product("bulldozer",forces._units[first].position+Vector2(30,0))
	view.selected = ""
	game._refresh()
	check(game.dozer_button.text.begins_with("Bulldozers (2)") and not game.dozer_button.disabled,"Button counts the Bulldozers: %s" % game.dozer_button.text)
	var order: Array = [game.cycle_bulldozer(),game.cycle_bulldozer(),game.cycle_bulldozer()]
	var ids: Array = [first,second]
	ids.sort()
	check(order == [ids[0],ids[1],ids[0]],"The button cycles through the Bulldozers and wraps: %s" % [order])
	check(game.selected_id == ids[0] and game.focus.distance_to(World.to_metres(forces._units[ids[0]].position)) < 1.0,"The cycled Bulldozer is selected and centred")

	# Hover card text for the starting infantry squad.
	var squad: Dictionary = forces._units.values().filter(func(u): return u.kind == "rifle")[0]
	var text: String = game.hover_text(squad)
	var lines := text.split("\n")
	check(lines.size() == 4 and lines[0] == "Infantry: 12/12" and lines[1] == "XP: LVL 1" and lines[2] == "Suppression: 0%" and lines[3].begins_with("Cover: "),"Hover card: %s" % text)

	# The card appears at the pointer over the squad, and hides off it.
	view.selected = ""
	game.select_unit("")
	game.focus = World.to_metres(squad.position)
	game.altitude = 160.0
	game._update_camera()
	game._sync_units(0.0)
	game.hover_probe = game.screen_position(squad.position)
	game._refresh()
	check(game.hover_id == squad.id and game.hover_panel.visible and game.hover_label.text == text,"Hovering the squad shows its card (%s)" % game.hover_id)
	check(game.hover_panel.position.distance_to(game.hover_probe+Vector2(18,18)) < 1.0 or game.hover_panel.position.x < game.hover_probe.x+18.0,"The card sits beside the pointer")
	if "render" in OS.get_cmdline_user_args():
		game.set_fog(false)
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://planning/media/world-hover.png") == OK,"Rendered world-hover.png")
	game.hover_probe = Vector2(5,300)
	game._refresh()
	check(game.hover_id == "" and not game.hover_panel.visible,"Off any unit the card hides")
	game.hover_probe = null

	# Suppression marker over the squad while its meter is up, gone when it recovers.
	var marker: Label3D = game.unit_nodes[squad.id].suppression
	game._sync_units(0.0)
	check(not marker.visible,"No suppression tag on a fresh squad")
	squad.suppression = 30.0
	game._sync_units(0.0)
	check(marker.visible and marker.text.contains("SUPPRESSED 30%"),"A suppressed squad shows its tag: %s" % marker.text)
	if "render" in OS.get_cmdline_user_args():
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://planning/media/world-suppressed.png") == OK,"Rendered world-suppressed.png")
	squad.suppression = 0.0
	game._sync_units(0.0)
	check(not marker.visible,"The tag clears when suppression recovers")
	var dozer_view: Dictionary = game.unit_nodes[first]
	forces._units[first]["suppression"] = 40.0
	game._sync_units(0.0)
	check(not dozer_view.suppression.visible,"Vehicles, which are not suppressed, never show the tag")
	forces._units[first].erase("suppression")

	if failures == 0:
		print("PASS: named stock squares, Embassy after construction, UAV Factory stock cards, Bulldozer cycle, hover card")
	quit(failures)
