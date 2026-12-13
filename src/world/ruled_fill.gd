extends RefCounted
class_name RuledFill

## RuledFill - what is written down a ruled page ([Pad.Page]), each thing where the one before it leaves room: a hand's line on
## the next rule ([HandLines]), a formula or words TeX set with its baseline on one, a drawing across the column's middle, and the
## page turned where the next would run off its foot. Pure: a function of the actions, the typeset sizes and its row ([constant
## SCHEMA]: the rules left empty and the clear kept round a drawing, a definition's `fill`).
##
## Each action comes back placed: `page`, `at` (its baseline's left end, px), `w`, `h` and `d` as drawn, `k` the scale it took to
## fit the column, `turn` on what begins a page by turning to it. A strike stands on the page of what it crosses out (`of`, the
## last thing written unless it says); a point with no `of` names what it points at (`target`: a thing's `name`, or a part of it,
## [method WorkInk.parts_of]), the latest written. Test: tests/world/ruled_fill_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"head": {"type": "count", "max": 20, "default": 0, "label": "Head", "blurb": "Rules left empty at a page's head."},
	"clear": {"type": "number", "min": 0.0, "max": 200.0, "default": 10.0, "label": "Clear",
		"blurb": "The least between a thing typeset and what is above it (px)."},
	"above": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.5, "label": "Over a drawing",
		"blurb": "...and more over a drawing (rules)."},
	"below": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.5, "label": "Under a drawing",
		"blurb": "Kept clear under a drawing (rules)."},
	"stands": {"type": "toggle", "default": true, "label": "Stands on a rule", "blurb": "Is a drawing's foot on a rule?"},
	"settle": {"type": "seconds", "max": 10.0, "default": 0.0, "label": "Settle",
		"blurb": "A drawing that begins a page waits this long after the turn."}}}
## A hand's line in its box: so much of its hand's ascent clears what is over it, so much of its descent is kept from what is
## under it and stands for its depth, and a line struck through is crossed half this high over its baseline (px).
const RISES := 0.8
const DROPS := 0.6
const DEPTH := 0.5
const BODY := 20.0

var _sheet: Pad.Page
var _head := 0
var _clear := 10.0
var _above := 0.5
var _below := 0.5
var _stands := true
var _settle := 0.0
var _hand := Handwriting.DEFAULT

var _page := 0
## Where the writing has come to on the page: the last line's baseline, and how far down it is written (px).
var _base := 0.0
var _foot := 0.0
## Is anything on the page yet, and is the last of it a line of a hand's?
var _started := false
var _in_lines := false


func _init(sheet: Pad.Page, row: Dictionary = {}, hand := Handwriting.DEFAULT) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_sheet = sheet
	_head = int(r["head"])
	_clear = float(r["clear"])
	_above = float(r["above"])
	_below = float(r["below"])
	_stands = bool(r["stands"])
	_settle = float(r["settle"])
	_hand = hand
	_fresh()


## [param actions] placed down the pages, [param sizes] what TeX laid out (id -> record, in points).
func lay(actions: Array, sizes: Dictionary) -> Array:
	var out: Array = []
	var last := -1
	var named := {}         # a name -> [which, part]: the latest thing written under it
	for a: Dictionary in actions:
		var act := a.duplicate()
		act["i"] = out.size()
		act["page"] = _page
		act["turn"] = false
		match String(act["kind"]):
			"strike":
				var of := int(act.get("of", last))
				act["of"] = of
				if of >= 0 and of < out.size():
					act["page"] = int((out[of] as Dictionary)["page"])
			"point":
				if not act.has("of"):
					var got: Array = named.get(String(act.get("target", "")).to_lower(), [-1, ""])
					act["of"] = int(got[0])
					act["part"] = String(got[1])
			"pad", "pad-text", "draw":
				if act.has("w_pt"):
					_line(act)
				else:
					_typeset(act, sizes.get(String(act["id"]), {}) as Dictionary)
				last = out.size()
				if not String(act.get("name", "")).is_empty():
					named[String(act["name"]).to_lower()] = [last, ""]
				for part in WorkInk.parts_of(String(act.get("tex", ""))):
					named[part.to_lower()] = [last, part]
		out.append(act)
	return out


