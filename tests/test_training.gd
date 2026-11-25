extends SceneTree

const Training = preload("res://campaign/training.gd")
const Production = preload("res://campaign/production.gd")
const Economy = preload("res://campaign/economy.gd")
const Forces = preload("res://campaign/forces.gd")
const Save = preload("res://world/world_save.gd")
const World = preload("res://shared/world.gd")
var failures := 0
var game
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)
func _initialize() -> void:
	call_deferred("run")
func rules() -> void:
	var p := Production.new()
	var e := Economy.new()
	e.gold = 2000
	var id := p.add_building("barracks",Vector2(300,300),true)
	check(Training.upgrade_error(p,id,e.gold,4).begins_with("Needs 5"),"Level 2 kill gate")
	check(Training.upgrade(p,id,e,5) and e.gold == 1750,"Level 2 cost")
	p.step(59.5)
	check(int(p.buildings[id].get("training_level",1)) == 1,"Upgrade waits exact duration")
	p.step(0.5)
	check(p.buildings[id].training_level == 2,"Level 2 at 60 seconds")
	check(Training.upgrade_error(p,id,e.gold,14).begins_with("Needs 15"),"Level 3 kill gate")
	check(p.set_training_factor(id,1.5) and p.queue(id,"infantry",e),"Fractional recruitment choice")
	check(p.buildings[id].queue[0].duration == 30 and is_equal_approx(p.buildings[id].queue[0].training,0.05),"Recruitment snapshots proportional time/bonus")
	p.set_training_factor(id,2)
	check(p.buildings[id].queue[0].duration == 30,"Later selection leaves queue unchanged")
	check(p.queue_javelin_infantry(id,e) and p.buildings[id].queue[1].duration == 70,"Javelin adds unscaled 30s to 40s training")
	check(not p.set_training_factor(id,2.1),"Duration cannot exceed level")
	check(Training.upgrade(p,id,e,15),"Level 3 upgrade begins")
	p.step(90)
	check(p.buildings[id].training_level == 3 and e.gold == 1100,"Level 3 time and cost")
	var f := Forces.new()
	f.theatre = true
	var unit: Dictionary = f._units[f.add_product("infantry",Vector2(320,300))]
	var base_range: float = unit.fire_range
	var base_hit: float = f.Combat.damage_per_hit(unit,60,0.8)
	var base_accuracy: float = f.Combat.hit_chance(unit,false,0)
	Training.apply(unit,0.1)
	check(is_equal_approx(unit.fire_range,base_range*1.1) and is_equal_approx(f.Combat.damage_per_hit(unit,60,0.8),base_hit*1.1) and is_equal_approx(f.Combat.hit_chance(unit,false,0),base_accuracy*1.1),"Independent range, damage and accuracy bonuses")
	Training.apply(unit,0.2)
	Training.apply(unit,0.2)
	check(is_equal_approx(unit.fire_range,base_range*1.2),"Replacing training never stacks range")
	f.equip_javelin(unit.id)
	check(is_equal_approx(unit.secondary.range,36),"Later Javelin receives the trained, reduced range")
	Training.apply(unit,0.1)
	check(Training.start_field(unit.id,f,p,3,e) == "" and unit.training_remaining == 20,"Field retraining uses only extra time")
	check(p.javelin_training_error(unit.id,f,e.gold) == "Squad training in progress","Quality training blocks rearm")
	unit.destination = Vector2(350,300)
	Training.step_field(10,f,p)
	check(unit.training_remaining == 20,"Moving pauses training")
	unit.destination = null
	unit.position = Vector2(401,300)
	Training.step_field(10,f,p)
	check(unit.training_remaining == 20,"Outside radius pauses training")
	unit.position = Vector2(320,300)
	p.buildings[id].build_remaining = 1
	Training.step_field(10,f,p)
	check(unit.training_remaining == 20,"Unavailable Barracks pauses training")
	p.buildings[id].build_remaining = 0
	Training.step_field(20,f,p)
	check(is_equal_approx(unit.training,0.2) and is_equal_approx(unit.fire_range,base_range*1.2),"Field training resumes and replaces bonus")
	var fresh: String = f.add_product("infantry",Vector2(320,300))
	check(p.start_javelin_training(fresh,f,e) == "" and Training.field_error(fresh,f,p,2,e.gold) == "Javelin training in progress","Rearm blocks quality training")
	f.add_garrison("KILL",Vector2(340,300),1)
	var victim: Dictionary = f._enemies.KILL
	victim.hp = 0
	f._award_kill_xp(victim,unit.id)
	f._award_kill_xp(victim,unit.id)
	check(f.player_kills == 1,"Global kill credit once per enemy")
	f._award_kill_xp(unit,unit.id)
	check(f.player_kills == 1,"Friendly casualties give no global kills")
	var shooter: String = f.add_product("infantry",Vector2(320,300))
	f.add_garrison("POSTHUMOUS",Vector2(340,300),1)
	f._fire(f._units[shooter],f._enemies.POSTHUMOUS,"blue",100)
	check(f.rounds.back().blue_credit,"Projectile records player provenance at launch")
	f._units.erase(shooter)
	for round: Dictionary in f.rounds:
		round.damage = 100
		round.remaining = 0
	f._theatre_combat(0.1)
	check(f.player_kills == 2,"Delayed projectile kill counts after shooter death")
	var operator: String = f.add_product("drone_infantry",Vector2(320,300))
	Training.apply(f._units[operator],0.2)
	var aircraft: Dictionary = f._units[f.launch_drone(operator,"fpv")]
	check(is_equal_approx(aircraft.mission_range,f.drone_spec("fpv").range*1.2) and is_equal_approx(aircraft.damage_scale,1.2),"Drone Infantry training affects UAV range and damage")
	var seconds: float = Production.Data.SETTINGS.barracks_l2_seconds
	Production.Data.SETTINGS.barracks_l2_seconds = 0
	var instant := p.add_building("barracks",Vector2(360,300),true)
	check(Training.upgrade(p,instant,e,5) and p.buildings[instant].training_level == 2,"Zero-duration workbook upgrade completes immediately")
	check(not Training.upgrade(p,instant,e,5),"Instant upgrade cannot be purchased repeatedly at the old gate")
	Production.Data.SETTINGS.barracks_l2_seconds = seconds

