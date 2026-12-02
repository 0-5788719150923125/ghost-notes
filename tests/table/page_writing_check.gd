extends SceneTree

## The test of a page written at the table ([WorkWriting], the `write` law; next/desk.md): the order a page is written in, and a
## pen seen writing and pointing on a real table. No renderer, no TeX: the records are TeX's own answer, kept as the ink test's
## fixture (tests/world/ink_layout.json). Which writes TeX lays out, how a record is written and how a sheet's writes become a
## page are tests/world/page_ink_unit.gd's.
##
##   godot --headless --path . --script res://tests/table/page_writing_check.gd
##
## - A page is written in the reading's order ([method WorkWriting._order_writing]): writes on one sheet, listed out of order, are
##   numbered by beat - the intro's first - each taking its share of the sheet's `written`; one write of plain words is the
##   sheet's alone (the control), fitted to it.
## - A pen seen writes it, and points: a write `with` a pen on a real table has the pen's tip on the ink as it goes down - on a
##   stroke, on the paper, inside the line's box - lifted before the first stroke and clear after the last; a `point` at the line
##   brings the tip beside its right end, just over the paper. Controls: a pen nobody put on the table, and a point at a name
##   nothing written carries, are refused, the names that can be pointed at said.
## - A pen a hand keeps holding walks the desk pen's way between writes on one sheet ([WorkWriting.SheetWay], [PenWay]): it
##   settles through a long wait, comes over the page to the next write's first stroke as its ink begins, never brought again by
##   the hand, goes on without a jump, and waits off the sheet while the sheet moves. Control: a pen another act takes between two
##   writes begins a way of its own, held where that act left it.

