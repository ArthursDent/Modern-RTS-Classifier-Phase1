extends RefCounted

# Production buildings and the units they make. Transcribed from the user's
# design sheets (2026-11-13). These DEFAULT_ values are the fallback: the game
# overlays the balance workbook (campaign/balance.gd, balance/RTS Buildout.xlsx)
# onto the live BUILDINGS / PRODUCTS / WORKS below at startup and on F6.
# "inputs" lists every resource the sheet names; Diplomacy applies supported
# imported-material costs when a product is queued.
# "sheet" keeps the unmodelled columns (range/observation/armor are in the sheet's
# units, ~4 per map unit) so later rebalancing starts from the source numbers.
const DEFAULT_BUILDINGS := {
	"artillery_factory": {"name":"Artillery Facility", "cost":500.0, "seconds":60.0, "health":500.0, "size":Vector3(32,10,20),
		"color":Color("#8a7d5f"), "inputs":["Gold","Personnel","Steel"], "products":["artillery_105","artillery_155"]},
	"munitions_foundry": {"name":"Advanced Munitions Foundry", "cost":400.0, "seconds":60.0, "health":400.0, "size":Vector3(26,12,20),
		"color":Color("#786750"), "inputs":["Gold"], "products":[], "requires":["steel_mill","chip_factory","refinery"]},
	"barracks": {"name":"Barracks", "cost":200.0, "seconds":30.0, "health":300.0, "size":Vector3(26,9,16),
		"color":Color("#7b8a63"), "inputs":["Gold","Personnel"],
		"products":["infantry","engineer","drone_infantry"]},
	"vehicle_factory": {"name":"Vehicle Factory", "cost":500.0, "seconds":60.0, "health":500.0, "size":Vector3(32,10,20),
		"color":Color("#8a7d5f"), "inputs":["Gold","Personnel","Steel"],
		"products":["technical","anti_armor","engineer_technical","bmp2","bradley","abrams","ew_vehicle","s300"]},
	"antiair_battery": {"name":"Anti-Air Battery", "cost":150.0, "seconds":40.0, "health":250.0, "size":Vector3(22,8,22),
		"color":Color("#657165"), "inputs":["Gold","Advanced Munitions"], "products":[]},
	# The ore mine and Miner Vehicle factory (2026-11-13 design; it replaced the Mining Facility): Miners
	# deliver gold here from a deposit, and it pays a slow baseline by itself. A Bulldozer places it
	# anywhere. Cost 250g (user, 2026-11-13); build time, health and size are placeholders until the workbook has a row.
	"gold_mine": {"name":"Gold Mine", "cost":250.0, "seconds":60.0, "health":300.0, "size":Vector3(20,8,16),
		"color":Color("#74705f"), "inputs":["Gold"], "products":["miner"], "includes":"miner"},
	# Resource chain (economy design, 2026-11-14): an Iron Mine is built on an iron deposit, which it
	# claims, and includes one Miner. Miners haul Iron Ore to a Steel Mill, which refines it into Steel
	# for the shared stockpile. Costs, times and health are the agreed first-pass values.
	"iron_mine": {"name":"Iron Mine", "cost":250.0, "seconds":45.0, "health":300.0, "size":Vector3(20,8,16),
		"color":Color("#6d6a68"), "inputs":["Gold"], "products":["miner"], "includes":"miner", "deposit":"iron"},
	"steel_mill": {"name":"Steel Mill", "cost":250.0, "seconds":45.0, "health":400.0, "size":Vector3(26,12,20),
		"color":Color("#5f6872"), "inputs":["Gold"], "products":[], "requires":["iron_mine"]},
	# Rare Earth -> Semiconductor Chips (user, 2026-11-15; values mirror Iron -> Steel): the mine goes on a
	# mountain Rare Earth deposit ("mountain": it may stand on mountain terrain) and paves its own cell as a
	# road pad; the Chip Factory refines the Rare Earth its Miners haul in.
	"rare_earth_mine": {"name":"Rare Earth Mine", "cost":250.0, "seconds":45.0, "health":300.0, "size":Vector3(20,8,16),
		"color":Color("#6f6478"), "inputs":["Gold"], "products":["miner"], "includes":"miner", "deposit":"rare_earth", "mountain":true},
	"chip_factory": {"name":"Chip Factory", "cost":250.0, "seconds":45.0, "health":400.0, "size":Vector3(26,10,20),
		"color":Color("#5d6f6a"), "inputs":["Gold"], "products":[], "requires":["rare_earth_mine"]},
	# Fuel (user, 2026-11-15): Oil Wells go on any open ground ("anywhere": no outpost radius, no deposit)
	# and require a discovered reservoir plus built pipeline to a Refinery.
	"oil_well": {"name":"Oil Well", "cost":250.0, "seconds":30.0, "health":250.0, "size":Vector3(14,12,14),
		"color":Color("#4d4a44"), "inputs":["Gold"], "products":[], "anywhere":true},
	"refinery": {"name":"Oil Refinery", "cost":250.0, "seconds":45.0, "health":400.0, "size":Vector3(26,12,20),
		"color":Color("#6b6152"), "inputs":["Gold"], "products":[], "requires":["oil_well"]},
	"embassy": {"name":"Embassy", "cost":250.0, "seconds":30.0, "health":300.0, "size":Vector3(20,8,16),
		"color":Color("#827b67"), "inputs":["Gold"], "products":[], "requires":["gold_mine"]},
	"construction_center": {"name":"Construction Center", "cost":500.0, "seconds":60.0, "health":1000.0, "size":Vector3(30,21,30),
		"color":Color("#8a7a4a"), "inputs":["Gold"],
		"products":["bulldozer"]},
	"uav_factory": {"name":"UAV Factory", "cost":250.0, "seconds":30.0, "health":250.0, "size":Vector3(20,7,14),
		"color":Color("#5f7f8a"), "inputs":["Gold","Rare Earth","Advanced Munitions"],
		"products":["uas_team_medium","uas_team_large"]},
}

