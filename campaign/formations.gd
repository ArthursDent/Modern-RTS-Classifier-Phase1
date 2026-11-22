extends RefCounted

# Formation unlocks (user's Formations deck, 2026-11-22). Line and Column are free. Each level needs, all together:
#   Level 1: Embassy advisors L1 + a Military Training Complex + a Commander with 1 kill
#   Level 2: Embassy advisors L2 + a Commander with 5 kills (and Level 1)
#   Level 3: an upgraded Military Training Complex + a Commander with 15 kills (and Level 2)
# Army-wide once met. Using a Level 2-3 formation also needs a Commander in the group (world.gd checks that).
const LEVELS := {"line":0,"column":0,"wedge":1,"armor_front":1,"early_balanced":1}
const ORDER := ["line","column","wedge","armor_front","early_balanced"]
const NAMES := {"line":"Line","column":"Column","wedge":"Wedge","armor_front":"Armor Front","early_balanced":"Early Balanced"}

# Unit roles on the deck's slides (user, 2026-11-22): technicals, armored cars, APCs and fighting vehicles are
# cavalry; tanks are armor; Rifle infantry is infantry; everything else keeps its own role.
const CAVALRY := ["technical","anti_armor","engineer_technical","apc","bmp2","bradley"]
static func role_of(unit: Dictionary) -> String:
	if unit.get("commander_officer",false): return "commander"
	var variant: String = unit.get("variant","")
	if variant == "abrams": return "armor"
	if variant in CAVALRY or unit.get("kind","") in ["armored_car","technical"]: return "cavalry"
	if unit.get("artillery") != null or unit.get("kind","") in ["105mm","M777","mortar"]: return "artillery"
	if unit.get("kind","") == "rifle": return "infantry"
	return "support"
const KILLS := [0,1,5,15]

static func unlocked_level(advisors: int, complex_level: int, best_kills: int) -> int:
	var level := 0
	if advisors >= 1 and complex_level >= 1 and best_kills >= KILLS[1]: level = 1
	else: return 0
	if advisors >= 2 and best_kills >= KILLS[2]: level = 2
	else: return level
	if complex_level >= 2 and best_kills >= KILLS[3]: level = 3
	return level

static func available(level: int) -> Array:
	return ORDER.filter(func(shape): return int(LEVELS[shape]) <= level)

# What is still missing for `shape`, or "" when it is unlocked.
static func requirement(shape: String, advisors: int, complex_level: int, best_kills: int) -> String:
	var need: int = LEVELS.get(shape,0)
	var level := unlocked_level(advisors,complex_level,best_kills)
	if need <= level: return ""
	var missing: Array[String] = []
	if need >= 1:
		if advisors < 1: missing.append("Embassy advisors L1")
		if complex_level < 1: missing.append("Military Training Complex")
	if need >= 2 and advisors < 2: missing.append("Embassy advisors L2")
	if need >= 3 and complex_level < 2: missing.append("upgraded Training Complex")
	if best_kills < KILLS[need]: missing.append("a Commander with %d kill%s (best %d)" % [KILLS[need],"" if KILLS[need] == 1 else "s",best_kills])
	return "Needs " + ", ".join(missing)
