extends "res://tests/unit_case.gd"

## Does a page written by the work hold ([WorkInk], [SheetWriting.page], the `write` law; next/desk.md): which writes TeX lays
## out, how a record is written stroke by stroke, and how a sheet's writes become a page. No renderer, no TeX: the records are
## TeX's own answer, kept as the ink test's fixture (tests/world/ink_layout.json).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=page_ink_unit`)
##
## - Which writes TeX lays out: a `tex` (math, or a display environment set as one), a `draw` (a figure) and words with `$...$` in
##   them, each once whatever acts repeat it; words with no math never (the control).
## - A record is written as a hand writes it: the picture has ink, every point of it put down between 0 and 0.98, and a formula is
##   written left to right (the left third's ink is put down before the right third's) - the control, a record with no glyphs, has
##   none.
## - A sheet's writes are a page ([InkPicture]): the first write's ink is the picture's first item and the second's its second;
##   a few writes fit a sheet at their own size, and many run off it and are written smaller, said (`shrunk` - the
##   control: two writes are not). A line crossed out is drawn through the line it names, in its own share of the page's time, and
##   takes no room (the control: a strike at nothing draws nothing). Words in a hand are the hand's strokes ([Handwriting]) inside
##   their line's box, for a pen to follow; a typewriter's are set, with none (the control).
## - The law takes a formula and a drawing: `tex` and `draw` are kept; a `draw` that is no SVG is refused with a note; a write
##   that names nothing is refused (the control).

var _fails: Array = []
var _doc := {}


