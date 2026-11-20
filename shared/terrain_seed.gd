extends RefCounted

# Seeded woods and hills for headless commander matches (user, 2026-11-19). Mountains, rivers and the road stay as
# drawn. Woods and hills change only speed, cover and sight (never what is passable), so every route still exists.
#
# Fairness: features are generated on the blue half of the central district and mirrored across the perpendicular
# bisector of the two homes, so each side faces the same woods and hills (the fixed mountains, rivers and road are
# not symmetric and are unchanged). Keep-out discs (homes, deposits, sites, reservoirs) stay clear, so every
# scripted placement lands where it would on the default map. A layout that fails its checks is redrawn with the
# next attempt of the same seed, so a seed always gives the same map.
#
# Woods and hills are global (Battlefield.GROVES, Landforms.HILLS): reset() restores the drawn map. Match calls
# apply() or reset() for every match, so a seeded map never leaks into the next match or the playable world.

const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const Sector = preload("res://shared/sector.gd")

const WOODS_PER_HALF := Vector2i(4,6) # Woods (chains of overlapping groves) on each half.
const GROVES_PER_WOOD := Vector2i(2,4)
const GROVE_STEP := 42.0 # Distance between neighbouring groves in a wood (radius 38: they overlap).
const HILLS_PER_HALF := 2
const HILL_RADIUS := Vector2(45.0,75.0)
const HILL_VERTICES := 9
const EDGE := 20.0 # Feature centres stay this far inside the district.
const ATTEMPTS := 50

static func reset() -> void:
	Field.GROVES = Field.DEFAULT_GROVES.duplicate()
	Landforms.set_hills(Landforms.DEFAULT_HILLS.duplicate(true))

# Reflect `point` across the perpendicular bisector of a and b (maps a onto b exactly).
static func mirror(point: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var normal := a.direction_to(b)
	var mid := (a+b)*0.5
	return point-2.0*(point-mid).dot(normal)*normal

# Replace woods and hills with a seeded mirrored layout. `keep_out` is [[point, radius], ...]. Returns the layout
# {"seed","attempt","groves","hills"}, or {} (and the default map) when no attempt passes.
static func apply(seed: int, home_a: Vector2, home_b: Vector2, keep_out: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	for attempt in ATTEMPTS:
		rng.seed = hash([seed,attempt])
		var layout := _draw(rng,home_a,home_b,keep_out)
		if layout.is_empty():
			continue
		Field.GROVES = layout.groves
		Landforms.set_hills(layout.hills)
		if _valid(keep_out):
			layout["seed"] = seed
			layout["attempt"] = attempt
			return layout
	reset()
	return {}

static func _draw(rng: RandomNumberGenerator, a: Vector2, b: Vector2, keep_out: Array) -> Dictionary:
	var normal := a.direction_to(b)
	var mid := (a+b)*0.5
	# On a's half, clear of the mirror line, and the mirror image must be usable too (deposits are not symmetric).
	var on_a_half := func(p: Vector2, radius: float) -> bool:
		return (p-mid).dot(normal) < -20.0 and _clear(mirror(p,a,b),keep_out,radius)
	var groves: Array = []
	for w in rng.randi_range(WOODS_PER_HALF.x,WOODS_PER_HALF.y):
		var at: Variant = _random_point(rng,on_a_half,keep_out,Field.WOODS_RADIUS)
		if at == null:
			return {}
		var wood: Array = [at]
		var heading := rng.randf()*TAU
		for g in rng.randi_range(GROVES_PER_WOOD.x,GROVES_PER_WOOD.y)-1:
			heading += rng.randf_range(-0.8,0.8)
			var next: Vector2 = wood[-1]+Vector2.from_angle(heading)*GROVE_STEP
			if not _usable(next,on_a_half,keep_out,Field.WOODS_RADIUS):
				break
			wood.append(next)
		groves.append_array(wood)
	var hills: Array = []
	for h in HILLS_PER_HALF:
		var radius := rng.randf_range(HILL_RADIUS.x,HILL_RADIUS.y)
		var at: Variant = _random_point(rng,on_a_half,keep_out,radius)
		if at == null:
			return {}
		var shape: Array = []
		for k in HILL_VERTICES:
			shape.append(at+Vector2.from_angle(TAU*k/HILL_VERTICES)*radius*rng.randf_range(0.8,1.15))
		if hills.any(func(other): return _centre(other).distance_to(at) < radius*2.2):
			return {}
		hills.append(shape)
	# Mirror both halves. The mirrored hill's vertices are reversed to keep the winding.
	for grove: Vector2 in groves.duplicate():
		groves.append(mirror(grove,a,b))
	for shape: Array in hills.duplicate():
		var copy: Array = shape.map(func(p): return mirror(p,a,b))
		copy.reverse()
		hills.append(copy)
	return {"groves":groves,"hills":hills}

static func _centre(shape: Array) -> Vector2:
	var c := Vector2.ZERO
	for p: Vector2 in shape:
		c += p
	return c/shape.size()

static func _random_point(rng: RandomNumberGenerator, on_half: Callable, keep_out: Array, radius: float) -> Variant:
	for i in 200:
		var p := Vector2(rng.randf_range(EDGE,Sector.WORLD_SIZE.x-EDGE),rng.randf_range(EDGE,Sector.WORLD_SIZE.y-EDGE))
		if _usable(p,on_half,keep_out,radius):
			return p
	return null

# Inside the district, on the generating half, outside mountains and rivers, and clear of every keep-out disc.
static func _usable(p: Vector2, on_half: Callable, keep_out: Array, radius: float) -> bool:
	return _clear(p,keep_out,radius) and on_half.call(p,radius)

static func _clear(p: Vector2, keep_out: Array, radius: float) -> bool:
	if p.x < EDGE or p.y < EDGE or p.x > Sector.WORLD_SIZE.x-EDGE or p.y > Sector.WORLD_SIZE.y-EDGE:
		return false
	if Landforms.kind_at(p) != "":
		return false
	for entry: Array in keep_out:
		if p.distance_to(entry[0]) < float(entry[1])+radius:
			return false
	return true

# Every keep-out centre still reads as open ground (not woods or hills), and the mirrored features stayed in bounds.
static func _valid(keep_out: Array) -> bool:
	for grove: Vector2 in Field.GROVES:
		if not Rect2(Vector2.ZERO,Sector.WORLD_SIZE).has_point(grove):
			return false
	for entry: Array in keep_out:
		if Field.terrain_at(entry[0]) in ["Woods","Hills"]:
			return false
	return true
