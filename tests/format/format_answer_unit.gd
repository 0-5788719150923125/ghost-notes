extends "res://tests/unit_ok_case.gd"

## format_answer_unit - every static a format's part answers through [method Format.answer] takes the format's key first, as
## the call hands it (`[key] + args`), so no answer fails as the app asks it while a test that calls it directly passes:
##
## - EVERY NAME ASKED IS SWEPT: each `Format.answer(.., "name", ..)` and `_format_answer("name", ..)` in src/, each a
##   pipeline's read asks (`format_says`, data/pipelines/), and every part script ([constant FormatPart.PARTS]) defining that name, its first argument `key` (CONTROL: a script whose answer takes no
##   key is found).
##
##   a unit of tests/format/format_units_check.gd (`-- --only=format_answer_unit`)


## The names asked of a format's parts anywhere in [param dir] (and its folders), each once.
func _asked(dir: String, rx: RegEx, out: Dictionary) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(dir.path_join(f))):
				out[m.get_string(1)] = true
	for d: String in DirAccess.get_directories_at(dir):
		_asked(dir.path_join(d), rx, out)


## The names the reads in [param value], a pipeline's data, ask of a format's parts.
func _asked_in(value: Variant, out: Dictionary) -> void:
	if value is Array:
		for one: Variant in value:
			_asked_in(one, out)
	elif value is Dictionary:
		var of: Dictionary = value
		if of.get("asks") is String and String(of["asks"]) == "format_says":
			out[String((of["with"] as Array)[1])] = true
		for key: Variant in of:
			_asked_in(of[key], out)


## The answers of [param script] among [param names] whose first argument is not the format's key.
func _keyless(script: GDScript, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for m: Dictionary in script.get_script_method_list():
		var name := String(m["name"])
		if not names.has(name):
			continue
		var args: Array = m["args"]
		if args.is_empty() or not String((args[0] as Dictionary)["name"]).trim_prefix("_") == "key":
			out.append(name)
	return out


func _init() -> void:
	var rx := RegEx.create_from_string("(?:Format\\.answer\\([^,]+,\\s*|_format_answer\\()\"([a-z_]+)\"")
	var names := {}
	_asked("res://src", rx, names)
	var in_code := names.size()
	for f: String in DirAccess.get_files_at("res://data/pipelines"):
		_asked_in(JSON.parse_string(FileAccess.get_file_as_string("res://data/pipelines".path_join(f))), names)
	_ok(names.size() > in_code, "a pipeline's reads are swept too")
	_ok(names.has("voiced") and names.has("own_table"), "the names asked are found (%s)"
		% ", ".join(PackedStringArray(names.keys())))
	var wrong := PackedStringArray()
	var seen := {}
	for key: String in FormatPart.PARTS:
		var path := FormatPart.script_of(key)
		if path.is_empty() or seen.has(path):
			continue
		seen[path] = true
		for name: String in _keyless(load(path) as GDScript, names):
			wrong.append("%s.%s" % [path.get_file(), name])
	_ok(wrong.is_empty(), "every part's answer takes the format's key first: %s" % ", ".join(wrong))
	var control := GDScript.new()
	control.source_code = "extends RefCounted\nstatic func voiced(text: String, pay: Dictionary) -> String:\n\treturn text\n"
	control.reload()
	_ok(_keyless(control, {"voiced": true}) == PackedStringArray(["voiced"]), "CONTROL: an answer that takes no key is found")
	quit(0 if _fails == 0 else 1)
