extends "res://tests/unit_case.gd"

## line_break_unit - the one line breaker ([LineBreak]) and the typesettings that call it ([BookLayout], [WebPage]). No renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=line_break_unit`)
##
## - A line takes words while they fit and breaks before the first that does not (control: a little more room takes it).
## - A word wider than the line stands alone on it.
## - A word that fits once the gaps tighten by the squeeze goes on the line (control: no squeeze breaks before it).
## - A word written hard against the one before (no gap) fits where a spaced one does not.
## - A web page's lines and a novel's are greedy at their own measure: each line within its column, and the next line's first
##   word would not have fit after its last (control: the same lines broken a word early fail it).

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("line_break_unit")
	var w := PackedFloat64Array([10.0, 10.0, 10.0])
	var g := PackedFloat64Array([2.0, 2.0, 2.0])
	_ok(LineBreak.fit(w, g, 0, 3, 33.0) == 2 and LineBreak.fit(w, g, 0, 3, 34.0) == 3,
		"a line breaks before the word that does not fit (control: room for it takes it)")
	_ok(LineBreak.ends(w, g, 0, 3, 33.0) == PackedInt32Array([2, 3]) and is_equal_approx(LineBreak.span(w, g, 0, 2), 22.0),
		"the run's line ends, and a line's natural width")
	_ok(LineBreak.fit(PackedFloat64Array([50.0, 5.0]), g, 0, 2, 20.0) == 1, "a word wider than the line stands alone")
	var wide := PackedFloat64Array([5.0, 5.0, 5.0])
	_ok(LineBreak.fit(w, wide, 0, 3, 38.0, 0.2) == 3 and LineBreak.fit(w, wide, 0, 3, 38.0) == 2,
		"a word that fits once the gaps tighten goes on the line (control: no squeeze breaks before it)")
	_ok(LineBreak.fit(w, PackedFloat64Array([2.0, 2.0, 0.0]), 0, 3, 32.0) == 3 and LineBreak.fit(w, g, 0, 3, 32.0) == 2,
		"a word glued to the one before fits where a spaced one does not")
	_web()
	_book()
	print("line_break_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


const WEB := "<!-- url: a.test -->\n\n# A page about lines\n\nThe quick brown fox jumps over the lazy dog, and then it " \
	+ "jumps again, over the dog and the fence and the long low wall that runs beside the field where the horses stand " \
	+ "all day in the sun. [A link that runs on](a.test/b). Then the paragraph goes on for a while longer so that it " \
	+ "wraps over several lines of the column at any width the screen gives it.\n"


## Lines as `[[x0, x1, next_w], ...]`: each line's left and right, and the width of the first word of the line after.
func _greedy(lines: Array, col: float, gap: float, early: bool) -> bool:
	for k in lines.size() - 1:
		var ln: Array = lines[k]
		var next_w := float((lines[k + 1] as Array)[2])
		var fits_more := float(ln[1]) + gap + next_w <= col + 0.01
		if float(ln[1]) > col + 0.01 or (fits_more != early):
			return false
	return lines.size() > 1


func _web() -> void:
	var doc := WebScript.parse(WEB)
	var pg := WebPage.new()
	pg.build(doc, 0, 700.0, 0.0)
	var col := minf(700.0 - WebPage.MARGIN * 2.0, WebPage.MAX_COLUMN)
	var x0 := (700.0 - col) * 0.5
	var rows := {}
	for it in pg.items:
		var d: Dictionary = it
		if String(d.get("kind", "")) != "word" or int(d["fs"]) != WebPage.BODY:
			continue
		var y := float((d["pos"] as Vector2).y)
		if not rows.has(y):
			rows[y] = []
		(rows[y] as Array).append(d)
	var ys := rows.keys()
	ys.sort()
	var lines: Array = []
	var sp := WebPage.face(pg.serif, 0).get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, WebPage.BODY).x
	for y in ys:
		var ws: Array = rows[y]
		var first: Dictionary = ws[0]
		var last: Dictionary = ws[ws.size() - 1]
		lines.append([float(first["x"]), float(last["x"]) + float(last["w"]), float(first["w"])])
	_ok(_greedy(lines, col, sp, false), "a web page's lines are greedy at its own measure (%d lines)" % lines.size())
	_ok(not _greedy(_early(lines), col, sp, false), "control: the same lines a word short fail it")
	_ok(x0 > 0.0, "the column stands inside the page")


func _book() -> void:
	var lay := BookLayout.new()
	var text := "A paragraph of plain words set in the novel's own face, long enough to run over a good many lines of " \
		+ "the page so that its breaks can be seen, and then a little more of it, and then more again, until it is a " \
		+ "paragraph as a novel prints one, every line but its last justified to both margins of the column."
	lay.build("---\ntitle: Lines\n---\n\n" + text + "\n", func(_k: String) -> Vector2: return Vector2.ZERO)
	var c := lay.column(1)
	var sp := lay.measure(" ", 0, lay.body_fs)
	var rows := {}
	for wd in lay.words:
		var d: Dictionary = wd
		if int(d["fs"]) != lay.body_fs:
			continue
		var y := float((d["rect"] as Rect2).position.y)
		if not rows.has(y):
			rows[y] = []
		(rows[y] as Array).append(d)
	var ys := rows.keys()
	ys.sort()
	var lines: Array = []
	for y in ys:
		var ws: Array = rows[y]
		var used := 0.0
		for k in ws.size():
			used += float(((ws[k] as Dictionary)["rect"] as Rect2).size.x) + (sp if k > 0 else 0.0)
		var first_w := float(((ws[0] as Dictionary)["rect"] as Rect2).size.x)
		lines.append([0.0, used - sp * BookLayout.SQUEEZE * float(ws.size() - 1), first_w])
	_ok(_greedy(lines, c.y - c.x, sp * (1.0 - BookLayout.SQUEEZE), false),
		"a novel's lines are greedy at its own measure, its spaces tightened at most by the squeeze (%d lines)" % lines.size())
	_ok(not _greedy(_early(lines), c.y - c.x, sp * (1.0 - BookLayout.SQUEEZE), false),
		"control: the same lines a word short fail it")


## [param lines] as if each had ended a word early: shorter, and the next line's first word one that would have fit.
func _early(lines: Array) -> Array:
	var out: Array = []
	for ln in lines:
		out.append([float(ln[0]), float(ln[1]) * 0.8, float(ln[2]) * 0.1])
	return out