# Products that consume no imported materials even when their building lists some
# (user, 2026-11-14: technicals, the Bulldozer and the Miner Vehicle need no Steel).
const NO_MATERIALS := ["technical","anti_armor","engineer_technical","bulldozer","miner"]

# "sim" maps a product onto simulation kinds: kind, optional flags.
# members are the sheet's formation size; health the sheet's formation health.
const DEFAULT_PRODUCTS := {
	"s300": {"name":"Anti-Air Vehicle (S300)", "cost":100.0, "seconds":30.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical","anti_air":true}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Surface-to-air missile","damage":"Non-armor-piercing","attack":500,"shots_per_second":0.25,"rate":"0.25 per second",
			"armor":"unarmored","range":800,"observation":800,"targets":"UAVs","armor_pen":0,"movement":[200,180,10],"firing":"Fire while moving"}},
	"technical": {"name":"Technical", "cost":100.0, "seconds":30.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical"}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Machine gun","damage":"Non-armor-piercing","attack":5,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":600,"observation":500,"targets":"Infantry, unarmored","armor_pen":0,"accuracy":60,"suppression":1}},
	"anti_armor": {"name":"Anti-Armor Technical", "cost":150.0, "seconds":40.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical","anti_armor":true}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Machine gun","damage":"Armor-piercing","attack":25,"rate":"1 per second","shots_per_second":1.0,"armor":"light armor","range":800,"observation":500,"targets":"Armored vehicles","armor_pen":50,"accuracy":60,"suppression":2}},
	# Engineer Technical Vehicle sheet (2026-11-13): builds engineer works. Cut-off cells:
	# movement units ("200 units p..."), firing condition ("Fire while...") and the
	# "Builds Eng..." column, read as engineer works.
	"engineer_technical": {"name":"Engineer Technical", "cost":100.0, "seconds":30.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical","engineer":true}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"Machine gun","damage":"Non-armor-piercing","attack":4,"rate":"1 per second","shots_per_second":1.0,"armor":"unarmored","range":600,"observation":500,"targets":"Infantry, unarmored","armor_pen":0,"accuracy":60,"suppression":1,"movement":[200,180,10],"firing":"Fire while moving","builds":"Engineer works"}},
	# Armored vehicles and artillery (sheets of 2026-11-13). Cut-off cells: movement units
	# ("180 units ..."), the BMP-2 target list ("Armored V..."), artillery firing condition
	# ("Must position"/"Must esta...") and area of effect. Target types are recorded, not enforced.
	"bmp2": {"name":"BMP-2", "cost":200.0, "seconds":40.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"armored_car"}, "members":4, "health":125.0, "personnel":12,
		"sheet":{"weapon":"Machine cannon","damage":"Armor-piercing","attack":20,"rate":"1 per second","shots_per_second":1.0,"armor":"light armor","range":800,"observation":800,"targets":"Armored vehicles","armor_pen":50,"accuracy":60,"suppression":2,"movement":[180,180,10],"firing":"Fire while moving"}},
	"bradley": {"name":"Bradley Fighting Vehicle", "cost":225.0, "seconds":40.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"armored_car"}, "members":4, "health":150.0, "personnel":12,
		"sheet":{"weapon":"Rocket","damage":"Armor-piercing","attack":25,"rate":"1 per second","shots_per_second":1.0,"armor":"medium armor","range":800,"observation":800,"targets":"Infantry, armored","armor_pen":50,"accuracy":60,"suppression":2,"movement":[180,180,10],"firing":"Fire while moving"}},
	"abrams": {"name":"Abrams Tank", "cost":350.0, "seconds":40.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"armored_car"}, "members":4, "health":250.0, "personnel":12,
		"sheet":{"weapon":"Rocket + machine gun","damage":"Armor-piercing","attack":50,"rate":"1 per second","shots_per_second":1.0,"armor":"heavy armor","range":1000,"observation":1000,"targets":"Infantry, armored","armor_pen":50,"accuracy":60,"suppression":3,"movement":[180,140,10],"firing":"Fire while moving",
			"secondary":{"attack":25,"shots_per_second":1.0,"targets":"Infantry","range":600}}},
	"artillery_105": {"name":"105 mm Artillery", "cost":100.0, "seconds":30.0, "building":"artillery_factory", "requires":[],
		"sim":{"kind":"105mm","artillery":true,"blast_m":25.0}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"105 mm cannon","damage":"Non-armor-piercing","attack":50,"rate":"0.15 per second","shots_per_second":0.15,"armor":"unarmored","range":800,"observation":500,"targets":"Infantry, soft","armor_pen":0,"movement":[100,100,10],"firing":"Must be stationary","second_weapon":"Smoke (terrain), range 800"}},
	"artillery_155": {"name":"155 mm Artillery", "cost":150.0, "seconds":45.0, "building":"artillery_factory", "requires":[],
		"sim":{"kind":"M777","artillery":true,"blast_m":35.0}, "members":4, "health":150.0, "personnel":12,
		"sheet":{"weapon":"155 mm cannon","damage":"Explosive","attack":75,"rate":"0.2 per second","shots_per_second":0.2,"armor":"unarmored","range":1000,"observation":500,"targets":"Infantry, soft","armor_pen":20,"movement":[100,100,10],"firing":"Must be stationary","second_weapon":"Smoke (terrain), range 1000"}},
	"ew_vehicle": {"name":"Electronic Warfare Vehicle", "cost":100.0, "seconds":30.0, "building":"vehicle_factory", "requires":[],
		"sim":{"kind":"technical","electronic_warfare":true}, "members":4, "health":100.0, "personnel":8,
		"sheet":{"weapon":"None","damage":"Non-armor-piercing","attack":500,"rate":"Constant Emission","shots_per_second":1.0,
			"armor":"unarmored","range":600,"observation":800,"targets":"UAVs","armor_pen":0,"accuracy":100,
			"movement":[200,180,10],"firing":"Fire while moving"}},
	"infantry": {"name":"Infantry", "cost":50.0, "seconds":20.0, "building":"barracks", "requires":[],
		"sim":{"kind":"rifle"}, "members":12, "health":150.0, "personnel":24,
		"sheet":{"weapon":"Rifle","damage":"Non-armor-piercing","attack":4,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":400,"observation":600,"targets":"Infantry, unarmored","armor_pen":0,"accuracy":50,"suppression":1}},
	"drone_infantry": {"name":"Drone Infantry", "cost":75.0, "seconds":40.0, "building":"barracks", "requires":["uav_factory"],
		"sim":{"kind":"rifle","drone":true}, "members":4, "health":80.0, "personnel":12,
		"sheet":{"weapon":"FPV drone","damage":"Armor-piercing","attack":25,"rate":"1 in air at a time","shots_per_second":1.0,"armor":"unarmored","range":1200,"observation":1500,"targets":"All types","armor_pen":50}},
	"engineer": {"name":"Engineer Infantry", "cost":50.0, "seconds":20.0, "building":"barracks", "requires":[],
		"sim":{"kind":"rifle","engineer":true}, "members":6, "health":100.0, "personnel":24,
		"sheet":{"weapon":"Rifle","damage":"Non-armor-piercing","attack":3,"rate":"1.25 per second","shots_per_second":1.25,"armor":"unarmored","range":400,"observation":600,"targets":"Infantry, unarmored","armor_pen":0,"accuracy":50,"suppression":1}},
	# Awaiting stats from the design sheet: listed in the UAV Factory menu but not orderable.
	# Unarmed heavy-armor support vehicles. The sheet's "required building" is the Vehicle Factory,
	# so each is made at its own facility but needs an operational Vehicle Factory. Sheet movement
	# Movement and armor feed simulation; Gold/ore loading rates come from SETTINGS.
	"bulldozer": {"name":"Construction Bulldozer", "cost":150.0, "seconds":30.0, "building":"construction_center", "requires":[],
		"sim":{"kind":"technical","builder":true}, "members":1, "health":250.0, "personnel":4,
		"sheet":{"weapon":"None","damage":"None","attack":0,"rate":"none","shots_per_second":0.0,"armor":"heavy armor","range":0,"observation":600,"targets":"None (builds)","armor_pen":0,"movement":[150,150,10]}},
	"miner": {"name":"Miner Vehicle", "cost":100.0, "seconds":30.0, "building":"gold_mine", "buildings":["gold_mine","iron_mine","rare_earth_mine"], "requires":[],
		"sim":{"kind":"technical","miner":true}, "members":1, "health":150.0, "personnel":4,
		"sheet":{"weapon":"None","damage":"None","attack":0,"rate":"none","shots_per_second":0.0,"armor":"heavy armor","range":0,"observation":600,"targets":"None (mines)","armor_pen":0,"movement":[150,150,10],"mining":"2.5 per second"}},
	# Medium and Long Range UAS Teams (user, 2026-11-15; Drone Factory tab). One combined team per size: the
	# sheet's Recon and Attack rows merged (cost = recon + attack in "cost_parts"; health, range, movement,
	# sight and time from Recon; attack, armor penetration and area of effect from Attack). A vehicle team made
	# at the UAV Factory; "uav_level" is the factory level it needs, and it needs a Vehicle Factory. It
	# launches ISR and Attack UAVs of its own size from the shared stock, one of each in the air; "range" is
	# the flight leash; "aoe" is the attack drone's blast radius in sheet units.
	"uas_team_medium": {"name":"Medium UAS Team", "cost":150.0, "cost_parts":{"recon":100.0,"attack":50.0}, "seconds":40.0,
		"building":"uav_factory", "requires":["vehicle_factory"], "uav_level":2,
		"sim":{"kind":"technical","drone":true,"drone_size":"medium"}, "members":4, "health":80.0, "personnel":6,
		"sheet":{"weapon":"Medium UAV","damage":"Explosive","attack":125,"rate":"1 in air at a time","shots_per_second":1.0,"armor":"unarmored","range":3600,"observation":1000,"targets":"All types","armor_pen":50,"movement":[80,70,10],"aoe":0}},
	"uas_team_large": {"name":"Long Range UAS Team", "cost":275.0, "cost_parts":{"recon":200.0,"attack":75.0}, "seconds":50.0,
		"building":"uav_factory", "requires":["vehicle_factory"], "uav_level":3,
		"sim":{"kind":"technical","drone":true,"drone_size":"large"}, "members":4, "health":120.0, "personnel":6,
		"sheet":{"weapon":"Long Range UAV","damage":"Explosive","attack":200,"rate":"1 in air at a time","shots_per_second":1.0,"armor":"unarmored","range":3240,"observation":2000,"targets":"All types","armor_pen":50,"movement":[80,70,10],"aoe":50}},
	"fpv_drone": {"name":"FPV drone", "pending":true, "building":"uav_factory", "requires":[]},
	"short_range_drone": {"name":"Short-range drone", "pending":true, "building":"uav_factory", "requires":[]},
}

# Engineer works, built by Engineer Infantry and the Engineer Technical on one
# battlefield cell (20 map units, about 83 m) of the central district. Rules are
# the existing field rules: walls block movement, fire and sight; one infantry
# squad in a bunker takes a quarter of enemy fire; a minefield hits the first
# enemy to enter it, then is spent. Costs and times are PLACEHOLDERS (user
# agreed 2026-11-13) until the engineer works sheet arrives.
const DEFAULT_WORKS := {
	"wall": {"name":"Wall", "cost":25.0, "seconds":10.0, "placeholder":true,
		"blurb":"Blocks movement, fire and sight through the cell"},
	"trench": {"name":"Trench", "cost":25.0, "seconds":10.0, "placeholder":true,
		"blurb":"Stopped infantry in the cell receive dug-in protection; reusable by either side"},
	"bunker": {"name":"Bunker", "cost":75.0, "seconds":20.0, "placeholder":true,
		"blurb":"One infantry squad inside takes 25% of enemy fire"},
	"minefield": {"name":"Minefield", "cost":50.0, "seconds":15.0, "placeholder":true,
		"blurb":"Hits the first enemy to enter for 75, then is spent"},
	"road": {"name":"Road", "cost":5.0, "seconds":5.0, "placeholder":true,
		"blurb":"A Bulldozer makes one mountain cell passable to vehicles"},
}
# "road" is a Bulldozer-built mountain road (economy design, 2026-11-14): 5g and 5s per 20-unit
# cell. It is not in WORK_ORDER, so no engineer menu offers it.
const WORK_ORDER := ["wall","trench","bunker","minefield"]

# Live values: the defaults, possibly overlaid by the balance workbook.
static var BUILDINGS: Dictionary = DEFAULT_BUILDINGS.duplicate(true)
static var PRODUCTS: Dictionary = DEFAULT_PRODUCTS.duplicate(true)
static var WORKS: Dictionary = DEFAULT_WORKS.duplicate(true)

# Placeholder game settings, from the workbook's "Game Placeholders" tab when it has them.
const DEFAULT_SETTINGS := {
	"uav_small_per_min":10.0, "uav_medium_per_min":3.0, "uav_large_per_min":1.0,
	"pipeline_section_cost":5.0,
	"ew_pair_baseline":20.0, "ew_origin_radius":40.0, "ew_report_seconds":30.0,
	"barracks_l2_kills":5.0, "barracks_l3_kills":15.0,
	"barracks_l2_cost":250.0, "barracks_l3_cost":500.0,
	"barracks_l2_seconds":60.0, "barracks_l3_seconds":90.0,
	"training_bonus_per_extra":0.1, "training_l2_retrain_cost":25.0,
	"training_l3_retrain_cost":50.0, "training_radius":100.0,
	"hill_accuracy":1.15, "hill_cover":0.2, "vehicle_suppression_weight":0.5, "artillery_rate_scale":0.5,
	"moving_target_accuracy":0.7, "max_hit_chance":0.98, "near_miss_m":5.0, "miss_scatter_m":15.0, "suppression_window":5.0,
	"infantry_suppression_cap":50.0, "infantry_suppression_build":2.5, "infantry_suppression_recover":5.0,
	"general_suppression_cap":50.0, "general_suppression_build":5.0, "general_suppression_recover":5.0,
	"munitions_seconds":30.0, "munitions_steel":1.0, "munitions_chips":1.0, "munitions_fuel":1.0,
	# Gold income halved again (user, 2026-11-15); ore loading stays 1.25 units/s.
	# Miner capacity 50 for every resource; 5 Ore -> 1 Steel at up to 1 per 10 s.
	"starting_gold":500.0, "gold_mine_income":0.25, "miner_load_rate":1.25, "miner_capacity":50.0,
	"ore_load_rate":1.25, "ore_per_steel":5.0, "steel_seconds":10.0,
	"ree_per_chip":5.0, "chip_seconds":10.0,
	# Fuel matches Steel/Chip output at 6/min: 0.5 crude/s, 5 crude per Fuel, 10 s per Fuel.
	# Vehicles burn 1/min moving or 0.1/min idle; start with 100 Fuel.
	"crude_rate":0.5, "crude_per_fuel":5.0, "fuel_seconds":10.0, "fuel_per_min":1.0, "fuel_idle_per_min":0.1, "empty_fuel_speed":0.5, "starting_fuel":100.0,
	"export_agreement_cost":200.0, "export_low_price":6.0, "export_middle_price":7.0, "export_high_price":8.0, "munitions_export_price":25.0,
	"isr_seconds":90.0, "isr_cost":30.0, "isr_speed":12.0,
	"fpv_seconds":45.0, "fpv_cost":50.0, "fpv_speed":20.0,
	"diplomacy_truck_count":4.0, "diplomacy_truck_health":25.0,
	"range_scale":0.5, # Theatre engagement ranges and sight radii (user, 2026-11-14: halved).
	"move_scale":0.5, # Theatre movement speed (user, 2026-11-14: halved).
	"attack_scale":0.5, # Theatre direct-fire rate: volley every 0.8 s / scale (user, 2026-11-14: halved).
}
static var SETTINGS: Dictionary = DEFAULT_SETTINGS.duplicate()

# Back to the values written in this file.
static func reset() -> void:
	BUILDINGS = DEFAULT_BUILDINGS.duplicate(true)
	PRODUCTS = DEFAULT_PRODUCTS.duplicate(true)
	WORKS = DEFAULT_WORKS.duplicate(true)
	SETTINGS = DEFAULT_SETTINGS.duplicate()
	SA7_UPGRADE = DEFAULT_SA7_UPGRADE.duplicate(true)

const UAV_SIZES := ["small","medium","large"]
const UAV_ROLES := ["isr","attack"]

static func uav_stock_key(size: String, role: String) -> String:
	return "uas_%s_%s" % [size,role]

const MAX_QUEUE := 5
# Sheet range/observation figures are ~4x map units (infantry 400 -> 100).
const SHEET_UNITS_PER_MAP_UNIT := 4.0
const JAVELIN_UPGRADE := {
	"name":"Javelin","cost":50.0,"seconds":30.0,"attack":150.0,"shots_per_second":0.2,
	"range":400.0,"observation":700.0,"targets":"Armor, Buildings","armor_pen":100.0,
	"firing":"Fire while moving",
}

const DEFAULT_SA7_UPGRADE := {
	"name":"SA-7", "cost":50.0, "seconds":30.0, "personnel":0,
	"sheet":{"weapon":"Surface-to-air missile","damage":"Armor Piercing","attack":150.0,"shots_per_second":0.2,
		"range":600.0,"observation":700.0,"targets":"UAVs","armor_pen":0.0,"firing":"Fire while moving"},
}
static var SA7_UPGRADE: Dictionary = DEFAULT_SA7_UPGRADE.duplicate(true)
