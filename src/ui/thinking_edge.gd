extends Control
class_name ThinkingEdge

## ThinkingEdge - a border drawn round its parent while something is thought out: a gradient from black to white running
## round the edge, its hills and valleys rolled along like a wheel turning. Each roll is eased at both ends, so it slows
## into every crest and trough, and between rolls it often stops altogether: work and hesitation both. Drawn over its
## parent's edge (outside the room a [PanelContainer]'s panel leaves round it), taking no clicks; turns only while it is seen.
##
##   panel.add_child(ThinkingEdge.new())
##
## [member pushed] turns it by hand instead: each [method push] (a key typed) gives it a shove, harder the quicker they come;
## it coasts on, slows over the hills of the gradient, rolls back from one it has not the speed to get over, and comes to
## rest in a valley.
##
##   box.add_child(ThinkingEdge.new(true))  ...  edge.push()

## How thick the edge is drawn, and how round its corners are (pixels).
const WIDTH := 2.0
const RADIUS := 8.0
## The hills round the edge: how many of each, and how much each weighs in the brightness.
const HILLS := [[1, 0.55], [2, 0.3], [5, 0.15]]
## A roll: how far it turns (radians of the slowest hills), and how long it takes (seconds).
const ROLL := Vector2(0.6, 3.2)
const ROLL_S := Vector2(0.5, 2.2)
## How likely a roll is followed by a stop, and how long one lasts (seconds).
const STOPS := 0.55
const STOP_S := Vector2(0.4, 2.6)
## Points along the edge.
const STEPS := 160

var _rng := RandomNumberGenerator.new()
var _phase := 0.0
var _from := 0.0
var _to := 0.0
var _t := 0.0
var _long := 0.0
var _rest := 0.0
## Turned by [method push], never by itself.
var pushed := false
var _speed := 0.0
var _last_push := 0


## Shoved by what is written: a key's worth, the more the quicker it follows the one before.
const SHOVE := 0.9
## How much of its speed it keeps a second, and how steep its hills are.
const KEEPS := 0.35
const HILL := 1.6


func push() -> void:
	var now := Time.get_ticks_msec()
	var gap := clampf((now - _last_push) / 1000.0, 0.05, 1.5)
	_last_push = now
	_speed += SHOVE * (0.4 + 0.25 / gap) * (1.0 if _speed >= 0.0 else 0.5)
	_speed = minf(_speed, 6.0)


func _init(by_hand := false) -> void:
	pushed = by_hand
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	_phase = _rng.randf() * TAU
	_next()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if pushed:
		# hills in the way: a slope that holds it back going up and lets it run going down
		_speed += -HILL * sin(_phase * 2.0) * delta
		_speed *= pow(KEEPS, delta)
		if absf(_speed) < 0.02 and absf(sin(_phase * 2.0)) < 0.15:
			_speed = 0.0
		if _speed != 0.0:
			_phase += _speed * delta
			queue_redraw()
		return
	if _rest > 0.0:
		_rest -= delta
		return
	_t += delta
	var k := clampf(_t / _long, 0.0, 1.0)
	_phase = lerpf(_from, _to, k * k * (3.0 - 2.0 * k))
	queue_redraw()
	if k >= 1.0:
		if _rng.randf() < STOPS:
			_rest = _rng.randf_range(STOP_S.x, STOP_S.y)
		_next()


# The next roll, either way, from where it stands.
func _next() -> void:
	_from = _phase
	_to = _phase + _rng.randf_range(ROLL.x, ROLL.y) * (1.0 if _rng.randf() < 0.7 else -1.0)
	_long = _rng.randf_range(ROLL_S.x, ROLL_S.y)
	_t = 0.0


func _draw() -> void:
	# on the parent's own edge, outside the room its panel leaves round what is in it
	var r := Rect2(Vector2.ZERO, size)
	var box := (get_parent() as Control).get_theme_stylebox("panel") if get_parent() is PanelContainer else null
	if box != null:
		r = r.grow_individual(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP), box.get_margin(SIDE_RIGHT),
			box.get_margin(SIDE_BOTTOM))
	var pts := _outline(r.grow(-WIDTH * 0.5))
	var cols := PackedColorArray()
	var n := pts.size()
	for i: int in n:
		var s := TAU * float(i) / float(n - 1)
		var v := 0.0
		for h: Array in HILLS:
			v += float(h[1]) * (0.5 + 0.5 * sin(float(h[0]) * s + _phase * float(h[0]) * (1.0 if int(h[0]) % 2 == 1 else -0.6)))
		cols.append(Color(v, v, v))
	draw_polyline_colors(pts, cols, WIDTH, true)


# The rounded rectangle [param r] as one closed line of [constant STEPS] points, evenly spaced along it.
func _outline(r: Rect2) -> PackedVector2Array:
	var rad := minf(RADIUS, minf(r.size.x, r.size.y) * 0.5)
	var raw := PackedVector2Array()
	var corners := [[r.position + Vector2(r.size.x - rad, rad), -PI * 0.5],
		[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5],
		[r.position + Vector2(rad, rad), PI]]
	for c: Array in corners:
		for j: int in 9:
			var a := float(c[1]) + PI * 0.5 * j / 8.0
			raw.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * rad)
	raw.append(raw[0])
	var total := 0.0
	for i: int in range(1, raw.size()):
		total += raw[i].distance_to(raw[i - 1])
	var out := PackedVector2Array([raw[0]])
	var at := 0
	var gone := 0.0
	for k: int in range(1, STEPS):
		var want := total * k / float(STEPS - 1)
		while at < raw.size() - 2 and gone + raw[at].distance_to(raw[at + 1]) < want:
			gone += raw[at].distance_to(raw[at + 1])
			at += 1
		var seg := raw[at].distance_to(raw[at + 1])
		out.append(raw[at].lerp(raw[at + 1], clampf((want - gone) / maxf(seg, 0.001), 0.0, 1.0)))
	return out