func world() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	game.forces._enemies.clear()
	var view = game.production_view
	var p = view.production
	var f = game.forces
	game.economy.gold = 5000
	f.player_kills = 5
	var id: String = p.add_building("barracks",Vector2(300,333),true)
	view.sync(0)
	view.select(id)
	var controls = view.training_controls
	check(controls.box.visible and not controls.upgrade.disabled,"Normal Barracks upgrade control")
	controls.upgrade.pressed.emit()
	for i in 60: game._physics_process(1)
	check(p.buildings[id].training_level == 2,"World advances Barracks upgrade")
	controls.duration.value = 2
	view.product_buttons.infantry.pressed.emit()
	controls.duration.value = 1
	check(p.buildings[id].queue[0].duration == 40,"World controls snapshot queued duration")
	for i in 40: game._physics_process(1)
	var squads: Array = f._units.values().filter(func(u): return u.get("training",0) > 0)
	check(squads.size() == 1 and is_equal_approx(squads[0].training,0.1),"World deploys one trained squad")
	var trainee: String = f.add_product("infantry",Vector2(320,333))
	view.selected = ""
	game.select_unit(trainee)
	view.refresh()
	check(controls.box.visible and not controls.action.disabled,"Normal squad retraining control")
	var before: float = game.economy.gold
	controls.action.pressed.emit()
	check(game.economy.gold == before-25 and f._units[trainee].training_remaining == 20,"World field order costs 25g / 20s")
	game._physics_process(5)
	var state := Save.snapshot(game)
	f.player_kills = 0
	f._units[trainee].training_remaining = 0
	check(Save.restore(game,state) == "" and f.player_kills == 5 and f._units[trainee].training_remaining == 15,"Save restores kills and in-progress field training")
	for i in 15: game._physics_process(1)
	check(is_equal_approx(f._units[trainee].training,0.1),"Restored world completes training")
	f.player_kills = 15
	view.select(id)
	controls.upgrade.pressed.emit()
	game._physics_process(10)
	p.set_training_factor(id,1.5)
	view.queue_product("engineer")
	state = Save.snapshot(game)
	check(Save.restore(game,state) == "" and p.buildings[id].training_upgrade_remaining == 80 and p.buildings[id].queue[0].duration == 30,"Save restores upgrade, selector and queued profile")
	if "render" in OS.get_cmdline_user_args():
		game.focus = World.to_metres(Vector2(300,333))
		game.altitude = 240
		game._update_camera()
		game.set_fog(false)
		view.select(id)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://planning/media/world-training.png")
	game.free()
	current_scene = null
	await process_frame
func run() -> void:
	rules()
	await world()
	if failures == 0: print("PASS: training rules, queue profiles, field retraining, world controls and save")
	quit(0 if failures == 0 else 1)
