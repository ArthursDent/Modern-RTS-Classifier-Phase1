extends SceneTree

# Armored enemy raiders: medium armor, tougher, and only anti-armor and explosive weapons
# hurt them properly. Rifles are half effective (target types) and armor blocks half again.
const Forces = preload("res://campaign/forces.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("_run")

# Damage one volley of `product` does to a stationary armored raider, as hit points lost.
func volley_damage(product: String) -> float:
	var f := Forces.new()
	f.theatre = true
	var tank := _tank(f)
	var id := f.add_product(product,tank.position+Vector2(-20,0))
	f._units[id].reload = 0.0
	var before: float = tank.hp
	f.step(0.8)
	return before-f._enemies[tank.id].hp

func _tank(f: Forces) -> Dictionary:
	check(f.raid(true) and f._enemies.has("E-03"),"An armored raid adds an armored raider")
	var tank: Dictionary = f._enemies["E-03"]
	tank.destination = null
	tank.route = PackedVector2Array()
	tank.position = Vector2(300,262)
	f._update_observations()
	return tank

func _run() -> void:
	var f := Forces.new()
	f.theatre = true
	check(f.raid() and not f._enemies.has("E-03"),"A normal raid has no armored raider")
	var a := Forces.new()
	a.theatre = true
	var tank := _tank(a)
	check(tank.kind == "armored_car" and tank.armor == 0.5 and tank.max_hp > 100.0 and Forces.target_class(tank) == "armored","The raider is a tough armored vehicle: class %s" % Forces.target_class(tank))
	check(a.raid_status == "Armored raid inbound","Status says armored raid")
	var rifle := volley_damage("infantry")
	var anti := volley_damage("anti_armor")
	check(rifle > 0.0 and anti > rifle*2.0,"Anti-armor hurts the armored raider far more than rifles: %.1f vs %.1f" % [anti,rifle])
	# The vehicle hits harder than a rifle squad, and its gun penetrates armor.
	var g := Forces.new()
	g.theatre = true
	var gt := _tank(g)
	var victim := g.add_product("technical",gt.position+Vector2(-7,0)) # Within a quarter of its range: full accuracy.
	var before: float = g._units[victim].hp
	g.step(0.85)
	var lost: float = before-g._units[victim].hp if g._units.has(victim) else before
	check(lost > 0.0,"The armored raider shoots back: %.1f" % lost)
	if failures == 0:
		print("PASS: armored raiders, armor and target types")
	quit(1 if failures > 0 else 0)
