extends RefCounted
class_name PenLines

## PenLines - what a pen writes of lines already set on a page, as a writing page's actions ([PageState.actions]): each line
## written in a hand ([method Handwriting.line]) where its words were set, wandering as the hand does ([HandDrift]), a run of
## underlined words under one stroke, a bold line with a wider nib, each voice in its ink; and each sketch swept row by row. How
## bold, how far under and how close the rows are a row ([constant SCHEMA]).
##
## A line set is `{kind, page, at, fs, words: [{text, x, under, index, norm}], bold, speaker, after}` ([method
## HandLayout.written]); a sketch `{kind: "sketch", page, rect, key, after}`. Two pages lie side by side on a spread, the right
## one's ink moved past the left's [member wide].
##
## Pure and worker-safe. Test: tests/world/pen_lines_unit.gd, tests/format/notebook_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"bold": {"type": "number", "min": 1.0, "max": 6.0, "default": 1.6,
		"blurb": "A bold line's nib (a heading, a title), against the hand's own."},
	"under": {"type": "number", "min": 0.0, "max": 60.0, "default": 6.0,
		"blurb": "How far under the baseline an underline is drawn (px)..."},
	"under_past": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03,
		"blurb": "...and how far past its words at either end (of their size)."},
	"sweep": {"type": "number", "min": 4.0, "max": 400.0, "default": 40.0,
		"blurb": "A sketch is swept in rows about this far apart (px)..."},
	"rows": {"type": "list", "of": {"type": "whole", "min": 1, "max": 200}, "default": [2, 24],
		"blurb": "...no fewer rows than the first, no more than the second..."},
	"sketch_ink": {"type": "number", "min": 0.1, "max": 60.0, "default": 4.0,
		"blurb": "...and takes so much ink in all at the hand's pace (seconds), whatever its size."}}}

## One page's width on its spread (px).
var wide := BookLayout.PAGE.x

var _row := {}
var _hand := ""
var _drift: HandDrift
var _inks := {}
var _name := ""


## Written in [param hand] wandering by [param drift], each voice's ink by [param inks] (`{speaker: ink}`), as row [param row]
## says. [param name] begins the actions' ids and salts the hand's own unsteadiness.
func _init(row: Dictionary, hand: String, drift: HandDrift, inks: Dictionary, name: String) -> void:
	_row = Schema.filled(row, SCHEMA)
	_hand = hand
	_drift = drift
	_inks = inks
	_name = name


## How wide [param hand] writes a word at a size (`(text, fs) -> px`): its strokes' advances at the hand's own size, scaled.
static func measure(hand: String) -> Callable:
	return func(text: String, fs: int) -> float:
		return Handwriting.advance(text, hand) * Handwriting.PX_PER_PT * float(fs) / Handwriting.size_px(hand)


## [param lines] written, as `{actions, strokes}`: a line's action a `pad-text` on its spread (`page`; `leaf` its page, `at` its
## baseline in the spread's pixels, `k` its size against the hand's), its words (`after`, `span`, `own`) and what of its ink goes
## with how many of them (`map`, [method PenPace.align]); one with no spoken words is written in the rest before its word; a
## sketch's a `draw` swept row by row (`sketch`, `rect`, `rows`); `turn` where a spread begins; each one's strokes ([method
## Ink.schedule]) by its id.
func written(lines: Array) -> Dictionary:
	var actions: Array = []
	var strokes := {}
	var spread_was := 0
	for l: Dictionary in lines:
		var n := actions.size()
		var sketch := String(l["kind"]) == "sketch"
		var a := _sketch(l, n) if sketch else _line(l, n)
		var leaf := int(l["page"])
		a["leaf"] = leaf
		a["page"] = leaf / 2
		a["turn"] = leaf / 2 != spread_was
		spread_was = leaf / 2
		var ink := String(_inks.get(String(l.get("speaker", "")), ""))
		if not ink.strip_edges().is_empty() and not sketch:
			a["ink"] = ink
		strokes[String(a["id"])] = a["strokes"]
		a.erase("strokes")
		actions.append(a)
	return {"actions": actions, "strokes": strokes}


