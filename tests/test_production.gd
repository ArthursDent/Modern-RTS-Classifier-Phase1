extends SceneTree

# Production buildings and queues: rules from the design sheet, then the Build
# menu, ghost placement, construction, queue panel and deployment through the
# world's real controls.
const Data = preload("res://campaign/production_data.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Forces = preload("res://campaign/forces.gd")
const World = preload("res://shared/world.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

# The skip-th valid Barracks site, nearest the outpost centre first.
func open_spot(production: Production, skip := 0) -> Vector2:
	var spots: Array[Vector2] = []
	for dy in range(-120,121,20):
		for dx in range(-160,161,20):
			var at := Production.OUTPOST+Vector2(dx,dy)
			if production.placement_error("barracks",at) == "":
				spots.append(at)
	spots.sort_custom(func(a: Vector2, b: Vector2): return a.distance_to(Production.OUTPOST) < b.distance_to(Production.OUTPOST))
	return spots[skip] if skip < spots.size() else Vector2.INF

func _rules() -> void:
	# Sheet values for buildings and units.
	var rows := {"barracks":[200.0,30.0,300.0],"vehicle_factory":[500.0,60.0,500.0],"uav_factory":[250.0,30.0,250.0],"gold_mine":[250.0,60.0,300.0],"embassy":[250.0,30.0,300.0],"construction_center":[500.0,60.0,1000.0]}
	for kind in rows:
		var spec: Dictionary = Data.BUILDINGS[kind]
		check(spec.cost == rows[kind][0] and spec.seconds == rows[kind][1] and spec.health == rows[kind][2],"%s matches the design sheet" % kind)
	var units := {"technical":[100.0,30.0,4,100.0],"anti_armor":[150.0,40.0,4,100.0],"infantry":[50.0,20.0,12,150.0],"drone_infantry":[75.0,40.0,4,80.0],"engineer":[50.0,20.0,6,100.0]}
	for product in units:
		var spec: Dictionary = Data.PRODUCTS[product]
		check(spec.cost == units[product][0] and spec.seconds == units[product][1] and spec.members == units[product][2] and spec.health == units[product][3],"%s matches the design sheet" % product)
	check(Data.BUILDINGS.barracks.products == ["infantry","engineer","drone_infantry"] and Data.BUILDINGS.vehicle_factory.products == ["technical","anti_armor","engineer_technical","bmp2","bradley","abrams","artillery_105","artillery_155"],"Each building lists its sheet products")
	check(not Data.BUILDINGS.has("mining_facility") and Data.BUILDINGS.gold_mine.inputs == ["Gold"] and Data.BUILDINGS.gold_mine.products == ["miner"] and Data.PRODUCTS.miner.building == "gold_mine" and Data.PRODUCTS.miner.cost == 75.0 and Data.PRODUCTS.miner.health == 150.0 and Data.PRODUCTS.bulldozer.cost == 150.0 and Data.PRODUCTS.bulldozer.health == 250.0 and Data.PRODUCTS.bulldozer.requires == ["vehicle_factory"],"Bulldozer and Miner Vehicle match the sheet")
	# Placement rules.
	var economy := Economy.new()
	var p := Production.new()
	check(p.requirement_error("embassy") == "Needs Gold Mine","Embassy needs an operational Gold Mine")
	p.add_building("gold_mine",Production.OUTPOST+Vector2(20,0),true)
	check(p.requirement_error("embassy") == "","Operational Gold Mine unlocks the Embassy")
	var spot := open_spot(p)
	check(spot.is_finite(),"Open ground exists near the outpost")
	check(p.placement_error("barracks",Vector2(184,260)) == "Needs open ground","Roads are refused")
	check(p.placement_error("barracks",Vector2(300,440)) == "Needs open ground","Rivers are refused")
	check(p.placement_error("barracks",Vector2(820,260)) == "Too far from the outpost","Far ground is refused")
	check(p.placement_error("barracks",Vector2(-50,-900)) == "Outside the theatre","Outside the theatre is refused")
	# Construction: gold charged once, nothing queued until it is built.
	check(economy.gold == 300.0,"Opening gold")
	var id := p.place("barracks",spot,economy)
	check(id != "" and economy.gold == 100.0,"Placing a Barracks charges 200g")
	check(p.placement_error("barracks",spot+Vector2(5,0)) == "Too close to another building","Buildings keep their distance")
	check(p.queue_error(id,"infantry",economy.gold) == "Under construction","Site cannot produce yet")
	check(p.place("vehicle_factory",open_spot(p),economy) == "" and economy.gold == 100.0,"Unaffordable building is refused without charge")
	p.step(29.9)
	check(not p.operational(id) and absf(p.progress(id)-29.9/30.0) < 0.0001,"Construction takes 30 s")
	p.step(0.1)
	check(p.operational(id),"Barracks operational after 30 s")
	# Queue: gold at queue time, sequential 20 s jobs, refund on cancel.
	check(p.queue(id,"infantry",economy) and economy.gold == 50.0,"Queueing infantry charges 50g")
	check(p.queue(id,"engineer",economy) and economy.gold == 0.0,"Second order queues behind the first")
	check(p.queue_error(id,"infantry",economy.gold) == "Needs 50g","No gold, no order")
	check(p.queue_error(id,"drone_infantry",500.0) == "Needs UAV Factory","Drone Infantry needs a UAV Factory")
	check(p.queue_error(id,"fpv_drone",500.0) == "Wrong building" and p.queue_error(p.add_building("uav_factory",spot+Vector2(60,0),true),"fpv_drone",500.0) == "Stats pending","Units without stats cannot be ordered")
	check(p.queue_error(id,"technical",500.0) == "Wrong building","A Barracks cannot make technicals")
	var done := p.step(19.9)
	check(done.is_empty(),"Nothing before 20 s")
	done = p.step(0.1)
	check(done.size() == 1 and done[0].product == "infantry" and done[0].building == id,"Infantry finishes at exactly 20 s")
	check(p.buildings[id].queue.size() == 1 and absf(p.buildings[id].queue[0].remaining-20.0) < 0.0001,"The next job starts only now")
	check(p.cancel(id,0,economy) and economy.gold == 50.0 and p.buildings[id].queue.is_empty(),"Cancel refunds the order")
	check(not p.cancel(id,0,economy),"Nothing left to cancel")
	# Large steps finish several jobs in order; the queue holds five.
	economy.gold = 1000.0
	for i in 5:
		check(p.queue(id,"infantry",economy),"Order %d accepted" % (i+1))
	check(p.queue_error(id,"infantry",economy.gold) == "Queue full" and not p.queue(id,"infantry",economy),"Queue is limited to five")
	done = p.step(65.0)
	check(done.size() == 3 and done.all(func(d): return d.product == "infantry"),"65 s finishes three 20 s jobs")
	check(absf(p.buildings[id].queue[0].remaining-15.0) < 0.0001,"Leftover time carries into the fourth job")
	# Requirement is met by an operational UAV Factory.
	check(p.queue_error(id,"drone_infantry",500.0) == "","UAV Factory unlocks Drone Infantry")
	# Forces: produced units carry the sheet's formation size, health and abilities.
	var f := Forces.new()
	f.theatre = true
	var at := Vector2(200,250)
	var rifle: Dictionary = {}
	var checks := {"infantry":[150.0,12,false,false],"engineer":[100.0,6,true,false],"drone_infantry":[80.0,4,false,true],"technical":[100.0,4,false,false],"anti_armor":[100.0,4,false,false]}
	var offset := 0
	for product in checks:
		var uid := f.add_product(product,at+Vector2(offset*40,0))
		offset += 1
		var unit: Dictionary = f._units[uid]
		check(unit.hp == checks[product][0] and unit.max_hp == checks[product][0] and unit.members == checks[product][1] and unit.engineer == checks[product][2] and unit.has_drone == checks[product][3],"%s spawns with sheet health, members and abilities" % product)
		var sheet: Dictionary = Data.PRODUCTS[product].sheet
		if product == "drone_infantry":
			# The squad is unarmed and sees like rifle infantry; its range and reach belong to its drones.
			check(unit.unarmed and is_equal_approx(unit.sight,Data.PRODUCTS.infantry.sheet.observation/4.0*f.range_scale()),"Drone Infantry sees like infantry and carries no weapon")
			continue
		var scale: float = 1.0 if product.begins_with("artillery") else f.range_scale() # Ranges and sight halved (user, 2026-11-14); artillery range kept.
		check(is_equal_approx(unit.fire_range,sheet.range/4.0*scale) and is_equal_approx(unit.sight,sheet.observation/4.0*f.range_scale()),"%s uses sheet range %d and observation %d, scaled by %.2f" % [product,sheet.range,sheet.observation,f.range_scale()])
	check(f.add_product("fpv_drone",at) == "" and f.add_product("nonsense",at) == "","Pending and unknown products do not spawn")
	check(f._units.values().filter(func(u): return u.get("anti_armor",false)).size() == 1,"Anti-Armor Technical is flagged")

func mouse(at: Vector2, button: MouseButton) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event,true)

func press(button: Button) -> void:
	await process_frame # Let a freshly built panel lay out before clicking it.
	await process_frame
	mouse(button.get_global_rect().get_center(),MOUSE_BUTTON_LEFT)

func step(seconds: float) -> void:
	for i in roundi(seconds*60):
		game._physics_process(1.0/60)

func snap(file: String) -> void:
	if not "render" in OS.get_cmdline_user_args():
		return
	game.set_fog(false)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://planning/media/"+file) == OK,"Rendered %s" % file)

func look_at_outpost(altitude: float) -> void:
	game.focus = World.to_metres(Production.OUTPOST+Vector2(0,10))
	game.altitude = altitude
	game._update_camera()

func _world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var view = game.production_view
	var production: Production = view.production
	check(game.get("production_menu") == null,"The old Produce menu is gone")
	check(production.buildings.size() == 3 and production.has_operational("barracks") and production.has_operational("vehicle_factory"),"Outpost starts with a Barracks, Vehicle Factory and Construction Center")
	check(view.nodes.size() == 3 and view.nodes.values().all(func(n): return n.body.visible or n.model != null),"Starting buildings are drawn")
	check(game.get("build_menu") == null and view.get("build_menu") == null and not view.panel.visible,"No top Build menu; the command bar is hidden with nothing selected")
	# Ghost placement through the viewport. Invalid ground refuses without charge.
	look_at_outpost(260.0)
	check(game.economy.gold == 1000.0 and game.forces._units.values().filter(func(u): return u.get("builder",false)).size() == 1,"The game starts with 1000g and one Bulldozer")
	# The rest of this suite starts from the old position: no Bulldozer, 300g.
	for uid in game.forces._units.keys():
		if game.forces._units[uid].get("builder",false):
			game.forces._units.erase(uid)
	game._sync_units(0.0)
	game.economy.gold = 300.0
	var gold: float = game.economy.gold
	view.choose_building("barracks")
	check(view.placing == "" and game.notice.contains("Bulldozer"),"Without a Bulldozer a building cannot be placed: %s" % game.notice)
	var spot := open_spot(production)
	var early_dozer: String = game.forces.add_product("bulldozer",spot+Vector2(0,12))
	check(early_dozer != "" and game.forces._units[early_dozer].builder,"A Bulldozer is available")
	# Clicking the Bulldozer opens the build bar along the bottom.
	game._sync_units(0.0)
	mouse(game.screen_position(game.forces._units[early_dozer].position),MOUSE_BUTTON_LEFT)
	await process_frame
	await process_frame
	check(game.selected_id == early_dozer and view.mode() == "dozer" and view.panel.visible,"Clicking a Bulldozer opens the build bar")
	var bar: Rect2 = view.panel.get_global_rect()
	check(bar.end.y <= root.get_visible_rect().size.y-60.0 and bar.position.y > root.get_visible_rect().size.y*0.6 and bar.size.x > root.get_visible_rect().size.x*0.9,"Bar spans the bottom, above the status footer: %s" % bar)
	var cards: Dictionary = view.build_buttons
	check(cards.keys() == ["barracks","vehicle_factory","uav_factory","gold_mine","embassy","construction_center"] and cards.values().all(func(c): return c.icon != null),"Build bar has a card with an icon for every building, including the Embassy")
	check(cards.embassy.disabled and cards.embassy.text.contains("Needs Gold Mine"),"The Embassy card is locked until a Gold Mine is operational")
	check(cards.barracks.text == "Barracks\n200g · 30s" and cards.uav_factory.text == "UAV Factory\n250g · 30s" and cards.gold_mine.text.begins_with("Gold Mine\n250g · 60s"),"Cards show names, costs and build times: %s" % [cards.values().map(func(c): return c.text.replace("\n"," / "))])
	check(not cards.barracks.disabled and cards.vehicle_factory.disabled and cards.vehicle_factory.text.contains("Needs 500g") and not cards.uav_factory.disabled,"With 300g the Vehicle Factory (500g) card is locked and the others are available")
	check(cards.gold_mine.text.begins_with("Gold Mine\n250g · 60s"),"The Gold Mine card shows its cost and build time: %s" % cards.gold_mine.text)
	await press(cards.barracks)
	check(view.placing == "barracks","Clicking the Barracks card starts placement")
	var road := Vector2(184,260)
	view.hover(game.screen_position(road))
	var body: Color = view.ghost_body.material_override.albedo_color
	check(view.ghost_body.mesh.size == Data.BUILDINGS.barracks.size and body.s < 0.1 and body.a < 0.8 and view.ghost_label.text == "Barracks · 200g","The Bulldozer carries a greyed-out Barracks of the real size")
	check(view.ghost.visible and view.ghost_footprint.material_override.albedo_color.r > 0.9 and view.ghost.position.distance_to(game.ground(road)) < 0.5,"Ghost follows the cursor; its footprint is red over a road")
	mouse(game.screen_position(road),MOUSE_BUTTON_LEFT)
	check(view.placing == "barracks" and production.buildings.size() == 3 and game.economy.gold == gold,"Clicking a road places nothing and charges nothing")
	check(game.notice == "Needs open ground","Player is told why: %s" % game.notice)
	view.hover(game.screen_position(spot))
	check(view.ghost.visible and view.ghost_footprint.material_override.albedo_color.g > 0.8 and view.ghost_body.material_override.albedo_color == body,"Footprint turns green over open ground; the building stays grey")
	await snap("world-placement.png")
	mouse(game.screen_position(spot),MOUSE_BUTTON_RIGHT)
	check(view.placing == "" and not view.ghost.visible and production.buildings.size() == 3,"Right-click cancels placement")
	view.choose_building("barracks")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	game._unhandled_input(escape)
	check(view.placing == "","Escape cancels placement")
	view.choose_building("barracks")
	mouse(game.screen_position(spot),MOUSE_BUTTON_LEFT)
	var new_id := ""
	for id: String in production.buildings:
		if production.buildings[id].position.distance_to(spot) < 1.0:
			new_id = id
	check(new_id != "" and absf(game.economy.gold-(gold-200.0)) < 0.001,"Clicking open ground places a Barracks and charges 200g once")
	check(view.placing == "" and view.selected == new_id and view.panel.visible,"Site is selected and its panel opens")
	check(not production.operational(new_id) and view.panel_box.find_child("Produce_infantry",true,false) == null,"Site offers no orders until built")
	check(view.title.text.contains("Barracks") and view.detail.text.contains("Under construction"),"Panel shows construction: %s" % view.detail.text.replace("\n"," · "))
	check(view.nodes[new_id].body.scale.y < 0.2,"Site starts low")
	step(15.0)
	check(view.nodes[new_id].body.scale.y > 0.4 and view.nodes[new_id].body.scale.y < 0.7,"Site grows during construction: %.2f" % view.nodes[new_id].body.scale.y)
	step(15.5)
	check(production.operational(new_id) and view.nodes[new_id].body.scale.y == 1.0,"Barracks completes after its 30 s")
	check(view.panel_box.find_child("Produce_infantry",true,false) != null,"Operational Barracks shows its products")
	# Queue controls on the starting Barracks.
	var barracks: Dictionary = production.buildings.values().filter(func(b): return b.kind == "barracks")[0]
	look_at_outpost(180.0)
	mouse(game.screen_position(barracks.position),MOUSE_BUTTON_LEFT)
	check(view.selected == barracks.id and game.selected_id == "" and view.mode() == "building" and view.build_buttons.is_empty(),"Clicking a building selects it and swaps the bar to recruitment")
	game.economy.gold = 400.0
	game._refresh()
	view.refresh()
	var buttons: Dictionary = view.product_buttons
	check(buttons.keys() == ["infantry","engineer","drone_infantry"],"Bar lists the Barracks products")
	check(buttons.infantry.text == "Infantry\n50g · 20s" and buttons.engineer.text == "Engineer Infantry\n50g · 20s","Cards show costs and times: %s" % buttons.infantry.text.replace("\n"," / "))
	check(buttons.drone_infantry.disabled and buttons.drone_infantry.text.contains("Needs UAV Factory"),"Drone Infantry is locked without a UAV Factory: %s" % buttons.drone_infantry.text)
	var before: int = game.forces.snapshot_for("blue").size()
	await press(buttons.infantry)
	check(game.economy.gold == 350.0 and barracks.queue.size() == 1,"Clicking Infantry queues it for 50g")
	await press(view.product_buttons.engineer)
	await press(view.product_buttons.infantry)
	check(game.economy.gold == 250.0 and barracks.queue.map(func(i): return i.product) == ["infantry","engineer","infantry"],"Orders queue in sequence")
	var slots: Array[Button] = view.queue_slots
	check(slots.size() == 5 and slots.slice(0,3).all(func(s): return not s.disabled and s.icon != null) and slots[3].disabled and slots[3].icon == null,"Queue shows three filled slots and two empty ones")
	check(slots[0].icon.get_width() == 40 and slots[1].tooltip_text.begins_with("Engineer Infantry") and view.queue_labels[0].text == "20s","Queue slots show the unit icon, name and time: %s" % view.queue_labels[0].text)
	check(view.queue_title.text == "Queue (3/5)","Queue counter shown")
	check(view.product_buttons.infantry.icon != null,"Recruitment cards show unit icons")
	check(is_equal_approx(view.queue_bars[0].value,0.0) and view.queue_bars[0].modulate.a > 0.9 and view.queue_bars[1].modulate.a < 0.5,"Front queue slot shows a progress bar")
	view.sync(0.0)
	var bay: Node3D = view.nodes[barracks.id].bay
	check(bay.visible and bay.get_children().filter(func(c): return not c is MeshInstance3D).size() == 12,"Barracks bay shows the 12-soldier infantry squad in production")
	await snap("world-production.png")
	var keep_focus = game.focus
	var keep_altitude: float = game.altitude
	game.focus = World.to_metres(barracks.position+Vector2(0,5))
	game.altitude = 45.0
	game._update_camera()
	await snap("world-production-bay.png")
	game.focus = keep_focus
	game.altitude = keep_altitude
	game._update_camera()
	var cancel_button: Button = slots[1]
	await process_frame
	await process_frame
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(view.panel.get_global_rect()),"Queue panel stays inside the window: %s" % view.panel.get_global_rect())
	await press(cancel_button)
	check(game.economy.gold == 300.0 and barracks.queue.map(func(i): return i.product) == ["infantry","infantry"],"Cancel button removes the second order and refunds 50g")
	step(10.0)
	check(view.queue_labels[0].text == "10s","Queue timer counts down: %s" % view.queue_labels[0].text)
	check(absf(view.queue_bars[0].value-0.5) < 0.02 and bay.get_child(1).scale.x > 0.6 and bay.get_child(1).scale.x < 0.75,"Progress bar and bay unit advance with production: %.2f" % view.queue_bars[0].value)
	step(10.5)
	var roster: Array = game.forces.snapshot_for("blue")
	check(roster.size() == before+1,"First infantry deployed after 20 s")
	var fresh: Dictionary = roster.filter(func(u): return u.get("variant","") == "infantry" and u.id != "R-01")[-1]
	check(fresh.members == 12 and fresh.hp == 150.0 and fresh.position.distance_to(barracks.position) < 90.0,"Deployed beside the Barracks with sheet health: %s" % fresh.position)
	check(game.unit_nodes.has(fresh.id) and game.unit_nodes[fresh.id].members.size() == 12,"New squad has a 12-soldier view")
	step(20.0)
	check(barracks.queue.is_empty() and game.forces.snapshot_for("blue").size() == before+2,"Second infantry follows the first")
	# Engineer Infantry: six members, engineer ability.
	await press(view.product_buttons.engineer)
	step(20.5)
	var engineers: Array = game.forces.snapshot_for("blue").filter(func(u): return u.get("variant","") == "engineer")
	check(engineers.size() == 1 and engineers[0].members == 6 and engineers[0].engineer,"Engineer Infantry deploys with six members and the engineer ability")
	# UAV Factory unlocks Drone Infantry.
	var gold_before_uav: float = game.economy.gold
	game.economy.gold = 800.0
	var center: Dictionary = production.buildings.values().filter(func(b): return b.kind == "construction_center")[0]
	view.select(center.id)
	await press(view.product_buttons.bulldozer)
	step(30.5)
	var dozers: Array = game.forces.snapshot_for("blue").filter(func(u): return u.get("builder",false))
	check(dozers.size() == 2 and dozers[0].members == 1 and dozers[0].hp == 250.0 and not game.forces._units[dozers[0].id].has("volleys"),"Construction Center produces a Bulldozer")
	game.economy.gold = 600.0
	view.begin_placing("uav_factory")
	check(view.placing == "uav_factory","With a Bulldozer, placing is allowed")
	var uav_spot := Vector2.INF
	for k in 40:
		var candidate := open_spot(production,k)
		if candidate.is_finite() and game.builder_positions().all(func(p: Vector2): return p.distance_to(candidate) > 60.0):
			uav_spot = candidate
			break
	check(uav_spot.is_finite(),"A site far from both Bulldozers exists")
	mouse(game.screen_position(uav_spot),MOUSE_BUTTON_LEFT)
	var moving: Array = game.forces._units.values().filter(func(u): return u.get("builder",false) and u.destination != null)
	check(moving.size() == 1,"One Bulldozer is dispatched to the site")
	var dozer_unit: Dictionary = moving[0]
	step(0.2)
	var site: Dictionary = production.buildings.values().filter(func(b): return b.kind == "uav_factory")[0]
	check(site.build_remaining > 29.9 and not site.attended,"Site waits while the Bulldozer is away: %.1f %s" % [site.build_remaining,site.attended])
	check(production.buildings.values().any(func(b): return b.kind == "uav_factory") and absf(game.economy.gold-350.0) < 10.0,"UAV Factory placed for 250g")
	var travel := 0.0
	while not production.operational(site.id) and travel < 300.0:
		step(1.0)
		travel += 1.0
	var uav: Dictionary = site
	check(production.operational(uav.id) and dozer_unit.position.distance_to(uav.position) <= 30.0,"UAV Factory operational once the Bulldozer arrived and worked (%d s)" % travel)
	check(view.panel_box.find_child("Produce_fpv_drone",true,false) != null and view.product_buttons.fpv_drone.disabled and view.product_buttons.fpv_drone.text.contains("stats pending"),"UAV Factory lists FPV with stats pending")
	view.select(barracks.id)
	check(not view.product_buttons.drone_infantry.disabled,"Drone Infantry unlocked by the UAV Factory")
	await press(view.product_buttons.drone_infantry)
	step(40.5)
	var drones: Array = game.forces.snapshot_for("blue").filter(func(u): return u.get("variant","") == "drone_infantry")
	check(drones.size() == 1 and drones[0].members == 4 and drones[0].hp == 80.0 and drones[0].has_drone,"Drone Infantry deploys after 40 s with an attached drone")
	# A selected Miner Vehicle shows its load out of capacity and a Deliver card.
	var miner_id: String = game.forces.add_product("miner",Production.OUTPOST+Vector2(0,40))
	game.forces._units[miner_id]["mining"] = {"state":"loading","load":42.0,"goal":Vector2.ZERO}
	game._sync_units(0.0)
	var mine_id: String = production.add_building("gold_mine",Production.OUTPOST+Vector2(40,60),true)
	game.select_unit(miner_id)
	view.selected = ""
	view.refresh()
	check(view.mode() == "miner" and view.detail.text.contains("Gold 42 / 100") and view.drone_buttons.deliver.text.contains("42") and not view.drone_buttons.deliver.disabled,"Miner shows 42 / 100 gold and a Deliver now card: %s %s %s" % [view.mode(),view.detail.text,game.forces._units[miner_id].keys()])
	game.forces._units.erase(miner_id)
	production.buildings.erase(mine_id)
	game._sync_units(0.0)
	# A launched drone is picked by clicking its model in the air, not the ground under it.
	var squad_id: String = drones[0].id
	var drone_id: String = game.forces.launch_drone(squad_id,"isr")
	check(drone_id != "","The squad launches an ISR drone")
	game._sync_units(0.0)
	var drone_pos: Vector2 = game.forces._units[drone_id].position
	var model_px: Vector2 = game.camera.unproject_position(game.ground(drone_pos,game.DRONE_HEIGHT))
	var ground_px: Vector2 = game.screen_position(drone_pos)
	check(game.pick_unit(model_px) == drone_id,"Clicking the drone model selects the drone")
	check(model_px.distance_to(ground_px) < 60.0 or game.pick_unit(ground_px) != drone_id,"Clicking the ground below it does not")
	game.forces.recall_drone(drone_id)
	game.forces._land(game.forces._units[drone_id])
	game._sync_units(0.0)
	# Selecting a unit closes the building panel; empty ground clears everything.
	game.selected_id = drones[0].id
	mouse(game.screen_position(Vector2(120,330)),MOUSE_BUTTON_LEFT)
	check(game.selected_id == "" and view.selected == "" and not view.panel.visible,"Clicking empty ground clears both selections")
	game.free()
	current_scene = null
	await process_frame

func _run() -> void:
	_rules()
	await _world()
	if failures == 0:
		print("PASS: production buildings, construction, queues, requirements and world controls")
	quit(1 if failures else 0)
