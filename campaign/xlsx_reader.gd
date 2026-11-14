extends RefCounted

# Minimal .xlsx reader. An .xlsx file is a zip of XML parts; Godot's ZIPReader and
# XMLParser read them directly, so no plugin or converter is needed.
#   xl/workbook.xml              tab names and their relationship ids
#   xl/_rels/workbook.xml.rels   relationship id -> worksheet part
#   xl/sharedStrings.xml         text cells, stored once and referenced by index
#   xl/worksheets/sheetN.xml     the cells of one tab
# Only cell values are read. A formula cell yields the result Excel last saved
# with it. Styles, merged ranges and comments are ignored.

# Returns {"sheets": {tab name: {row number: {column letters: text}}}, "order": [tab names],
# "error": ""}. On failure "error" says why and "sheets" is empty.
static func read(path: String) -> Dictionary:
	var result := {"sheets":{}, "order":[], "error":""}
	var global := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global):
		result.error = "Workbook not found: %s" % global
		return result
	var zip := ZIPReader.new()
	if zip.open(global) != OK:
		result.error = "Not a readable .xlsx workbook (if it is open in Excel, save and close it, then press F6): %s" % global
		return result
	if not zip.file_exists("xl/workbook.xml"):
		zip.close()
		result.error = "Not an .xlsx workbook (no xl/workbook.xml): %s" % global
		return result
	var shared := _shared_strings(zip)
	var targets := _relationships(zip)
	for tab: Array in _tabs(zip):
		var part := String(targets.get(tab[1],""))
		part = part.substr(1) if part.begins_with("/") else "xl/"+part
		if part == "xl/" or not zip.file_exists(part):
			continue
		result.sheets[tab[0]] = _cells(zip.read_file(part),shared)
		result.order.append(tab[0])
	zip.close()
	return result

# Split "AB12" into ["AB", 12].
static func split_ref(ref: String) -> Array:
	var letters := ""
	for c in ref:
		if c >= "A" and c <= "Z":
			letters += c
		else:
			break
	return [letters, ref.substr(letters.length()).to_int()]

static func _parser(bytes: PackedByteArray) -> XMLParser:
	var parser := XMLParser.new()
	parser.open_buffer(bytes)
	return parser

static func _shared_strings(zip: ZIPReader) -> Array[String]:
	var strings: Array[String] = []
	if not zip.file_exists("xl/sharedStrings.xml"):
		return strings
	var parser := _parser(zip.read_file("xl/sharedStrings.xml"))
	var text := ""
	var in_text := false
	var phonetic := 0 # <rPh> runs hold reading aids, not cell text.
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match parser.get_node_name():
					"si":
						text = ""
					"rPh":
						phonetic += 1
					"t":
						in_text = not parser.is_empty()
			XMLParser.NODE_TEXT:
				if in_text and phonetic == 0:
					text += parser.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match parser.get_node_name():
					"t":
						in_text = false
					"rPh":
						phonetic -= 1
					"si":
						strings.append(text.xml_unescape())
	return strings

static func _relationships(zip: ZIPReader) -> Dictionary:
	var targets := {}
	if not zip.file_exists("xl/_rels/workbook.xml.rels"):
		return targets
	var parser := _parser(zip.read_file("xl/_rels/workbook.xml.rels"))
	while parser.read() == OK:
		if parser.get_node_type() == XMLParser.NODE_ELEMENT and parser.get_node_name() == "Relationship":
			targets[parser.get_named_attribute_value_safe("Id")] = parser.get_named_attribute_value_safe("Target")
	return targets

static func _tabs(zip: ZIPReader) -> Array:
	var tabs := []
	var parser := _parser(zip.read_file("xl/workbook.xml"))
	while parser.read() == OK:
		if parser.get_node_type() == XMLParser.NODE_ELEMENT and parser.get_node_name() == "sheet":
			tabs.append([parser.get_named_attribute_value_safe("name"),parser.get_named_attribute_value_safe("r:id")])
	return tabs

static func _cells(bytes: PackedByteArray, shared: Array[String]) -> Dictionary:
	var rows := {}
	var parser := _parser(bytes)
	var ref := ""
	var type := ""
	var value := ""
	var in_value := false
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				match parser.get_node_name():
					"c":
						ref = parser.get_named_attribute_value_safe("r")
						type = parser.get_named_attribute_value_safe("t")
						value = ""
					"v", "t":
						in_value = not parser.is_empty()
			XMLParser.NODE_TEXT:
				if in_value:
					value += parser.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match parser.get_node_name():
					"v", "t":
						in_value = false
					"c":
						if type == "s" and value.is_valid_int() and value.to_int() < shared.size():
							value = shared[value.to_int()]
						elif type == "b":
							value = "TRUE" if value == "1" else "FALSE"
						else:
							value = value.xml_unescape()
						value = value.strip_edges()
						if value != "" and ref != "":
							var at := split_ref(ref)
							if not rows.has(at[1]):
								rows[at[1]] = {}
							rows[at[1]][at[0]] = value
	return rows
