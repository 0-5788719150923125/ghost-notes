extends SceneTree

## tags_row_check - a document's tags as chips and their count ([TagsRow]), over a list that is no note's:
##
##   godot --headless --path . --script tests/export/tags_row_check.gd
##
## - What it is shown stands as chips with the count under them; none shown, its own words say so (the control).
## - A chip taken off is written at once, once; one that could not be written is said.

var _fails := 0
var _held := PackedStringArray(["rain", "porch"])
var _writes := 0
var _fault := ""


func _init() -> void:
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	_fails += 0 if ok else 1


func _run() -> void:
	var row: Control = (load("res://src/export/tags_row.gd") as GDScript).new("What they are.", "Nothing yet.", _write)
	root.add_child(row)
	row.call(&"show_tags", PackedStringArray())
	var line: Label = row.get("_count")
	_ok(line.text == "Nothing yet.", "control: none, and it says so: %s" % line.text)
	row.call(&"show_tags", _held)
	_ok(row.call(&"tags") == _held and line.text != "Nothing yet." and _writes == 0,
		"shown, they stand, and nothing is written: %s" % line.text)
	(row.get("field") as Object).call(&"remove", "rain")
	_ok(_writes == 1 and _held == PackedStringArray(["porch"]), "one taken off is written at once: %s" % _held)
	var said: Array = []
	row.connect(&"refused", func(err: String) -> void: said.append(err))
	_fault = "the disk is full"
	(row.get("field") as Object).call(&"remove", "porch")
	_ok(said == ["the disk is full"], "one that could not be written is said: %s" % [said])
	row.free()
	print("tags_row_check: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _write(tags: PackedStringArray) -> String:
	if not _fault.is_empty():
		return _fault
	_writes += 1
	_held = tags
	return ""
