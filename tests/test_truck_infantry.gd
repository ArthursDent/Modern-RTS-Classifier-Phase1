extends SceneTree

# Infantry ride in Cargo Trucks (user, 2026-11-28), through the world's own right-click boarding and unload.

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	world.map_options = {"site":"blue_north","template":"fronts"}
	root.add_child(world)
	await process_frame
	var forces = world.forces
	var squads: Array = forces._units.values().filter(func(u): return u.get("variant","") == "infantry")
	check(squads.size() >= 2,"The fronts start has infantry")
	var squad: Dictionary = squads[0]
	var truck_id: String = forces.add_product("cargo_truck",squad.position+Vector2(4,0))
	var truck: Dictionary = forces._units[truck_id]

	truck["freight"] = {"steel":1}
	check(forces.boarding_error(squad.id,truck_id) == "The truck is carrying goods","No boarding a truck with goods aboard")
	truck.erase("freight")

	check(forces.submit_board(squad.id,truck_id) == "" and not forces._units.has(squad.id),"A squad boards the truck")
	check(forces.transport_load(truck) > 0 and truck.get("haul",true) == false,"It rides aboard and the truck leaves automatic hauling")
	check(forces.order_freight_pickup(truck_id,"nowhere",[]) == "Unload the infantry first","No freight order with infantry aboard")

	world.select_unit(truck_id)
	world.production_view.refresh()
	check(world.production_view.unload_button.visible and not world.production_view.unload_button.disabled,"The truck's panel offers Unload")
	var start: Vector2 = truck.position
	check(forces.submit_move(truck_id,start+Vector2(-30,0)),"The loaded truck drives")
	for i in 120: world._physics_process(0.1)
	check(truck.position.distance_to(start) > 5.0,"It moved with the squad aboard")
	forces.submit_stop(truck_id)
	world.unload_selected()
	check(forces._units.has(squad.id) and forces._units[squad.id].position.distance_to(truck.position) < 25.0,"The squad gets off beside the truck")

	print("truck infantry: %d failures" % failures)
	quit(1 if failures else 0)
