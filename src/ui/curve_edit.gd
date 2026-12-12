extends Control
class_name CurveEdit

## CurveEdit - a curve of points dragged in a box: left to right is what the curve runs along (a stretch of words, a word), 0 to
## 1, bottom to top its value from [member lo] to [member hi] (a multiplier on a log scale, [member log_scale]), a faint line at
## [member neutral] where it moves nothing. With no points it lies on that line. With a [member knee] the scale is fine near
## neutral and gathers toward the ends (an inverse hyperbolic sine past the knee), so a wide range keeps its small moves.
##
## Drag a point to move it; double-click the box to add one there, a point to take it off (right-click takes one off too). A point
## pinned to a name ([member pins]: `[name, value]` in place of `[x, value]`) is drawn where its name stands and moves up and down
## only. [signal edited] when a drag lets go or a point comes or goes: [member points] is then the curve. Under the pointer, the
## value there in its unit ([member unit]). A lone point moves up and down only: one point is a value held all along, wherever
## it is drawn.
##
## WHAT IS HEARD, drawn behind: where [member heard] is given, a faint line of the curve as it is heard - the share of it heard at
## each place (eased in, a shape) - and past the end a strip [member tail] wide where it lets go.

signal edited

const PAD := 6.0
const HIT := 8.0
const SAMPLES := 48

## The curve: `[[x, value]]` in order of x, x 0 to 1 or a name of [member pins].
var points: Array = []
var lo := -1.0
var hi := 1.0
var neutral := 0.0
## Drawn on a log scale: a multiplier, whose lo and hi are above 0.
var log_scale := false
## How far from neutral the scale stays even (in the value's units, or its log on a log scale) before it gathers toward the ends;
## 0 even all the way.
var knee := 0.0
## Where each pinned name is drawn, 0 to 1.
var pins := {}
## How the curve runs between points: "line" straight (a stretch's axis), "ease" eased (a word's pitch, as the host draws it).
var between := "line"
## Said after a value under the pointer ("x", "st", "dB").
var unit := ""
## The names along the bottom, `[[x, text]]` ("start", "end"): one at 1 or past it is set to end there.
var marks: Array = []
## (x: float, ramp: bool) -> float: the share of the curve heard at x, 0 to 1 along it and past 1 in the [member tail] - a ramp
## (two points or more) asked apart, since a shape does not scale one. Invalid: nothing drawn behind.
var heard := Callable()
## How far past the end the box runs, in the curve's own lengths: where what is heard lets go. 0 for none.
var tail := 0.0

var _drag := -1
var _hover := Vector2(-1, -1)
var _font: Font


func _init() -> void:
	custom_minimum_size = Vector2(220, 56)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	set_process_input(false)


func _ready() -> void:
	_font = get_theme_default_font()


## [param p]'s x, 0 to 1: a pinned point where its name stands.
func x_of(p: Array) -> float:
	return float(pins.get(String(p[0]), 0.5)) if p[0] is String else float(p[0])


## Value [param v] as the scale lays it out evenly: its log on a log scale, from neutral, through the knee.
func _warp(v: float) -> float:
	var t := log(maxf(v, 1e-4)) - log(maxf(neutral, 1e-4)) if log_scale else v - neutral
	return asinh(t / knee) if knee > 0.0 else t


func _unwarp(t: float) -> float:
	var d := sinh(t) * knee if knee > 0.0 else t
	return exp(d + log(maxf(neutral, 1e-4))) if log_scale else d + neutral


func _y_unit(v: float) -> float:
	return inverse_lerp(_warp(lo), _warp(hi), _warp(v))


func _value_at_unit(u: float) -> float:
	return _unwarp(lerpf(_warp(lo), _warp(hi), clampf(u, 0.0, 1.0)))


func _to_px(x: float, v: float) -> Vector2:
	var w := (size.x - 2.0 * PAD) / (1.0 + maxf(tail, 0.0))
	var h := size.y - 2.0 * PAD
	return Vector2(PAD + x * w, PAD + (1.0 - clampf(_y_unit(v), 0.0, 1.0)) * h)


