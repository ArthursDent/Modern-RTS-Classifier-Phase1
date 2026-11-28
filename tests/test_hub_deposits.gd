extends SceneTree

# The old base deposit set round each rear hub (playtest 2026-11-28 #3), through the normal world.

const Map = preload("res://shared/two_site_map.gd")
const Save = preload("res://world/world_save.gd")

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	game.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var oil = game.production_view.production.oil
	for side: String in ["blue","red"]:
		var hub: String = side+"_hub"
		var counts := {"gold":0,"iron":0,"rare_earth":0}
		for deposit: Dictionary in game.mining.deposits:
			if deposit.get("home_site_id","") == hub: counts[deposit.resource] += 1
		check(counts == {"gold":3,"iron":1,"rare_earth":2},"%s has the old set: %s" % [hub,counts])
		var wells: Array = oil.reservoirs.filter(func(r): return r.get("home_site_id","") == hub and not r.known)
		check(wells.size() >= 5,"%s has five undiscovered wells (%d)" % [hub,wells.size()])
		for node: Dictionary in Map.hub_edit().resources.filter(func(r): return r.side == side):
			var at := Map.point(node.position_m)
			check(Map.BOUNDS.has_point(at) and Map.terrain_at(at) == "Open","%s is on open ground on the map" % node.id)
			if node.kind != "rare_earth": continue
			var approach := Map.point(node.open_approach_m)
			var path: PackedVector2Array = game.forces.field.route(Map.hub_anchor(side),approach,"technical")
			check(Map.terrain_at(approach) == "Open" and not path.is_empty() and path[path.size()-1].distance_to(approach) < 10.0,
				"%s's entrance can be driven to from the hub" % node.id)
			var extent: Array = node.proposed_mountain_extent_m
			check(Map.terrain_at(Map.point([(extent[0]+extent[2])*0.5,node.position_m[1]])) == "Mountain","%s sits at a rock outcrop" % node.id)
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "" and not game.mining.deposit_by_id("red_hub:REE-2").is_empty() and not game.mining.deposit_by_id("blue_hub:GOLD-1").is_empty(),
		"The deposits come back after a load")
	print("hub deposits: %d failures" % failures)
	game.free()
	quit(1 if failures else 0)
