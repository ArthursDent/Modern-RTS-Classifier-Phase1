extends "res://tests/test_production.gd"

# Embassy military advisors (user, 2026-11-22): Level 1 = 100g and one supplier met; Level 2 = 250g and two
# suppliers met; one-time; saved.
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.forces._enemies.clear()
	game.economy.gold = 5000
	var view = game.production_view
	var production = view.production
	if production.buildings.values().all(func(b): return b.kind != "construction_center"):
		production.add_building("construction_center",Vector2(240,285),true)
	var embassy: String = production.add_building("embassy",Vector2(250,330),true)
	view.sync(0)
	view.select(embassy)
	view.refresh()
	var d = game.diplomacy
	check(view.advisor_button != null and d.advisor_level == 0,"The Embassy panel offers advisor training at level 0")
	check(view.advisor_button.disabled and d.hire_advisors(game.economy) == "Meet 1 supplier first" and game.economy.gold == 5000.0,"Level 1 is refused before any supplier is met, and nothing is charged")
	await press(view.diplomacy_controls.steel.button) # Meet the Steel Supplier.
	view.refresh()
	check(not view.advisor_button.disabled and view.advisor_button.text == "Train L1 · 100g","Meeting one supplier enables Level 1 for 100g")
	var before: float = game.economy.gold
	await press(view.advisor_button)
	check(d.advisor_level == 1 and absf(game.economy.gold-(before-100.0)) < 0.01,"Pressing it trains Level 1 and charges 100g")
	view.refresh()
	check(view.advisor_button.disabled and view.advisor_button.tooltip_text.contains("Meet 2 suppliers"),"Level 2 needs a second supplier")
	await press(view.diplomacy_controls.fuel.button)
	view.refresh()
	game.economy.gold = 200.0
	check(d.hire_advisors(game.economy) == "Needs 250g" and d.advisor_level == 1,"Level 2 needs 250g")
	game.economy.gold = 5000.0
	view.refresh()
	await press(view.advisor_button)
	check(d.advisor_level == 2 and view.advisor_button.text == "Advisors L2 · done" and d.hire_advisors(game.economy) == "Advisor training is complete","Level 2 trains for 250g, then it is complete")
	var saved := Save.snapshot(game)
	d.advisor_level = 0
	check(Save.restore(game,saved) == "" and game.diplomacy.advisor_level == 2,"Advisor level survives save/load")
	game.free()
	if failures == 0: print("PASS: Embassy advisor training levels, requirements, costs and save")
	quit(1 if failures else 0)