func _from_px(at: Vector2) -> Vector2:
	var w := maxf((size.x - 2.0 * PAD) / (1.0 + maxf(tail, 0.0)), 1.0)
	var h := maxf(size.y - 2.0 * PAD, 1.0)
	return Vector2(clampf((at.x - PAD) / w, 0.0, 1.0), _value_at_unit(1.0 - (at.y - PAD) / h))


## The curve as heard at [param x] (0 to 1, past 1 in the tail): its value at that place, or its end's past it, [member heard]'s
## share of the way from neutral - on a log scale a share of its log.
func heard_at(x: float) -> float:
	var v := value_at(minf(x, 1.0))
	var k := float(heard.call(x, points.size() > 1)) if heard.is_valid() else 1.0
	if log_scale:
		return exp(log(maxf(neutral, 1e-4)) + k * (log(maxf(v, 1e-4)) - log(maxf(neutral, 1e-4))))
	return neutral + k * (v - neutral)


## The points in order of where they are drawn.
func _sorted() -> Array:
	var out := points.duplicate(true)
	out.sort_custom(func(a: Array, b: Array) -> bool: return x_of(a) < x_of(b))
	return out


## The curve's value at [param x], 0 to 1: held before its first point and after its last.
func value_at(x: float) -> float:
	var pts := _sorted()
	if pts.is_empty():
		return neutral
	if x <= x_of(pts[0]):
		return float(pts[0][1])
	for i in range(pts.size() - 1):
		var x0 := x_of(pts[i])
		var x1 := x_of(pts[i + 1])
		if x <= x1:
			var u := (x - x0) / (x1 - x0) if x1 > x0 else 1.0
			if between == "ease":
				u = u * u * (3.0 - 2.0 * u)
			var a := float(pts[i][1])
			var b := float(pts[i + 1][1])
			return exp(lerpf(log(maxf(a, 1e-4)), log(maxf(b, 1e-4)), u)) if log_scale else lerpf(a, b, u)
	return float(pts[pts.size() - 1][1])


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0, 0, 0, 0.25))
	draw_rect(r, Color(1, 1, 1, 0.12), false, 1.0)
	var ny := _to_px(0.0, neutral).y
	var end_x := _to_px(1.0, neutral).x
	if tail > 0.0:
		draw_rect(Rect2(Vector2(end_x, 1.0), Vector2(size.x - end_x - 1.0, size.y - 2.0)), Color(1, 1, 1, 0.04))
		draw_line(Vector2(end_x, PAD), Vector2(end_x, size.y - PAD), Color(1, 1, 1, 0.14), 1.0)
	draw_dashed_line(Vector2(PAD, ny), Vector2(size.x - PAD, ny), Color(1, 1, 1, 0.25), 1.0, 4.0)
	# (what is heard, behind the curve: eased in, shaped, let go past the end)
	if heard.is_valid() and not points.is_empty():
		var faint := PackedVector2Array()
		var n := int(SAMPLES * (1.0 + tail))
		for k in n + 1:
			var x := float(k) / float(SAMPLES)
			faint.append(_to_px(x, heard_at(x)))
		draw_polyline(faint, Color(1.0, 0.8, 0.45, 0.55), 1.5, true)
	for name: Variant in pins:
		var px := _to_px(float(pins[name]), neutral).x
		draw_line(Vector2(px, PAD), Vector2(px, size.y - PAD), Color(1, 0.85, 0.4, 0.18), 1.0)
	var line := PackedVector2Array()
	for k in SAMPLES + 1:
		var x := float(k) / float(SAMPLES)
		line.append(_to_px(x, value_at(x)))
	draw_polyline(line, Color(0.55, 0.85, 1.0, 0.95), 2.0, true)
	for i in points.size():
		var p: Array = points[i]
		var at := _to_px(x_of(p), float(p[1]))
		var pinned: bool = p[0] is String
		draw_circle(at, 4.5, Color(1, 0.85, 0.4) if pinned else Color(0.55, 0.85, 1.0))
		draw_arc(at, 4.5, 0.0, TAU, 16, Color(0, 0, 0, 0.6), 1.0)
	if _font != null:
		for m: Variant in marks:
			var mx := _to_px(float(m[0]), lo).x
			var ends := float(m[0]) >= 1.0 - 1e-6
			var tw := _font.get_string_size(String(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			draw_string(_font, Vector2(mx - tw - 2.0 if ends else mx + 2.0, size.y - 2.0), String(m[1]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.4))
		var said := ""
		if _drag >= 0 and _drag < points.size():
			said = _say(float(points[_drag][1]))
		elif _hover.x >= 0.0:
			said = _say(_from_px(_hover).y)
		if not said.is_empty():
			draw_string(_font, Vector2(size.x - PAD - 64.0, PAD + 9.0), said, HORIZONTAL_ALIGNMENT_RIGHT, 64.0, 10,
				Color(1, 1, 1, 0.75))


## What the curve says in a few words, in its unit: "" with no points, its value with one, its first to its last with more
## ("0.90x", "-2.00 st → +1.00 st").
func said() -> String:
	var pts := _sorted()
	if pts.is_empty():
		return ""
	var a := _say(float(pts[0][1]))
	var b := _say(float(pts[pts.size() - 1][1]))
	return a if pts.size() == 1 or a == b else "%s → %s" % [a, b]


func _say(v: float) -> String:
	var t := ("%.2f" % v) if absf(v) < 10.0 else ("%.1f" % v)
	if unit == "x":
		return t + "x"
	return ("+" if v > 0.0 else "") + t + ((" " + unit) if not unit.is_empty() else "")


func _nearest(at: Vector2) -> int:
	var best := -1
	var d := HIT
	for i in points.size():
		var p: Array = points[i]
		var q := _to_px(x_of(p), float(p[1]))
		if q.distance_to(at) <= d:
			d = q.distance_to(at)
			best = i
	return best


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and mb.double_click:
			var i := _nearest(mb.position)
			if i >= 0:
				points.remove_at(i)
			else:
				var v := _from_px(mb.position)
				points.append([snappedf(v.x, 0.01), snappedf(v.y, 0.01)])
				points = _sorted()
			_drag = -1
			queue_redraw()
			edited.emit()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_drag = _nearest(mb.position)
			set_process_input(_drag >= 0)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			accept_event()   # a drag's release is [method _input]'s
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var i := _nearest(mb.position)
			if i >= 0:
				points.remove_at(i)
				queue_redraw()
				edited.emit()
			accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		_hover = mm.position
		queue_redraw()


## A drag, from its press to the button's release: the point follows the pointer, and the curve is said ([signal edited]) only
## when the button comes up. Read here rather than in [method _gui_input], which stops hearing the pointer when its window loses
## focus mid-drag and is never told of the release: the point would stop following and stay taken. A motion with the button up
## is a release missed while the pointer was elsewhere.
func _input(event: InputEvent) -> void:
	if _drag < 0:
		set_process_input(false)
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		_let_go()
		_handled()
		return
	var mm := event as InputEventMouseMotion
	if mm == null:
		return
	if mm.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		_let_go()
		return
	var at := (make_input_local(mm) as InputEventMouseMotion).position if is_inside_tree() else mm.position
	_hover = at
	if _drag < points.size():
		var v := _from_px(at)
		var p: Array = points[_drag]
		# (a pinned point, or a lone one - a value held all along - moves up and down only)
		var fixed: bool = p[0] is String or points.size() == 1
		points[_drag] = [p[0] if fixed else snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	queue_redraw()
	_handled()


func _handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _let_go() -> void:
	_drag = -1
	set_process_input(false)
	points = _sorted()
	queue_redraw()
	edited.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = Vector2(-1, -1)
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()
