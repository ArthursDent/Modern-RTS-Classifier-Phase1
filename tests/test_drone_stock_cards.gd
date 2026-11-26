extends SceneTree

# Drone Infantry panel: every launch card shows its stock and has a short tooltip.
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
	var squad: String = game.forces.add_product("drone_infantry",Vector2(222,350))
	for role in ["isr","fpv"]:
		for size in ["small","medium","large"]:
			game.economy.stockpiles[game.forces.drone_spec(role,size).stock] = 3
	game.select_unit(squad)
	await process_frame
	view.refresh()
	check(view.mode() == "drone_squad","Drone Infantry opens the drone panel (mode %s)" % view.mode())
	var texts := {}
	for key in view.drone_buttons:
		texts[key] = view.drone_buttons[key].text
	check(texts.has("isr_medium") and texts.has("isr_large") and texts.has("isr_small"),"All ISR cards remain: %s" % [texts.keys()])
	check(texts.isr_medium.contains("Stock 3") and texts.isr_large.contains("Stock 3"),"Medium/Large ISR cards show stock: %s / %s" % [texts.isr_medium.replace("\n"," | "),texts.isr_large.replace("\n"," | ")])
	check(view.drone_buttons.fpv_small.tooltip_text.length() < 50,"Short tooltip: "+view.drone_buttons.fpv_small.tooltip_text)
	check(texts.isr_small.contains("Stock 3") and texts.fpv_small.contains("Stock 3") and texts.fpv_medium.contains("Stock 3") and texts.fpv_large.contains("Stock 3"),"Small ISR and every Attack card keep their stock: %s" % [texts])
	game.economy.stockpiles[game.forces.drone_spec("isr","medium").stock] = 0
	view.refresh()
	check(view.drone_buttons.isr_medium.disabled,"Medium ISR still disables with no stock")
	game.free()
	if failures == 0: print("PASS: every drone card shows its stock")
	quit(1 if failures else 0)
