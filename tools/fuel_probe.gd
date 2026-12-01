extends "res://tools/fronts_match.gd"

# Observe the unchanged runner; no provider replacement or policy calls.
func _sample(t: float, owners: Dictionary) -> Dictionary:
	var row := super(t,owners)
	var extra := {}
	for side: String in ["red","blue"]:
		var c = game.commander
		var seen: Dictionary = c.observation() if side == "red" else c.blue_observation()
		var book = c.orders if side == "red" else c.blue_orders
		var diplomacy = c.red_diplomacy if side == "red" else c.blue_diplomacy
		var roster: Dictionary = game.forces._enemies if side == "red" else game.forces._units
		var hubs := []
		for u: Dictionary in roster.values():
			if u.get("structure",false): hubs.append({"id":u.id,"kind":u.kind,"hp":u.hp,"max_hp":u.max_hp})
		extra[side] = {"seen":seen,"orders":book.orders,"trade":diplomacy.export_state(),"structures":hubs}
	var path: String = _args().out+".samples.jsonl"
	var file := FileAccess.open(path,FileAccess.WRITE if t == 0.0 else FileAccess.READ_WRITE)
	file.seek_end()
	file.store_line(JSON.stringify({"t":t,"sides":extra,"mining":game.mining.export_state()}))
	file.close()
	return row
