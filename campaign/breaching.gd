extends RefCounted
# Breaching Vehicle (user, 2026-11-26): bridges a river (20 s) or a 5 m trench piece (10 s) and clears a lane through
# a minefield (5 s a piece). It drives to the near side, then works while it stands there. Bridges are open to
# everyone and can be demolished like other works. Costs nothing beyond the vehicle.
const Field = preload("res://campaign/battlefield.gd")
const Landforms = preload("res://shared/landforms.gd")
const SECONDS := {"river":20.0,"trench":10.0,"mine":5.0}
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const LONGEST := 20 # Pieces: small gaps only, 100 m (user, 2026-11-26). Wider water needs a map crossing.
const AT_STAND := 1.0 # Map units from the working position that still count as being there.

static func _dominant(delta: Vector2) -> Vector2i:
	if absf(delta.x) >= absf(delta.y): return Vector2i(1 if delta.x >= 0.0 else -1,0)
	return Vector2i(0,1 if delta.y >= 0.0 else -1)

# True when any part of the piece is river. The bridge must cover these too: a partly wet end piece left
# unbridged is a strip of water that stops vehicles at the bank.
static func _wet(cell: Vector2i) -> bool:
	var at := Field.key_center(cell)
	return [Vector2.ZERO,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)].any(
		func(corner: Vector2) -> bool: return Landforms.kind_at(at+corner*Field.FINE*0.49) == "River")

static func _free_stand(forces, cell: Vector2i) -> bool:
	var at := Field.key_center(cell)
	return not forces.field.structures.has(cell) and not _wet(cell) and Field.passable(at,"technical")

# What the vehicle would do for a click at `point`: {"type","cells","stand","heading"}, {"error"}, or {} when there
# is nothing there to breach (so the click stays an ordinary move). `turn` (R while the order is armed) forces the
# river span east-west (RIGHT) or north-south (DOWN); otherwise the shorter one is taken.
static func plan(forces, unit: Dictionary, point: Vector2, turn := Vector2i.ZERO) -> Dictionary:
	var cell := Field.fine_key(point)
	var piece: String = forces.field.structures.get(cell,"")
	if piece == "trench" and Field.bridge_cells.has(cell): return {}
	if piece in ["trench","minefield"]:
		var toward := _dominant(point-unit.position)
		if piece == "minefield": # Start at the near edge of the field, on the way to the clicked piece.
			while forces.field.structures.get(cell-toward,"") == "minefield": cell -= toward
		# Straight ahead if there is room to stand, else from whichever other side is nearest.
		var headings: Array = SIDES.duplicate()
		headings.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return Field.key_center(cell-a).distance_to(unit.position) < Field.key_center(cell-b).distance_to(unit.position))
		headings.erase(toward)
		headings.push_front(toward)
		for heading: Vector2i in headings:
			if _free_stand(forces,cell-heading):
				return {"type":"mine" if piece == "minefield" else "trench","cells":[cell],"stand":Field.key_center(cell-heading),"heading":heading}
		return {"error":"No room beside it to work from"}
	if Landforms.kind_at(point) != "River" or Field.bridge_cells.has(cell): return {}
	var best := {}
	for axis: Vector2i in ([Vector2i.RIGHT,Vector2i.DOWN] if turn == Vector2i.ZERO else [turn]):
		var first := cell
		var last := cell
		var length := 1
		while length <= LONGEST and _wet(first-axis):
			first -= axis
			length += 1
		while length <= LONGEST and _wet(last+axis):
			last += axis
			length += 1
		if length > LONGEST or (not best.is_empty() and length >= best.cells.size()): continue
		var near_first := Field.key_center(first).distance_to(unit.position) <= Field.key_center(last).distance_to(unit.position)
		var start: Vector2i = first if near_first else last
		var heading: Vector2i = axis if near_first else -axis
		if not _free_stand(forces,start-heading) or not _free_stand(forces,start+heading*length): continue
		var cells: Array = []
		for i in length: cells.append(start+heading*i)
		best = {"type":"river","cells":cells,"stand":Field.key_center(start-heading),"heading":heading}
	return best if not best.is_empty() else {"error":"Too wide to bridge: the span reaches 100 m"}

static func order(forces, id: String, point: Vector2, turn := Vector2i.ZERO, faction := "") -> String:
	var roster: Dictionary = forces.controlled_units() if faction == "" else (forces._enemies if faction == "red" else forces._units)
	var unit: Dictionary = roster.get(id,{})
	if not unit.get("breacher",false): return "Select a Breaching Vehicle"
	var task := plan(forces,unit,point,turn)
	if task.is_empty(): return "Nothing to breach there"
	if task.has("error"): return task.error
	var moved: bool = forces.submit_move(id,task.stand) if forces.controlled_units().has(id) else forces._assign_route(unit,task.stand)
	if not moved: return "No route to a working position"
	task["remaining"] = SECONDS[task.type]
	unit["breach_task"] = task
	return ""

static func step(forces, unit: Dictionary, delta: float) -> void:
	if not unit.has("breach_task"): return
	var task: Dictionary = unit.breach_task
	if unit.destination != null:
		if unit.destination.distance_to(task.stand) > AT_STAND: unit.erase("breach_task") # Sent elsewhere.
		return
	if unit.position.distance_to(task.stand) > AT_STAND:
		unit.erase("breach_task") # Stopped short.
		return
	var cell: Vector2i = task.cells[0]
	var wanted: String = {"mine":"minefield","trench":"trench"}.get(task.type,"")
	if wanted != "" and forces.field.structures.get(cell,"") != wanted:
		unit.erase("breach_task") # Something else removed it.
		return
	task.remaining = maxf(0.0,task.remaining-delta)
	if task.remaining > 0.000001: return
	unit.erase("breach_task")
	if task.type == "mine":
		forces.field.remove_structure(cell)
		# Carry the lane on while the next piece ahead is mined.
		var next: Vector2i = cell+task.heading
		if forces.field.structures.get(next,"") == "minefield" and forces._assign_route(unit,Field.key_center(cell)):
			unit["breach_task"] = {"type":"mine","cells":[next],"stand":Field.key_center(cell),"heading":task.heading,"remaining":SECONDS.mine}
		return
	var span: int = Field.new_bridge_id()
	for piece: Vector2i in task.cells:
		Field.bridge_cells[piece] = span
	forces.replan_vehicles()
