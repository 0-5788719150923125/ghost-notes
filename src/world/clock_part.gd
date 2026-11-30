extends FormatPart
class_name ClockPart

## ClockPart - a flip clock over show time (next/formats_as_data.md): four split-flap cards and a colon, set to a time where the
## format says and running a minute a minute from there, each minute's cards turning over as a split-flap's do, the rightmost that
## changes first. The format hands it when each time is set ([method set_times]: a time set comes up a minute short and turns that
## minute, the black before it a jump in the story's time) and how far it runs; it draws its own face ([method texture], [method
## show]) and plays its own sounds ([method sounds]: a click as each card slaps down).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's clock); its cards, tests/dispatch/dispatch_script_unit.gd.

const FIELDS := {
	"face": {"label": "Face", "type": "text", "default": "cards",
		"blurb": "Which face of its thing its cards are shown on (its make's `face`)."},
	"role": {"label": "Role", "type": "text", "default": "clock",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
}
## A card turning over ([method flap_angle]): one flap's whole turn (seconds), the share of it at which it slaps down - falling
## faster all the way, as a flap let go does - and the bounce it gives (radians); each digit to the left trips this long after the
## one on its right, so four turn in [constant TURN].
const FLAP := 0.16
const LAND := 0.8
const BOUNCE := 0.2
const STAGGER := 0.06
const TURN := FLAP + 3.0 * STAGGER
## The face and the digits its cards are cut from (one atlas, drawn once: a card's halves are its regions), in pixels.
const SIZE := Vector2i(448, 200)
const DIGIT_CELL := Vector2i(96, 160)
const DIGIT_FACE := "res://fonts/cards/CourierPrime-Bold.ttf"
## Most turns counted after a time set, so a clock never set again stops counting somewhere (a minute each).
const TURNS_MOST := 600

var _sets: Array = []            # each time set: [t (its cards turning over), minutes into the day, from (when it is set)]
var _until := 0.0                # how far it runs
var _digits: SubViewport
var _face_vp: SubViewport
var _face: _Face
var _font: Font


func mount(_st: SubViewport) -> void:
	_font = load(DIGIT_FACE)
	_digits = _viewport(Vector2i(DIGIT_CELL.x * 10, DIGIT_CELL.y))
	_digits.transparent_bg = true
	var d := _Face.new(self, true)
	_digits.add_child(d)
	_face_vp = _viewport(SIZE)
	_face = _Face.new(self, false)
	_face_vp.add_child(_face)


func _viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp


## The face its thing shows (null before it is mounted).
func texture() -> Texture2D:
	return _face_vp.get_texture() if _face_vp != null else null


## When each time is set, [param sets] `[[t, minutes, from]]` (t when its cards turn over, minutes into the day, and from when
## it is set: before then the cards stand as they were), in order; it runs to [param until].
func set_times(sets: Array, until: float) -> void:
	_sets = sets
	_until = until


## The clock at [param t]: `{from, to, u}` - what its cards show and, while they turn, what they turn from - {} with no time set
## yet. A time set turns them to it from a minute before it; from there it runs a minute a minute, each minute turning over.
func clock_at(t: float) -> Dictionary:
	var set_t := -INF
	var set_to := -1
	var was := -1
	for s in _sets:
		if float(s[2]) > t:
			break
		# the cards come up a minute short of the time set and turn that minute, never from wherever they had run to before
		was = int(s[1]) - 1
		set_t = float(s[0])
		set_to = int(s[1])
	return {} if set_to < 0 else _at(t, set_t, set_to, was)


func _at(t: float, set_t: float, set_to: int, was: int) -> Dictionary:
	if t < set_t + TURN:
		var u := clampf((t - set_t) / TURN, 0.0, 1.0)
		return {"from": text(was), "to": text(set_to if t >= set_t else was), "u": u if t >= set_t else 1.0}
	var gone := int(floor((t - set_t) / 60.0))
	var into := t - set_t - float(gone) * 60.0
	if gone > 0 and into < TURN:
		return {"from": text(set_to + gone - 1), "to": text(set_to + gone), "u": into / TURN}
	return {"from": text(set_to + gone), "to": text(set_to + gone), "u": 1.0}


## Every turn of the cards: `[t, from, to]` - each time set (from a minute before it) and each minute after, to the next time set
## or as far as it runs. Counted, never asked of [method clock_at] a minute at a time.
func turns() -> Array:
	var out: Array = []
	for k in _sets.size():
		var t := float(_sets[k][0])
		var c := int(_sets[k][1])
		out.append([t, text(c - 1), text(c)])
		var stop: float = _sets[k + 1][0] if k + 1 < _sets.size() else _until
		var g := 1
		while t + 60.0 * float(g) < stop and g < TURNS_MOST:
			out.append([t + 60.0 * float(g), text(c + g - 1), text(c + g)])
			g += 1
	return out


## What the clock is heard doing, as sounds of the format's plan where its thing stands: a click as each card slaps down,
## at every turn.
func sounds() -> Array:
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for turn in turns():
		var starts := flap_starts(String(turn[1]), String(turn[2]))
		for k in 4:
			if starts[k] >= 0.0:
				out.append({"t": float(turn[0]) + starts[k] + LAND * FLAP, "what": "detent", "at": at})
	return out


## Its face drawn as the clock stands at [param t] (dashes before a time is set), only when that changed.
func show(t: float) -> void:
	if _face == null:
		return
	var c := clock_at(t)
	var st := c if not c.is_empty() else {"from": "--:--", "to": "--:--", "u": 1.0}
	if st == _face.state:
		return
	_face.state = st
	_face.queue_redraw()
	_face_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## [param minutes] into the day as the cards show it, `HH:MM`.
static func text(minutes: int) -> String:
	var m := posmod(minutes, 24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]


## How far a flap has turned over (radians: 0 standing up, PI lying down) [param v] of the way through its turn (0-1): it falls
## faster all the way to [constant LAND], slaps down, and bounces once off its stop.
static func flap_angle(v: float) -> float:
	if v <= 0.0:
		return 0.0
	if v < LAND:
		return PI * pow(v / LAND, 2.0)
	var w := clampf((v - LAND) / (1.0 - LAND), 0.0, 1.0)
	return PI - BOUNCE * sin(w * PI) * (1.0 - w)


## When each digit of a turn from [param was] to [param now] (HH:MM) begins to flap, in seconds after the turn begins: the
## rightmost that changes first, each changed one to its left [constant STAGGER] after; -1 for a digit that stays.
static func flap_starts(was: String, now: String) -> PackedFloat32Array:
	var a := was.replace(":", "")
	var b := now.replace(":", "")
	var out := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
	var n := 0
	for k in range(3, -1, -1):
		if k < a.length() and k < b.length() and a[k] != b[k]:
			out[k] = float(n) * STAGGER
			n += 1
	return out


## The digits 0-9 its cards show, white, one to a cell: drawn once, each card's halves cut from it.
func _draw_digits(c: CanvasItem) -> void:
	for d in 10:
		var x := float(DIGIT_CELL.x * d)
		var fs := int(DIGIT_CELL.y * 0.86)
		var w := _font.get_string_size(str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(_font, Vector2(x + (float(DIGIT_CELL.x) - w) * 0.5, float(DIGIT_CELL.y) * 0.80), str(d),
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.93, 0.92, 0.88))


## The face: four cards and a colon, each card a dark rounded slab split across its middle; a card whose digit changes turns over
## - the top half of the old falling forward to the hinge, then the bottom half of the new swinging down from it.
func _draw_face(c: CanvasItem, st: Dictionary) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), Color(0.015, 0.015, 0.018))
	var old := String(st.get("from", "--:--")).replace(":", "")
	var now := String(st.get("to", "--:--")).replace(":", "")
	var u := clampf(float(st.get("u", 1.0)), 0.0, 1.0)
	var xs := [16.0, 120.0, 236.0, 340.0]
	var top := 20.0
	var cell := Vector2(DIGIT_CELL)
	var tex := _digits.get_texture()
	var card := Color(0.09, 0.09, 0.10)
	# each digit flaps on its own, the rightmost that changes first ([method flap_starts]), falling as a flap let go does and
	# slapping down ([method flap_angle])
	var starts := flap_starts(String(st.get("from", "")), String(st.get("to", "")))
	var since := u * TURN
	for i in 4:
		var x: float = xs[i]
		var r := Rect2(x, top, cell.x, cell.y)
		var a := old[i] if i < old.length() and old[i].is_valid_int() else ""
		var b := now[i] if i < now.length() and now[i].is_valid_int() else ""
		var v := clampf((since - starts[i]) / FLAP, 0.0, 1.0) if starts[i] >= 0.0 and u < 1.0 else 1.0
		var turning := a != b and v < 1.0
		var th := flap_angle(v)
		var half := cell.y * 0.5
		var hinge := top + half
		# the top half: the new digit behind; the old one's top falls forward over it until it passes level
		_card_half(c, tex, Rect2(x, top, cell.x, half), b, true, card)
		if turning and th < PI * 0.5:
			var k := cos(th)
			_card_half(c, tex, Rect2(x, hinge - half * k, cell.x, half * k), a, true, card.darkened(0.25 * (1.0 - k)))
		# the bottom half: the old digit until the new one's bottom swings down over it and bounces off its stop
		_card_half(c, tex, Rect2(x, hinge, cell.x, half), a if turning and th < PI * 0.5 else b, false, card)
		if turning and th >= PI * 0.5:
			var k := -cos(th)
			_card_half(c, tex, Rect2(x, hinge, cell.x, half * k), b, false, card.lightened(0.05 * (1.0 - k)))
		c.draw_line(Vector2(x, hinge), Vector2(x + cell.x, hinge), Color(0.0, 0.0, 0.0), 3.0)
		c.draw_rect(r, Color(0.0, 0.0, 0.0, 0.6), false, 2.0)
	for dy in [-24.0, 24.0]:
		c.draw_circle(Vector2(224.0, top + cell.y * 0.5 + dy), 7.0, Color(0.85, 0.84, 0.8))