func _init() -> void:
	_doc = JSON.parse_string(FileAccess.get_file_as_string("res://tests/world/ink_layout.json"))
	for check: Variant in [_items, _record, _page, _law]:
		var done: Variant = (check as Callable).call()
		if done != true:
			_ok(false, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	if _fails.is_empty():
		print("page_ink_unit: ALL OK")
		quit(0)
	else:
		print("page_ink_unit: %d FAILURE(S)" % _fails.size())
		for f: Variant in _fails:
			print("   ", f)
		quit(1)


func _ok(cond: bool, what: String) -> void:
	print(("   ok   " if cond else "   FAIL ") + what)
	if not cond:
		_fails.append(what)


func _rec(id: String) -> Dictionary:
	for r: Variant in _doc["items"]:
		if String((r as Dictionary).get("id", "")) == id:
			return r
	return {}


func _items() -> bool:
	var acts := {"acts": [
		{"name": "a", "beat": 1,
			"tracks": [{"law": "write", "tex": "a^2 + b^2 = c^2"}, {"law": "write", "text": "Suppose $p$ is prime."}]},
		{"name": "b", "beat": 2, "tracks": [{"law": "write", "tex": "\\begin{align*} x &= 1 \\end{align*}"},
			{"law": "write", "draw": "<svg viewBox=\"0 0 360 100\"><line x1=\"0\" y1=\"0\" x2=\"10\" y2=\"10\"/></svg>"},
			{"law": "write", "tex": "a^2 + b^2 = c^2"}, {"law": "write", "text": "Milk and eggs"},
				{"law": "carry", "thing": "jar"}]}]}
	var items := WorkInk.items_of(acts)
	var modes: Array = items.map(func(i: Dictionary) -> String: return String(i["mode"]))
	_ok(modes == ["math", "text", "display", "figure"], "a formula, words with math, a display and a drawing, each once (%s)"
		% str(modes))
	_ok(not items.any(func(i: Dictionary) -> bool: return String(i["tex"]).contains("Milk")), "CONTROL: words with no math are never TeX's")
	_ok(WorkInk.item("tex", "x")["id"] == WorkInk.item("tex", "x")["id"] and WorkInk.item("tex", "x")["id"]
		!= WorkInk.item("text", "x")["id"],
		"an item's id is what it is: the same write the same id, another kind another")
	return true


## Record [param rec] written by the hand seeded 7 into a picture of its own, 4 pixels a TeX point (as a sheet's page draws it).
func _written_alone(rec: Dictionary) -> Image:
	var size := WorkInk.size_of(rec)
	var pic := InkPicture.new(int(ceil(size.x * 4.0)) + 6, int(ceil(size.y * 4.0)) + 6)
	pic.schedule(WorkInk.strokes_of(rec, 7, _doc.get("fonts", {})), Vector2(3.0, 3.0 + float(rec.get("h", 0.0)) * 4.0), 4.0, 0,
		InkPicture.SHEET_NIB)
	return pic.image()


func _record() -> bool:
	var img := _written_alone(_rec("logic"))
	var inked := 0
	var bad := 0
	var left := [0.0, 0]
	var right := [0.0, 0]
	for y in img.get_height():
		for x in img.get_width():
			var c := InkPicture.at(img, x, y)
			if c.x <= 0.0:
				continue
			inked += 1
			if c.y < -0.001 or c.y > 0.981:
				bad += 1
			if x < img.get_width() / 3:
				left = [float(left[0]) + c.y, int(left[1]) + 1]
			elif x > img.get_width() * 2 / 3:
				right = [float(right[0]) + c.y, int(right[1]) + 1]
	_ok(inked > 200 and bad == 0, "a record written has ink, every point put down between 0 and 0.98 (%d inked, %d out)"
		% [inked, bad])
	var lt := float(left[0]) / maxf(float(left[1]), 1.0)
	var rt := float(right[0]) / maxf(float(right[1]), 1.0)
	_ok(int(left[1]) > 0 and int(right[1]) > 0 and lt < rt, "a formula is written left to right (%.2f before %.2f)" % [lt, rt])
	var e := _written_alone({"id": "none", "w": 20.0, "h": 8.0, "d": 2.0, "glyphs": [], "rules": []})
	var any := false
	for y in e.get_height():
		for x in e.get_width():
			any = any or e.get_pixel(x, y).r > 0.0
	_ok(not any, "CONTROL: a record with nothing in it writes no ink")
	return true


func _page() -> bool:
	var room := Vector2(0.16, 0.22)
	var pic := SheetWriting.page([{"rec": _rec("pyth")}, {"rec": _rec("sum")}], room, 7, _doc.get("fonts", {}))
	var img: Image = pic["image"]
	var first := 0
	var second := 0
	var stray := 0
	var half := img.get_height() / 2
	for y in img.get_height():
		for x in img.get_width():
			var c := InkPicture.at(img, x, y)
			if c.x <= 0.0:
				continue
			if c.y < 1.0:
				first += 1
				stray += 1 if y > half else 0
			else:
				second += 1
	_ok(first > 0 and second > 0,
		"the first write is the page's first item, the second its second (%d, %d)" % [first, second])
	_ok(stray == 0, "the first write is the page's head: none of its ink is low on the page (%d)" % stray)
	_ok(not bool(pic["shrunk"]) and int(pic["count"]) == 2 and float(pic["sharp"]) == SheetWriting.SHARP,
		"two writes fit at their own size, the page's two items")
	var many: Array = []
	for i in 30:
		many.append({"rec": _rec("big")})
	_ok(bool(SheetWriting.page(many, room, 7, _doc.get("fonts", {}))["shrunk"]),
		"thirty writes run off a sheet and are written smaller, said")
	var struck := SheetWriting.page([{"rec": _rec("pyth")}, {"rec": _rec("sum")}, {"strike": 0}], room, 7, _doc.get("fonts", {}))
	var line: Dictionary = (struck["layout"]["items"] as Array)[0]
	var sim: Image = struck["image"]
	var late := 0
	var off_line := 0
	for y in sim.get_height():
		for x in sim.get_width():
			var c := InkPicture.at(sim, x, y)
			if c.x > 0.5 and c.y >= 2.0:
				late += 1
				var p := Vector2(float(x), float(y)) / (float(sim.get_width()) / (struck["layout"]["pt"] as Vector2).x)
				if p.y < float(line["y"]) - 1.0 or p.y > float(line["y"]) + float(line["h"]) + 1.0:
					off_line += 1
	_ok(late > 20 and off_line == 0, "a line crossed out is drawn through the line it names, last (%d inked, %d off it)"
		% [late, off_line])
	var nowhere := SheetWriting.page([{"rec": _rec("pyth")}, {"strike": -1}], room, 7, _doc.get("fonts", {}))
	var any_late := false
	for y in (nowhere["image"] as Image).get_height():
		for x in (nowhere["image"] as Image).get_width():
			var c := InkPicture.at(nowhere["image"] as Image, x, y)
			any_late = any_late or (c.x > 0.5 and c.y >= 1.0)
	_ok(not any_late, "CONTROL: a strike at nothing draws nothing")
	var words := SheetWriting.page([{"text": "Milk and eggs", "hand": "neat"}, {"rec": _rec("frac")}], room, 7,
		_doc.get("fonts", {}))
	_ok((words["image"] as Image).get_width() > 2, "words in a hand and a formula share a page")
	# Words a pen writes are the hand's strokes ([Handwriting]), for a pen to follow, inside their box; a typewriter's are set
	var laid: Dictionary = ((words["layout"] as Dictionary)["items"] as Array)[0]
	var inside := true
	for st: Variant in laid["strokes"]:
		for q in (st as Dictionary)["points"] as PackedVector2Array:
			var at := q + Vector2(float(laid["ox"]), float(laid["oy"]))
			inside = inside \
				and Rect2(float(laid["x"]) - 1.0, float(laid["y"]) - 1.0, float(laid["w"]) + 2.0, float(laid["h"])
				+ 4.0).has_point(at)
	_ok(not (laid["strokes"] as Array).is_empty() and inside,
		"words in a hand are written in the hand's strokes, inside their line's box (%d strokes)"
		% (laid["strokes"] as Array).size())
	var typed := SheetWriting.page([{"text": "Milk and eggs", "hand": "typed"}], room, 7)
	_ok((((typed["layout"] as Dictionary)["items"] as Array)[0]["strokes"] as Array).is_empty(),
		"CONTROL: a typewriter's words are set, with no strokes")
	var block := SheetWriting.words("Two lines\nof words", "quick", 3, 1.0, 0.0, true)
	_ok(int(block["lines"]) == 2 and float(block["seconds"]) > 0.5,
		"a hand's own lines stay its lines, written over time (%d lines, %.1f s)"
		% [int(block["lines"]), float(block["seconds"])])
	return true


func _law() -> bool:
	var notes := PackedStringArray()
	var tex := Motions.sanitize_law({"law": "write", "tex": "a^2 + b^2 = c^2"}, notes)
	_ok(String(tex.get("tex", "")) == "a^2 + b^2 = c^2" and String(tex.get("state", "")) == "written",
		"a write takes a formula (%s)" % str(tex))
	var svg := "<svg viewBox=\"0 0 360 100\"><line x1=\"0\" y1=\"0\" x2=\"10\" y2=\"10\"/></svg>"
	_ok(String(Motions.sanitize_law({"law": "write", "draw": svg}, notes).get("draw", "")) == svg, "a write takes a drawing")
	notes = PackedStringArray()
	_ok(Motions.sanitize_law({"law": "write", "draw": "a tree"}, notes).is_empty() and not notes.is_empty(),
		"a drawing that is no SVG is refused, said")
	_ok(String(Motions.sanitize_law({"law": "write", "strike": "first"}, PackedStringArray()).get("strike", "")) == "first",
		"a write may cross out an earlier one")
	notes = PackedStringArray()
	_ok(Motions.sanitize_law({"law": "write"}, notes).is_empty() and not notes.is_empty(),
		"CONTROL: a write that names nothing is refused")
	return true
