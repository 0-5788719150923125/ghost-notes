extends "res://tests/unit_ok_case.gd"

## pen_lines_unit - lines set on a page as a pen writes them ([PenLines]): a card of two lines and a plan to sketch, on a page a
## hand's width across.
##
## - A line is an action on its words, in order, its ink where they were set, the right page's moved past the left's; a note with
##   no spoken words keeps to the rest before its word.
## - A run of underlined words is one stroke (control: with a word between them, two); a bold line's nib is the row's wider.
## - A sketch is swept in as many rows as the row says, and takes the same ink whatever its size.
## - A leaf turns where a spread begins, and nowhere else.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=pen_lines_unit`)

const ROW := {"bold": 3.0, "sweep": 20.0, "rows": [2, 8], "sketch_ink": 2.0}


func _init() -> void:
	var out := _written([_line(0, 60.0, [["Two", true], ["eggs", true], ["today", false]]),
		{"kind": "line", "page": 1, "at": Vector2(30, 90), "fs": 20.0, "text": "9:15", "after": 3},
		_line(1, 90.0, [["One", true], ["more", false], ["egg", true]], true),
		{"kind": "sketch", "page": 2, "rect": Rect2(20, 40, 200, 100), "key": "plan", "after": 6},
		{"kind": "sketch", "page": 2, "rect": Rect2(20, 200, 800, 400), "key": "large", "after": 6}])
	var acts: Array = out["actions"]
	var unders := func(i: int) -> int:
		return ((out["strokes"][acts[i]["id"]] as Dictionary)["strokes"] as Array).filter(
			func(s: Dictionary) -> bool: return String(s["name"]) == "under").size()
	_ok(acts.size() == 5 and Array(acts[0]["own"]) == [0, 1, 2] and int(acts[2]["after"]) == 3 and int(acts[2]["span"]) == 3
		and not (acts[1] as Dictionary).has("own") and int(acts[1]["after"]) == 3, "each line on its words, a note on none")
	_ok((acts[0]["at"] as Vector2).x == 30.0 and (acts[2]["at"] as Vector2).x == 330.0, "the right page's ink is past the left's")
	_ok(int(unders.call(0)) == 1 and int(unders.call(2)) == 2, "a run of words has one line under it (control: apart, two)")
	var nib := func(i: int) -> float:
		return float((((out["strokes"][acts[i]["id"]] as Dictionary)["strokes"] as Array)[0] as Dictionary)["width"])
	_ok(is_equal_approx(float(nib.call(2)), float(nib.call(0)) * 3.0), "a bold line's nib is wider")
	var off := 0.0
	for st: Dictionary in (out["strokes"][acts[0]["id"]] as Dictionary)["strokes"]:
		if int(st["k"]) == 2 and String(st["name"]) == "letter":
			for p in st["points"] as PackedVector2Array:
				off = maxf(off, 160.0 - (30.0 + p.x * float(acts[0]["k"]) * Handwriting.PX_PER_PT))
	_ok(off < 4.0, "a word's ink is where it was set (%.1f px before it at the most)" % off)
	_ok(int(acts[3]["rows"]) == 5 and int(acts[4]["rows"]) == 8,
		"a sketch is swept by its height, within the row's least and most")
	_ok(absf(float(acts[3]["write"]) - float(acts[4]["write"])) < float(acts[3]["write"]) * 0.5,
		"one takes about the ink of another (%.2f and %.2f s)" % [acts[3]["write"], acts[4]["write"]])
	_ok(acts.map(func(a: Dictionary) -> bool: return a["turn"]) == [false, false, false, true, false], "a leaf turns where a spread begins")
	quit(0 if _fails == 0 else 1)


func _written(lines: Array) -> Dictionary:
	var pen := PenLines.new(ROW, "patrick", HandDrift.new({"slope": 0.0, "slope_vary": 0.0}, 5, 30.0, 30.0), {}, "card")
	pen.wide = 300.0
	return pen.written(lines)


var _said := 0


## A line of [param words] (`[text, underlined]`) 65 px apart, its spoken words counted on from the last line's.
func _line(page: int, y: float, words: Array, bold := false) -> Dictionary:
	var out: Array = []
	for w: Array in words:
		out.append({"text": String(w[0]), "x": 65.0 * float(out.size()), "under": bool(w[1]), "index": _said,
			"norm": String(w[0]).to_lower()})
		_said += 1
	return {"kind": "line", "page": page, "at": Vector2(30, y), "fs": 20.0, "words": out, "bold": bold}