func _card_half(c: CanvasItem, tex: Texture2D, dest: Rect2, digit: String, upper: bool, card: Color) -> void:
	if dest.size.y <= 0.5:
		return
	c.draw_rect(dest, card)
	if digit.is_empty():
		return
	var d := int(digit)
	var src := Rect2(float(DIGIT_CELL.x * d), 0.0 if upper else float(DIGIT_CELL.y) * 0.5, float(DIGIT_CELL.x),
		float(DIGIT_CELL.y) * 0.5)
	c.draw_texture_rect_region(tex, dest, src)


## The face or the digits' atlas, drawn by the clock.
class _Face extends Node2D:
	var clock: ClockPart
	var digits := false
	var state := {}

	func _init(c: ClockPart, d: bool) -> void:
		clock = c
		digits = d

	func _draw() -> void:
		if digits:
			clock._draw_digits(self)
		else:
			clock._draw_face(self, state)


## The set stood: its cards bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	Glass.bind(on, String(setting("role")), String(setting("face")), texture())


## Up from the black on the clock (a fade up setting a time): the eye there in the dark, holding while its cards turn and a beat,
## then easing to the whole view. When the black is whole is the format's to say (`black_from`, [method Format.asked]).
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	if String(a["kind"]) != "fade" or bool(a["to"]) or int(a.get("clock", -1)) < 0:
		return []
	var at: Dictionary = spot.call(String(setting("role")), -1.0)
	if at.is_empty():
		return []
	var from := float(format.asked("black_from", [i], t0s[i]))
	var held := t0s[i] + float(a["rest"]) / sps[i]
	return [{"t0": from, "t1": held, "spot": at, "linger": 0.0, "kind": "fade", "seen": t0s[i]},
		{"t0": held, "t1": held + 2.0, "spot": spot.call("home", 0.0)}]
