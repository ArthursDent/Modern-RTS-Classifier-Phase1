extends SceneTree

const Forces := preload("res://campaign/forces.gd")
const POSITION := Vector2(858, 239)
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	var open_hp := compare_cover("Open")
	var dug_hp := compare_cover("Dug in")
	var bunker_hp := compare_cover("Bunker")
	check(open_hp < Forces.SQUAD_HP, "raid rifles damage exposed infantry")
	check(is_equal_approx(Forces.SQUAD_HP-dug_hp, (Forces.SQUAD_HP-open_hp)*0.5), "digging halves incoming damage")
	check(is_equal_approx(Forces.SQUAD_HP-bunker_hp, (Forces.SQUAD_HP-open_hp)*0.25), "bunker reduces damage by three quarters")
	check_wall()
	check_mines()
	var forces := Forces.new()
	var car := forces.add_unit("armored_car", POSITION)
	check(car.begins_with("AC-"), "imported armored car obtains stable ID")
	check(forces.raid() and not forces.raid(), "only one concurrent raid")
	forces.step(20)
	check(not forces.raiding and forces.raid_status == "Raid repelled", "armored car repels raid")
	check(forces.snapshot_for("blue")[0].hp == Forces.SQUAD_HP, "raid rifles cannot penetrate armored car")
	if failures == 0:
		print("PASS: digging, bunker cover, wall reroute, hostile mines, armored car and raid outcomes")
	quit(1 if failures else 0)

func compare_cover(cover: String) -> float:
	var forces := Forces.new()
	var id := forces.add_unit("rifle", POSITION)
	if cover == "Dug in":
		check(forces.dig_in(id), "stationary rifle can dig")
		forces.step(4)
	elif cover == "Bunker":
		check(forces.construct("bunker", POSITION), "place bunker around infantry")
	check(forces.snapshot_for("blue")[0].cover == cover, "active cover " + cover)
	forces.raid()
	forces.step(1)
	var hp: float = forces.snapshot_for("blue")[0].hp
	forces.submit_move(id, POSITION - Vector2(50,0))
	check(forces.snapshot_for("blue")[0].cover == "Open", "movement relinquishes cover")
	return hp

func check_wall() -> void:
	var forces := Forces.new()
	var id := forces.add_unit("technical", Vector2(410, 410))
	var goal := Vector2(550, 410)
	var wall := Vector2(470, 410)
	forces.submit_move(id, goal)
	check(forces.construct("wall", wall), "place wall across existing order")
	check(not forces.submit_move(id, wall), "reject order inside wall")
	for tick in 300:
		forces.step(1.0 / 60)
		var pos: Vector2 = forces.snapshot_for("blue")[0].position
		if forces.field.fine_key(pos) == forces.field.fine_key(wall):
			check(false, "unit entered blocked cell")
			break
	check(forces.snapshot_for("blue")[0].position == goal, "rerouted unit reaches original destination: %s" % [forces.snapshot_for("blue")[0]])

func check_mines() -> void:
	var forces := Forces.new()
	var mine := Vector2(890, 250)
	forces.add_unit("large_drone", Vector2(850, 225))
	check(forces.construct("minefield", mine), "mine field placed on inbound approach")
	forces.raid()
	forces.step(1)
	check(not forces.field.structures.has(forces.field.cell_at(mine)), "crossed minefield consumed")
	check(forces.contacts()[0].hp == Forces.SQUAD_HP-75.0, "first raider took one unchanged 75-damage mine hit")
	forces.step(40)
	check(not forces.raiding and forces.raid_status == "Outpost breached", "uncontested road leads to breach")
