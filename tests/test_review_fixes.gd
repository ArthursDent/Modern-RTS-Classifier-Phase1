extends SceneTree

const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Data = preload("res://campaign/production_data.gd")
const Save = preload("res://world/world_save.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var p: Production = view.production
	game.economy.gold = 10000
	var factory := p.add_building("uav_factory",Vector2(300,300),true)
	view.select(factory)
	for level in [2,3]:
		view.refresh()
		check(view.upgrade_button.visible and not view.upgrade_button.disabled,"Upgrade button available for Level %d" % level)
		view.upgrade_button.pressed.emit()
		p.step(Production.uav_upgrade_seconds(level-1),null,game.economy)
		view.refresh()
		check(p.uav_level() == level,"World upgrade button reaches Level %d" % level)
	var dozer: Dictionary = game.forces._units.values().filter(func(u): return u.get("builder",false))[0]
	var a := p.add_building("barracks",dozer.position)
	var b := p.add_building("barracks",dozer.position+Vector2(10,0))
	dozer["build_queue"] = [a,b]
	dozer.destination = null
	p.step(1,game.builder_workers(),game.economy)
	check(p.buildings[a].build_remaining == 29 and p.buildings[b].build_remaining == 30,"Only assigned first project advances")
	dozer.destination = dozer.position+Vector2(40,0)
	p.step(1,game.builder_workers(),game.economy)
	check(p.buildings[a].build_remaining == 29,"Moving Bulldozer does no construction")
	dozer.position += Vector2(60,0)
	dozer.destination = null
	var damaged := p.add_building("barracks",dozer.position,true)
	p.buildings[damaged].hp -= 50
	game._advance_build_queues()
	check(dozer.destination != null,"Unrelated nearby damage does not strand an assigned builder")
	dozer.destination = null
	dozer.build_queue = []
	p.step(1,game.builder_workers(),game.economy)
	check(p.buildings[damaged].hp == p.buildings[damaged].max_hp-50,"Unassigned nearby Bulldozer does no repair")
	check(p.requirement_error("munitions_foundry") != "","Foundry locked before supply chains")
	for kind: String in ["iron_mine","steel_mill","rare_earth_mine","chip_factory","oil_well","refinery"]:
		p.add_building(kind,Vector2(380,300),true)
	p.oil.prepare_base(p,Production.OUTPOST)
	check(p.requirement_error("munitions_foundry") == "","Operational local supply chains unlock foundry")
	var foundry := p.add_building("munitions_foundry",Vector2(400,330),true)
	game.economy.stockpiles.steel = 2
	game.economy.stockpiles.semiconductor_chips = 2
	game.economy.stockpiles.fuel = 2
	var before: int = game.economy.stockpiles.advanced_munitions
	p.step(30,null,game.economy)
	check(game.economy.stockpiles.advanced_munitions == before+1 and game.economy.stockpiles.steel == 1 and game.economy.stockpiles.semiconductor_chips == 1 and game.economy.stockpiles.fuel == 1,"Foundry completes recipe at 30s")
	p.step(10,null,game.economy)
	var state: Dictionary = Save.snapshot(game)
	check(is_equal_approx(state.production.buildings[foundry].munitions_remaining,20),"Foundry partial timer saved")
	p.buildings[foundry].munitions_remaining = 1
	check(Save.restore(game,state) == "" and is_equal_approx(p.buildings[foundry].munitions_remaining,20),"Foundry timer restores through world save")
	game.economy.stockpiles.fuel = 0
	p.step(10,null,game.economy)
	check(is_equal_approx(p.buildings[foundry].munitions_remaining,20),"Foundry pauses without fuel")
	game.economy.stockpiles.fuel = 1
	p.step(20,null,game.economy)
	check(game.economy.stockpiles.advanced_munitions == before+2,"Foundry resumes the saved batch")
	game.economy.stockpiles.steel = 1
	var vehicle := p.add_building("vehicle_factory",Vector2(420,350),true)
	var artillery := p.add_building("artillery_factory",Vector2(450,350),true)
	check(p.queue_error(vehicle,"artillery_105",10000,game.economy.stockpiles) == "Wrong building","Artillery removed from Vehicle Factory")
	check(p.queue_error(artillery,"artillery_105",10000,game.economy.stockpiles) == "","Artillery Facility produces artillery")
	for variant: String in ["drone_infantry","uas_team_medium","uas_team_large"]:
		var squad: String = game.forces.add_product(variant,Vector2(310,260))
		var size: String = game.forces._units[squad].get("drone_size","small")
		if size == "": size = "small"
		game.economy.stockpiles[Data.uav_stock_key(size,"isr")] = 1
		var drone: String = game.forces.launch_drone(squad,"isr",size)
		game.select_unit(squad)
		view.selected = ""
		view.refresh()
		check(drone != "" and not view.drone_buttons.gotoisr.disabled,"Go to UAV enabled for %s" % variant)
		view.drone_buttons.gotoisr.pressed.emit()
		check(game.selected_id == drone,"Go to UAV selects %s drone" % variant)
	if "render" in OS.get_cmdline_user_args():
		view.select(factory)
		p.buildings[factory].uav_level = 2
		view.refresh()
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://planning/media/world-review-fixes.png")
	game.free()
	if failures == 0: print("PASS: hand-check economy/production controls")
	quit(0 if failures == 0 else 1)
