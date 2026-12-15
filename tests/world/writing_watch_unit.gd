extends "res://tests/unit_ok_case.gd"

## writing_watch_unit - what a camera over a page watches ([WritingWatch]) on a naturalist's field sheet: a heading, a drawing of
## a wren at the sheet's head, a note close under it and two far below, then the sheet turned for another. No renderer: the pen's
## plan and the words' times are the test's.
##
## - Told nothing, it is close on the line from its pick-up, wide before it, through the turn and once the last word is said.
## - An `arc` is one slow move: part way in after the sheet comes up, close between, out before it turns (control: with none it is
##   close at once, and still close when the arc has let go).
## - A `catch` holds the drawing at the frame's middle while the near note is written and lets go for the far one no quicker than
##   its `let_go` (control: with none it is on the note).
## - A still is close on the drawing with its wander stopped (control: past it the wander goes on).
## - `over: pen` and its close wait for the pen's last, words over or not (control: `over: words` does not).
## - `across: column` keeps to the column's middle, whatever the line's own.
## - A pen held up to the lens, soon, stands it back.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=writing_watch_unit`)

const SHEET := {"label": "Field sheet", "blurb": "A naturalist's sheet, drawn and written on.", "size": [0.2, 0.3],
	"px": [1000.0, 1500.0], "rule": 50.0, "first_rule": 100.0, "left": 100.0, "indent": 100.0, "right": 60.0, "thick": 0.002}
const WREN := 1
const NEAR_NOTE := 2
const FAR_NOTE := 3
const LEAD := 2.0

var _page: PageState
var _plan := PenState.new()
var _words := SpineState.new()


