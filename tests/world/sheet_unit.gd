extends "res://tests/unit_ok_case.gd"

## sheet_unit - a sheet's bend as a law ([Sheet]), worked on the processor ([method Sheet.at]), without a renderer. It holds:
##
## - every bend of data/bends/ and the fixtures' flex and thirds is not refused;
## - the leaf, the flex and the thirds keep the paper's length at five turns, to a tenth of a millimeter (control: a bend
##   whose `at` is `1.5 * run` stretches it);
## - the leaf lies flat on its spine's right at turn 0 and on its left at turn 1 (control: at turn 0.5 it stands up);
## - a book's leaf lies along its section's line ([method BoundSection.line]) for a thin block, a thick one near its end and a leaf
##   mid-turn, bowed, to a millionth of a page (control: its first arc left out, it strays); mirrored, its mesh is cut the other
##   way round and its pictures read as they did (control: not mirrored);
## - the pad's page lies flat on the pad at turn 0; at turn 1 its foot is under the pad and nothing lies under the desk; at turn
##   0.2 its right corner is higher than its left (control: at turn 0 they are level);
## - refused, with why: a term past the longest, a term reading a step before, a term calling noise, nine arcs, an arc naming
##   no term, an arc naming a term worked after the walk, a number named as a handed name, a number defaulting outside its
##   range (control: each put right is not);
## - the sheet's source holds none of a bend's own names, only slots (control: the flat source holds no `arc_on` call);
## - a sheet made of pad_turn with nothing set reads its defaults; a number set past its range is held to the range's end
##   (control: inside, the value itself).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=sheet_unit`)

const PAGE := Vector2(0.2159, 0.2794)


func _initialize() -> void:
	print("sheet_unit")
	var bends := {}
	for nm: String in Data.keys("bends"):
		bends[nm] = Data.read("bends", nm)
	for nm: String in ["flex", "thirds"]:
		bends[nm] = _fixture(nm)
	var refused := PackedStringArray()
	for nm: String in bends:
		if not Sheet.why_not(bends[nm]).is_empty():
			refused.append("%s: %s" % [nm, Sheet.why_not(bends[nm])])
	_ok(refused.is_empty() and bends.has("pad_turn") and bends.has("leaf"),
		"every bend of data/bends/ and the fixtures is not refused (%s)" % "; ".join(refused))
	var worst := 0.0
	for nm: String in ["leaf", "flex", "thirds"]:
		for turn: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			worst = maxf(worst, _stretch(bends[nm], turn, Vector2(0.15, 0.22)))
	_ok(worst < 0.0001, "the leaf, the flex and the thirds keep the paper's length (%.6f m off at worst)" % worst)
	var stretched: Dictionary = bends["leaf"].duplicate(true)
	(stretched["terms"] as Array)[2] = {"name": "at", "formula": "1.5 * run"}
	_ok(_stretch(stretched, 0.0, Vector2(0.15, 0.22)) > 0.01, "control: a bend whose `at` is 1.5 * run stretches it (%.3f m)"
		% _stretch(stretched, 0.0, Vector2(0.15, 0.22)))
	_leaf(bends["leaf"])
	_bound(bends["bound_leaf"])
	_pad(bends["pad_turn"])
	_refusals(bends["leaf"])
	var src := Sheet.source(bends["pad_turn"])
	var named := PackedStringArray()
	var from := src.find("vec3 own_bend")
	var body := src.substr(from, src.find("\n}", from) - from)
	for row: Dictionary in bends["pad_turn"]["terms"]:
		if RegEx.create_from_string("(?<![.\\w])%s\\b" % String(row["name"])).search(body) != null:
			named.append(String(row["name"]))
	_ok(named.is_empty() and src.contains("arc_on(w, far"), "the source holds none of the pad's own names (%s)"
		% ", ".join(named))
	_ok(not Sheet.source({}).contains("w = arc_on("), "control: the flat source walks no line")
	_takes(bends["pad_turn"])
	quit(1 if _fails > 0 else 0)


