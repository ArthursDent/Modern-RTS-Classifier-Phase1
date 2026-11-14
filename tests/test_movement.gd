extends SceneTree

const Model := preload("res://simulation/model.gd")
const Sector := preload("res://shared/sector.gd")
const TICK := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	test_arrival_and_invalid_orders()
	test_redirect()
	test_second_unit_and_snapshot_isolation()
	if failures == 0:
		print("PASS: movement, invalid orders, redirection and faction snapshots")
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)


func advance(model: Model, ticks: int) -> void:
	for tick in range(ticks):
		model.step(TICK)


func unit(model: Model, id: String) -> Dictionary:
	for state in model.snapshot_for(Sector.PLAYER):
		if state.id == id:
			return state
	return {}


func test_arrival_and_invalid_orders() -> void:
	var model := Model.new()
	check(model.submit_move("A", Sector.POINT_P), "A accepts a valid order")
	advance(model, 1)
	check(not model.submit_move("C", Vector2.ZERO), "unknown unit rejected")
	for target in [Vector2(-1, 320), Sector.WORLD_SIZE, Vector2(NAN, 0), Vector2(0, INF)]:
		check(not model.submit_move("A", target), "invalid target rejected: " + str(target))
	advance(model, 239)
	check(unit(model, "A").position == Sector.POINT_P, "A arrives at P in 240 ticks")
	check(unit(model, "A").destination == null, "arrival clears the order")
	advance(model, 60)
	check(unit(model, "A").position == Sector.POINT_P, "A holds at P")
	check(unit(model, "B").position == Sector.START_B, "B remains at spawn")


func test_redirect() -> void:
	var model := Model.new()
	model.submit_move("A", Sector.POINT_P)
	advance(model, 60)
	var start: Vector2 = unit(model, "A").position
	check(start == Vector2(280, 160), "A travels 120 units in one second")
	model.submit_move("A", Sector.START_A)
	model.submit_move("A", Sector.POINT_Q)
	advance(model, 1)
	var expected := start.move_toward(Sector.POINT_Q, Sector.SPEED * TICK)
	check(unit(model, "A").position.is_equal_approx(expected), "last valid order takes effect on next tick")
	advance(model, 135)
	check(unit(model, "A").position == Sector.POINT_Q, "redirect arrives without overshoot")
	check(unit(model, "A").destination == null, "redirect settles")
	check(unit(model, "B").position == Sector.START_B, "redirect does not disturb B")


func test_second_unit_and_snapshot_isolation() -> void:
	var model := Model.new()
	check(model.snapshot_for("red").is_empty(), "other faction cannot see blue units")
	var copy := model.snapshot_for(Sector.PLAYER)
	copy[0].position = Vector2.ZERO
	copy.clear()
	check(unit(model, "A").position == Sector.START_A, "view cannot mutate simulation")
	check(model.submit_move("B", Sector.POINT_P), "B accepts independent orders")
	advance(model, 261)
	check(unit(model, "B").position == Sector.POINT_P, "B moves to its own destination")
	check(unit(model, "A").position == Sector.START_A, "A stays at spawn")
