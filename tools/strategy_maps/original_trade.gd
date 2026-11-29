extends "res://campaign/diplomacy.gd"

func entry() -> Vector2:
	return Vector2(959.999,ROAD_ENTRY.y) if side == "red" else ROAD_ENTRY
