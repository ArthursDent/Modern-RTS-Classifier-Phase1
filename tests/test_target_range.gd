extends SceneTree

const ComparisonForces = preload("res://tools/theatre_physics_forces.gd")
const Save = preload("res://world/world_save.gd")
const Field = preload("res://campaign/battlefield.gd")
var failures := 0
var game

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func chosen(f, shooter: Dictionary, pool: Dictionary, reach: float, expected: String, label: String) -> void:
	f.legacy_target_search = true
	var before: String = f._nearest(shooter,pool,reach).get("id","")
	f.legacy_target_search = false
	var after: String = f._nearest(shooter,pool,reach).get("id","")
	check(before==after and after==expected,label+": exact target and legacy parity")

func queries(f, red: bool) -> void:
	f._units.clear()
	f._enemies.clear()
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	f.field.structures.clear()
	var shooter_id: String = f.add_enemy_product("infantry",Vector2(350,60)) if red else f.add_product("infantry",Vector2(350,60))
	var a: String = f.add_product("infantry",Vector2(370,60)) if red else f.add_enemy_product("infantry",Vector2(370,60))
	var b: String = f.add_product("infantry",Vector2(330,60)) if red else f.add_enemy_product("infantry",Vector2(330,60))
	var own: Dictionary = f._enemies if red else f._units
	var other: Dictionary = f._units if red else f._enemies
	var shooter: Dictionary = own[shooter_id]
	var pool := {a:other[a],b:other[b]}
	chosen(f,shooter,pool,20,a,"Exact range boundary / first tie, red=%s" % red)
	chosen(f,shooter,{b:other[b],a:other[a]},20,b,"Reversed insertion tie")
	chosen(f,shooter,pool,19.999,"","Both just outside range")
	other[a].position = Vector2(370.001,60)
	chosen(f,shooter,pool,20,b,"Fractionally outside range")
	other[a].position = Vector2(365,60)
	chosen(f,shooter,pool,20,a,"Closer eligible enemy")
	var drone: Dictionary = other[a].duplicate(true)
	drone.kind = "large_drone"
	chosen(f,shooter,{a:drone,b:other[b]},20,b,"Ineligible drone does not mask valid target")
	other[a].position = Vector2(370,60)
	other[a].special_forces = true
	shooter.sight = 2.0
	chosen(f,shooter,pool,20,b,"Unseen special forces rejected")
	shooter.sight = 100.0
	shooter.watch_direction = Vector2.RIGHT
	chosen(f,shooter,pool,20,a,"Visible special forces still eligible")
	other[a].special_forces = false
	for priority: String in ["","nearest","weakest","armor","infantry","buildings","artillery"]:
		shooter.priority = priority
		f.legacy_target_search = true
		var expected: String = f._nearest(shooter,pool,20).get("id","")
		chosen(f,shooter,pool,20,expected,"Priority preserved: "+priority)
	shooter.erase("priority")
	game.production_view.production.add_building("barracks",Vector2(360,60),true)
	f.set_world_buildings(game.production_view.production.buildings)
	chosen(f,shooter,pool,20,b,"Building occludes tied nearer-side target")
	game.production_view.production.buildings.clear()
	f.set_world_buildings({})
	f.field.structures[Field.fine_key(Vector2(360,60))] = "wall"
	# Cross the piece interior; y=60 lies exactly on a float-rounded 5 m edge.
	var wall_y := Field.key_center(Field.fine_key(Vector2(360,60))).y
	shooter.position.y = wall_y
	other[a].position.y = wall_y
	other[b].position.y = wall_y
	check(not f.field.clear_segment(shooter.position,other[a].position),"Wall fixture crosses piece interior")
	chosen(f,shooter,pool,20,b,"Wall keeps exact engagement rejection")
	f.field.structures.clear()
	# Normal world combat on both sides, replayed from the same in-memory save.
	f.combat_rng.seed = 123456
	var initial := Save.snapshot(game)
	var reference := {}
	for legacy: bool in [true,false]:
		check(Save.restore(game,initial)=="","Combat fixture restores")
		f.legacy_target_search = legacy
		for i in 120:
			game._physics_process(1.0/60.0)
			game._process(1.0/60.0)
		var state := {"save":Save.snapshot(game),"visible":f._visible.duplicate(true),"shots":f.shots.duplicate(true)}
		check(f.combat_rng.state != initial.combat_rng,"Fixture exercised actual combat dice")
		if reference.is_empty(): reference = state
		else: check(state==reference,"Full combat/save/visible/shot state matches legacy, red=%s" % red)
	f.legacy_target_search = false

func run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.forces = ComparisonForces.new()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	for red: bool in [false,true]: queries(game.forces,red)
	game.free()
	current_scene = null
	await process_frame
	if failures==0: print("PASS: exact target range, ties, priorities, special forces, blockers and both-faction normal-world combat/save parity")
	quit(0 if failures==0 else 1)
