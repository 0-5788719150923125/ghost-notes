extends "res://tests/unit_ok_case.gd"

## sculpt_keep_unit - a carved sculpt is kept between launches ([method Props._carved_kept]) in a folder of this unit's own:
##
## - NOWHERE BY ITSELF IN A TEST: a process run from tests/ has no folder to keep sculpts in.
## - CARVED ONCE: a sculpt carved leaves one file; made again it is read from that file (a point moved in the file comes back
##   moved), and as first carved it is the same surface, point for point, measured the same (CONTROL: a sculpt of another stroke
##   is carved and kept apart, and is not the first's surface).
## - A FILE THAT IS NOT A SURFACE IS CARVED AGAIN: one whose normals are short of its points is replaced by the surface carved.
## - ONLY SO MANY ARE KEPT: with more files than [constant Props.SCULPTS_KEPT] in the folder, a sculpt carved leaves that many.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=sculpt_keep_unit`)
##
## Group: figures

const DIR := "res://dist/sculpt_keep_unit"


func _init() -> void:
	_ok(Props.sculpt_root.is_empty(), "a process run from tests/ keeps sculpts nowhere by itself: '%s'" % Props.sculpt_root)
	Files.remove_tree(DIR)
	Props.sculpt_root = DIR
	var ball := Props._strokes([{"points": [[0, 3, 0]], "size": [6, 6, 6]}])
	var bored := Props._strokes([{"points": [[0, 3, 0]], "size": [6, 6, 6]},
		{"points": [[0, 3, -5, 1.0], [0, 3, 5, 1.0]], "carve": true}])

	print("-- carved once")
	var first := Props._carved_kept(ball, false, 0.0, {})
	var files := _kept()
	_ok(first.v.size() > 300 and files.size() == 1, "a sculpt carved leaves one file: %d points, %s" % [first.v.size(), files])
	var path := DIR.path_join(files[0]) if files.size() == 1 else ""
	var whole: Dictionary = _read(path)
	var moved := whole.duplicate()
	var v: PackedVector3Array = (whole["v"] as PackedVector3Array).duplicate()
	v[0] += Vector3(0.5, 0.0, 0.0)
	moved["v"] = v
	Files.write_bytes(path, var_to_bytes(moved))
	var read := Props._carved_kept(ball, false, 0.0, {})
	_ok(read.v.size() == first.v.size() and read.v[0] == first.v[0] + Vector3(0.5, 0.0, 0.0),
		"made again it is read from its file: a point moved there comes back moved")
	Files.write_bytes(path, var_to_bytes(whole))
	var again := Props._carved_kept(ball, false, 0.0, {})
	_ok(again.v == first.v and again.n == first.n and again.uv == first.uv and again.uv2 == first.uv2
		and again.girth == first.girth and again.height == first.height and again.top == first.top,
		"...and is the surface first carved, point for point, measured the same")
	var other := Props._carved_kept(bored, false, 0.0, {})
	_ok(_kept().size() == 2 and other.v != first.v, "CONTROL: a sculpt of another stroke is carved and kept apart")

	print("-- a file that is not a surface is carved again")
	var short := whole.duplicate()
	short["n"] = (whole["n"] as PackedVector3Array).slice(0, 3)
	Files.write_bytes(path, var_to_bytes(short))
	var mended := Props._carved_kept(ball, false, 0.0, {})
	_ok(mended.v == first.v and mended.n == first.n and (_read(path)["n"] as PackedVector3Array).size() == first.n.size(),
		"a file whose normals are short of its points is replaced by the surface carved")

	print("-- only so many are kept")
	Files.remove(path)
	for i in Props.SCULPTS_KEPT + 3:
		Files.write_bytes(DIR.path_join("planted_%03d.sculpt" % i), PackedByteArray([0]))
	Props._carved_kept(ball, false, 0.0, {})
	_ok(_kept().size() == Props.SCULPTS_KEPT, "with %d files there, a sculpt carved leaves %d: %d" % [Props.SCULPTS_KEPT + 4,
		Props.SCULPTS_KEPT, _kept().size()])
	Props.sculpt_root = ""
	Files.remove_tree(DIR)
	quit(1 if _fails > 0 else 0)


func _kept() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".sculpt"):
			out.append(f)
	return out


func _read(path: String) -> Dictionary:
	var got: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else null
	return got if got is Dictionary else {}
