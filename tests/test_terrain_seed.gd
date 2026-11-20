extends SceneTree

# Seeded woods and hills for headless commander matches (shared/terrain_seed.gd): deterministic, mirrored between
# the homes, clear of every scripted placement, reset for the next match, and recorded in the manifest.
const Match = preload("res://campaign/commander/match.gd")
const Scripted = preload("res://campaign/commander/scripted_commander.gd")
const TerrainSeed = preload("res://shared/terrain_seed.gd")
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const World = preload("res://shared/world.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("_run")

func make(terrain_seed: int, seconds := 60.0):
	return Match.new({"scenario":"economy","seed":121,"record":false,"time_limit":seconds,"condition":"accelerated",
		"fixed_interval":true,"win":"construction_center","provider":Scripted.new({"name":"aggressive"}),
		"blue_provider":Scripted.new({"name":"balanced"}),"schedule":true,"terrain_seed":terrain_seed})

func has_point(points: Array, p: Vector2) -> bool:
	return points.any(func(q): return q.distance_to(p) < 0.01)

func _run() -> void:
	var drawn_groves: Array = Field.DEFAULT_GROVES.duplicate()
	var layouts := []
	for seed: int in [101,102,103,121,132]:
		var m = make(seed)
		check(not m.terrain.is_empty(),"seed %d: a valid layout" % seed)
		var groves: Array = Field.GROVES
		check(groves != drawn_groves,"seed %d: woods differ from the drawn map" % seed)
		check(groves.size() >= 8 and groves.size() <= 48 and Landforms.HILLS.size() == 4,"seed %d: %d groves, %d hills" % [seed,groves.size(),Landforms.HILLS.size()])
		# Mirrored: every grove's reflection is a grove; every hill centre's reflection is a hill centre.
		check(groves.all(func(g): return has_point(groves,TerrainSeed.mirror(g,m.BASE,m.RED_HOME))),"seed %d: woods are mirrored" % seed)
		var centres: Array = Landforms.HILLS.map(func(h): return TerrainSeed._centre(h))
		check(centres.all(func(c): return centres.any(func(o): return o.distance_to(TerrainSeed.mirror(c,m.BASE,m.RED_HOME)) < 0.01)),"seed %d: hills are mirrored" % seed)
		# Scripted placements are on open ground: both homes, every deposit, the expansion sites.
		for point: Vector2 in [m.BASE,m.RED_HOME,m.CC_POSITIONS.blue,m.CC_POSITIONS.red]:
			check(World.terrain_at(point) not in ["Woods","Hills"],"seed %d: home %s open (%s)" % [seed,point,World.terrain_at(point)])
		for deposit: Dictionary in m.mining.deposits:
			check(World.terrain_at(deposit.position) not in ["Woods","Hills"],"seed %d: deposit %s open" % [seed,deposit.id])
		for site: Dictionary in m.expansions:
			check(World.terrain_at(site.position) not in ["Woods","Hills"],"seed %d: expansion %s open" % [seed,site.id])
		# Both sides start identically, and both homes reach each other.
		var blue_units: Array = m._red_units("blue").values().filter(func(u): return u.kind != "delivery_truck").map(func(u): return u.get("variant","")); blue_units.sort()
		var red_units: Array = m._red_units("red").values().filter(func(u): return u.kind != "delivery_truck").map(func(u): return u.get("variant","")); red_units.sort()
		check(blue_units == red_units,"seed %d: identical starting units" % seed)
		check(not World.route(m.BASE,m.RED_HOME,"technical",m.forces.field).is_empty() and not World.route(m.RED_HOME,m.BASE,"technical",m.forces.field).is_empty(),"seed %d: homes connected" % seed)
		layouts.append(groves.duplicate())
	check(layouts[0] != layouts[1],"different seeds, different woods")
	# Deterministic: the same seed gives the same layout.
	var again = make(101)
	check(Field.GROVES == layouts[0],"seed 101 again: same woods")
	check(again.manifest({}).terrain.seed == 101 and again.manifest({}).terrain.groves.size() == layouts[0].size(),"manifest records the layout")
	# A match without a terrain seed restores the drawn map.
	var plain = make(-1)
	check(Field.GROVES == drawn_groves and Landforms.HILLS == Landforms.DEFAULT_HILLS,"no seed: the drawn woods and hills")
	check(plain.manifest({}).terrain.seed == -1,"manifest: drawn map")
	# A seeded match plays through the scheduled events.
	var played = make(132,420.0)
	while played.result == "":
		played._step()
	check(played.time() > 300.0,"seeded match runs past the expansion opening (%s at %d s)" % [played.result,played.time()])
	TerrainSeed.reset()
	if failures == 0:
		print("PASS: seeded mirrored woods and hills, placements on open ground, deterministic, reset without a seed, recorded, playable")
	quit(1 if failures else 0)
