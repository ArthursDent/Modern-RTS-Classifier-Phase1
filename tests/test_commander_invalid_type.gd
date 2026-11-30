extends SceneTree

const Orders = preload("res://campaign/commander/orders.gd")

func _initialize() -> void:
	var orders := Orders.new()
	for invalid: Variant in [null, 3, {}, []]:
		var result: Dictionary = orders.execute({"type":invalid},{},null,0.0)
		if result.status != "rejected" or result.reason == "":
			printerr("FAIL: malformed order type was not rejected: ",invalid)
			quit(1)
			return
	if not orders.orders.is_empty() or not orders.assigned.is_empty():
		printerr("FAIL: malformed orders changed active assignments")
		quit(1)
		return
	print("PASS: malformed order types reject through normal execution without changing assignments")
	quit()
