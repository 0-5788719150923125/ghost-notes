extends RefCounted
class_name Callout

## Callout - words written on a picture that moves under them (a scope, a map, a plan of a room): a few lines set beside a mark,
## on whichever side is clear, and a name held in a box with its foot always in one place. Beside a mark near the far edge the
## lines go on its other side, and where the box is in the way, above it or below. Its letters and gaps are a row ([constant
## SCHEMA]).
##
## Pure. Test: tests/render/callout_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"font": {"type": "key", "default": "typed", "blurb": "Its type ([Fonts])."},
	"size": {"type": "count", "min": 1, "max": 1024, "required": true, "blurb": "The letters beside a mark (px)..."},
	"line": {"type": "number", "min": 1.0, "max": 2048.0, "required": true, "blurb": "...a line of them..."},
	"gap": {"type": "number", "min": 0.0, "max": 4096.0, "required": true, "blurb": "...and how far from the mark they stand."},
	"held_size": {"type": "count", "min": 1, "max": 1024, "required": true,
		"blurb": "The letters of the name in its box (px)..."},
	"held_line": {"type": "number", "min": 1.0, "max": 2048.0, "required": true, "blurb": "...a line of them..."},
	"held_wide": {"type": "number", "min": 1.0, "max": 8192.0, "required": true, "blurb": "...its widest line..."},
	"held_pad": {"type": "number", "min": 0.0, "max": 2048.0, "default": 0.0, "blurb": "...and the box's margin."}}}
## Where a line's letters stand in it: how far under its middle beside a mark (a share of their size), how far down it in a box.
const UNDER_MIDDLE := 0.32
const DOWN_LINE := 0.78


## One line: its words, where its baseline begins, and the room it takes.
class Line extends RefCounted:
	var said := ""
	var base := Vector2.ZERO
	var rect := Rect2()


## A name in its box.
class Held extends RefCounted:
	var rect := Rect2()
	var lines: Array[Line] = []


var size := 1
var line := 1.0
var gap := 0.0
var held_size := 1
var _held_line := 1.0
var _held_wide := 1.0
var _held_pad := 0.0
var _font: Font


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	size = int(row["size"])
	line = float(row["line"])
	gap = float(row["gap"])
	held_size = int(row["held_size"])
	_held_line = float(row["held_line"])
	_held_wide = float(row["held_wide"])
	_held_pad = float(row["held_pad"])
	_font = Fonts.face(String(row["font"]))


## Lines [param words] beside a mark at [param at]: on its right, on its left once it is past [param turns_at]; the other side,
## above or below where that, grown by [param pad] all round, would meet [param avoid] (nothing to avoid where it is empty).
func beside(at: Vector2, words: PackedStringArray, turns_at: float, avoid := Rect2(), pad := Vector2.ZERO) -> Array[Line]:
	var widths := PackedFloat32Array()
	var w := 0.0
	for l in words:
		widths.append(_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		w = maxf(w, widths[-1])
	var h := line * float(words.size())
	var right := Vector2(at.x + gap, at.y - h * 0.5)
	var left := Vector2(at.x - gap - w, at.y - h * 0.5)
	var near := at.x < turns_at
	var sides := PackedVector2Array([right if near else left, left if near else right, Vector2(at.x - w * 0.5, at.y - gap - h),
		Vector2(at.x - w * 0.5, at.y + gap)])
	var corner := sides[0]
	if avoid.has_area():
		for c in sides:
			if not Rect2(c, Vector2(w, h)).grow_individual(pad.x, pad.y, pad.x, pad.y).intersects(avoid):
				corner = c
				break
	var out: Array[Line] = []
	for k in words.size():
		var x := corner.x if corner.x >= at.x or corner.x + w <= at.x else at.x - widths[k] * 0.5
		var y := corner.y + line * (float(k) + 0.5)
		var l := Line.new()
		l.said = words[k]
		l.base = Vector2(x, y + float(size) * UNDER_MIDDLE)
		l.rect = Rect2(x, y - line * 0.5, widths[k], line)
		out.append(l)
	return out


## [param name] in its box, the middle of the box's foot at [param foot]: parted at each comma, then broken over lines no wider
## than the row says, each line in the middle.
func held(name: String, foot: Vector2) -> Held:
	var words := PackedStringArray()
	var parts := name.split(", ", false)
	for i in parts.size():
		var now := ""
		for word in (parts[i] + ("," if i < parts.size() - 1 else "")).split(" ", false):
			var next := word if now.is_empty() else now + " " + word
			if not now.is_empty() and _font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, held_size).x > _held_wide:
				words.append(now)
				next = word
			now = next
		if not now.is_empty():
			words.append(now)
	var widths := PackedFloat32Array()
	var w := 0.0
	for l in words:
		widths.append(_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, held_size).x)
		w = maxf(w, widths[-1])
	var box := Vector2(w, _held_line * float(words.size())) + Vector2.ONE * _held_pad * 2.0
	var out := Held.new()
	out.rect = Rect2(foot + Vector2(-box.x * 0.5, -box.y), box)
	for k in words.size():
		var l := Line.new()
		l.said = words[k]
		l.base = Vector2(foot.x - widths[k] * 0.5, out.rect.position.y + _held_pad + _held_line * (float(k) + DOWN_LINE))
		l.rect = Rect2(l.base.x, out.rect.position.y + _held_pad + _held_line * float(k), widths[k], _held_line)
		out.lines.append(l)
	return out
