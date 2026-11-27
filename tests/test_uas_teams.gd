extends SceneTree

# Medium and Long Range UAS Teams (user, 2026-11-15; workbook Drone Factory tab). One combined team per
# size (Recon + Attack rows merged, cost added), a vehicle made at an upgraded UAV Factory (Level 2 / 3)
# with a Vehicle Factory; it launches ISR and Attack UAVs of its own size from stock, one of each up, with
# the team's range as the leash; the attack drone does the team's damage (Long Range: area damage).
const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Data = preload("res://campaign/production_data.gd")
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr(reason)

func _initialize() -> void:
	_data()
	_production()
	_flying()
	call_deferred("_world")

func _data() -> void:
	var medium: Dictionary = Data.PRODUCTS.uas_team_medium
	var large: Dictionary = Data.PRODUCTS.uas_team_large
	check(medium.cost == 150.0 and medium.seconds == 40.0 and medium.members == 4 and medium.health == 160.0 and medium.personnel == 4,"Medium team: 150g (100 + 50), 40 s, 4 members, 160 HP")
	check(large.cost == 275.0 and large.seconds == 50.0 and large.members == 4 and large.health == 240.0,"Long Range team: 275g (200 + 75), 50 s, 4 members, 240 HP")
	check(medium.sheet.range == 3600 and medium.sheet.observation == 1000 and medium.sheet.attack == 125 and medium.sheet.armor_pen == 50,"Medium sheet: range 3600, sight 1000, attack 125, 50% pen")
	check(large.sheet.range == 3240 and large.sheet.observation == 2000 and large.sheet.attack == 200 and large.sheet.aoe == 50,"Long Range sheet: range 3240, sight 2000, attack 200, blast 50")
	check(medium.building == "uav_factory" and medium.requires == ["vehicle_factory"] and medium.uav_level == 2 and large.uav_level == 3,"Made at the UAV Factory (Level 2 / 3) with a Vehicle Factory")
	check(Data.BUILDINGS.uav_factory.products == ["uas_team_medium","uas_team_large"],"The UAV Factory lists both teams")

func _production() -> void:
	var production := Production.new()
	var economy := Economy.new()
	economy.gold = 5000.0
	economy.stockpiles.advanced_munitions = 5
	var factory := production.add_building("uav_factory",Vector2(240,300),true)
	check(production.queue_error(factory,"uas_team_medium",economy.gold,economy.stockpiles) == "Needs Vehicle Factory","A team needs a Vehicle Factory")
	production.add_building("vehicle_factory",Vector2(270,300),true)
	check(production.queue_error(factory,"uas_team_medium",economy.gold,economy.stockpiles) == "Needs Level 2","A Level 1 factory cannot make the Medium team")
	production.buildings[factory]["uav_level"] = 2
	check(production.queue_error(factory,"uas_team_medium",economy.gold,economy.stockpiles) == "","Level 2 makes the Medium team")
	check(production.queue_error(factory,"uas_team_large",economy.gold,economy.stockpiles) == "Needs Level 3","Level 2 cannot make the Long Range team")
	production.buildings[factory]["uav_level"] = 3
	check(production.queue_error(factory,"uas_team_large",economy.gold,economy.stockpiles) == "","Level 3 makes the Long Range team")
	check(production.queue(factory,"uas_team_medium",economy) and economy.gold == 4850.0,"Queued for 150g")
	check(economy.stockpiles.advanced_munitions == 4,"Each team order consumes one Advanced Munitions")
	var done := production.step(41.0,null,economy)
	check(done.any(func(d): return d.product == "uas_team_medium"),"The team is produced after 40 s")

