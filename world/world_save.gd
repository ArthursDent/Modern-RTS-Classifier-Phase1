extends RefCounted

# The single save for the merged world: produced units, enemies, structures,
# production buildings with their queues, the treasury and the camera. Stored as
# Godot's binary variant format so vectors, packed arrays and every digit of a
# float round-trip exactly (the text format loses the last digit of some doubles).
# Saves from older versions are rejected, never migrated (development build).
const PATH := "user://world_save.dat"
const VERSION := 15 # 15: Javelin infantry upgrades and Barracks rearm timers. 14: Rare Earth deposits, mines (road pads) and Chip Factory counters; Fuel (crude tank, counters, empty flag). 13: UAS stock, UAV Factory production and upgrades. 12: Bulldozer road cells, iron deposits, Iron Mines and Steel Mills. 11: building rally points, Bulldozer build queues, deposit ownership and capture, suppress orders. 10: projectiles in flight, combat clock and dice, suppression and experience. 5: launched drones. 6: diplomacy, resource stockpiles and neutral delivery trucks. 7: control groups. 8: building armor and west-edge truck staging. 9: camera tilt.

static func snapshot(game) -> Dictionary:
	var forces = game.forces
	var economy = game.economy
	return {
		"version": VERSION,
		"units": forces._units.duplicate(true),
		"enemies": forces._enemies.duplicate(true),
		"neutrals": forces._neutrals.duplicate(true),
		"remembered": forces._remembered.duplicate(true),
		"structures": forces.field.structures.duplicate(true),
		"shell_effects": forces.shell_effects.duplicate(true),
		"rounds": forces.rounds.duplicate(true),
		"combat_clock": forces.combat_clock,
		"combat_rng": forces.combat_rng.state,
		"work_sites": forces.work_sites.duplicate(true),
		"road_cells": forces.field.road_cells.duplicate(true),
		"hostile_buildings": forces.hostile_buildings.duplicate(true),
		"next_number": forces._next_number,
		"raiding": forces.raiding,
		"raid_status": forces.raid_status,
		"economy": {"gold":economy.gold,"income":economy.income_per_minute,"epoch":economy._epoch_remaining,
			"stockpiles":economy.stockpiles.duplicate(true)},
		"production": game.production_view.production.export_state(),
		"diplomacy": game.diplomacy.export_state(),
		"mining": game.mining.export_state(),
		"fuel": game.fuel.export_state().merged({"empty":forces.fuel_empty}),
		"camera": {"focus":game.focus,"altitude":game.altitude,"tilt":game.tilt},
		"selected": game.selected_id,
		"group": game.selected_group.duplicate(),
		"control_groups": game.control_groups.duplicate(true),
	}

# Empty string on success, otherwise why the data was refused. Nothing changes on failure.
static func restore(game, data: Variant) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return "Not a world save"
	if data.get("version",-1) != VERSION:
		return "Save version %s is not supported" % data.get("version","?")
	for key: String in ["units","enemies","neutrals","remembered","structures","shell_effects","rounds","combat_clock","combat_rng","work_sites","road_cells","hostile_buildings","next_number","economy","production","diplomacy","mining","fuel","camera"]:
		if not data.has(key):
			return "Save is missing %s" % key
	var forces = game.forces
	forces._units = data.units.duplicate(true)
	forces._enemies = data.enemies.duplicate(true)
	forces._neutrals = data.neutrals.duplicate(true)
	forces._remembered = data.remembered.duplicate(true)
	forces.field.structures = data.structures.duplicate(true)
	forces.shell_effects.assign(data.shell_effects.duplicate(true))
	forces.rounds.assign(data.rounds.duplicate(true))
	forces.combat_clock = data.combat_clock
	forces.combat_rng.state = data.combat_rng
	forces.work_sites = data.work_sites.duplicate(true)
	forces.field.road_cells.clear()
	forces.field.road_cells.merge(data.road_cells)
	forces.hostile_buildings = data.hostile_buildings.duplicate(true)
	forces._next_number = data.next_number
	forces.raiding = data.get("raiding",false)
	forces.raid_status = data.get("raid_status","Ready")
	forces.shots.clear()
	var economy = game.economy
	var saved: Dictionary = data.economy
	economy.gold = saved.gold
	economy.income_per_minute = saved.income
	economy._epoch_remaining = saved.epoch
	economy.stockpiles = saved.stockpiles.duplicate(true)
	game.production_view.reset()
	game.production_view.production.import_state(data.production)
	game.diplomacy.import_state(data.diplomacy)
	game.mining.import_state(data.mining)
	game.fuel.import_state(data.fuel)
	forces.fuel_empty = data.fuel.empty
	game.focus = data.camera.focus
	game.altitude = data.camera.altitude
	game.tilt = data.camera.get("tilt",0.0)
	game.selected_id = data.get("selected","")
	game.selected_group.assign(data.get("group",[]))
	game.control_groups = data.get("control_groups",{}).duplicate(true)
	forces._update_cover()
	forces._update_observations()
	game.refresh_after_load()
	return ""

const MAGIC := "DRONERTS-WORLD"

static func write(data: Variant, path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_var(data)
	return true

static func save(game, path := PATH) -> bool:
	return write(snapshot(game),path)

static func load_into(game, path := PATH) -> String:
	if not FileAccess.file_exists(path):
		return "No saved game"
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() <= MAGIC.length() or file.get_buffer(MAGIC.length()) != MAGIC.to_ascii_buffer():
		return "Not a world save"
	return restore(game,file.get_var(false))
