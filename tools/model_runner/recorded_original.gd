extends "res://tools/strategy_maps/original.gd"

# Same scripted adapter, plus a recording of every row (the adapter alone keeps only execution counts).
var model_recorder = null

func _record(key: String, row: Dictionary) -> void:
	super(key,row)
	if model_recorder != null: model_recorder.write(key,row)
