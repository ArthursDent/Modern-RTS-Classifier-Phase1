extends RefCounted

# Formation unlocks (user's Formations deck, 2026-11-22). Line and Column are free. Each level needs, all together:
#   Level 1: Embassy advisors L1 + a Military Training Complex + a Commander with 1 kill
#   Level 2: Embassy advisors L2 + a Commander with 5 kills (and Level 1)
#   Level 3: an upgraded Military Training Complex + a Commander with 15 kills (and Level 2)
# Army-wide once met. Using a Level 2-3 formation also needs a Commander in the group (world.gd checks that).
const LEVELS := {"line":0,"column":0,"wedge":1,"armor_front":1,"early_balanced":1,
	"tactical_bombardment":2,"armor_open":2,"balanced_open":2}
const ORDER := ["line","column","wedge","armor_front","early_balanced","tactical_bombardment","armor_open","balanced_open"]
const NAMES := {"line":"Line","column":"Column","wedge":"Wedge","armor_front":"Armor Front","early_balanced":"Early Balanced",
	"tactical_bombardment":"Tactical Bombardment","armor_open":"Armor Open Terrain","balanced_open":"Balanced Open Terrain"}
const SHORT := {"line":"Line","column":"Column","wedge":"Wedge","armor_front":"Armor Front","early_balanced":"Early Bal.",
	"tactical_bombardment":"Tac. Bomb.","armor_open":"Armor Open","balanced_open":"Balanced"}

# Level 2 slide layouts (user's deck): slots are [role, forward, lateral] in unit-spacing steps, forward up the slide.
# A role with fewer units than slots spreads over its slots; extra units and roles the layout lacks go to rear rows.
const _ARMOR_OPEN := [
	["isr_drone",5,-4.5],["isr_drone",5,-1.5],["isr_drone",5,1.5],["isr_drone",5,4.5],
	["cavalry",3,-1.1],["cavalry",3,1.1],["cavalry",1.8,-3.4],["cavalry",1.8,3.4],
	["armor",1.2,-1.1],["armor",1.2,1.1],["armor",-1.2,-1.9],["armor",-1.2,1.9],
	["apache",0,-1.1],["apache",0,1.1],
	["support",-2.2,-2.8],["support",-2.2,-0.95],["support",-2.2,0.95],["support",-2.2,2.8],
	["artillery",-2.2,-5.0],["artillery",-2.2,5.0]]
const TEMPLATES := {
	"tactical_bombardment": [["isr_drone",4,-2.5],["isr_drone",4,2.5],["attack_drone",3,-2.0],["attack_drone",3,2.0],
		["infantry",0,-0.6],["infantry",0,0.6],["infantry",-1,-0.6],["infantry",-1,0.6],["artillery",-4,-1.2],["artillery",-4,1.2]],
	"armor_open": _ARMOR_OPEN,
	"balanced_open": _ARMOR_OPEN + [["infantry",-3.3,-2.8],["infantry",-3.3,-0.95],["infantry",-3.3,0.95],["infantry",-3.3,2.8]],
}

static func is_template(shape: String) -> bool:
	return TEMPLATES.has(shape)

# Level 2-3 formations also need a Commander riding in the group.
static func needs_commander(shape: String) -> bool:
	return int(LEVELS.get(shape,0)) >= 2

# One offset per unit (in `roles` order) for a role-slot layout, centred on the order point.
static func template_offsets(shape: String, roles: Array, facing: Vector2, spacing: float) -> Array[Vector2]:
	var forward := facing.normalized() if facing.length() > 0.0001 else Vector2.LEFT
	var right := Vector2(-forward.y,forward.x)
	var cells := {}
	var lowest := 0.0
	for slot: Array in TEMPLATES[shape]:
		if not cells.has(slot[0]): cells[slot[0]] = []
		cells[slot[0]].append(Vector2(slot[1],slot[2]))
		lowest = minf(lowest,slot[1])
	var placed := {}
	var spare: Array = []
	var seen := {}
	for role: String in roles:
		if seen.has(role): continue
		seen[role] = true
		var members: Array = []
		for i in roles.size():
			if roles[i] == role: members.append(i)
		var slots: Array = cells.get(role,[])
		slots.sort_custom(func(a,b): return a.y < b.y or (a.y == b.y and a.x > b.x))
		var n := members.size()
		var m := slots.size()
		for k in n:
			if m > 0 and n <= m:
				placed[members[k]] = slots[roundi((m-1)*0.5) if n == 1 else roundi(k*(m-1)/float(n-1))]
			elif k < m:
				placed[members[k]] = slots[k]
			else:
				spare.append(members[k])
	var row := 0
	var column := 0
	for unit in spare:
		placed[unit] = Vector2(lowest-1.0-row,(column-2.5)*1.0)
		column += 1
		if column == 6:
			column = 0
			row += 1
	var centre := Vector2.ZERO
	for unit in placed: centre += placed[unit]
	centre /= maxf(1.0,placed.size())
	var out: Array[Vector2] = []
	for i in roles.size():
		var cell: Vector2 = placed.get(i,centre)-centre
		out.append(forward*cell.x*spacing+right*cell.y*spacing)
	return out

# Unit roles on the deck's slides (user, 2026-11-22): technicals, armored cars, APCs and fighting vehicles are
# cavalry; tanks are armor; Rifle infantry is infantry; everything else keeps its own role.
const CAVALRY := ["technical","anti_armor","engineer_technical","apc","bmp2","bradley"]
static func role_of(unit: Dictionary) -> String:
	if unit.get("commander_officer",false): return "commander"
	var variant: String = unit.get("variant","")
	if unit.get("drone_role","") != "": return "attack_drone" if unit.drone_role == "fpv" else "isr_drone"
	if variant == "abrams": return "armor"
	if variant == "apache": return "apache"
	if variant == "f18": return "jet"
	if variant in CAVALRY or unit.get("kind","") in ["armored_car","technical"]: return "cavalry"
	if unit.get("artillery") != null or unit.get("kind","") in ["105mm","M777","mortar"]: return "artillery"
	if unit.get("kind","") == "rifle": return "infantry"
	return "support"
const KILLS := [0,1,5,15]
# Shapes that run a scripted behaviour for their group while it holds the formation.
const SCRIPTS := {"tactical_bombardment":"tactical_bombardment"}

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
