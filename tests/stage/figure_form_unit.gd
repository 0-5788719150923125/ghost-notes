extends "res://tests/unit_ok_case.gd"

## figure_form_unit - a piece sculpted from a form's measures ([FigureForm], data/figures/forms/).
##
##   a unit of tests/stage/stage_units_check.gd (`-- --only=figure_form_unit`)
##
## - THE SHIPPED FORMS COMPILE, and a form's formula naming what it may not is a fault, as is a name of its own hiding a joint's
##   (CONTROL: the same formula on a name it may use is none).
## - A FORM PIECE IS MADE WHOLE: its strokes, the form's piece fields and the face's shapes it brings (CONTROL: a piece with its
##   own strokes is left as written, and a shape the face writes is kept over the form's).
## - A MEASURE MOVES WHAT IT NAMES, BY ITSELF: the skull's top stands `crown` over the eyes (CONTROL: the chin's measure leaves
##   it).
## - UNSET MEASURES ARE DRAWN FROM THE SEED inside their roll, a set one kept and held to its range (CONTROL: one seed draws the
##   same).
## - PAINT LAID ON A LANDMARK FOLLOWS ITS JOINT (CONTROL: paint laid at a place stays there).
## - A BUILD SETS A FORM PIECE'S FIRST MEASURES: the plain torso fitted wider has wider hips (CONTROL: the plain build leaves
##   them).
## - THE HEAD STAGE LISTS ITS FORM'S MEASURES (CONTROL: the body stage does not, listing the body's forms' own).


