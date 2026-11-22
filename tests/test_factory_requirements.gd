extends SceneTree

# Factory cards name the missing prerequisite instead of "Needs base".
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

func card(kind: String) -> String:
	game.production_view.refresh()
	return game.production_view.build_buttons[kind].text

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var p = view.production
	game.economy.gold = 5000.0
	game.select_unit(game.forces.add_product("bulldozer",Vector2(222,350)))
	await process_frame
	check(Array(p.missing_requirements("helo_factory")) == ["Vehicle Factory","Oil Refinery","Steel Mill"] and p.missing_requirements("barracks").is_empty(),"All three prerequisites listed in order")
	check(p.requirement_error("helo_factory") == "Needs Vehicle Factory, Oil Refinery, Steel Mill","Full error lists every missing building")
	check(card("helo_factory").contains("Needs Vehicle Factory +2") and not card("helo_factory").contains("Needs base"),"Helo card names the first missing building: %s" % card("helo_factory").replace("\n"," | "))
	check(view.build_buttons.helo_factory.tooltip_text.contains("Steel Mill") and view.build_buttons.helo_factory.disabled,"Tooltip lists them all and the card is disabled")
	p.add_building("vehicle_factory",Vector2(222,315),true)
	check(card("air_factory").contains("Needs Oil Refinery +1"),"Air card after Vehicle Factory: %s" % card("air_factory").replace("\n"," | "))
	p.add_building("refinery",Vector2(260,315),true)
	check(card("helo_factory").contains("Needs Steel Mill") and not card("helo_factory").contains("+"),"One missing building is named alone: %s" % card("helo_factory").replace("\n"," | "))
	game.economy.gold = 100.0
	check(card("helo_factory").contains("Needs Steel Mill") and not card("helo_factory").contains("Needs 600g"),"Missing building outranks the Gold shortfall")
	game.economy.gold = 5000.0
	p.add_building("steel_mill",Vector2(300,315),true)
	check(not card("helo_factory").contains("Needs") and not view.build_buttons.helo_factory.disabled,"Card clears once prerequisites stand")
	game.free()
	if failures == 0: print("PASS: factory cards name missing prerequisites")
	quit(1 if failures else 0)