func _init() -> void:
	_page = PageState.new(Pad.Page.of(SHEET))
	_page.actions = [_put("pad-text", 0, Vector2(100, 100), Vector2(300, 30)),
		_put("draw", 0, Vector2(300, 500), Vector2(400, 300)),
		_put("pad-text", 0, Vector2(100, 600), Vector2(500, 30)), _put("pad-text", 0, Vector2(100, 1100), Vector2(500, 30)),
		_put("pad-text", 1, Vector2(100, 100), Vector2(200, 30))]
	(_page.actions[4] as Dictionary)["turn"] = true
	_plan.start = PackedFloat64Array([10.0, 14.0, 24.0, 34.0, 60.0])
	_plan.end = PackedFloat64Array([13.0, 22.0, 33.0, 40.0, 72.0])
	_plan.turn_at = PackedFloat64Array([INF, INF, INF, INF, 57.0])
	_plan.first = 0
	_plan.first_guess = func() -> float: return INF
	_plan.way.src = self
	_plan.rev = 1
	# a word a second from 10 s: the last is over before the pen's
	var said := PackedStringArray()
	for i in 55:
		said.append("word%d" % i)
	var bare := Format.new()
	_words.format = bare
	_words.follow_words(said, PackedByteArray())
	for i in 55:
		for at: Variant in [["st0", 0.0], ["st1", 0.9], ["said0", 0.0], ["said1", 0.9]]:
			var times: PackedFloat32Array = _words.follower.get(String(at[0]))
			times[i] = 10.0 + float(i) + float(at[1])
			_words.follower.set(String(at[0]), times)
	_the_line()
	_the_arc()
	_the_catch()
	_the_still()
	_the_close()
	_aside()
	_measures()
	bare.free()
	print("writing_watch_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _the_line() -> void:
	var w := _watch({})
	var before := _at(w, 2.0).k
	var f := _at(w, 25.0)
	var turning := _at(w, 57.5)
	_ok(before == 0.0 and f.k == 1.0 and f.line == Vector2(350, 600) and turning.k == 0.0 and turning.turn and _at(w, 70.0).k
		== 0.0,
		"wide before the pen, close on the note being written (%s), wide through the turn and once it is over" % f.line)
	_ok(is_equal_approx(w.opening(), 10.0 - Openings.settle(10.0)), "seen sharp a settle before the first word (%.1f s)"
		% w.opening())


func _the_arc() -> void:
	var w := _watch({"opens": "blank", "arc": {"arrive": 1.0, "in": 8.0, "out": 6.0, "before": 4.0}})
	var plain := _watch({})
	var opened := w.opening()
	_ok(is_equal_approx(opened, 10.0 - PenPlan.BLANK_PAGE), "opening on the blank sheet, before the pen's first touch (%.1f s)"
		% opened)
	var coming := _at(w, opened + 5.0).k
	var let_go := _at(w, 57.0 - 4.0).k
	_ok(coming > 0.3 and coming < 0.7 and _at(w, 30.0).k == 1.0 and let_go == 0.0,
		"one slow move: %.2f of the way in, close, and let go before the turn (%.2f)" % [coming, let_go])
	_ok(_at(plain, opened + 5.0).k == 1.0 and _at(plain, 53.0).k == 1.0,
		"CONTROL: with no arc it is close at once, and till the turn")


func _the_catch() -> void:
	var w := _watch({"away": 3.0, "catch": {"low": 400.0, "top": 0.1, "let_go": 20.0, "ease": 2.0, "lead": 3.0}})
	var plain := _watch({"away": 3.0})
	var middle := 350.0
	var held := _at(w, 26.0)
	var gone := _at(w, 31.0 + 4.0)
	_ok(held.line.y + 60.0 == middle and held.top == 0.1 and is_equal_approx(gone.line.y + 60.0, middle + w.let_go_travel(4.0))
		and w.let_go_travel(4.0) <= 80.0,
		"held on the wren while the note under it is written, then let go at most 20 px a second (%.0f px on in 4 s)"
			% (gone.line.y + 60.0 - middle))
	_page.now = 26.0
	_ok(_at(plain, 26.0).line.y == 600.0 and w.pace() == 0.5 and plain.pace() == 1.0,
		"CONTROL: never held, it is on the note, at its own pace")


func _the_still() -> void:
	_page.stills_from = PackedInt32Array([32])
	_page.stills_to = PackedInt32Array([40])
	var w := _watch({"away": 3.0, "still": 0.25})
	var f := _at(w, 43.0)
	var since := w.wander_at()
	_at(w, 46.0)
	var kept := w.wander_at()
	_ok(f.k == 1.0 and f.line == Vector2(500, 350) - Vector2(0, 60) and since == 43.0 and kept == 43.0 and w.pace() == 0.25,
		"a still is close on the wren, its wander stopped (%s at %.0f, then %.0f)" % [f.line, since, kept])
	_at(w, 52.0)
	_ok(w.wander_at() == 52.0 and w.pace() == 1.0, "CONTROL: past it the wander goes on")
	_page.stills_from = PackedInt32Array()
	_page.stills_to = PackedInt32Array()


func _the_close() -> void:
	var w := _watch({"over": "pen"})
	var plain := _watch({})
	_page.now = 66.0
	_ok(not w.over() and plain.over() and is_equal_approx(plain.closes(), 64.9) and w.closes() == 72.0,
		"the close waits for the pen's last (%.1f s; control: the words' alone, %.1f)" % [w.closes(), plain.closes()])


func _aside() -> void:
	var w := _watch({"across": "column", "away": 3.0, "lens": 0.6})
	w.lens_near = func(now: float, ahead: float) -> bool: return now + ahead > 27.0
	var f := _at(w, 23.0)
	var by := _at(w, 25.0)
	_ok(f.line.x == 520.0 and f.k == 1.0 and by.k == 0.6,
		"down the column's middle (%.0f), stood back for a pen held up to it soon (%.1f; control: not yet, %.1f)"
			% [f.line.x, by.k, f.k])


## One record says where a reading is, in seconds or as a share of its words: the same reading told both ways is closed in on
## alike (control: told in seconds and read as a share, it is not).
func _measures() -> void:
	var share := WritingWatch.Arc.of(0.2, 0.1)
	var secs := WritingWatch.Arc.of(8.0, 4.0)
	var same := true
	var off := 0.0
	for i in 21:
		var u := float(i) / 20.0
		var r := WritingWatch.Reading.new()
		r.from = 100.0
		r.to = 140.0
		r.at = lerpf(r.from, r.to, u)
		same = same and absf(secs.close(r) - share.close(WritingWatch.Reading.through(u))) < 1e-5
		off = maxf(off, absf(share.close(r) - secs.close(r)))
	_ok(same and off > 0.2, "a reading told in seconds and as a share of its words is come close to alike (control: %.2f off)"
		% off)


func _watch(row: Dictionary) -> WritingWatch:
	var w := WritingWatch.new(row)
	w.page = _page
	w.pen = _plan
	w.words = _words
	return w


func _at(w: WritingWatch, now: float) -> FlatShot.Framing:
	_page.now = now
	return w.framing(LEAD if now < 50.0 else 0.0)


static func _put(kind: String, page: int, at: Vector2, size: Vector2) -> Dictionary:
	return {"id": kind + str(at), "kind": kind, "page": page, "at": at, "w": size.x, "h": size.y, "d": 0.0, "k": 1.0,
		"write": 2.0}


# what the nib's way asks of a pen's part ([PenWay])
func way_point(_i: int, _first: bool) -> Vector2:
	return Vector2(200.0, 300.0)


func way_before() -> PenWay.Nib:
	return PenWay.Nib.new(Vector2(700.0, 100.0), 10.0)


func way_rest_near(p: Vector2) -> Vector2:
	return p


func way_travel(far: float) -> float:
	return far / 1000.0


func way_parks(_last: int, _next: int) -> bool:
	return false


func way_start(_i: int) -> float:
	return INF


func way_end(_i: int) -> float:
	return INF


func way_turn_at(_i: int) -> float:
	return INF
