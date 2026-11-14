extends RefCounted

# Production buildings and the units they make. Transcribed from the user's
# design sheets (2026-11-13). Values here are the single place to tune them.
# "inputs" lists every resource the sheet names; only gold is charged for now.
# "sheet" keeps the unmodelled columns (range/observation/armor are in the sheet's
# units, ~4 per map unit) so later rebalancing starts from the source numbers.
const BUILDINGS := {
	"barracks": {"name":"Barracks", "cost":200.0, "seconds":30.0, "health":300.0, "size":Vector3(26,9,16),
		"color":Color("#7b8a63"), "inputs":["Gold","Personnel"],
		"products":["infantry","engineer","drone_infantry"]},
	"vehicle_factory": {"name":"Vehicle Factory", "cost":500.0, "seconds":60.0, "health":500.0, "size":Vector3(32,10,20),
		"color":Color("#8a7d5f"), "inputs":["Gold","Personnel","Steel"],
		"products":["technical","anti_armor"]},
	"mining_facility": {"name":"Mining Facility", "cost":350.0, "seconds":30.0, "health":1000.0, "size":Vector3(28,12,22),
		"color":Color("#7a6a58"), "inputs":["Gold"],
		# Mining Unit 1 on the sheet is the Miner Vehicle.
		"products":["miner"]},
	"construction_center": {"name":"Construction Center", "cost":500.0, "seconds":60.0, "health":1000.0, "size":Vector3(30,11,22),
		"color":Color("#8a7a4a"), "inputs":["Gold"],
		"products":["bulldozer"]},
	"uav_factory": {"name":"UAV Factory", "cost":250.0, "seconds":30.0, "health":250.0, "size":Vector3(20,7,14),
		"color":Color("#5f7f8a"), "inputs":["Gold","Rare Earth","Advanced Munitions"],
		# The sheet lists FPV and a short-range drone here but gives no stats yet.
		"products":["fpv_drone","short_range_drone"]},
}

# "sim" maps a product onto simulation kinds: kind, optional flags.
# members are the sheet's formation size; health the sheet's formation health.
const PRODUCTS := {
	"technical": {"name":"Technical", "cost":100.0, "seconds":30.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical"}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Machine gun","damage":"Non-armor-piercing","attack":5,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":600,"observation":800,"targets":"Infantry, unarmored","armor_pen":0}},
	"anti_armor": {"name":"Anti-Armor Technical", "cost":150.0, "seconds":40.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical","anti_armor":true}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Machine gun","damage":"Armor-piercing","attack":25,"rate":"1 per second","shots_per_second":1.0,"armor":"light armor","range":800,"observation":800,"targets":"Armored vehicles","armor_pen":50}},
	"infantry": {"name":"Infantry", "cost":50.0, "seconds":20.0, "building":"barracks", "requires":[],
		"sim":{"kind":"rifle"}, "members":12, "health":150.0, "personnel":24,
		"sheet":{"weapon":"Rifle","damage":"Non-armor-piercing","attack":4,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":400,"observation":600,"targets":"Infantry, unarmored","armor_pen":0}},
	"drone_infantry": {"name":"Drone Infantry", "cost":75.0, "seconds":40.0, "building":"barracks", "requires":["uav_factory"],
		"sim":{"kind":"rifle","drone":true}, "members":4, "health":80.0, "personnel":12,
		"sheet":{"weapon":"FPV drone","damage":"Armor-piercing","attack":25,"rate":"1 in air at a time","shots_per_second":1.0,"armor":"unarmored","range":1200,"observation":1500,"targets":"All types","armor_pen":50}},
	"engineer": {"name":"Engineer Infantry", "cost":50.0, "seconds":20.0, "building":"barracks", "requires":[],
		"sim":{"kind":"rifle","engineer":true}, "members":6, "health":100.0, "personnel":24,
		"sheet":{"weapon":"Rifle","damage":"Non-armor-piercing","attack":3,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":400,"observation":600,"targets":"Infantry, unarmored","armor_pen":0}},
	# Awaiting stats from the design sheet: listed in the UAV Factory menu but not orderable.
	# Unarmed heavy-armor support vehicles. The sheet's "required building" is the Vehicle Factory,
	# so each is made at its own facility but needs an operational Vehicle Factory. Sheet movement
	# (150/150/10), armor class and the miner's 5g/s mining rate are recorded, not yet modelled.
	"bulldozer": {"name":"Construction Bulldozer", "cost":150.0, "seconds":30.0, "building":"construction_center", "requires":["vehicle_factory"],
		"sim":{"kind":"technical","builder":true}, "members":1, "health":250.0, "personnel":4,
		"sheet":{"weapon":"None","damage":"None","attack":0,"rate":"none","shots_per_second":0.0,"armor":"heavy armor","range":0,"observation":600,"targets":"None (builds)","armor_pen":0,"movement":[150,150,10]}},
	"miner": {"name":"Miner Vehicle", "cost":75.0, "seconds":30.0, "building":"mining_facility", "requires":["vehicle_factory"],
		"sim":{"kind":"technical","miner":true}, "members":1, "health":150.0, "personnel":4,
		"sheet":{"weapon":"None","damage":"None","attack":0,"rate":"none","shots_per_second":0.0,"armor":"heavy armor","range":0,"observation":600,"targets":"None (mines)","armor_pen":0,"movement":[150,150,10],"mining":"5g per second"}},
	"fpv_drone": {"name":"FPV drone", "pending":true, "building":"uav_factory", "requires":[]},
	"short_range_drone": {"name":"Short-range drone", "pending":true, "building":"uav_factory", "requires":[]},
}

const MAX_QUEUE := 5
# Sheet range/observation figures are ~4x map units (infantry 400 -> 100).
const SHEET_UNITS_PER_MAP_UNIT := 4.0