func _fixture(nm: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/bends/%s.json" % nm))


## How far the paper's length along its line, walked point to point at [param turn], is from the sheet's own (meters).
func _stretch(bend: Dictionary, turn: float, size: Vector2) -> float:
	var length := String(bend["along"]) == "length"
	var worst := 0.0
	for across: float in [0.1, 0.5, 0.9]:
		var walked := 0.0
		var last := Vector3.ZERO
		for k in 401:
			var f := float(k) / 400.0
			var p := Sheet.at(bend, Vector2(across, f) if length else Vector2(f, across), turn, size)
			if k > 0:
				walked += p.distance_to(last)
			last = p
		worst = maxf(worst, absf(walked - (size.y if length else size.x)))
	return worst


## The leaf on its spine (its left edge at x 0): over to the left at turn 1, standing at 0.5.
func _leaf(leaf: Dictionary) -> void:
	var size := Vector2(0.15, 0.22)
	var far0 := Sheet.at(leaf, Vector2(1.0, 0.5), 0.0, size)
	var far1 := Sheet.at(leaf, Vector2(1.0, 0.5), 1.0, size)
	var mid := Sheet.at(leaf, Vector2(1.0, 0.5), 0.5, size)
	_ok(far0.distance_to(Vector3(0.15, 0.0, 0.0)) < 1e-4 and far1.distance_to(Vector3(-0.15, 0.0, 0.0)) < 1e-4,
		"the leaf's free edge lies on its spine's right at turn 0 and its left at turn 1 (%s, %s)" % [far0, far1])
	_ok(mid.y > 0.05, "control: half over it stands up (%.3f m)" % mid.y)


## A book's leaf against its section's line, and cut for a left page and a right.
func _bound(leaf: Dictionary) -> void:
	var worst := 0.0
	var stray := 0.0
	var past := 0.006
	for c: Array in [[Vector2(0.012, 0.047), 0.0, 0.0], [Vector2(0.31, 0.02), 0.0, 0.0], [Vector2(0.1, 0.2), 0.4, 1.0],
		[Vector2(0.1, 0.2), 0.85, 0.25]]:
		var thick: Vector2 = c[0]
		var crest := BoundSection.crest_of(thick.x, thick.y)
		var left := BoundSection.turned(BoundSection.roll_of(thick.x, crest))
		var roll := BoundSection.roll_of(thick.y, crest).lerp(left, float(c[1]))
		var told := {"leaves": roll.x, "rolls": roll.y, "near": roll.z, "rest": roll.w, "spine": 0.02, "bow": c[2], "past": past}
		for k in 21:
			var s := float(k) / 20.0
			var line := (BoundSection.line(s, roll, float(c[2])) - Vector2(past, 0.0)).rotated(PI * float(c[1])) \
				+ Vector2(0.0, 0.02)
			var p := Sheet.at(leaf, Vector2(s, 0.5), float(c[1]), Vector2(1.0, 1.4), told)
			worst = maxf(worst, Vector2(p.x, p.y).distance_to(line))
			var q := Sheet.at(leaf, Vector2(s, 0.5), float(c[1]), Vector2(1.0, 1.4), told.merged({"near": 0.0}, true))
			stray = maxf(stray, Vector2(q.x, q.y).distance_to(line))
	_ok(worst < 1e-6 and stray > 0.01, "a book's leaf lies along its section's line (%.8f off; control, its first arc gone, %.3f)"
		% [worst, stray])
	var cuts := PackedFloat32Array([0.0, 0.1, 0.3, 1.0])
	var firsts: Array = []
	for other: bool in [false, true]:
		var sheet := Sheet.made(Vector2(1.0, 1.4), leaf, null, null, Color.WHITE, Sheet.THROUGH, 0.0, true)
		if other:
			Sheet.mirrored(sheet)
		Sheet.cut(sheet, cuts, 2)
		var arrays := sheet.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		firsts.append([snappedf(uv[0].x, 0.001), snappedf(uv[1].x, 0.001), snappedf(uv[2].x, 0.001), uv.size()])
		sheet.free()
	_ok(str(firsts) == str([[0.0, 0.1, 0.3, 12], [0.0, 0.7, 0.9, 12]]),
		"a sheet is cut where it is told from the edge its line starts at (%s)" % str(firsts))


## The pad's page at turn 0, 1 and 0.2, told where the pad is by its defaults.
func _pad(pad: Dictionary) -> void:
	var d := Terms.taken(pad["takes"], {})
	var flat := 0.0
	for k in 11:
		flat = maxf(flat, absf(Sheet.at(pad, Vector2(0.5, float(k) / 10.0), 0.0, PAGE).y - float(d["root"])))
	_ok(flat < 1e-5, "at turn 0 the page lies on the pad (%.6f m off at worst)" % flat)
	var foot := Sheet.at(pad, Vector2(0.5, 1.0), 1.0, PAGE)
	var lowest := INF
	for k in 41:
		for c: float in [0.0, 0.5, 1.0]:
			lowest = minf(lowest, Sheet.at(pad, Vector2(c, float(k) / 40.0), 1.0, PAGE).y)
	_ok(foot.y < 0.0 and foot.z > float(d["rear"]) and foot.z < float(d["foot"]) and lowest >= -float(d["thick"]) - 0.0004,
		"turned, its foot is tucked under the pad (%s) and nothing lies under the desk (%.4f m)" % [foot, lowest])
	var right := Sheet.at(pad, Vector2(1.0, 0.8), 0.2, PAGE).y
	var left := Sheet.at(pad, Vector2(0.0, 0.8), 0.2, PAGE).y
	_ok(right > left + 0.001, "at turn 0.2 its right corner is ahead of its left (%.4f over %.4f m)" % [right, left])
	var r0 := Sheet.at(pad, Vector2(1.0, 0.8), 0.0, PAGE).y
	var l0 := Sheet.at(pad, Vector2(0.0, 0.8), 0.0, PAGE).y
	_ok(is_equal_approx(r0, l0), "control: at turn 0 they are level (%.4f, %.4f)" % [r0, l0])


## Each refusal with why, and the same bend put right.
func _refusals(leaf: Dictionary) -> void:
	var arcs9: Array = []
	for k in 9:
		arcs9.append({"curl": "curl"})
	var cases := {
		"a long term": [["terms", 1,
			{"name": "curl", "formula": "-2.2 * sin(a) / wide + 0 * turn + 0 * turn + 0 * turn + 0 * turn"}],
			["terms", 1, {"name": "curl", "formula": "-2.2 * sin(a) / wide"}]],
		"a step before": [["terms", 1, {"name": "curl", "formula": "was_a + 1"}],
			["terms", 1, {"name": "curl", "formula": "a + 1"}]],
		"noise": [["terms", 1, {"name": "curl", "formula": "noise(turn)"}],
			["terms", 1, {"name": "curl", "formula": "sin(turn)"}]],
		"nine arcs": [["arcs", -1, arcs9], ["arcs", -1, arcs9.slice(0, 8)]],
		"an arc naming nothing": [["arcs", -1, [{"curl": "bow"}]], ["arcs", -1, [{"curl": "curl"}]]],
		"an arc naming a late term": [["arcs", -1, [{"curl": "at"}]], ["arcs", -1, [{"curl": "a"}]]],
		"a handed number": [["takes", -1, {"run": {"label": "R", "type": "number", "default": 0.0, "range": [0.0, 1.0]}}],
			["takes", -1, {"lift": {"label": "R", "type": "number", "default": 0.0, "range": [0.0, 1.0]}}]],
		"a default outside": [["takes", -1, {"lift": {"label": "L", "type": "number", "default": 2.0, "range": [0.0, 1.0]}}],
			["takes", -1, {"lift": {"label": "L", "type": "number", "default": 0.5, "range": [0.0, 1.0]}}]]}
	var through := PackedStringArray()
	var kept := PackedStringArray()
	for nm: String in cases:
		var bad := _with(leaf, cases[nm][0])
		var good := _with(leaf, cases[nm][1])
		if Sheet.why_not(bad).is_empty():
			through.append(nm)
		if not Sheet.why_not(good).is_empty():
			kept.append("%s (%s)" % [nm, Sheet.why_not(good)])
	_ok(through.is_empty(), "refused with why: %s (let through: %s)" % [", ".join(PackedStringArray(cases.keys())),
		", ".join(through)])
	_ok(kept.is_empty(), "control: each put right is not refused (%s)" % ", ".join(kept))


func _with(bend: Dictionary, change: Array) -> Dictionary:
	var out := bend.duplicate(true)
	if int(change[1]) >= 0:
		(out[change[0]] as Array)[int(change[1])] = change[2]
	else:
		out[change[0]] = change[2]
	return out


## A bend's numbers: defaults on a sheet nobody sets, set values held to the range.
func _takes(turn: Dictionary) -> void:
	var sheet := Sheet.made(PAGE, turn)
	var m := sheet.material_override as ShaderMaterial
	var names := Sheet.names_of(turn)
	var want := Terms.taken(turn["takes"], {})
	var st: PackedFloat32Array = m.get_shader_parameter("st")
	var defaults := names.size() == 8
	for k in names.size():
		defaults = defaults and is_equal_approx(st[k], float(want[names[k]]))
	_ok(defaults, "a pad's page with nothing set reads the turn's defaults (%s)" % str(st))
	var loop := names.find("loop")
	Sheet.state(sheet, "loop", 9.0)
	var held := float((m.get_shader_parameter("st") as PackedFloat32Array)[loop])
	Sheet.state(sheet, "loop", 0.01)
	var kept := float((m.get_shader_parameter("st") as PackedFloat32Array)[loop])
	_ok(is_equal_approx(held, 0.05), "a number set past its range is held to its end (%.3f)" % held)
	_ok(is_equal_approx(kept, 0.01), "control: inside its range it is the value set (%.3f)" % kept)
	sheet.free()
