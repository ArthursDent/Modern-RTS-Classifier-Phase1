extends SceneTree

const Data = preload("res://campaign/production_data.gd")
const Balance = preload("res://campaign/balance.gd")
const Forces = preload("res://campaign/forces.gd")
const Production = preload("res://campaign/production.gd")
const Diplomacy = preload("res://campaign/diplomacy.gd")
const Save = preload("res://world/world_save.gd")
const OLD_PRODUCTS := {"infantry":150.0,"engineer":100.0,"drone_infantry":80.0,"commander":100.0,
	"technical":100.0,"anti_armor":100.0,"engineer_technical":100.0,"bmp2":125.0,"apc":125.0,"bradley":150.0,"abrams":250.0,
	"bulldozer":250.0,"miner":150.0,"ew_vehicle":100.0,"s300":100.0,"artillery_105":100.0,"artillery_155":150.0,
	"chinook":150.0,"apache":150.0,"f18":100.0,"uas_team_medium":80.0,"uas_team_large":120.0}
const OLD_BUILDINGS := {"construction_center":1000.0,"barracks":300.0,"vehicle_factory":500.0,"artillery_factory":500.0,
	"helo_factory":500.0,"air_factory":500.0,"antiair_battery":250.0,"gold_mine":300.0,"iron_mine":300.0,"steel_mill":400.0,
	"rare_earth_mine":300.0,"chip_factory":400.0,"oil_well":250.0,"refinery":400.0,"training_complex":400.0,
	"embassy":300.0,"uav_factory":250.0,"munitions_foundry":400.0}
const AT := Vector2(300,262)
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func rules(workbook: bool) -> void:
	if workbook: check(Balance.load_workbook(),"Live workbook loads")
	else:
		Data.reset()
		Diplomacy.reset_balance()
	var f := Forces.new()
	f.theatre = true
	for product: String in OLD_PRODUCTS:
		check(Data.PRODUCTS[product].health == OLD_PRODUCTS[product]*2,"Health doubled in data: "+product)
		for red: bool in [false,true]:
			var id := f.add_enemy_product(product,AT) if red else f.add_product(product,AT)
			var unit: Dictionary = (f._enemies if red else f._units)[id]
			check(unit.hp == OLD_PRODUCTS[product]*2 and unit.max_hp == unit.hp,"Production spawns with doubled current/max health: %s red=%s workbook=%s" % [product,red,workbook])
			check(Forces.Combat.alive_members(unit) == unit.members,"Health doubling does not add members: "+product)
			unit.hp *= 0.5
			check(Forces.Combat.alive_members(unit) == ceili(float(unit.members)/2.0),"Casualties still follow health percentage: "+product)
			f._units.clear()
			f._enemies.clear()
	for side: String in ["blue","red"]:
		var p := Production.new()
		p.id_prefix = "R" if side == "red" else ""
		for kind: String in OLD_BUILDINGS:
			var id := p.add_building(kind,AT,false)
			var b: Dictionary = p.buildings[id]
			check(b.hp == OLD_BUILDINGS[kind]*2 and b.max_hp == b.hp,"Building/AA defence has doubled HP: %s %s" % [side,kind])
			check(b.build_remaining == Data.BUILDINGS[kind].seconds,"Health does not lengthen construction: "+kind)
			if side == "red":
				f.add_enemy_structure(b)
				check(f._enemies[id].max_hp == b.max_hp,"Red structure is not doubled twice")
		f._enemies.clear()
		var dip := Diplomacy.new()
		dip.side = side
		dip.initialize_trucks(f)
		check(dip.trucks(f).size() == 4,"Trade truck pool exists")
		check(dip.trucks(f).values().all(func(t): return t.hp == 50.0 and t.max_hp == 50.0),"Trade truck health doubled on "+side)
		f._neutrals.clear()
		f._enemies.clear()
	# Every launched size/role uses the doubled flight-unit fallback, not its operator's formation HP.
	for red: bool in [false,true]:
		for size: String in ["small","medium","large"]:
			for role: String in ["isr","fpv"]:
				var product := "drone_infantry" if size == "small" else "uas_team_"+size
				var operator := f.add_enemy_product(product,AT) if red else f.add_product(product,AT)
				var id := f.launch_drone(operator,role,size)
				check(id != "","UAV launches: %s %s" % [size,role])
				if id != "":
					var drone: Dictionary = (f._enemies if red else f._units)[id]
					check(drone.hp == 200.0 and drone.max_hp == 200.0,"Flying UAV health doubled: %s %s red=%s" % [size,role,red])
				f._units.clear()
				f._enemies.clear()
	var special := f.add_unit("special_forces",AT)
	check(f._units[special].max_hp == 80.0,"Special forces fallback doubled")
	f._units.clear()
	check(f.raid(true),"Armored raid starts")
	check(f._enemies.values().all(func(u): return u.max_hp == (360.0 if u.kind == "armored_car" else 200.0)),"Legacy rifle/armored raiders have doubled HP")
	if workbook:
		check(Data.WORKS.bunker.health == 1000 and Data.WORKS.minefield.health == 200,"Loaded nominal defence health doubled")
		var rows: Dictionary = Balance.Reader.read(Balance.PATH).sheets.Buildings
		check(float(rows[27].D) == 500.0,"Workbook's nominal trench health doubled")
	Data.reset()

