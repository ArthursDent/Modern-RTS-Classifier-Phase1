extends RefCounted

# Replays a recorded match's red decisions from its inputs.jsonl, by decision
# index, without consulting any commander. Blue's logged orders are served by tick.

const ID := "replay"
const VERSION := "0.1"

var red := {} # decision index -> {"tick", "orders"}
var blue := {} # tick -> [orders]
var source := ""

func _init(inputs: Array, from := "") -> void:
	source = from
	for row: Dictionary in inputs:
		if row.side == "red":
			red[int(row.decision)] = {"tick":int(row.tick),"orders":row.orders}
		else:
			blue[int(row.tick)] = row.orders

func describe() -> Dictionary:
	return {"id":ID,"version":VERSION,"source":source}

func decide(_observation: Dictionary, _actions: Dictionary, context: Dictionary) -> Dictionary:
	var entry: Dictionary = red.get(int(context.decision),{})
	if entry.is_empty():
		return {"orders":[],"annotation":"","missing":true}
	return {"orders":entry.orders.duplicate(true),"annotation":"","recorded_tick":entry.tick}

func blue_orders(tick: int) -> Array:
	return blue.get(tick,[])