func _initialize() -> void:
	print("figure_form_unit")
	for n: String in FigureForm.names():
		_ok(FigureForm.faults(n).is_empty(), "the shipped form %s compiles: %s" % [n, str(FigureForm.faults(n))])
	var bad := FigureForm._compiled({"measures": {"w": {"default": 1.0}}, "derived": {"k": "w * nowhere"}, "strokes": []})
	var good := FigureForm._compiled({"measures": {"w": {"default": 1.0}}, "derived": {"k": "w * head_y"}, "strokes": []})
	_ok(not (bad["faults"] as PackedStringArray).is_empty(), "a formula naming what it may not is a fault: %s"
		% str(bad["faults"]))
	_ok((good["faults"] as PackedStringArray).is_empty(), "CONTROL: one naming a joint is none: %s" % str(good["faults"]))
	var hiding := FigureForm._compiled({"measures": {"w": {"default": 1.0}}, "derived": {"chest_x": "w * 2"}, "strokes": []})
	_ok(not (hiding["faults"] as PackedStringArray).is_empty(), "a derived name hiding a joint's is a fault: %s"
		% str(hiding["faults"]))

	var plain := FigureLibrary.plain()
	var at := _head_at(plain)
	var formed := plain.duplicate(true)
	var head: Dictionary = formed["pieces"][at]
	for k: String in ["strokes", "binds", "tints", "marks"]:
		head.erase(k)
	head["form"] = "head"
	var face: Dictionary = formed["face"]
	var shapes: Dictionary = face["shapes"]
	var kept: Variant = shapes.values()[0]
	var kept_name: String = shapes.keys()[0]
	face["shapes"] = {kept_name: kept}
	var full := FigureForm.expanded(formed)
	var made: Dictionary = full["pieces"][at]
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FigureForm.DIR + "head.json"))
	_ok((made["strokes"] as Array).size() == (raw["strokes"] as Array).size() and made.has("marks") and made.has("binds")
		and made.get("fit") == "head", "a form piece is made whole: %d strokes, its marks and binds"
			% (made.get("strokes", []) as Array).size())
	var got_shapes: Dictionary = (full["face"] as Dictionary)["shapes"]
	_ok(got_shapes.size() == (raw["face"]["shapes"] as Dictionary).size() + (0 if raw["face"]["shapes"].has(kept_name) else 1),
		"and the face gains the form's shapes: %d" % got_shapes.size())
	_ok(deep_eq(got_shapes[kept_name], kept), "CONTROL: a shape the face writes is kept over the form's")
	var own := FigureForm.expanded(plain)
	_ok(deep_eq(own["pieces"][at], plain["pieces"][at]), "CONTROL: a piece with its own strokes is left as written")

	var eye := float(FigureForm.names_of(formed)["eye_l_y"])
	var base := _top(full, at)
	var crown := float(FigureForm.measures_of(head)["crown"])
	_ok(absf(base - (eye + crown)) < 0.01, "the skull's top stands crown over the eyes: %.2f, %.2f" % [base - eye, crown])
	head["measures"] = {"crown": crown + 2.0}
	var taller := _top(FigureForm.expanded(formed), at)
	_ok(absf(taller - base - 2.0) < 0.01, "two more of crown raise it two: %.2f" % (taller - base))
	head["measures"] = {"chin_drop": 16.0}
	_ok(absf(_top(FigureForm.expanded(formed), at) - base) < 0.001, "CONTROL: the chin's measure leaves the top")

	var rows: Dictionary = FigureForm.form("head")["measures"]
	var a := FigureForm.measures_of({"form": "head", "seed": 3})
	var b := FigureForm.measures_of({"form": "head", "seed": 11})
	var inside := true
	for k: Variant in a:
		if rows.has(k) and rows[k].has("roll"):
			var r: Array = rows[k]["roll"]
			inside = inside and float(a[k]) >= float(r[0]) - 0.001 and float(a[k]) <= float(r[1]) + 0.001
	_ok(inside and not deep_eq(a, b), "unset measures are drawn from the seed inside their roll")
	var set := FigureForm.measures_of({"form": "head", "seed": 3, "measures": {"nose_length": 5.0, "crown": 99.0}})
	_ok(is_equal_approx(float(set["nose_length"]), 5.0) and is_equal_approx(float(set["crown"]), float(rows["crown"]["max"])),
		"a set measure is kept, and held to its range")
	_ok(deep_eq(a, FigureForm.measures_of({"form": "head", "seed": 3})), "CONTROL: one seed draws the same")

	var at_plain: Dictionary = plain["measured"]
	var wide := FigureFit.fitted(plain, {"girth": float(at_plain["girth"]) * 1.4, "eye": float(at_plain["eye"])})
	var torso := _piece(wide, "torso")
	var hips_w := float(FigureForm.measures_of(torso)["hip_width"])
	var same := FigureForm.measures_of(_piece(FigureFit.fitted(plain, at_plain), "torso"))
	_ok(not torso.has("strokes") and absf(hips_w - 30.0 * 1.4) < 0.01,
		"a build sets a form piece's first measures: a build 1.4 as wide makes the hips %.1f across" % hips_w)
	_ok(is_equal_approx(float(same["hip_width"]), 30.0), "CONTROL: the plain build leaves them: %.1f" % float(same["hip_width"]))

	var painted := plain.duplicate(true)
	var hd: Dictionary = painted["pieces"][at]
	hd["tints"] = [{"at": {"joint": "eye_l", "off": [0, -2, 0]}, "r": 1.0, "color": "#ff0000"},
		{"at": [3.2, 152.5, 7.0], "r": 1.0, "color": "#00ff00"}]
	var raised := painted.duplicate(true)
	var eye_at: Array = (raised["joints"] as Dictionary)["eye_l"]
	(raised["joints"] as Dictionary)["eye_l"] = [eye_at[0], float(eye_at[1]) + 5.0, eye_at[2]]
	var t0: Array = (FigureForm.expanded(painted)["pieces"][at] as Dictionary)["tints"]
	var t1: Array = (FigureForm.expanded(raised)["pieces"][at] as Dictionary)["tints"]
	_ok(absf(float(t0[0]["at"][1]) - (float(eye_at[1]) - 2.0)) < 0.001
		and absf(float(t1[0]["at"][1]) - float(t0[0]["at"][1]) - 5.0) < 0.001,
		"paint laid on a landmark follows its joint: %.1f, then %.1f with the eye 5 higher" % [float(t0[0]["at"][1]),
			float(t1[0]["at"][1])])
	_ok(is_equal_approx(float(t1[1]["at"][1]), 152.5), "CONTROL: paint laid at a place stays there")

	var tools := FigureTools.new()
	var said := String(tools._stage({"name": "head"}).get("text", ""))
	_ok(said.contains("`crown`") and said.contains("\"form\": \"head\""), "the head stage lists its form's measures")
	var body := String(tools._stage({"name": "body"}).get("text", ""))
	_ok(not body.contains("`crown`") and body.contains("`hip_width`") and body.contains("`calf`"),
		"CONTROL: the body stage does not; it lists the body's forms' own")
	print("figure_form_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _piece(spec: Dictionary, name: String) -> Dictionary:
	for p: Dictionary in (spec["pieces"] as Array):
		if String(p.get("name", "")) == name:
			return p
	return {}


func _head_at(spec: Dictionary) -> int:
	for i in (spec["pieces"] as Array).size():
		if String((spec["pieces"][i] as Dictionary).get("fit", "")) == "head":
			return i
	return -1


# The top of the made head's skull: its cranium stroke's.
func _top(spec: Dictionary, at: int) -> float:
	for s: Dictionary in ((spec["pieces"][at] as Dictionary)["strokes"] as Array):
		if String(s.get("what", "")) == "cranium":
			return float((s["points"] as Array)[0][1]) + float((s["size"] as Array)[1]) * 0.5
	return NAN


func deep_eq(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
