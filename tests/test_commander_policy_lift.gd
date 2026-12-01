extends "res://tests/helicopter_opening.gd"

func _initialize() -> void:
	map = "fronts"
	tier = "hard"
	simulation_step = 0.05 # Same normal-world step as the matched Fronts runner.
	super()
