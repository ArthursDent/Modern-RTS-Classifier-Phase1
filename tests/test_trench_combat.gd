extends SceneTree

const Field = preload("res://campaign/battlefield.gd")
const World = preload("res://shared/world.gd")
const Models = preload("res://world/defensive_models.gd")
var failures := 0
var game

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func module_of(cell: Vector2i) -> String:
	var model: Node3D = game.production_view.work_nodes[cell].root.get_child(0)
	return model.scene_file_path.get_file().trim_prefix("trench_").trim_suffix("_5m.glb")

# World directions the module's port markers end up facing.
func ports_of(cell: Vector2i) -> Array:
	var node: Node3D = game.production_view.work_nodes[cell].root
	var found := []
	for marker: Node3D in node.find_children("*Port*","",true,false):
		var offset := marker.global_position-node.global_position
		found.append(Vector2i(roundi(offset.x/2.5),roundi(offset.z/2.5)))
	found.sort()
	return found

func shown(id: String, roster: Dictionary) -> Array:
	return roster[id].members.filter(func(m: Node3D) -> bool: return m.visible)

func _run() -> void:
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	var view = game.production_view
	f._enemies.clear()
	game.set_fog(false)
	f.field.structures.clear()
	f.field.structure_positions.clear()
	f.work_sites.clear()

	# Every connection pattern gets the module whose open sides match its neighbours.
	var base := Field.fine_key(Vector2(330,380))
	var sides := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
	var names := {0:"single",1:"end",2:"straight",3:"t_junction",4:"cross"}
	for ports in 16:
		f.field.structures.clear()
		f.field.structures[base] = "trench"
		var wanted := []
		for side in 4:
			if ports & (1 << side):
				f.field.structures[base+sides[side]] = "trench"
				wanted.append(sides[side])
		wanted.sort()
		view._sync_works()
		var expected: String = names[wanted.size()]
		if wanted.size() == 2 and wanted[0]+wanted[1] != Vector2i.ZERO: expected = "corner"
		check(module_of(base) == expected,"Ports %d use the %s module (got %s)" % [ports,expected,module_of(base)])
		check(ports_of(base) == wanted,"Ports %d open toward the neighbours (got %s)" % [ports,ports_of(base)])

	# A six-piece line: openings, levelled floor, soldiers down inside at normal size.
	f.field.structures.clear()
	var line: Array[Vector2i] = []
	for i in 12: line.append(base+Vector2i(i,0))
	for cell in line: f.field.structures[cell] = "trench"
	view._sync_works()
	check(view.openings.pieces.size() == 12,"Each trench piece opens the ground")
	check(module_of(line[0]) == "end" and module_of(line[-1]) == "end" and module_of(line[5]) == "straight","A line has sandbag ends and straight middle")

	var squad: Dictionary = f._units.values().filter(func(u): return u.kind == "rifle")[0]
	for unit: Dictionary in f._units.values():
		if unit != squad: unit.position = Vector2(100,100)
		unit.destination = null
	squad.position = Field.key_center(line[2])
	f.add_garrison("E-TRENCH",Field.key_center(line[9]),300.0)
	var enemy: Dictionary = f._enemies["E-TRENCH"]
	f._update_cover()
	f._update_observations()
	game.focus = World.to_metres(Field.key_center(line[5]))
	game.altitude = 60.0
	game._update_camera()
	game._sync_units(0.0)
	var blue := shown(squad.id,game.unit_nodes)
	var red := shown(enemy.id,game.enemy_nodes)
	check(blue.size() >= 6 and red.size() >= 6,"Both companies stand in the trench (%d, %d)" % [blue.size(),red.size()])
	var floor_y: float = view.work_nodes[line[2]].root.position.y-1.2
	check(blue.all(func(m: Node3D) -> bool: return m.scale == Vector3.ONE and absf(m.global_position.y-floor_y-0.02) < 0.7),"Soldiers are normal size, down in the channel")
	var overlap := blue.any(func(a: Node3D) -> bool: return red.any(func(b: Node3D) -> bool: return a.global_position.distance_to(b.global_position) < 0.5))
	check(not overlap,"Friend and foe do not share a place")

	# Combat between the two companies inside the network.
	check(f.cover_of(squad) == "Trench" and f.cover_of(enemy) == "Trench","Both sides get Trench cover")
	var blue_hp: float = squad.hp
	var red_hp: float = enemy.hp
	for i in 200:
		f.step(0.1)
		if squad.hp < blue_hp and enemy.hp < red_hp: break
	check(squad.hp < blue_hp and enemy.hp < red_hp,"Trench infantry fire on each other (%s/%s, %s/%s)" % [squad.hp,blue_hp,enemy.hp,red_hp])
	game._sync_units(0.1)

	# Infantry can walk into trench pieces, including toward the enemy.
	f._enemies.clear()
	squad.hp = squad.max_hp
	var goal: Vector2 = Field.key_center(line[10])
	check(f.submit_move(squad.id,goal),"A company can be ordered along the trench")
	for i in 600:
		f.step(0.1)
		if squad.destination == null: break
	check(squad.position.distance_to(goal) < 0.5 and f.cover_of(squad) == "Trench","It arrives inside and takes cover")
	squad.destination = squad.position+Vector2(0,8) # A march that leaves the trench.
	squad.route = PackedVector2Array([squad.destination])
	game._sync_units(0.0)
	check(not view.trench_slots.has(squad.id) and shown(squad.id,game.unit_nodes)[0].scale == Vector3.ONE*game.UNIT_VISUAL_SCALE,"A moving company is drawn on the field again")

	f.field.structures.clear()
	view._sync_works()
	check(view.openings.pieces.is_empty() and not game.terrain.material.shader_override_enabled,"Removing the trench closes the ground")
	game.free()
	if failures == 0: print("PASS: connected trench modules open the ground; infantry of both sides stand and fight inside")
	quit(1 if failures else 0)
