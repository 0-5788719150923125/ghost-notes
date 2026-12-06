extends "res://tests/unit_case.gd"

## Test for a cartoon as keys ([CartoonKeys]), on made channels for Ann, Bo and the camera.
##
## - A PROPERTY GOES AS ITS TYPE SAYS: Ann's x eased between its keys; her drawing held to the next key; the camera's zoom
##   jumps where two keys share a time (a cut). Where no channel says, the property's default.
## - LAYERS ADD: a head held at 10 degrees with a nod layer of 4 is 14; a layer with no base adds to the default (CONTROL: a
##   choice is never layered - said, and its layer left out).
## - THE CAST MOVES ON TWOS: Ann's x read between two drawings is the earlier drawing's (CONTROL: the camera, read at the same
##   moment, is not held).
## - AN UNKNOWN PROPERTY IS AN ERROR: said, and left out, the rest read.
## - MERGED: a channel the author keyed replaces the one made, by its whole name; the rest are the made ones.
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=cartoon_keys_unit`)

var _fails: Array = []


func _init() -> void:
	var k := CartoonKeys.from({
		"ann.x": [{"t": 0.0, "v": 0.2}, {"t": 2.0, "v": 0.6, "ease": "linear"}],
		"ann.drawing": [{"t": 0.0, "v": "front"}, {"t": 1.0, "v": "side"}],
		"ann.bone.head": [{"t": 0.0, "v": 10.0}],
		"ann.bone.head+nod": [{"t": 0.0, "v": 4.0}],
		"bo.bob+breath": [{"t": 0.0, "v": 0.02}],
		"bo.facing+oops": [{"t": 0.0, "v": "left"}],
		"bo.colour": [{"t": 0.0, "v": 1.0}],
		"camera.zoom": [{"t": 0.0, "v": 1.0}, {"t": 3.0, "v": 1.0}, {"t": 3.0, "v": 0.5}],
		"camera.x": [{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": 1.0, "ease": "linear"}],
	})
	var mid := k.at(1.0)
	_check(is_equal_approx(float(mid["cast"]["ann"]["x"]), 0.4), "Ann's x eased between its keys (%s)" % mid["cast"]["ann"]["x"])
	_check(String(k.at(0.9)["cast"]["ann"]["drawing"]) == "front" and String(mid["cast"]["ann"]["drawing"]) == "side",
		"her drawing held to the next key")
	_check(is_equal_approx(float(k.at(2.99)["camera"]["zoom"]), 1.0) and is_equal_approx(float(k.at(3.0)["camera"]["zoom"]), 0.5),
		"the camera's zoom jumps where two keys share a time")
	_check(is_equal_approx(float(mid["cast"]["ann"]["ground"]), float(CartoonKeys.PROPERTIES["ground"]["default"]))
		and is_equal_approx(float(mid["camera"]["y"]), 0.5), "where no channel says, the default")

	# LAYERS
	_check(is_equal_approx(float(mid["cast"]["ann"]["bones"]["head"]), 14.0), "a held head with a nod layer adds up (%s)"
		% mid["cast"]["ann"]["bones"]["head"])
	_check(is_equal_approx(float(mid["cast"]["bo"]["bob"]), 0.02), "a layer with no base adds to the default")
	_check(String(mid["cast"]["bo"]["facing"]) == "right" and Array(k.errors).any(func(e: String) -> bool:
		return e.begins_with("bo.facing+oops")), "CONTROL: a choice is never layered, and that is said")

	# TWOS
	var between := k.at(1.0 + 0.5 / CartoonKeys.DRAWN)
	_check(is_equal_approx(float(between["cast"]["ann"]["x"]), 0.4), "between two drawings, the earlier drawing's x (%s)"
		% between["cast"]["ann"]["x"])
	_check(float(k.at(0.5 + 0.5 / CartoonKeys.DRAWN)["camera"]["x"]) > 0.5 + 0.2 / CartoonKeys.DRAWN,
		"CONTROL: the camera is read at the moment itself")

	# UNKNOWN
	_check(Array(k.errors).any(func(e: String) -> bool: return e.begins_with("bo.colour")) and k.cast() == PackedStringArray(["ann", "bo"]),
		"an unknown property is said and left out, the rest read: %s" % [k.errors])

	# MERGED
	var m := CartoonKeys.merged({"ann.x": [{"t": 0.0, "v": 0.2}], "ann.bone.head+nod": [{"t": 0.0, "v": 4.0}]},
		{"ann.x": [{"t": 0.0, "v": 0.9}]})
	_check(float((m["ann.x"] as Array)[0]["v"]) == 0.9 and m.has("ann.bone.head+nod"),
		"a channel the author keyed replaces the one made; the rest are kept")

	if _fails.is_empty():
		print("cartoon_keys_unit: ALL OK")
		quit(0)
	else:
		for f: Variant in _fails:
			print("cartoon_keys_unit: FAIL  " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