func _flying() -> void:
	var forces := Forces.new()
	forces.theatre = true
	var economy := Economy.new()
	forces.set_drone_economy(economy)
	economy.stockpiles.uas_medium_isr = 1
	economy.stockpiles.uas_medium_attack = 1
	economy.stockpiles.uas_large_attack = 1
	economy.stockpiles.uas_small_isr = 1
	var medium := forces.add_product("uas_team_medium",Vector2(300,300))
	var large := forces.add_product("uas_team_large",Vector2(300,330))
	var m: Dictionary = forces._units[medium]
	var l: Dictionary = forces._units[large]
	check(m.kind == "technical" and m.has_drone and m.get("unarmed",false) and m.drone_size == "medium","The Medium team is an unarmed vehicle that flies Medium UAVs")
	check(is_equal_approx(m.fire_range,900.0) and is_equal_approx(l.fire_range,810.0),"Leash: Medium 900, Long Range 810 (half the map length)")
	check(is_equal_approx(m.sight,1000.0/4.0*forces.range_scale()) and is_equal_approx(l.sight,2000.0/4.0*forces.range_scale()),"Team sight is the Recon value (scaled): %.1f, %.1f" % [m.sight,l.sight])
	var technical := forces.add_product("technical",Vector2(300,360))
	var reference: Dictionary = forces._units[technical]
	check(m.speed == reference.speed and l.speed == reference.speed and m.get("terrain_speed",{}) == reference.get("terrain_speed",{}) and l.get("terrain_speed",{}) == reference.get("terrain_speed",{}),"Both teams match Technical speed on every terrain")
	check(forces.burns_fuel(m),"A team burns Fuel like any vehicle")
	check(forces.launch_error(medium,"isr","small") == "This team flies Medium UAVs","The Medium team cannot fly Small UAVs")
	check(forces.launch_error(large,"isr","large") == "No Large Isr UAV in stock" or forces.launch_error(large,"isr","large").begins_with("No "),"No stock, no launch: %s" % forces.launch_error(large,"isr","large"))
	var isr := forces.launch_drone(medium,"isr","medium")
	check(isr != "" and economy.stockpiles.uas_medium_isr == 0 and forces._units[isr].mission_range == m.fire_range,"The ISR UAV comes from stock and uses the team's leash")
	check(forces._units[isr].speed == Forces.DRONE_ROLES.isr.speed,"Team ISR drones match Drone Infantry ISR speed")
	check(forces.launch_error(medium,"isr","medium").contains("already up"),"One ISR UAV at a time")
	check(not forces.submit_move(medium,Vector2(320,300)),"The team holds while a UAV is up")
	# Attack drones: the Medium does 125 with 50% penetration on one target.
	forces.add_garrison("G-1",Vector2(340,300),500.0)
	forces.add_garrison("G-2",Vector2(346,300),500.0) # 6 map units from G-1: inside the Long Range blast (12.5).
	forces.add_garrison("G-3",Vector2(380,300),500.0) # Outside it.
	var strike := forces.launch_drone(medium,"fpv","medium")
	check(strike != "" and forces._units[strike].strike_damage == 125.0 and forces._units[strike].strike_blast == 0.0,"The Medium attack UAV carries 125 damage, no blast")
	check(forces._units[strike].speed == Forces.DRONE_ROLES.fpv.speed,"Medium attack drones match Drone Infantry attack speed")
	forces._strike(forces._units[strike],forces._enemies["G-1"])
	check(is_equal_approx(forces._enemies["G-1"].hp,375.0) and forces._enemies["G-2"].hp == 500.0 and not forces._units.has(strike),"125 on the target only; the drone is spent")
	var bomb := forces.launch_drone(large,"fpv","large")
	check(bomb != "" and forces._units[bomb].strike_damage == 200.0 and is_equal_approx(forces._units[bomb].strike_blast,12.5),"The Long Range attack UAV carries 200 damage and a 12.5-unit blast")
	check(forces._units[bomb].speed == Forces.DRONE_ROLES.fpv.speed and forces._units[bomb].mission_range == 810.0,"Long Range drones use Infantry drone speed and the half-map leash")
	forces._strike(forces._units[bomb],forces._enemies["G-1"])
	var edge := 200.0*(1.0-(1.0-Forces.HE_EDGE)*6.0/12.5)
	check(is_equal_approx(forces._enemies["G-1"].hp,175.0) and is_equal_approx(forces._enemies["G-2"].hp,500.0-edge) and forces._enemies["G-3"].hp == 500.0,"Blast: 200 on the target, %.0f at 6 units, nothing outside (G-2 %.1f)" % [edge,forces._enemies["G-2"].hp])

