extends RefCounted

# A decision provider backed by an AI model through the local commander helper
# (tools/commander_helper/helper.py; planning/enemy-commander.md, slice 3). Each
# decision posts red's observation, the legal orders, the context and the results
# of its previous orders to the helper and returns the model's orders. The match
# validates and executes them like any other provider's, and replay uses the
# recorded orders, never the model.
#
# Headless matches wait for the reply (a blocking request). If the helper cannot be
# reached or the model fails, the decision has no orders and the annotation says why.

const Recorder = preload("res://campaign/commander/recorder.gd")
const ID := "external-commander"
const VERSION := "0.1"
const TIMEOUT_MS := 240000

# Optional style briefs; "free" leaves the strategy to the model.
const BRIEFS := {
	"free": "",
	"rush": "Play an infantry rush: early infantry waves to gain an advantage, with a few extra Miners to keep the gold coming. Skip trade and heavy units.",
	"turtle": "Play a turtle: build bunkers and walls at the named sites, garrison the bunkers, grow the economy, trade for Steel and build heavy armor and artillery before a late push.",
	"balanced": "Play a balanced game: some defences and trade, a mixed force, and mid-game pushes.",
}

var host := "127.0.0.1"
var port := 8765
var match_id := "match"
var personality := "free"
var helper := {} # the helper's /info: backend, model, version, effort
var errors := 0
var spent := 0.0
var _results: Array = [] # [order, execution] pairs from the last decision

func _init(settings: Dictionary = {}) -> void:
	host = settings.get("host",host)
	port = int(settings.get("port",port))
	personality = settings.get("personality",personality)
	helper = request("GET","/info")

func describe() -> Dictionary:
	return {"id":ID,"version":VERSION,"personality":{"name":personality,"brief":BRIEFS.get(personality,personality)},
		"helper":{"backend":helper.get("backend",""),"model":helper.get("model",""),"version":helper.get("version",""),
			"effort":helper.get("effort",""),"error":helper.get("error","")}}

func decide(observation: Dictionary, actions: Dictionary, context: Dictionary) -> Dictionary:
	var reply := request("POST","/decide",{"match_id":match_id,"personality":BRIEFS.get(personality,personality),
		"observation":Recorder.plain(observation),"actions":Recorder.plain(actions),"context":Recorder.plain(context),"results":_results})
	_results = []
	if reply.has("error"):
		errors += 1
		return {"orders":[],"annotation":"helper error: %s" % reply.error,"meta":{"error":reply.error}}
	var orders: Array = reply.get("orders",[]).filter(func(o): return o is Dictionary)
	var usage: Dictionary = reply.get("usage",{})
	spent += float(usage.get("cost",0.0))
	return {"orders":orders,"annotation":reply.get("annotation",""),
		"meta":{"notes":reply.get("notes",""),"backend":reply.get("backend",""),"model":reply.get("model",""),
			"usage":usage,"seconds":reply.get("seconds",0.0)}}

# The match reports what happened to the orders it was given (accepted or rejected
# with a reason); the model sees this at its next decision.
func report(orders: Array, executions: Array) -> void:
	_results = []
	for i in mini(orders.size(),executions.size()):
		_results.append([Recorder.plain(orders[i]),{"status":executions[i].status,"reason":executions[i].reason}])

# A blocking JSON request to the helper. Returns the reply, or {"error": text}.
func request(method: String, path: String, body: Variant = null) -> Dictionary:
	var client := HTTPClient.new()
	if client.connect_to_host(host,port) != OK:
		return {"error":"cannot connect to the commander helper at %s:%d" % [host,port]}
	var deadline := Time.get_ticks_msec()+TIMEOUT_MS
	while client.get_status() in [HTTPClient.STATUS_CONNECTING,HTTPClient.STATUS_RESOLVING]:
		client.poll()
		OS.delay_msec(2)
		if Time.get_ticks_msec() > deadline:
			return {"error":"helper connection timed out"}
	if client.get_status() != HTTPClient.STATUS_CONNECTED:
		return {"error":"commander helper not running at %s:%d (py tools/commander_helper/helper.py)" % [host,port]}
	var text := "" if body == null else JSON.stringify(body)
	var verb := HTTPClient.METHOD_GET if method == "GET" else HTTPClient.METHOD_POST
	if client.request(verb,path,["Content-Type: application/json"],text) != OK:
		return {"error":"helper request failed"}
	while client.get_status() == HTTPClient.STATUS_REQUESTING:
		client.poll()
		OS.delay_msec(2)
		if Time.get_ticks_msec() > deadline:
			return {"error":"helper timed out"}
	if not client.has_response():
		return {"error":"helper gave no response"}
	var bytes := PackedByteArray()
	while client.get_status() == HTTPClient.STATUS_BODY:
		client.poll()
		var chunk := client.read_response_body_chunk()
		if chunk.is_empty():
			OS.delay_msec(2)
		else:
			bytes.append_array(chunk)
		if Time.get_ticks_msec() > deadline:
			return {"error":"helper reply timed out"}
	client.close()
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	return parsed if parsed is Dictionary else {"error":"helper reply was not JSON"}
