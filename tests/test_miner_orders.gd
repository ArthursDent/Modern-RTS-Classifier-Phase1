extends "res://tests/test_production.gd"

const Save = preload("res://world/world_save.gd")
const Balance = preload("res://campaign/balance.gd")

func point_at(at: Vector2) -> void:
	game.focus = World.to_metres(at)
	game.altitude = 180.0
	game._update_camera()
	game._sync_units(0.0)

func _run() -> void:
	check(Balance.load_workbook(),"Workbook loads")
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	var f = game.forces
	f._units.clear()
	f._enemies.clear()
	var p = game.production_view.production
	p.buildings.clear()
	p.add_building("gold_mine",Vector2(300,250),true)
	var id: String = f.add_product("miner",Vector2(300,262))
	var unit: Dictionary = f._units[id]
	var mining = game.mining
	var chosen: Dictionary = mining.deposit_by_id("CEN-2")
	check(mining.nearest_deposit(Vector2(300,250),"blue").id != chosen.id,"Test chooses a deposit other than automatic nearest")
	game.set_fog(false)
	game.select_unit(id)
	point_at(chosen.position)
	await process_frame
	mouse(game.screen_position(chosen.position),MOUSE_BUTTON_RIGHT)
	check(unit.get("mining",{}).get("deposit","") == chosen.id,"Normal right click assigns exact deposit")
	check(unit.destination == chosen.position and unit.mining.state == "to_deposit","Assignment immediately dispatches miner")
	check(game.production_view.detail.text.contains(chosen.id),"Miner panel identifies assignment")
	var saved := Save.snapshot(game)
	check(Save.restore(game,saved) == "","Assigned miner saves and restores")
	unit = f._units[id]
	chosen = mining.deposit_by_id(chosen.id) # Restore replaces the deposit records.
	check(unit.mining.deposit == chosen.id,"Deposit choice survives restore")
	var old := saved.duplicate(true)
	old.version = 34
	check(Save.restore(game,old) != "","Older development save is rejected")
	var elapsed := 0.0
	while mining.delivered <= 0.0 and elapsed < 180.0:
		game._physics_process(0.25)
		elapsed += 0.25
	check(mining.delivered > 0.0,"Assigned miner loads and completes a real haul")
	game._physics_process(0.25)
	check(unit.mining.deposit == chosen.id and unit.mining.goal == chosen.position,"Next trip retains chosen deposit rather than automatic nearest")
	# Reassignment keeps a partial load and rejection preserves the previous job/order.
	unit.mining.load = 7.0
	var other: Dictionary = mining.deposit_by_id("CEN-1")
	game.select_unit(id)
	point_at(other.position)
	await process_frame
	mouse(game.screen_position(other.position),MOUSE_BUTTON_RIGHT)
	check(unit.mining.deposit == other.id and unit.mining.load == 7.0,"Right click reassigns without discarding cargo")
	var before: Dictionary = unit.mining.duplicate(true)
	var destination: Vector2 = unit.destination
	chosen.owner = ""
	point_at(chosen.position)
	await process_frame
	mouse(game.screen_position(chosen.position),MOUSE_BUTTON_RIGHT)
	check(unit.mining == before and unit.destination == destination,"Unowned deposit rejection preserves job and route")
	check(game.notice.contains("own"),"Rejected site order explains ownership")
	var iron: Dictionary = mining.deposits.filter(func(d): return d.resource == "iron")[0]
	point_at(iron.position)
	await process_frame
	mouse(game.screen_position(iron.position),MOUSE_BUTTON_RIGHT)
	check(unit.mining == before and unit.destination == destination,"Incompatible resource rejection preserves job")
	# Non-miners and clicks outside a deposit still use ordinary ground movement.
	point_at(other.position+Vector2(10,0))
	await process_frame
	mouse(game.screen_position(other.position+Vector2(10,0)),MOUSE_BUTTON_RIGHT)
	check(unit.destination != destination and unit.mining.deposit == other.id,"Ground move still works and does not erase site choice")
	var infantry: String = f.add_product("infantry",Vector2(300,260))
	game._sync_units(0.0)
	game.select_unit(infantry)
	point_at(other.position)
	await process_frame
	mouse(game.screen_position(other.position),MOUSE_BUTTON_RIGHT)
	check(f._units[infantry].destination != null and not f._units[infantry].has("mining"),"Non-miner deposit click remains a move order")
	game.free()
	if failures == 0: print("PASS: normal-world miner deposit orders, full haul, reassignment, rejection, ordinary moves and save/load")
	quit(1 if failures else 0)