func _world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var production = view.production
	var forces = game.forces
	game.economy.gold = 5000.0
	game.economy.stockpiles.advanced_munitions = 5
	game.economy.stockpiles.uas_large_isr = 2
	production.add_building("vehicle_factory",Vector2(270,330),true)
	var factory: String = production.add_building("uav_factory",Vector2(300,330),true)
	production.buildings[factory]["uav_level"] = 3
	view.selected = factory
	game.select_unit("")
	view.refresh()
	check(view.product_buttons.has("uas_team_medium") and view.product_buttons.has("uas_team_large") and view.uav_stock_cards.size() == 6 and view.queue_slots.size() > 0,"The UAV Factory bar has both team cards, six stocks and a queue")
	check(not view.product_buttons.uas_team_large.disabled and view.product_buttons.uas_team_large.text.contains("275g"),"The Long Range card is orderable at Level 3: %s" % view.product_buttons.uas_team_large.text)
	var bar_end: float = view.panel.get_global_rect().end.x
	var content_end: float = view.queue_box.get_global_rect().end.x
	await process_frame
	bar_end = view.panel.get_global_rect().end.x # The panel sizes to its contents a frame later.
	content_end = view.queue_box.get_global_rect().end.x
	check(content_end <= bar_end+1.0,"The cards, stocks and queue fit inside the bar (%.0f <= %.0f)" % [content_end,bar_end])
	view.queue_product("uas_team_large")
	check(production.buildings[factory].queue.size() == 1,"Queued from the card")
	for i in 120:
		game._physics_process(0.5)
	var teams: Array = forces._units.values().filter(func(u): return u.get("variant","") == "uas_team_large")
	check(teams.size() == 1,"The Long Range team rolls out")
	if teams.size() == 1:
		var technical: String = forces.add_product("technical",Vector2(330,330))
		check(teams[0].speed == forces._units[technical].speed and teams[0].get("terrain_speed",{}) == forces._units[technical].get("terrain_speed",{}) and teams[0].fire_range == 810.0,"World-created team uses Technical movement and the half-map leash after workbook load")
		for i in 60:
			game._physics_process(0.5) # Let it reach its rally point and stop.
		view.selected = ""
		game.select_unit(teams[0].id)
		view.refresh()
		check(view.mode() == "drone_squad" and view.drone_buttons.has("isr_large") and view.drone_buttons.has("fpv_large") and not view.drone_buttons.has("isr_small"),"Selected, the team offers only Large launch cards: %s" % [view.drone_buttons.keys()])
		check(view.title.text.begins_with("Long Range UAS Team"),"The bar names the team: %s" % view.title.text)
		view.launch_drone("isr","large")
		check(teams[0].drones.has("isr") and game.economy.stockpiles.uas_large_isr == 1,"Launching from the card takes a Large ISR UAV from stock")
		check(forces._units[teams[0].drones.isr].speed == Forces.DRONE_ROLES.isr.speed,"World launch uses Drone Infantry ISR speed")
		if "render" in OS.get_cmdline_user_args():
			view.selected = factory
			game.select_unit("")
			view.refresh()
			game.set_fog(false)
			for i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://planning/media/world-uav-factory.png") == OK,"Rendered world-uav-factory.png")
	if failures == 0:
		print("PASS: Medium and Long Range UAS Teams: data, factory level and Vehicle Factory gates, own-size launches from stock, team leash, attack damage and blast, world bar")
	quit(failures)
