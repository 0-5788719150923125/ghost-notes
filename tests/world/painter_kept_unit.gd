extends "res://tests/unit_ok_case.gd"

## painter_kept_unit - the painter at the table's elements are read again at each build ([method WorkPaint.work_build_first]):
## the painting member is kept across sets, and a painting made again lands in a folder of the same name.
##
## - A PAINTING MADE AGAIN IS READ AS IT NOW IS: the painter's `paint/elements.json` read once, then written again with an element
##   more, gives that element after the next build. CONTROL: with no build between, the member still gives what it read first.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=painter_kept_unit`)

const ROOT := "user://painter_kept_unit"


func _init() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	DirAccess.make_dir_recursive_absolute(dir.path_join("paint"))
	_elements(dir, ["el_000"])
	var w := Work.new()
	var written := WrittenWork.new(w)
	written.skin_dir = dir
	var painter := WorkPaint.new(w)
	w.join(painter)
	_ok(not painter._host_element("el_000").is_empty() and painter._host_element("el_001").is_empty(),
		"the painting as first read: el_000 and no el_001")
	_elements(dir, ["el_000", "el_001"])
	_ok(painter._host_element("el_001").is_empty(), "CONTROL: with no build between, the member gives what it read first")
	painter.work_build_first({})
	_ok(not painter._host_element("el_001").is_empty(), "after the next build, the painting made again: el_001 is there")
	Files.remove_tree(ROOT)
	quit(0 if _fails == 0 else 1)


func _elements(dir: String, ids: Array) -> void:
	var f := FileAccess.open(dir.path_join("paint/elements.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"px": 4.0, "elements": ids.map(func(id: String) -> Dictionary: return {"id": id})}))
	f.close()
