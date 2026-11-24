extends SceneTree

# OilNetwork.discover reads the revealers once per call. It must mark exactly the reservoirs the former
# per-reservoir loop marked, including revealers right on the sight edge, and the world's oil view must
# still discover a reservoir a unit walks onto.
const World = preload("res://shared/world.gd")
const Oil = preload("res://campaign/oil_network.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

# The implementation before the change, kept here as the reference.
static func reference(reservoirs: Array, revealers: Dictionary) -> void:
	for reservoir: Dictionary in reservoirs:
		if reservoir.known: continue
		for revealer: Dictionary in revealers.values():
			if World.to_metres(reservoir.position).distance_to(revealer.at) <= float(revealer.sight):
				reservoir.known = true
				break

func known(network) -> Array:
	return network.reservoirs.map(func(r): return r.known)

func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var mismatches := 0
	var discoveries := 0
	for trial in 200:
		var got = Oil.new(trial)
		var want = Oil.new(trial)
		# Some reservoirs already known, so the skip path is exercised.
		for i in got.reservoirs.size():
			if rng.randf() < 0.2:
				got.reservoirs[i].known = true
				want.reservoirs[i].known = true
		var revealers := {}
		for i in rng.randi_range(0,40):
			var target: Vector2 = World.to_metres(got.reservoirs[rng.randi_range(0,got.reservoirs.size()-1)].position)
			var sight := rng.randf_range(20.0,600.0)
			var at := target+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.0,sight*2.0)
			# Every fourth revealer sits exactly on its sight edge.
			if i%4 == 0: sight = at.distance_to(target)
			revealers["r%d" % i] = {"at":at,"sight":sight}
		got.discover(revealers)
		reference(want.reservoirs,revealers)
		if known(got) != known(want): mismatches += 1
		discoveries += known(want).count(true)
	check(mismatches == 0,"discover matches the former loop in all 200 trials (%d differed)" % mismatches)
	check(discoveries > 200,"the trials discovered reservoirs (%d)" % discoveries)

	# Integer sight, as revealers() passes from data, and no revealers at all.
	var network = Oil.new(7)
	network.discover({})
	check(not known(network).has(true),"no revealers discover nothing")
	var site: Dictionary = network.reservoirs[0]
	network.discover({"edge":{"at":World.to_metres(site.position)+Vector2(30,0),"sight":30}})
	check(site.known,"an integer sight exactly reaching the reservoir discovers it")
	check(known(network).count(true) == 1,"only that reservoir is discovered")

	# Normal entry point: a unit standing on an unknown reservoir reveals it through the view sync.
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var oil = game.production_view.production.oil
	var hidden: Array = oil.reservoirs.filter(func(r): return not r.known)
	check(not hidden.is_empty(),"the theatre starts with undiscovered reservoirs")
	if not hidden.is_empty():
		var target: Dictionary = hidden[0]
		game.forces.add_product("infantry",target.position)
		game.oil_view.sync()
		check(target.known,"a unit on %s discovers it through oil_view.sync" % target.id)
		check(game.oil_view.markers[target.id].visible,"its marker shows once discovered")
	print("PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(1 if failures else 0)
