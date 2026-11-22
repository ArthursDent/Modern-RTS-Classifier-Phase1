extends "res://tests/test_production.gd"

# Population (planning/population.md): pool growth, recruiting consumes Personnel from the War share, cancel refunds,
# the re-assignable War/Economy split, the worker output bonus, the HUD slider through real mouse input, save/load,
# and red's population in a commander match.
const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")
const Mining = preload("res://campaign/mining.gd")
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads")
	check(Data.SETTINGS.population_start == 300.0 and Data.SETTINGS.population_growth == 20.0 and Data.SETTINGS.population_economy_share == 25.0 \
		and Data.SETTINGS.population_workers_per_percent == 10.0 and Data.SETTINGS.population_bonus_cap == 50.0,"Workbook carries the population placeholders")

	# Rules.
	var economy := Economy.new()
	economy.gold = 5000.0
	check(economy.population == 300.0 and economy.workers() == 75 and economy.war_population() == 225,"Start: 300 population, 25% economy = 75 workers, 225 War")
	check(absf(economy.output_factor()-1.075) < 0.0001,"75 workers give +7.5% output")
	economy.step(60.0)
	check(absf(economy.population-320.0) < 0.001,"Population grows 20 per minute (%.2f)" % economy.population)
	var p := Production.new()
	var barracks := p.add_building("barracks",Production.OUTPOST,true)
	var before := economy.population
	check(p.queue(barracks,"infantry",economy) and absf(economy.population-(before-24.0)) < 0.001,"Recruiting infantry consumes its 24 Personnel")
	check(p.cancel(barracks,0,economy) and absf(economy.population-before) < 0.001,"Cancelling refunds the Personnel")
	check(economy.set_economy_share(1.0) and economy.war_population() == 0,"Moving the whole pool to the economy leaves no War share")
	var gold := economy.gold
	check(not p.queue(barracks,"infantry",economy) and economy.gold == gold,"No War population: recruiting refused without charge")
	check(p.queue_error(barracks,"infantry",economy.gold,economy.stockpiles,economy.war_population()) == "Needs 24 population","Refusal reads 'Needs 24 population'")
	check(economy.set_economy_share(0.25) and economy.war_population() == 240 and p.queue(barracks,"infantry",economy),"Moving the slider back returns workers to the War share at once")
	check(not economy.set_economy_share(1.5) and not economy.set_economy_share(-0.1) and not economy.set_economy_share(NAN) and economy.economy_share == 0.25,"Invalid shares are rejected")
	var javelin_before := economy.population
	check(p.queue_javelin_infantry(barracks,economy) and absf(economy.population-(javelin_before-24.0)) < 0.001,"Javelin infantry also consume 24 Personnel")

	# Output bonus: capped at +50%, applied to Gold deliveries, mine baseline and mills.
	var rich := Economy.new()
	rich.population = 1000.0
	rich.economy_share = 1.0
	check(absf(rich.output_factor()-1.5) < 0.0001,"1000 workers hit the +50% cap")
	var mills := [Economy.new(),Economy.new()]
	mills[0].economy_share = 0.0
	mills[1].population = 1000.0
	mills[1].economy_share = 1.0
	var made := []
	for bank in mills:
		var mining := Mining.new(0)
		var production := Production.new()
		var mill := production.add_building("steel_mill",Production.OUTPOST,true)
		production.buildings[mill]["ore"] = 1000.0
		var forces := Forces.new()
		for i in 6000:
			mining.step(0.1,forces,production,bank)
		made.append(int(bank.stockpiles.steel))
	check(made[0] == 60 and made[1] >= 89 and made[1] <= 90,"Over 10 minutes a Steel Mill makes 60 Steel without workers and about 90 with the +50%% bonus (%s)" % str(made))
	var golds := []
	for share in [0.0,1.0]:
		var bank := Economy.new()
		bank.population = 1000.0
		bank.economy_share = share
		bank.gold = 0.0
		var production := Production.new()
		production.add_building("gold_mine",Production.OUTPOST,true)
		Mining.new(0).step(60.0,Forces.new(),production,bank)
		golds.append(bank.gold)
	check(golds[0] > 0.0 and absf(golds[1]-golds[0]*1.5) < 0.001,"Gold Mine baseline income rises with the bonus (%s)" % str(golds))

	# The world: HUD readout, slider by mouse, recruiting through the Barracks card, save/load.
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.economy.gold = 5000
	game._physics_process(1.0/60.0)
	check(game.economy.workers() == 75 and game.population_label.text.contains("Population 300") and game.population_label.text.contains("War 225") \
		and game.population_label.text.contains("Economy 75 (+7.5% output)") and game.economy_slider.value == 25.0,"HUD shows population 300, War 225, Economy 75 (+7.5%%) and the 25%% slider: %s" % game.population_label.text)
	var slider: HSlider = game.economy_slider
	await process_frame
	var rect := slider.get_global_rect()
	mouse(Vector2(rect.end.x-1.0,rect.get_center().y),MOUSE_BUTTON_LEFT)
	await process_frame
	check(game.economy.economy_share == 1.0 and game.economy.war_population() == 0,"Clicking the right end of the slider moves the whole pool to the economy (%.2f)" % game.economy.economy_share)
	var view = game.production_view
	var production = view.production
	var site: String = production.add_building("barracks",open_spot(production),true)
	view.sync(0)
	view.select(site)
	view.refresh()
	var card: Button = view.product_buttons.infantry
	check(card.disabled,"Infantry card is disabled with no War population")
	mouse(Vector2(rect.position.x+1.0,rect.get_center().y),MOUSE_BUTTON_LEFT)
	await process_frame
	check(game.economy.economy_share == 0.0 and game.economy.war_population() == 300,"Clicking the left end returns everyone to the War share")
	view.refresh()
	await press(card)
	await process_frame
	check(production.buildings[site].queue.size() == 1 and absf(game.economy.population-276.0) < 0.5,"Infantry card recruits and spends 24 population (%.1f left)" % game.economy.population)
	game.economy.set_economy_share(0.4)
	game._physics_process(1.0/60.0)
	look_at_outpost(600.0)
	await snap("world-population.png")
	var saved := Save.snapshot(game)
	game.economy.population = 1.0
	game.economy.economy_share = 0.9
	check(Save.restore(game,saved) == "" and absf(game.economy.population-276.0) < 0.5 and game.economy.economy_share == 0.4 and production.buildings.values().any(func(b): return b.queue.size() == 1),"Save/load restores population, the split and the queued crew")
	check(Save.VERSION >= 34,"Save version at least 34")
	game._physics_process(1.0/60.0)
	await process_frame
	check(game.economy_slider.value == 40.0,"Slider follows the loaded split")
	game.queue_free()
	await process_frame

	# Red in a commander match: same pool and growth; the catalogue refuses recruits without population.
	var m := Match.new({"scenario":"economy","seed":1,"record":false,"provider":Scripted.new({"name":"waves"})})
	check(m.red_economy.population == 300.0,"Red starts with 300 population")
	m._step_economy(60.0)
	check(absf(m.red_economy.population-320.0) < 0.001,"Red population grows 20 per minute")
	m.red_economy.population = 10.0
	var infantry: Array = m.observation("red").own.economy.catalogue.filter(func(c): return c.product == "infantry")
	check(infantry[0].error == "Needs 24 population","Red commander sees 'Needs 24 population' (%s)" % infantry[0].error)
	check(m.full_state().economy.has("red_population"),"Replay fingerprint includes population")

	if failures == 0: print("PASS: population pool and growth, recruiting cost and refund, re-assignable War/Economy split, capped output bonus on Gold/Steel, HUD slider by mouse, save/load, red match population")
	quit(1 if failures > 0 else 0)
