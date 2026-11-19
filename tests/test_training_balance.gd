extends SceneTree

const Reader = preload("res://campaign/xlsx_reader.gd")
const Balance = preload("res://campaign/balance.gd")
const Data = preload("res://campaign/production_data.gd")
const Training = preload("res://campaign/training.gd")
const Fixture = preload("res://tests/test_balance_sheet.gd")
const KEYS := ["barracks_l2_kills","barracks_l3_kills","barracks_l2_cost","barracks_l3_cost",
	"barracks_l2_seconds","barracks_l3_seconds","training_bonus_per_extra",
	"training_l2_retrain_cost","training_l3_retrain_cost","training_radius"]
const EW_KEYS := ["ew_pair_baseline","ew_origin_radius","ew_report_seconds"]
const OIL_KEYS := ["pipeline_section_cost","export_agreement_cost","export_low_price","export_middle_price","export_high_price","munitions_export_price"]
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)

func check_live(expected: Dictionary, context: String) -> void:
	for id: String in KEYS+EW_KEYS+OIL_KEYS:
		check(is_equal_approx(float(Data.SETTINGS[id]),float(expected[id])),"%s: %s" % [context,id])
	check(Training.upgrade_kills(1) == roundi(expected.barracks_l2_kills) and Training.upgrade_kills(2) == roundi(expected.barracks_l3_kills),context+": kill gates")
	check(Training.upgrade_cost(1) == expected.barracks_l2_cost and Training.upgrade_cost(2) == expected.barracks_l3_cost,context+": upgrade gold")
	check(Training.upgrade_seconds(1) == expected.barracks_l2_seconds and Training.upgrade_seconds(2) == expected.barracks_l3_seconds,context+": upgrade duration")
	check(is_equal_approx(Training.bonus(3),2.0*expected.training_bonus_per_extra),context+": training bonus")
	check(preload("res://campaign/oil_network.gd").section_cost() == expected.pipeline_section_cost,context+": live pipeline cost")
	var trade = preload("res://campaign/diplomacy.gd")
	check(is_equal_approx(trade.export_fee(),expected.export_agreement_cost) and is_equal_approx(trade.price_options("advanced_munitions")[0],expected.munitions_export_price),context+": live export agreement and Munitions price")
	var prices: Array = trade.price_options("fuel")
	for i in 3:
		check(is_equal_approx(prices[i],expected[["export_low_price","export_middle_price","export_high_price"][i]]),context+": live selectable export price")
	check(Training.field_cost(2) == expected.training_l2_retrain_cost and Training.field_cost(3) == expected.training_l3_retrain_cost,context+": retraining gold")
	# Exercise the actual stopped-squad range predicate at and outside the boundary.
	var production = preload("res://campaign/production.gd").new()
	var id: String = production.add_building("barracks",Vector2.ZERO,true)
	production.buildings[id].training_level = 3
	check(Training._nearest(production,Vector2(expected.training_radius,0),3) == id,context+": radius inclusive")
	check(Training._nearest(production,Vector2(expected.training_radius+1,0),3) == "",context+": outside radius")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fixture := Fixture.new()
	var rows := {}
	var altered := Data.DEFAULT_SETTINGS.duplicate(true)
	var all_keys: Array = KEYS+EW_KEYS+OIL_KEYS
	for i in all_keys.size():
		var id: String = all_keys[i]
		altered[id] = float(Data.DEFAULT_SETTINGS[id])*0.8
		rows[i+1] = {"A":Balance.SETTING_LABELS.find_key(id),"B":str(altered[id])}
	var zip := ZIPPacker.new()
	var path := "user://training_balance_fixture.xlsx"
	zip.open(ProjectSettings.globalize_path(path))
	var parts := {
		"xl/workbook.xml":'<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Game Placeholders" sheetId="1" r:id="rId1"/></sheets></workbook>',
		"xl/_rels/workbook.xml.rels":'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>',
		"xl/worksheets/sheet1.xml":fixture.sheet_xml(rows)}
	for part: String in parts:
		zip.start_file(part)
		zip.write_file(parts[part].to_utf8_buffer())
		zip.close_file()
	zip.close()
	fixture.free()
	check(Balance.load_workbook(path),"Altered training workbook loads")
	check_live(altered,"Altered workbook")
	check(not Balance.load_workbook("user://missing_training_balance.xlsx"),"Missing workbook reports fallback")
	check_live(Data.DEFAULT_SETTINGS,"Missing workbook reset")
	check(Balance.load_workbook(),"Real workbook loads")
	var actual: Dictionary = Reader.read(Balance.PATH).sheets["Game Placeholders"]
	for id: String in KEYS:
		check(actual.values().any(func(row): return Balance.SETTING_LABELS.get(Balance.key(row.get("A","")),"") == id and Balance.number(row.get("B","")) != null),"Numeric workbook setting: "+id)
	for id: String in EW_KEYS+OIL_KEYS:
		check(actual.values().any(func(row): return Balance.SETTING_LABELS.get(Balance.key(row.get("A","")),"") == id and Balance.number(row.get("B","")) != null),"Numeric EW workbook setting: "+id)
	check_live(Data.SETTINGS.duplicate(true),"Real workbook")
	var expected := Data.SETTINGS.duplicate(true)
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	for id: String in KEYS+EW_KEYS+OIL_KEYS:
		Data.SETTINGS[id] = 999.0
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	game._unhandled_input(key)
	check(Balance.loaded and game.notice.begins_with("Balance workbook loaded"),"World F6 reload")
	check_live(expected,"World F6 training reload")
	game.free()
	Data.reset()
	if failures == 0: print("PASS: training, EW and pipeline workbook inputs, live tuning, fallback and world F6 reset/reload")
	quit(0 if failures == 0 else 1)
