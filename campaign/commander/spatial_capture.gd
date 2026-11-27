extends RefCounted

# Public terrain plus faction-specific detection of hypothetical ordinary subjects.
# No opposing unit positions are consulted. Cells describe their centres, not all
# points within them; separate masks preserve the woods/airborne distinction.
const World = preload("res://shared/world.gd")
const Field = preload("res://campaign/battlefield.gd")
const VERSION := "spatial-v1"
const COLUMNS := 32
const TERRAIN := ["Outside","Open","Road","Woods","River","Mountain","Town","Hills"]

static func pack(values: Array) -> Array:
	var runs := []
	for value in values:
		if not runs.is_empty() and runs[-1][0] == value:
			runs[-1][1] += 1
		else:
			runs.append([value,1])
	return runs

static func capture(forces, knowledge, now: float, tick: int) -> Dictionary:
	var bounds: Rect2 = World.BOUNDS if forces.theatre else Field.BOUNDS
	var rows := clampi(ceili(COLUMNS*bounds.size.y/bounds.size.x),1,64)
	var terrain := []
	var infantry := []
	var vehicles := []
	var hills := []
	var observers: Array = knowledge.observers(forces)
	for y in rows:
		for x in COLUMNS:
			var point := bounds.position+Vector2((x+0.5)/COLUMNS,(y+0.5)/rows)*bounds.size
			var kind: String = forces._terrain(point)
			terrain.append(maxi(0,TERRAIN.find(kind)))
			hills.append(int(World.on_hill(point) if forces.theatre else kind == "Hills"))
			var foot := false
			var vehicle := false
			for observer: Dictionary in observers:
				if not foot: foot = forces._can_see(observer,{"id":"spatial-probe-foot","kind":"rifle","position":point})
				if not vehicle: vehicle = forces._can_see(observer,{"id":"spatial-probe-vehicle","kind":"technical","position":point})
				if foot and vehicle: break
			infantry.append(int(foot))
			vehicles.append(int(vehicle))
	return {"version":VERSION,"time":now,"tick":tick,"side":knowledge.side,
		"bounds":[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y],"columns":COLUMNS,"rows":rows,
		"encoding":"row-major-rle-value-count","terrain_types":TERRAIN,
		"terrain":pack(terrain),"hills":pack(hills),"infantry_visible":pack(infantry),"vehicle_visible":pack(vehicles)}
