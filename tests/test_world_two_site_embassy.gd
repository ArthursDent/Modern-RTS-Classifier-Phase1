extends "res://tests/test_world_two_site_services.gd"

# The Embassy panel offers Repair when damaged and Send Bulldozer while unattended under construction, like
# other buildings, and counts only its own site's trucks.

func send_visitor(north: String) -> void:
	# North's own Bulldozers stand aside so the nearest friendly one is the south visitor.
	var own: Array = game.player_units().values().filter(func(u): return u.get("builder",false) and u.home_site_id == north)
	for u: Dictionary in own: u.builder = false
	game.production_view.send_repair()
	for u: Dictionary in own: u.builder = true

func embassy_case(faction: String) -> void:
	var north := faction+"_north"
	var south := faction+"_south"
	await open(north,"prepared_pair")
	var N: Dictionary = records()[north]
	var view = game.production_view
	var embassy := building(north,"embassy")
	var dozer := make(south,"bulldozer",embassy.position+Vector2(0,30))

	view.select(embassy.id)
	view.sync(0.0)
	check(view.mode() == "embassy" and view.detail.text.contains("Trucks ready: 4/4"),faction+" Embassy counts its own site's four trucks: "+view.detail.text)
	check(not view.repair_button.visible,faction+" an undamaged Embassy offers no repair")
	embassy.hp = embassy.max_hp-100.0
	view.sync(0.0)
	check(view.repair_button.is_visible_in_tree() and view.repair_button.text.begins_with("Repair"),faction+" a damaged Embassy offers Repair")
	send_visitor(north)
	check(dozer.get("repair_project","") == embassy.id,faction+" Repair sends a Bulldozer to the Embassy")
	dozer.repair_project = ""

	var site_id: String = N.production.add_building("embassy",spot_near(north,"embassy",embassy.position+Vector2(60,60)))
	game.registry.refresh_buildings()
	await step(1)
	view.select(site_id)
	view.sync(0.0)
	check(view.repair_button.is_visible_in_tree() and view.repair_button.text == "Send Bulldozer",faction+" an unattended Embassy site offers Send Bulldozer")
	send_visitor(north)
	check(dozer.get("build_queue",[]) == [site_id],faction+" Send Bulldozer queues the Embassy site")
	view.sync(0.0)
	check(not view.repair_button.visible,faction+" the button hides once a Bulldozer has it queued")
	game.free()
	current_scene = null
	await process_frame

func run() -> void:
	check(Balance.load_workbook(),"Live workbook loads")
	for faction: String in ["blue","red"]:
		await embassy_case(faction)
	Map.configure(false)
	if failures == 0: print("PASS: the Embassy panel repairs, sends Bulldozers to its construction and counts its own trucks")
	quit(0 if failures == 0 else 1)