## A hand's line on the next rule - a paragraph's first a rule further where one is over it - or going on along the one above it.
func _line(act: Dictionary) -> void:
	var drop := Handwriting.descent_px(_hand)
	var x := _sheet.left
	var base := _next_base(Handwriting.ascent_px(_hand) * RISES)
	if _in_lines and bool(act.get("para", false)):
		base += _sheet.rule
	if bool(act.get("cont", false)) and _in_lines:
		base = _base
		x += float(act.get("cont_x", 0.0))
	elif _started and (bool(act.get("page_break", false)) or base + drop > _sheet.px.y - _sheet.foot):
		_turn(act)
		base = _next_base(0.0)
	_put(act, Vector2(x, base), [float(act["w_pt"]) * Handwriting.PX_PER_PT, BODY, drop * DEPTH], 1.0)
	_base = base
	_foot = base + drop * DROPS
	_in_lines = true


## A thing TeX set ([param r], its record), drawn no wider than its column: words and formulas on a rule from the margin or the
## indent, a drawing across the middle, with the lines written of it under it where they fit on one page (`keep`).
func _typeset(act: Dictionary, r: Dictionary) -> void:
	var drawn := String(act["kind"]) == "draw"
	if r.is_empty() and drawn:
		r = WorkInk.figure_size(String(act.get("tex", "")))
	var w := float(r.get("w", 6.0 * String(act.get("tex", "")).length())) * Handwriting.PX_PER_PT
	var h := float(r.get("h", 8.0)) * Handwriting.PX_PER_PT
	var d := float(r.get("d", 2.0)) * Handwriting.PX_PER_PT
	var x := _sheet.indent if String(act["kind"]) == "pad" else _sheet.left
	var room := _sheet.room(x)
	var k := minf(1.0, room / w) if w > 0.0 else 1.0
	var ruled := _stands or not drawn
	var over := _clear + (_sheet.rule * _above if drawn else 0.0)
	var end := _sheet.px.y - _sheet.foot
	var base := _stand(over + h * k, ruled)
	var keep := int(act.get("keep", 0))
	if _started:
		var kept := (float(keep + 1) + maxf(_below - 0.25, 0.0)) * _sheet.rule + Handwriting.descent_px(_hand) if keep > 0 \
			else 0.0
		var fits := _top() + over + (h + d) * k + kept <= end
		if bool(act.get("page_break", false)) or base + d * k > end or (fits and base + d * k + kept > end):
			_turn(act)
			if drawn and _settle > 0.0:
				act["settle"] = _settle
			base = _stand(over + h * k, ruled)
	if drawn:
		x += maxf(0.0, (room - w * k) * 0.5)
	_put(act, Vector2(x, base), [w * k, h * k, d * k], k)
	_base = base
	_foot = base + d * k + (_sheet.rule * _below if drawn else 0.0)
	_in_lines = false


## [param act] stood at [param at], [param box] its width, its height over its baseline and its depth under it as drawn.
func _put(act: Dictionary, at: Vector2, box: Array[float], k: float) -> void:
	act["page"] = _page
	act["at"] = at
	act["k"] = k
	act["w"] = box[0]
	act["h"] = box[1]
	act["d"] = box[2]
	_started = true


func _turn(act: Dictionary) -> void:
	_page += 1
	act["turn"] = true
	_fresh()


func _fresh() -> void:
	_foot = _top()
	_base = _foot
	_started = false
	_in_lines = false


## Where a page's writing starts down from: a rule over the first left free.
func _top() -> float:
	return _sheet.first + _sheet.rule * float(_head - 1)


## The baseline of a thing [param rise] px tall under what is written: on a rule, or ([param ruled] false) right under it.
func _stand(rise: float, ruled: bool) -> float:
	return _sheet.snap(_foot + rise) if ruled else _foot + rise


func _next_base(rise: float) -> float:
	return _sheet.snap(maxf(_foot + rise, _base + _sheet.rule))
