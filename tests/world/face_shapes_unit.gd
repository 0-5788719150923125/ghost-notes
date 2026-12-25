extends "res://tests/unit_ok_case.gd"

## face_shapes_unit - a face's shapes as rows ([FaceShapes]), without a renderer. It holds:
##
## - a row of formulas is worked for each copy as the formulas say, its terms before it; worked many times, by the made script,
##   to the same numbers (control: another formula, another number);
## - an item of a list its owner fills hands its numbers by name, and its texts fill the braces in the row's words; a whole number
##   is said without a point;
## - refused, with why: a formula that names nothing handed, a term named as a function, a list the layer does not take, a pair
##   of one number, a name taken twice (control: the same layer put right is not);
## - filled: a name it does not take changes nothing, what it holds already changes nothing, another value does;
## - every face of data/faces/ is not refused.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=face_shapes_unit`)
##
## Group: figures

const TICKS := {"kind": "shapes", "takes": {"reach": 30.0, "many_of": 5, "marks": [{"at_x": 2.0, "said": "north"}]},
	"terms": [["turned", "rad(90 * i)"]],
	"shapes": [{"shape": "line", "many": "many_of", "terms": [["x", "cos(turned) * reach"]], "at": ["x", "w / 2"], "to": [0, 0]},
		{"shape": "words", "each": "marks", "at": ["at_x * 2", "r1"], "text": "{said} {at_x}"}]}


func _initialize() -> void:
	print("face_shapes_unit")
	_ok(FaceShapes.why_not(TICKS).is_empty(), "a layer of rows is not refused (%s)" % FaceShapes.why_not(TICKS))
	var f := FaceShapes.of(TICKS, Vector2(100, 50))
	var line := f._shapes[0]
	var slow := _at(f, line, 2.0)
	line.made = Terms.fast(line.code, line.slots)
	var fast := _at(f, line, 2.0)
	_ok(slow.is_equal_approx(Vector2(-30, 50)) and _at(f, line, 4.0).is_equal_approx(Vector2(30, 50)),
		"each copy's numbers are its formulas' (%s)" % str(slow))
	_ok(fast == slow, "the made script works the same numbers, to the bit")

	var words := f._shapes[1]
	var item := {"at_x": 2.0, "said": "north"}
	var v := f._worked(words, {"at_x": 2.0, "r1": 0.5})
	_ok(is_equal_approx(v[words.at["at0"]], 4.0) and f._said(words, v, item, 0) == "north 2",
		"an item hands its numbers and fills its words (\"%s\")" % f._said(words, v, item, 0))

	var bad := {
		"a formula of no name": {"shape": "circle", "r": "reach * wide"},
		"a term named as a function": {"shape": "circle", "terms": [["deg", "1"]]},
		"a list it does not take": {"shape": "circle", "each": "planes"},
		"a pair of one": {"shape": "circle", "at": [4]},
		"a name taken twice": {"shape": "circle", "terms": [["reach", "1"]]}}
	var through := PackedStringArray()
	for k: String in bad:
		var layer := TICKS.duplicate()
		layer["shapes"] = [bad[k]]
		if FaceShapes.why_not(layer).is_empty():
			through.append(k)
	_ok(through.is_empty(),
		"refused with why: %s (let through: %s)" % [", ".join(PackedStringArray(bad.keys())), ", ".join(through)])
	var right := TICKS.duplicate()
	right["shapes"] = [{"shape": "circle", "r": "reach * w"}]
	_ok(FaceShapes.why_not(right).is_empty(), "control: the same row put right is not refused")

	_ok(not f.fill({"wide": 3}) and not f.fill({"reach": 30.0}) and f.fill({"reach": 31.0}),
		"filled: an unknown name and the value it holds change nothing, another value does")

	var refused := PackedStringArray()
	for nm in Data.keys("faces"):
		var why := Faces.why_not(Data.read("faces", nm))
		if not why.is_empty():
			refused.append("%s: %s" % [nm, why])
	_ok(refused.is_empty(), "every face of data/faces/ is not refused (%s)" % "; ".join(refused))
	quit(1 if _fails > 0 else 0)


func _at(f: FaceShapes, s: FaceShapes._Shape, i: float) -> Vector2:
	var v := f._worked(s, {"i": i, "w": 100.0, "reach": 30.0})
	return Vector2(v[s.at["at0"]], v[s.at["at1"]])