func damage_and_repair() -> void:
	# Quarter-strength legacy shell damage used to count absolute 25-HP chunks. Keep the old damage at each fraction.
	for share: float in [1.0,0.75,0.5,0.25]:
		var f := Forces.new()
		f.theatre = true
		var gun := f.add_unit("105mm",AT)
		f._units[gun].hp = f._units[gun].max_hp*share
		f.add_garrison("TARGET",AT+Vector2(10,0),10000.0)
		check(f.fire_shell(gun,AT+Vector2(10,0),"HE"),"Legacy shell fires")
		check(is_equal_approx(10000.0-f._enemies.TARGET.hp,54.0*share),"Shell damage unchanged at health fraction %s" % share)
	# Full and half-strength volleys keep their previous projectile counts and per-hit damage.
	var f := Forces.new()
	f.theatre = true
	var id := f.add_product("infantry",AT)
	var shooter: Dictionary = f._units[id]
	f.add_garrison("TARGET",AT+Vector2(20,0),10000.0)
	for share: float in [1.0,0.5]:
		var before: Dictionary = shooter.duplicate(true)
		before.max_hp = 150.0
		before.hp = 150.0*share
		shooter.hp = 300.0*share
		f.combat_rng.seed = 321
		f._fire(before,f._enemies.TARGET,"blue",Forces.Combat.damage_per_hit(before,before.dps,Forces.FIRE_INTERVAL))
		var expected: Array = f.shots.back().rounds.duplicate(true)
		f.combat_rng.seed = 321
		f._fire(shooter,f._enemies.TARGET,"blue",Forces.Combat.damage_per_hit(shooter,shooter.dps,Forces.FIRE_INTERVAL))
		check(f.shots.back().rounds == expected,"Doubled HP preserves projectile count/damage/dice at the same strength")
	var p := Production.new()
	var b: Dictionary = p.buildings[p.add_building("barracks",AT,true)]
	b.hp = b.max_hp*0.5
	var bank := {"gold":1000.0}
	p.step(7.5,[AT],bank)
	check(b.hp == 600.0 and is_equal_approx(bank.gold,975.0),"Half-strength building repair retains its 7.5 s / 25g cost and reaches doubled max HP")

func world() -> void:
	Data.reset()
	Diplomacy.reset_balance()
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var f: Forces = game.forces
	check(f._units["R-01"].max_hp == 300.0,"Normal world starts with doubled infantry health")
	check(f._enemies.values().filter(func(u): return u.get("garrison",false)).all(func(u): return u.hp == 300.0 and u.max_hp == 300.0),"All starting garrisons doubled")
	var p = game.production_view.production
	check(p.buildings.values().filter(func(b): return b.kind == "construction_center")[0].max_hp == 2000.0,"Starting Construction Center doubled")
	f._enemies.clear()
	var id: String = p.add_building("barracks",Vector2(300,333),true)
	game.economy.gold = 1000.0
	game.production_view.select(id)
	check(game.production_view.product_buttons.infantry.tooltip_text.contains("300 HP"),"Recruitment tooltip shows actual doubled health")
	game.production_view.product_buttons.infantry.pressed.emit()
	for i in 21: game._physics_process(1.0)
	var deployed: Array = f._units.values().filter(func(u): return u.get("variant","") == "infantry" and u.id != "R-01")
	check(deployed.size() == 1 and deployed[0].hp == 300.0 and deployed[0].max_hp == 300.0,"Normal Barracks action deploys doubled HP without changing its timer")
	var b: Dictionary = p.buildings[id]
	b.hp = 300.0
	game.production_view.select(id)
	game.production_view.refresh()
	check(game.production_view.detail.text.contains("HP 300/600"),"Selected building displays current/doubled maximum health")
	check(game.production_view.repair_button.text == "Repair · 25g · 8s","Normal repair control retains half-health cost/time")
	var unit: Dictionary = f._units["R-01"]
	unit.hp = 150.0
	check(game.alive_members(unit) == 6,"World casualty count remains percentage-based")
	var state := Save.snapshot(game)
	game._physics_process(0.1)
	var expected := Save.snapshot(game)
	check(Save.restore(game,state) == "","Damaged doubled-health world restores")
	game._physics_process(0.1)
	check(Save.snapshot(game) == expected,"Mid-game save replay does not heal or double health again")
	state.version = 52
	check(Save.restore(game,state) != "","Previous development save rejected")
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	for i in 2: game._unhandled_input(key)
	check(Data.PRODUCTS.infantry.health == 300.0 and Data.BUILDINGS.barracks.health == 600.0 and Diplomacy.TRUCK_HEALTH == 50.0,"Repeated workbook reload does not multiply health again")
	check(f._units["R-01"].hp == 150.0 and f._units["R-01"].max_hp == 300.0,"F6 retains an existing unit's damage and max health")
	game.free()
	current_scene = null
	Data.reset()
	await process_frame

func run() -> void:
	rules(false)
	rules(true)
	damage_and_repair()
	await world()
	if failures == 0: print("PASS: doubled unit/building/AA/UAV/truck/garrison health, unchanged damage/members, repair, recruitment HUD, repeated workbook reload and save/load")
	quit(0 if failures == 0 else 1)
