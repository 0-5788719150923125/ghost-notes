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
## - A STYLE'S MEASURES SHAPE WHAT IT MAKES (data/figures/garments.json, hair.json): a surcoat's `hem` set to the ankle falls
##   lower than its default, and one set past its range is held to it; a hair style's formulas read the length set and keep no
##   measure's name. CONTROL: a measure the style has no row for leaves it as its default makes it.
## - A MEASURE IN CENTIMETERS MOVES ITS FORM BY ABOUT ITS AMOUNT: each one of every form, half a centimeter from its default,
##   moves what its piece is made of by at least LEAST_GAIN of that (a width across, half on each side) - `bust`, `back` and
##   `seat` a centimeter a centimeter over their defaults. CONTROL: `bust` under its default, easing to flat, moves less.
## - EVERY STAGE IS READ WHOLE: each stage's text, and each part of how a thing is written (`stage`'s `part`), is under
##   READ_WHOLE bytes, the parts together the whole language. CONTROL: the whole language at once is not.
## - BROWS TAKE THEIR COLOR: the head's hair's, a little darker, or the face's `brows` color over it. CONTROL: a head with
##   neither keeps its form's.


## The most a tool's reply may be, bytes, and be read whole: past it the agent's own client cuts it to a preview.
const READ_WHOLE := 20000
## The least a form's centimeters measure moves what it makes, for each centimeter: a width across moves each side by half.
const LEAST_GAIN := 0.4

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
	var face: Dictionary = formed["face"]
	var kept := {"moves": [{"at": [0.0, 150.0, 8.0], "r": 1.0, "move": [0.0, 1.0, 0.0]}]}
	var kept_name := "mouthSmile"
	face["shapes"] = {kept_name: kept}
	var full := FigureForm.expanded(formed)
	var made: Dictionary = full["pieces"][at]
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FigureForm.DIR + "head.json"))
	_ok((made["strokes"] as Array).size() == (raw["strokes"] as Array).size() and made.has("binds") and made.has("wrap")
		and made.has("parts") and made.get("fit") == "head", "a form piece is made whole: %d strokes, its binds, wrap and parts"
			% (made.get("strokes", []) as Array).size())
	var got_shapes: Dictionary = (full["face"] as Dictionary)["shapes"]
	_ok(got_shapes.size() == (raw["face"]["shapes"] as Dictionary).size() + (0 if raw["face"]["shapes"].has(kept_name) else 1),
		"and the face gains the form's shapes: %d" % got_shapes.size())
	_ok(deep_eq(got_shapes[kept_name], kept), "CONTROL: a shape the face writes is kept over the form's")
	var written := plain.duplicate(true)
	written["pieces"][at] = {"name": "head", "fit": "head", "bones": ["head"],
		"strokes": [{"points": [[0.0, 155.0, 0.0]], "size": [16.0, 20.0, 18.0]}]}
	var own := FigureForm.expanded(written)
	_ok(deep_eq(own["pieces"][at], written["pieces"][at]), "CONTROL: a piece with its own strokes is left as written")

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

	var names_plain := FigureForm.names_of(FigureLibrary.plain())
	var weak := PackedStringArray()
	var gains := 0
	for fname: String in ["torso", "neck", "arms", "hand", "legs", "feet", "head"]:
		var form_rows: Dictionary = FigureForm.form(fname)["measures"]
		for k: Variant in form_rows:
			var row: Dictionary = form_rows[k]
			if String(row.get("type", "")) != "centimeters":
				continue
			var step := 0.5 if float(row["default"]) + 0.5 <= float(row["max"]) else -0.5
			var g := _gain(fname, String(k), float(row["default"]), step, names_plain)
			gains += 1
			if g < LEAST_GAIN:
				weak.append("%s %s %.2f" % [fname, k, g])
	var bust_up := _gain("torso", "bust", 7.0, 0.5, names_plain)
	_ok(weak.is_empty() and gains > 20 and absf(bust_up - 1.0) < 0.05,
		"every centimeters measure of the %d moves its form by at least %.1f of it, bust %.2f a centimeter: %s"
			% [gains, LEAST_GAIN, bust_up, ", ".join(weak)])
	var bust_down := _gain("torso", "bust", 7.0, -0.5, names_plain)
	_ok(bust_down < LEAST_GAIN, "CONTROL: bust under its default, easing to flat, moves %.2f a centimeter" % bust_down)

	var tools := FigureTools.new()
	var said := String(tools._stage({"name": "head"}).get("text", ""))
	_ok(said.contains("`crown`") and said.contains("\"form\": \"head\""), "the head stage lists its form's measures")
	var body := String(tools._stage({"name": "body"}).get("text", ""))
	_ok(not body.contains("`crown`") and body.contains("`hip_width`") and body.contains("`calf`"),
		"CONTROL: the body stage does not; it lists the body's forms' own")

	var longest := 0
	for k: Variant in FigureTools.STAGES:
		longest = maxi(longest, String(tools._stage({"name": String(k)}).get("text", "")).to_utf8_buffer().size())
	var parts := FigureDesign.thing_parts()
	var joined := PackedStringArray()
	for k: Variant in parts:
		var part := String(tools._stage({"name": "costume", "part": String(k)}).get("text", ""))
		longest = maxi(longest, part.to_utf8_buffer().size())
		joined.append(part)
	var whole := FigureDesign._thing_language()
	_ok(longest < READ_WHOLE and "\n\n".join(joined) == whole,
		"every stage and every part of how a thing is written is read whole: %d bytes at most, the %d parts the whole language"
			% [longest, parts.size()])
	_ok(whole.to_utf8_buffer().size() > READ_WHOLE, "CONTROL: the whole language at once is %d bytes"
		% whole.to_utf8_buffer().size())

	var names := FigureForm.names_of(FigureLibrary.plain())
	var hems := {}
	for one: Array in [["default", {}], ["ankle", {"hem": 1.0}], ["past", {"hem": 9.0}], ["edge", {"hem": 1.2}],
			["stray", {"nowhere": 3.0}]]:
		var worn := FigureForm.garment_piece({"name": "surcoat", "garment": "surcoat", "measures": one[1]}, names)
		hems[one[0]] = float((worn["garment"] as Dictionary)["hem"])
	_ok(hems["ankle"] < hems["default"] - 5.0, "a surcoat's hem set to the ankle falls to %.1f, below its default's %.1f"
		% [hems["ankle"], hems["default"]])
	_ok(is_equal_approx(hems["past"], hems["edge"]), "a hem set past its range is held to it: %.1f" % hems["past"])
	_ok(is_equal_approx(hems["stray"], hems["default"]), "CONTROL: a measure the surcoat has no row for leaves its hem at %.1f"
		% hems["stray"])
	var long := " ".join(_strings(FigureForm.hair_parts({"style": "long", "measures": {"length": 60}})))
	_ok(long.contains("60.00000") and not RegEx.create_from_string("\\b(length|volume|wave|spread|fan)\\b").search(long),
		"long hair's formulas read the length set and keep no measure's name")

	var browed := FigureLibrary.plain()
	var head_at := _head_at(browed)
	(browed["pieces"][head_at] as Dictionary)["hair"] = {"style": "short", "color": "#ddd8cf"}
	var dark := Color("#ddd8cf").darkened(0.12).to_html(false)
	_ok(_brows(FigureForm.expanded(browed), head_at) == dark, "brows take the hair's color, a little darker: %s"
		% _brows(FigureForm.expanded(browed), head_at))
	if not (browed.get("face") is Dictionary):
		browed["face"] = {}
	(browed["face"] as Dictionary)["brows"] = {"color": "#332211"}
	_ok(_brows(FigureForm.expanded(browed), head_at) == "#332211", "the face's brows color is kept over the hair's")
	var form_brows := ""
	for r: Dictionary in (FigureForm.form("head")["piece"] as Dictionary)["parts"]:
		if String(r.get("name", "")) == "brows":
			form_brows = String(r["color"])
	_ok(_brows(FigureForm.expanded(FigureLibrary.plain()), _head_at(FigureLibrary.plain())) == form_brows,
		"CONTROL: a head with no hair color and no brows color keeps its form's, %s" % form_brows)
	print("figure_form_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _piece(spec: Dictionary, name: String) -> Dictionary:
	for p: Dictionary in (spec["pieces"] as Array):
		if String(p.get("name", "")) == name:
			return p
	return {}


# Every string [param v] holds as a value, through its arrays and dictionaries (never a key).
# How far form [param fname]'s made piece moves (the most any of its numbers does) for each centimeter measure [param k] is
# moved by [param step] from [param from].
func _gain(fname: String, k: String, from: float, step: float, names: Dictionary) -> float:
	var a := FigureForm.piece_of({"name": fname, "form": fname, "measures": {k: from}}, names)
	var b := FigureForm.piece_of({"name": fname, "form": fname, "measures": {k: from + step}}, names)
	a.erase("measures")
	b.erase("measures")
	var x := _numbers(a)
	var y := _numbers(b)
	if x.size() != y.size():
		return INF
	var most := 0.0
	for i in x.size():
		most = maxf(most, absf(y[i] - x[i]))
	return most / absf(step)


# Every number in [param v], in order (a dictionary's by its keys sorted).
func _numbers(v: Variant) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if v is float or v is int:
		out.append(float(v))
	elif v is Array:
		for e: Variant in v:
			out.append_array(_numbers(e))
	elif v is Dictionary:
		var keys := (v as Dictionary).keys()
		keys.sort()
		for key: Variant in keys:
			out.append_array(_numbers(v[key]))
	elif v is Vector3:
		out.append_array(PackedFloat64Array([v.x, v.y, v.z]))
	return out


func _strings(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if v is String:
		out.append(v)
	elif v is Array:
		for x: Variant in v:
			out.append_array(_strings(x))
	elif v is Dictionary:
		for x: Variant in (v as Dictionary).values():
			out.append_array(_strings(x))
	return out


# The color of the brows part of made figure [param spec]'s piece [param at].
func _brows(spec: Dictionary, at: int) -> String:
	for r: Dictionary in ((spec["pieces"][at] as Dictionary).get("parts", []) as Array):
		if String(r.get("name", "")) == "brows":
			return String(r.get("color", ""))
	return ""


func _head_at(spec: Dictionary) -> int:
	for i in (spec["pieces"] as Array).size():
		if String(FigureForm.field(spec["pieces"][i] as Dictionary, "fit", "")) == "head":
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