var _fails := 0
var _doc := {}


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	await process_frame
	_doc = JSON.parse_string(FileAccess.get_file_as_string("res://tests/world/ink_layout.json"))
	for check in [_order, _pen, _pen_way]:
		var done: Variant = (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	print("page_writing_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _rec(id: String) -> Dictionary:
	for r in _doc["items"]:
		if String((r as Dictionary).get("id", "")) == id:
			return r
	return {}


func _order() -> bool:
	var work := Work.new()
	TableWork.new(work)
	var sheet := {"w": 0.21, "l": 0.297, "outline": "rect"}
	work.works = [{"w": {"sheet": sheet}, "name": "page"}, {"w": {"sheet": sheet}, "name": "slip"}]
	var later := {"law": "write", "_wi": 0, "text": "", "tex": "a^2 + b^2 = c^2", "hand": "neat", "ink": "#2b2b2b", "value": 1.0}
	var sooner := {"law": "write", "_wi": 0, "text": "The question", "hand": "neat", "ink": "#2b2b2b", "value": 1.0}
	var alone := {"law": "write", "_wi": 1, "text": "Salt", "hand": "neat", "ink": "#2b2b2b", "value": 1.0}
	work.acts = [{"name": "later", "beat": 2, "tracks": [later]}, {"name": "slip", "beat": 1, "tracks": [alone]},
		{"name": "sooner", "beat": "intro", "tracks": [sooner]}]
	TableWork.of(work).ink_doc = {"items": [_rec_as(WorkInk.item("tex", "a^2 + b^2 = c^2"), "pyth")],
		"fonts": _doc.get("fonts", {})}
	TableWork.of(work).writer._order_writing()
	_ok(is_equal_approx(float(sooner["value"]), 0.5) and is_equal_approx(float(later["value"]), 1.0),
		"writes on one sheet are written in the reading's order, the intro's first (%s, %s)" % [sooner["value"], later["value"]])
	_ok((TableWork.of(work).writer._writing[0] as Dictionary).has("page"), "two writes on a sheet are a page")
	_ok(not (TableWork.of(work).writer._writing[1] as Dictionary).has("page") and is_equal_approx(float(alone["value"]), 1.0),
		"CONTROL: one write of plain words is the sheet's alone, fitted to it")
	_ok(Work._beat_rank("intro") < Work._beat_rank(1) and Work._beat_rank(1) < Work._beat_rank("2") \
		and Work._beat_rank("2") < Work._beat_rank("close"),
			"the intro comes first, the close last, a beat in its place")
	return true


## TeX's record [param id] of the fixture, as the record of item [param it].
func _rec_as(it: Dictionary, id: String) -> Dictionary:
	var r := _rec(id).duplicate(true)
	r["id"] = String(it["id"])
	return r


## A format with no stage, as far as [TableWork] reads one (table_work_check's).
static func _format() -> CardsPart:
	var m := CardsPart.made()
	m._root3 = Node3D.new()
	m._props = Node3D.new()
	m._root3.add_child(m._props)
	m._wind = {}
	return m


static func _stand(m: CardsPart, spec: Dictionary, name: String, at: Vector3) -> Dictionary:
	var safe := Props.sanitize(spec, [])
	var thing: Dictionary = {}
	for t in safe["things"]:
		if String((t as Dictionary)["name"]) == name:
			thing = t
	var b := Props.build(thing, safe["materials"], 5)
	var node: Node3D = b["node"]
	node.transform = Transform3D(Basis.IDENTITY, at)
	m._props.add_child(node)
	m._work.take(thing, b, node)
	return {"node": node, "built": b, "thing": thing}


func _pen() -> bool:
	var m := _format()
	var spec := {"things": [
		{"name": "desk", "parts": [{"shape": "box", "size": [40, 2, 30], "material": "wood"},
			{"name": "page", "shape": "sheet", "outline": "rect", "size": [21, 28], "material": "paper", "at": [0, 2.0, 0],
				"joint": {"kind": "free"}}]},
		{"name": "pen",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [0.45, 1.2], [0.5, 14], [0, 14]], "material": "lacquer"}]}],
		"materials": {"wood": {"kind": "wood", "color": "#6a4a2a"}, "paper": {"kind": "paper", "color": "#f3eedd"},
			"lacquer": {"kind": "plastic", "color": "#1d2b4a"}}}
	_stand(m, spec, "desk", Vector3(0.0, 0.0, 0.0))
	var pen_node: Node3D = _stand(m, spec, "pen", Vector3(0.18, 0.02, 0.05))["node"]
	m._tw.ink_doc = {"items": [_rec_as(WorkInk.item("tex", "a^2 + b^2 = c^2"), "pyth")], "fonts": _doc.get("fonts", {})}
	m._work.build({"acts": [
		{"name": "write-it", "beat": 1, "length": 6,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "tex": "a^2 + b^2 = c^2", "with": "pen"}]},
		{"name": "point-it", "beat": 1, "length": 4,
			"tracks": [{"thing": "pen", "law": "point", "on": "desk/page", "at": "write-it"}]},
		{"name": "quill", "beat": 1, "length": 2,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "text": "x", "with": "quill"}]},
		{"name": "point-nowhere", "beat": 1, "length": 2,
			"tracks": [{"thing": "pen", "law": "point", "on": "desk/page", "at": "nothing"}]}]}, 1)
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 16.0}, {"i": 1, "t0": 16.0, "t1": 20.0}]
	m._work._timelines()
	var said := "; ".join(m._work.notes)
	_ok(said.contains("its pen") and said.contains("quill"),
		"CONTROL: a write with a pen nobody put on the table is refused, said (%s)" % said)
	_ok(said.contains("\"nothing\"") and said.contains("write-it"),
		"CONTROL: a point at a name nothing carries is refused, naming what can be pointed at (%s)" % said)
	var pen_tr: Dictionary = {}
	var point_tr: Dictionary = {}
	for a in m._work.acts:
		for t in (a as Dictionary)["tracks"]:
			if String((t as Dictionary)["law"]) == "pen":
				pen_tr = t
			elif String((t as Dictionary)["law"]) == "point" and (t as Dictionary).has("_pointed"):
				point_tr = t
	_ok(not pen_tr.is_empty() and not point_tr.is_empty(), "a write with the pen brings the pen, and the point finds its line")
	if pen_tr.is_empty() or point_tr.is_empty():
		m._root3.free()
		return true
	var tool := {"tip": pen_tr["_tip"]}
	var tip_at := func(T: float) -> Vector3:
		m._work.tick(T)
		return m._work._world_of(pen_node) * (tool["tip"] as Vector3)
	# the line's box on the page, in the table's space, and the paper's height under it
	var wi := int((pen_tr["_write"] as Dictionary)["_sheet"])
	var item: Dictionary = (((m._tw.writer._writing[wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["items"][0]
	var on_paper := 0
	var inside := 0
	var lifted := 0
	var samples := 0
	var judged := 0
	for i in 40:
		var T := 10.0 + 6.0 * (float(i) + 0.5) / 40.0
		# (...the hand brings it from where it lay over the first moment, as it brings any held tool)
		if T - 10.0 < Work.BLEND_IN:
			tip_at.call(T)
			continue
		judged += 1
		var nib := m._tw.writer._pen_nib(pen_tr, T)
		var tip: Vector3 = tip_at.call(T)
		# (...lifted, it drifts as a held thing does, stiller as the hand settles: [method Pen.drift])
		var want: Vector3 = m._tw.writer._page_world(wi, nib["at"], float(nib["lift"]), T) \
			+ Pen.drift(T, int(pen_tr.get("_hand", 0)), float(nib["lift"]), float(nib.get("still", 0.0)))
		if tip.distance_to(want) > 0.003:
			continue
		samples += 1
		var p: Vector2 = nib["at"]
		if float(nib["lift"]) < 1e-4:
			on_paper += 1
			if Rect2(float(item["x"]) - 2.0, float(item["y"]) - 2.0, float(item["w"]) + 4.0, float(item["h"]) + 4.0).has_point(p):
				inside += 1
		else:
			lifted += 1
	_ok(judged >= 30 and samples == judged,
		"once the hand has brought it, the pen's tip is where its nib is meant to be (%d of %d moments)" % [samples, judged])
	_ok(on_paper >= 10 and inside == on_paper,
		"the tip is on the paper while the ink goes down, inside the line (%d on the paper, %d inside)" % [on_paper, inside])
	_ok(lifted >= 4, "the tip is lifted off the paper before the first stroke, between strokes and after the last (%d)" % lifted)
	var start := m._tw.writer._pen_nib(pen_tr, 10.05)
	var end := m._tw.writer._pen_nib(pen_tr, 15.98)
	_ok(float(start["lift"]) > SheetWriting.PEN_LEAD * 0.0 + Pen.LIFT and float(end["lift"]) > Pen.LIFT,
		"it comes down to the line, and lifts clear of it when the line is done (%.3f, %.3f m)"
			% [float(start["lift"]), float(end["lift"])])
	var box: Rect2 = (point_tr["_pointed"] as Dictionary)["box"]
	var held := m._tw.writer._point_nib(point_tr, 3.5, 4.0)
	var p2: Vector2 = held["at"]
	_ok(p2.x >= box.end.x and p2.x <= box.end.x + Pen.POINT_GAP and p2.y >= box.position.y and p2.y <= box.end.y
		and is_equal_approx(float(held["lift"]), Pen.POINT_LIFT),
		"a point holds the nib just over the paper beside the line's end (%s, the line %s)" % [str(p2), str(box)])
	var tip_pt: Vector3 = tip_at.call(19.5)
	var pointed_at := m._tw.writer._page_world(wi, p2, Pen.POINT_LIFT, 19.5) \
		+ Pen.drift(19.5, int(point_tr.get("_hand", 0)), Pen.POINT_LIFT)
	_ok(tip_pt.distance_to(pointed_at) < 0.003, "and the pen's tip is there")
	m._root3.free()
	return true


## A pen a hand keeps holding through writes on one sheet walks its way between them ([WorkWriting.SheetWay], [PenWay]): it
## settles through a long wait, reaches the next write's first stroke as its ink begins without the hand bringing it again, goes
## on without a jump, and parks off the sheet while the sheet moves. Control: a pen another act takes between two writes is held
## as the work leaves it, and the hand brings it to the next.
func _pen_way() -> bool:
	var m := _format()
	var spec := {"things": [
		{"name": "desk", "parts": [{"shape": "box", "size": [40, 2, 30], "material": "wood"},
			{"name": "page", "shape": "sheet", "outline": "rect", "size": [21, 28], "material": "paper", "at": [0, 2.0, 0],
				"joint": {"kind": "free"}}]},
		{"name": "pen",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [0.45, 1.2], [0.5, 14], [0, 14]], "material": "lacquer"}]}],
		"materials": {"wood": {"kind": "wood", "color": "#6a4a2a"}, "paper": {"kind": "paper", "color": "#f3eedd"},
			"lacquer": {"kind": "plastic", "color": "#1d2b4a"}}}
	_stand(m, spec, "desk", Vector3(0.0, 0.0, 0.0))
	var pen_node: Node3D = _stand(m, spec, "pen", Vector3(0.18, 0.02, 0.05))["node"]
	m._work.build({"acts": [
		{"name": "first", "beat": 1, "length": 4,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "text": "one line", "with": "pen"}]},
		{"name": "second", "beat": 1, "length": 4,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "text": "two words", "with": "pen"}]},
		{"name": "slide", "beat": 1, "length": 2,
			"tracks": [{"thing": "desk", "part": "page", "law": "carry", "by": [4, 0, 0]}]},
		{"name": "third", "beat": 1, "length": 4,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "text": "three here", "with": "pen"}]},
		{"name": "away", "beat": 1, "length": 2,
			"tracks": [{"thing": "pen", "law": "carry", "by": [10, 0, 0]}]},
		{"name": "fourth", "beat": 1, "length": 4,
			"tracks": [{"thing": "desk", "part": "page", "law": "write", "text": "four", "with": "pen"}]}]}, 1)
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 14.0}, {"i": 1, "t0": 22.0, "t1": 26.0}, {"i": 2, "t0": 27.0, "t1": 29.0},
		{"i": 3, "t0": 32.0, "t1": 36.0}, {"i": 4, "t0": 38.0, "t1": 40.0}, {"i": 5, "t0": 42.0, "t1": 46.0}]
	m._work._timelines()
	var pens: Array = []
	for a in m._work.acts:
		for t in (a as Dictionary)["tracks"]:
			if String((t as Dictionary)["law"]) == "pen":
				pens.append(t)
	_ok(pens.size() == 4, "each write with the pen brings it (%d)" % pens.size())
	if pens.size() != 4:
		m._root3.free()
		return true
	var w := m._tw.writer
	var tip := {"tip": (pens[0] as Dictionary)["_tip"]}
	var tip_at := func(T: float) -> Vector3:
		m._work.tick(T)
		return m._work._world_of(pen_node) * (tip["tip"] as Vector3)
	var way_of := func(tr: Dictionary) -> Array:
		return w._way_of(w._entry_of(tr, INF))
	var one: Array = way_of.call(pens[0])
	var four: Array = way_of.call(pens[3])
	_ok(not one.is_empty() and not four.is_empty() and is_same(one[0], (way_of.call(pens[2]) as Array)[0])
		and not is_same(one[0], four[0]),
		"three writes the hand keeps holding are one way, and a pen taken away between begins another")
	if one.is_empty() or four.is_empty():
		m._root3.free()
		return true
	var way: WorkWriting.SheetWay = one[0]
	# ...through the long wait it settles, its nib lowered toward the paper, and it moves all the while
	var settled: Dictionary = w._pen_nib(pens[0], 18.0)
	_ok(float(settled["still"]) > 0.9 and float(settled["lift"]) < Pen.REST_LIFT * 0.5,
		"through a long wait the hand settles (still %.2f, lift %.4f m)" % [float(settled["still"]), float(settled["lift"])])
	_ok((tip_at.call(14.6) as Vector3).distance_to(tip_at.call(18.0)) > 0.002,
		"the pen moves on between two writes, never left where the first ended")
	# ...and is drawn there, as the table holds it between the acts (the physics' hold, [method WorkPhysics._walked])
	var off_by := 0.0
	for T in [15.0, 18.0, 21.0, 26.5, 31.0]:
		var nib: Dictionary = w._pen_nib(pens[0] if T < 22.0 else pens[1], T)
		var want: Vector3 = w._page_world(way.wi, nib["at"], float(nib["lift"]), T) \
			+ Pen.drift(T, int((pens[0] as Dictionary).get("_hand", 0)), float(nib["lift"]),
			float(nib["still"]))
		off_by = maxf(off_by, (tip_at.call(T) as Vector3).distance_to(want))
	_ok(off_by < 0.003, "the pen is drawn where its way has it between the writes (%.4f m off at most)" % off_by)
	# ...it reaches the second write's first stroke as the ink begins, from where it waited - never brought again by the hand
	var start := way.starts[1]
	var first: Vector2 = way.way_point(1, true)
	var at_start: Dictionary = w._pen_nib(pens[1], start)
	_ok((at_start["at"] as Vector2).distance_to(first) < 0.5 and float(at_start["lift"]) < 1e-4,
		"the nib is on the next write's first stroke as its ink begins")
	var reach := way.reach(0, 1)
	var on_way: Dictionary = w._pen_nib(pens[1], start - reach * 0.5)
	_ok((on_way["at"] as Vector2).distance_to(first) > 2.0,
		"it comes over the page to it rather than down over it (%.1f pt off halfway)"
			% (on_way["at"] as Vector2).distance_to(first))
	_ok(w.work_held_on(w._entry_of(pens[1], INF)) and not w.work_held_on(w._entry_of(pens[0], INF))
		and not w.work_held_on(w._entry_of(pens[3], INF)),
		"the hand brings the pen to the first write of a way only (CONTROL: the write after a pen taken away)")
	# ...no jump from frame to frame through the waits, the reach and the sheet's move
	var worst := 0.0
	var last: Vector3 = tip_at.call(14.0)
	var T := 14.0
	while T < 37.0:
		T += 1.0 / 60.0
		var now: Vector3 = tip_at.call(T)
		worst = maxf(worst, now.distance_to(last))
		last = now
	_ok(worst < 0.02, "the pen goes on without a jump through the waits and the sheet's move (worst %.4f m a frame)" % worst)
	# ...while the sheet moves it waits off it
	var off: Dictionary = w._pen_nib(pens[2], 28.0)
	var pt: Vector2 = (((m._tw.writer._writing[way.wi] as Dictionary)["page"] as Dictionary)["layout"] as Dictionary)["pt"]
	_ok((off["at"] as Vector2).x > pt.x, "while the sheet moves the nib waits off it (%s, the page %s)"
		% [str(off["at"]), str(pt)])
	# CONTROL: taken away between two writes, the pen is held as the work leaves it until the next act - swaying in the hand
	var left_at: Vector3 = tip_at.call(40.0)
	var held_by := 0.0
	for k in 8:
		held_by = maxf(held_by, (tip_at.call(40.25 + 0.25 * float(k)) as Vector3).distance_to(left_at))
	_ok(held_by < 0.01, "CONTROL: a pen another act took is held where it left it, not walked (%.4f m at most)" % held_by)
	m._root3.free()
	return true
