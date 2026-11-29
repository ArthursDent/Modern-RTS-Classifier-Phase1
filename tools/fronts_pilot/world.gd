extends "res://world/world.gd"

const PilotCommander = preload("res://tools/fronts_pilot/commander.gd")

func start_fronts_commander(personality: String, blue := "") -> void:
	commander = PilotCommander.new({"world":self,"fronts_name":personality,"blue_name":blue})
