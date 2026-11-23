extends RefCounted

# Mountain roads are cut into the slope (user, 2026-11-22): under each finished 5 m road piece the Terrain3D heights
# are levelled across the road to the height of the piece's centre (the road still climbs along its length), with a
# soft shoulder either side. Original heights are remembered so a piece can be removed (new game, load) and the
# slope restored; overlapping pieces keep the stronger cut at each vertex.
const HALF := 2.5 # Half a piece, metres.
const SHOULDER := 2.5

var terrain: Terrain3D
var original := {} # vertex Vector2i -> original height
var strength := {} # vertex Vector2i -> shoulder fraction used (0 = fully levelled)
var pieces := {} # fine key -> centre in metres

func _init(target: Terrain3D) -> void:
	terrain = target

func _spacing() -> float:
	return terrain.vertex_spacing

func _base(vertex: Vector2i) -> float:
	if not original.has(vertex):
		original[vertex] = terrain.data.get_height(Vector3(vertex.x*_spacing(),0,vertex.y*_spacing()))
	return original[vertex]

# Bilinear height of the uncut terrain at a point (metres).
func original_at(point: Vector2) -> float:
	var s := _spacing()
	var base := Vector2i(floori(point.x/s),floori(point.y/s))
	var f := Vector2(point.x/s-base.x,point.y/s-base.y)
	var h00 := _base(base)
	var h10 := _base(base+Vector2i(1,0))
	var h01 := _base(base+Vector2i(0,1))
	var h11 := _base(base+Vector2i(1,1))
	return lerpf(lerpf(h00,h10,f.x),lerpf(h01,h11,f.x),f.y)

func _vertices_near(centre: Vector2, reach: float) -> Array[Vector2i]:
	var s := _spacing()
	var found: Array[Vector2i] = []
	for ix in range(floori((centre.x-reach)/s),ceili((centre.x+reach)/s)+1):
		for iz in range(floori((centre.y-reach)/s),ceili((centre.y+reach)/s)+1):
			found.append(Vector2i(ix,iz))
	return found

func has_piece(key: Vector2i) -> bool:
	return pieces.has(key)

func cut(key: Vector2i, centre: Vector2) -> void:
	pieces[key] = centre
	_apply(centre)

func _apply(centre: Vector2) -> void:
	var s := _spacing()
	for ring in _vertices_near(centre,HALF+SHOULDER+s):
		var tight := maxf(absf(ring.x*s-centre.x),absf(ring.y*s-centre.y))-HALF
		if tight >= SHOULDER: continue
		_base(ring) # Remember the slope before touching it.
	var level := original_at(centre)
	var dirty := false
	for vertex in _vertices_near(centre,HALF+SHOULDER):
		var d := maxf(absf(vertex.x*s-centre.x),absf(vertex.y*s-centre.y))-HALF
		if d >= SHOULDER: continue
		var t := clampf(d/SHOULDER,0.0,1.0)
		if strength.has(vertex) and strength[vertex] < t: continue # A neighbouring piece cuts harder here.
		strength[vertex] = t
		terrain.data.set_height(Vector3(vertex.x*s,0,vertex.y*s),lerpf(level,original[vertex],smoothstep(0.0,1.0,t)))
		dirty = true
	if dirty: terrain.data.update_maps(0,true,false)

func remove(key: Vector2i) -> void:
	if not pieces.has(key): return
	var centre: Vector2 = pieces[key]
	pieces.erase(key)
	var s := _spacing()
	for vertex in _vertices_near(centre,HALF+SHOULDER):
		if original.has(vertex):
			terrain.data.set_height(Vector3(vertex.x*s,0,vertex.y*s),original[vertex])
			strength.erase(vertex)
	for other: Vector2i in pieces:
		if pieces[other].distance_to(centre) < 2.0*(HALF+SHOULDER)+s:
			_apply(pieces[other])
	terrain.data.update_maps(0,true,false)

# Puts every vertex back (the terrain resource outlives the world that edited it).
func restore_all() -> void:
	var s := _spacing()
	for vertex: Vector2i in original:
		terrain.data.set_height(Vector3(vertex.x*s,0,vertex.y*s),original[vertex])
	if not original.is_empty(): terrain.data.update_maps(0,true,false)
	original.clear()
	strength.clear()
	pieces.clear()
