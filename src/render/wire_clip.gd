extends RefCounted
class_name WireClip

## WireClip - a paper clip of bent wire, gripping a sheet at its edge, as it is seen from either side of the sheet. Its frame runs
## its length down +y from the bend that joins its two layers; the sheet is slid in between them as far as the bend, which is all
## that stands past the sheet's edge. One loop a side: the front (what it holds on) shows the small inner loop, the back the big
## outer one. How long, how wide and of what wire are a row ([constant SCHEMA]).
##
## Test: tests/render/wire_clip_unit.gd, tests/format/notebook_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"long": {"type": "number", "min": 8.0, "max": 4000.0, "default": 150.0, "blurb": "How long it is (px)."},
	"half": {"type": "number", "min": 2.0, "max": 1000.0, "default": 14.0, "blurb": "Half as wide as its big loop (px)..."},
	"gap": {"type": "number", "min": 0.5, "max": 500.0, "default": 5.0,
		"blurb": "...the small one's wire so far inside it (px)."},
	"past": {"type": "number", "min": 0.0, "max": 400.0, "default": 6.0,
		"blurb": "How far past the sheet's edge its bend stands (px)."},
	"wire": {"type": "number", "min": 0.5, "max": 100.0, "default": 3.4, "blurb": "How thick its wire is (px)."},
	"tone": {"type": "color", "default": "#999ea8", "blurb": "The wire's color..."},
	"shine": {"type": "color", "default": "#edf0f5", "blurb": "...and the light along it."}}}
## The points of each bend.
const ARC := 12

var long := 150.0
var half := 14.0
var past := 6.0
var _gap := 5.0
var _wire := 3.4
var _tone := Color.GRAY
var _shine := Color.WHITE


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	long = float(r["long"])
	half = float(r["half"])
	past = float(r["past"])
	_gap = minf(float(r["gap"]), half * 0.9)
	_wire = float(r["wire"])
	_tone = Color.html(String(r["tone"]))
	_shine = Color.html(String(r["shine"]))


## Its wire as it is seen from the front or the [param back].
##
## The bend wraps the sheet's edge: past its apex (the point furthest off the sheet) the wire turns round the edge to the other
## side, so here it stops at the edge rather than come back across the sheet. The front runs up to the apex and on only while
## still off the sheet; the back is the same wire from the other side, beginning where it comes back round.
func path(back: bool) -> PackedVector2Array:
	var wire := PackedVector2Array()
	for p in _whole(back):
		wire.append(Vector2(p.x, long - p.y))
	var apex := 0
	for i in wire.size():
		if wire[i].y < wire[apex].y:
			apex = i
	var out := PackedVector2Array()
	if not back:
		out = wire.slice(0, apex + 1)
		for i in range(apex + 1, wire.size()):
			if wire[i].y > past:
				out.append(_at_edge(wire[i - 1], wire[i]))
				break
			out.append(wire[i])
		return out
	var start := 0
	for i in range(apex, -1, -1):
		if wire[i].y > past:
			start = i + 1
			out.append(_at_edge(wire[i + 1], wire[i]))
			break
	out.append_array(wire.slice(start))
	return out


func _at_edge(off: Vector2, on: Vector2) -> Vector2:
	return off.lerp(on, (past - off.y) / maxf(on.y - off.y, 0.001))


## ...the bend's side of the wire whole, its far loop at y = 0 and the bend at [member long].
func _whole(back: bool) -> PackedVector2Array:
	var inner := half - _gap
	var joins := half - _gap * 0.5          # the bend's radius, from the small loop's wire to the big one's
	var bend := Vector2(-_gap * 0.5, long - joins)
	var out := PackedVector2Array()
	if back:
		_arc(out, bend, joins, 0.0, PI)
		_arc(out, Vector2(0.0, half), half, PI, TAU)
		out.append(Vector2(half, long * 0.78))
		return out
	out.append(Vector2(-inner, long * 0.62))
	_arc(out, Vector2(0.0, long * 0.22 + inner), inner, PI, TAU)
	_arc(out, bend, joins, 0.0, PI)
	return out


static func _arc(out: PackedVector2Array, at: Vector2, radius: float, from: float, to: float) -> void:
	for k in ARC + 1:
		out.append(at + Vector2.from_angle(lerpf(from, to, float(k) / float(ARC))) * radius)


## How far in over the sheet it reaches from its bend, at [param at] turned by [param angle]: its inner end.
func reaches(at: Vector2, angle: float) -> Vector2:
	return at + Vector2.DOWN.rotated(angle) * long


## It drawn on [param ci] placed by [param xf], the front or the [param back], its [param shadow] on the sheet under it.
func draw(ci: CanvasItem, xf: Transform2D, back := false, shadow := true) -> void:
	var wire := path(back)
	if shadow:
		ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(3.0, 4.0)) * xf)
		ci.draw_polyline(wire, Color(0, 0, 0, 0.22), _wire + 0.8, true)
	ci.draw_set_transform_matrix(xf)
	ci.draw_polyline(wire, _tone, _wire, true)
	ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(-0.7, -0.7)) * xf)
	ci.draw_polyline(wire, _shine, _wire * 0.32, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