func _line(l: Dictionary, n: int) -> Dictionary:
	var ws: Array = l.get("words", [{"text": String(l.get("text", "")), "x": 0.0, "under": false, "index": -1}])
	var texts := PackedStringArray()
	for w: Dictionary in ws:
		texts.append(String(w["text"]))
	var fs := float(l["fs"])
	var k := fs / Handwriting.size_px(_hand)
	var ppt := Handwriting.PX_PER_PT * k
	var at: Vector2 = l["at"]
	var leaf := int(l["page"])
	var got := Handwriting.line(texts, [], _drift.seed, "%s-%d-%d-%d" % [_name, leaf, roundi(at.y), roundi(at.x)], _hand)
	# each word where it was set: Handwriting's own place for it (an advance and a space on from the last), moved there
	var shift := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var hx := 0.0
	for w: Dictionary in ws:
		var adv := Handwriting.advance(String(w["text"]), _hand)
		shift.append(float(w["x"]) / ppt - hx)
		ends.append(float(w["x"]) + adv * ppt)
		hx += adv + Handwriting.space(_hand)
	var by_word := {}
	for st: Dictionary in got["strokes"]:
		(by_word.get_or_add(int(st["k"]), []) as Array).append(st)
	var slant := _drift.slant(leaf, at.y)
	var bold := float(_row["bold"]) if bool(l.get("bold", false)) else 1.0
	var past := float(_row["under_past"]) * fs
	var out: Array = []
	var run := -1                     # where the underlined run being written began
	for wi in ws.size():
		for st: Dictionary in by_word.get(wi, []):
			var pts := PackedVector2Array()
			for q in st["points"] as PackedVector2Array:
				pts.append(_at(Vector2(q.x + shift[wi], q.y), at, ppt, leaf, slant))
			out.append({"name": "letter", "k": wi, "points": pts, "width": float(st["width"]) * bold})
		var under := bool((ws[wi] as Dictionary).get("under", false))
		if under and run < 0:
			run = wi
		if under and (wi + 1 >= ws.size() or not bool((ws[wi + 1] as Dictionary).get("under", false))):
			out.append(_under(float((ws[run] as Dictionary)["x"]) - past, ends[wi] + past, at, ppt, leaf, wi))
			run = -1
	var sched := Ink.schedule(out, _drift.seed, Handwriting.PACE)
	var own := PackedInt32Array()
	var said := PackedStringArray()
	for w: Dictionary in ws:
		if int(w.get("index", -1)) >= 0:
			own.append(int(w["index"]))
			said.append(String(w.get("norm", "")))
	var a := {"kind": "pad-text", "id": "%s-%d" % [_name, n], "text": " ".join(texts), "strokes": sched,
		"write": float(sched["length"]), "at": at + Vector2(wide * float(leaf % 2), 0.0), "k": k,
		"w": ends[ends.size() - 1] if not ends.is_empty() else 0.0, "h": fs * 0.6,
		"d": Handwriting.descent_px(_hand) * k * 0.5, "about": 0}
	if own.is_empty():
		a["after"] = int(l.get("after", 0))
		a["span"] = 0
	else:
		a["after"] = own[0]
		a["span"] = own.size()
		a["own"] = own
		a["map"] = PenPace.align(texts, PenPace.part_starts(sched, false), said, float(sched["length"]))
	return a


## Point [param q] of a line's strokes (in points from the line's start) as the hand writes it: on the page at [param at], at
## [param ppt] px a point, drifted off its line and slanted about its baseline, and back in the line's points.
func _at(q: Vector2, at: Vector2, ppt: float, leaf: int, slant: float) -> Vector2:
	var p := at + q * ppt
	p.y += _drift.off(leaf, p.x, at.y)
	p.x += (at.y - p.y) * sin(slant)
	return (p - at) / ppt


## One pen stroke under a run of words from [param x0] to [param x1] (px from the line's start), in the line's points; [param k]
## the run's last word, written after it.
func _under(x0: float, x1: float, at: Vector2, ppt: float, leaf: int, k: int) -> Dictionary:
	var pts := PackedVector2Array()
	for p in _drift.bar(at + Vector2(x0, float(_row["under"])), x1 - x0, leaf, at.y, [roundi(at.y), roundi(x0)]):
		pts.append((p - at) / ppt)
	return {"name": "under", "k": k, "points": pts, "width": Handwriting.nib(_hand)}


## A sketch swept row by row, left to right and back, the drawing laid on under the nib as it goes ([method PictureFit.swept]):
## `at` its foot's left in the spread's pixels, its strokes in pixels.
func _sketch(l: Dictionary, n: int) -> Dictionary:
	var rect: Rect2 = l["rect"]
	var leaf := int(l["page"])
	var most: Array = _row["rows"]
	var rows := clampi(roundi(rect.size.y / float(_row["sweep"])), int(most[0]), int(most[1]))
	var row_h := rect.size.y / float(rows)
	var out: Array = []
	var length := 0.0
	for r in rows:
		var y := (float(r) + 0.5) * row_h - rect.size.y
		var pts := PackedVector2Array()
		for j in 9:
			var f := float(j) / 8.0
			var x := rect.size.x * (f if r % 2 == 0 else 1.0 - f)
			pts.append(Vector2(x, y + sin(f * TAU + float(r)) * row_h * 0.12))
		out.append({"name": "sweep", "k": r, "points": pts, "width": 0.0, "speed": 1.0})
		length += rect.size.x
	# swept at whatever pace takes the drawing's ink at the hand's
	for st: Dictionary in out:
		st["speed"] = length / (Ink.PEN_SPEED * float(_row["sketch_ink"]) * Handwriting.PACE)
	var sched := Ink.schedule(out, n, Handwriting.PACE)
	var shift := Vector2(wide * float(leaf % 2), 0.0)
	return {"kind": "draw", "id": "%s-%d" % [_name, n], "sketch": String(l["key"]),
		"rect": Rect2(rect.position + shift, rect.size),
		"rows": rows, "strokes": sched, "write": float(sched["length"]),
		"at": rect.position + shift + Vector2(0.0, rect.size.y), "k": 1.0 / Handwriting.PX_PER_PT, "w": rect.size.x,
		"h": rect.size.y, "d": 0.0, "after": int(l.get("after", 0)), "span": 0, "about": 0}
