extends FacePlay
class_name Swept

## Swept - what a sweep paints on a round scope over show time: a contact tracked between places, its earlier paints fading behind
## it, what drifts across now and then or as it is called, and the clutter that comes up as the gain is turned up: a radar, a
## sonar, a weather scope. What kind is a row ([constant SCHEMA], data/plays/). A thing's play ([FacePlay]), from the acts `ping` (found:
## `place`, `bearing`, `range`, `jump`), `moving` (setting off: `passing`, `leave` seconds into it), `plane` (a crossing called) and `gain`
## (`from`, `to`, `reach` and `turn`: seconds to the knob and to turn it), and what is `overhead` as its thing asks (`{t0, t1, closest}`).
##
## [method take] makes of them the contact's [Leg]s, the [Turn]s of its gain, the [Crossing]s called and what is [Overhead]; [method at] is
## the scope at any moment, worked from those alone, and [member glass] how it is written on - the coordinates beside the contact as
## written, for whoever shows it to hide ([member FacePlay.Told.hides]).
##
## On the scope the middle is nought, its edge 1, north up.
##
## Test: tests/world/swept_unit.gd (a boat's sonar), tests/legacy/bespoke/dispatch_check.gd (a desk's radar).

## Seconds a contact newly found is the brighter for it.
const FRESH := 1.2

const SOUND := {"type": "record", "fields": {
	"what": {"type": "key", "required": true, "blurb": "The sound, as a format's plan names one."},
	"after": {"type": "seconds", "default": 0.0, "blurb": "Seconds after it happens it is heard."}}}
const GLASS := {"type": "record", "required": true, "blurb": "How its picture is laid out and lettered.", "fields": {
	"face": {"type": "ref", "to": "faces", "required": true,
		"blurb": "The face that draws it, its middle the scope's: it takes these letters' sizes, `ink` and `glass`, and what is up."},
	"radius": {"type": "number", "min": 1.0, "max": 8192.0, "required": true, "blurb": "The scope's radius on it (px)."},
	"degrees": {"type": "number", "min": 0.0, "max": 180.0, "default": 1.0,
		"blurb": "How many degrees of the coordinates beside the contact the radius spans, from 0, 0 at the middle: never a real place."},
	"turns_at": {"type": "number", "min": -1.0, "max": 1.0, "default": 0.3,
		"blurb": "How far right of the middle the contact is when its coordinates go to its left (the scope's radius 1)."},
	"foot": {"type": "fraction", "default": 0.8,
		"blurb": "How far under the middle the foot of its place's name is held (the scope's radius 1)."},
	"words": Callout.SCHEMA}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "What it shows, in a sentence."},
	"sweep": {"type": "seconds", "default": 2.5, "blurb": "Seconds the sweep takes to go round once."},
	"trail": {"type": "whole", "default": 6, "blurb": "How many of a contact's earlier paints fade behind it."},
	"paint_jitter": {"type": "number", "default": 0.006,
		"blurb": "How far off where it is each paint lands, give or take (the scope's radius 1)."},
	"cross_secs": {"type": "seconds", "default": 70.0, "blurb": "Seconds one crossing takes to drift from edge to edge."},
	"cross_every": {"type": "seconds", "default": 900.0,
		"blurb": "Seconds between those that cross of their own accord (one somewhere in each stretch this long)."},
	"cross_in": {"type": "seconds", "default": 0.4, "blurb": "Seconds after one is called it comes over the scope's edge."},
	"cross_off": {"type": "number", "default": 0.45,
		"blurb": "How far off the middle the line of one called may pass (the scope's radius 1), so it comes well in."},
	"track_pace": {"type": "number", "default": 0.018,
		"blurb": "How far a contact goes on the scope a second of a way given no numbers (its radius 1)."},
	"walk_word": {"type": "seconds", "default": 0.42,
		"blurb": "Seconds of travel each word said on the way gives a place with no numbers."},
	"step_least": {"type": "number", "default": 0.05,
		"blurb": "The shortest step between two places with no numbers (the scope's radius 1)."},
	"step_most": {"type": "number", "default": 0.4,
		"blurb": "The longest step between two places with no numbers (the scope's radius 1)."},
	"step_bare": {"type": "number", "default": 0.13,
		"blurb": "The step to a place with no numbers reached with no words on the way."},
	"step_off": {"type": "number", "default": 0.04,
		"blurb": "How far a place's words after a comma put it off the place its head names."},
	"turn_most": {"type": "number", "default": 0.7,
		"blurb": "How sharply a track laid out from words turns at each place, at most (radians)."},
	"track_edge": {"type": "number", "default": 0.82,
		"blurb": "How far out a track laid out from words may reach (the scope's radius 1): made smaller to fit."},
	"clutter_most": {"type": "whole", "default": 40,
		"blurb": "The most clutter blips the scope paints, with the gain at its most."},
	"clutter_curve": {"type": "number", "default": 1.25,
		"blurb": "How sharply the clutter grows as the knob is turned up past its rest."},
	"clutter_room": {"type": "vec2", "default": [0.4, 0.18],
		"blurb": "The room the clutter stands in round the contact, its width and depth (the scope's radius 1)."},
	"clutter_near": {"type": "number", "default": 0.022, "blurb": "How near the contact the nearest blip of clutter may stand."},
	"clutter_moving": {"type": "whole", "default": 4, "blurb": "One blip in this many drifts as the rounds go by."},
	"clutter_drift": {"type": "number", "default": 0.012, "blurb": "How far a drifting blip wanders."},
	"clutter_fade": {"type": "seconds", "default": 4.0, "blurb": "Seconds a blip the knob no longer reaches takes to fade."},
	"clutter_jitter": {"type": "number", "default": 0.004,
		"blurb": "How far off where it stands each round paints a blip, give or take."},
	"own_gain": {"type": "whole", "default": 9,
		"blurb": "From this gain the scope paints what stands at its own middle too, faint and unnamed."},
	"own_at": {"type": "vec2", "default": [0.0, 0.04], "blurb": "Where that blip is, just off the middle."},
	"gain_rest": {"type": "whole", "default": 3, "blurb": "Where the gain knob stands at the start: at or under it, no clutter."},
	"gain_most": {"type": "whole", "default": 10, "blurb": "The knob's highest step: every blip of clutter painted."},
	"gain_least": {"type": "whole", "default": 1, "blurb": "The knob's lowest step."},
	"gain_reach": {"type": "seconds", "default": 0.25, "blurb": "Seconds the hand takes to reach the knob..."},
	"gain_step": {"type": "seconds", "default": 0.14, "blurb": "...to turn it each step..."},
	"gain_beat": {"type": "seconds", "default": 0.6, "blurb": "...and the voice waits after, as the sweep comes round."},
	"found_rest": {"type": "seconds", "default": 1.2, "blurb": "Seconds the voice rests as the contact is found at a place."},
	"found_ring": {"type": "seconds", "default": 2.6, "blurb": "Seconds its ring goes out for."},
	"leaves_rest": {"type": "seconds", "default": 0.7, "blurb": "Seconds the voice rests as the contact sets off."},
	"leaves_ring": {"type": "seconds", "default": 1.6, "blurb": "Seconds the alarm that says so lasts."},
	"leaves_after": {"type": "seconds", "default": 0.35, "blurb": "Seconds into it the contact is on its way."},
	"rings": {"type": "count", "default": 4.0, "blurb": "Its range rings, the edge the last, where a script names none."},
	"leg_most": {"type": "seconds", "default": 14.0, "blurb": "The most seconds it takes to a place it was not said to set off for."},
	"found_look": {"type": "seconds", "default": 12.0,
		"blurb": "How long the eye is held at least as the contact is found, on to the end of the sentence said then..."},
	"found_look_most": {"type": "seconds", "default": 16.0, "blurb": "...and the longest, for that sentence to end."},
	"leaves_look": {"type": "seconds", "default": 3.0, "blurb": "How long the eye stays at least as it sets off..."},
	"leaves_look_most": {"type": "seconds", "default": 12.0,
		"blurb": "...and the most it watches it go to where it arrives: a long way is a glance, never a stare."},
	"glass": GLASS,
	"heard": {"type": "record", "default": {}, "blurb": "What it is heard doing; silent in what it does not name.", "fields": {
		"found": {"type": "list", "of": SOUND, "default": [], "blurb": "The contact found at a place."},
		"passed": {"type": "list", "of": SOUND, "default": [], "blurb": "The sweep passing it on its way there."},
		"leaves": {"type": "list", "of": SOUND, "default": [], "blurb": "The contact setting off."},
		"turned": {"type": "list", "of": SOUND, "default": [], "blurb": "Each step the gain is turned."}}}}}


## A stretch of the contact's track: to `place`, from one spot to another, leaving at `t0` and coming there at `t1`, its ring
## `rings` seconds long; `i` whoever laid it knows it by.
class Leg extends RefCounted:
	var i := 0
	var place := ""
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var t0 := INF
	var t1 := INF
	var rings := 0.0


## The gain turned from a step to another: reached for at `t`, turning from `begins` for `secs`.
class Turn extends RefCounted:
	var i := 0
	var t := 0.0
	var begins := 0.0
	var secs := 0.0
	var from := 0
	var to := 0


## Something called to cross the scope, at `t`; `i` draws its line.
class Crossing extends RefCounted:
	var i := 0
	var t := 0.0


## Something passing overhead from `t0` to `t1`, nearest `closest` seconds in.
class Overhead extends RefCounted:
	var t0 := 0.0
	var t1 := 0.0
	var closest := 1.0


## One thing painted: where it is, how bright, which way it heads; `own` where it is what stands at the scope's own middle.
class Paint extends RefCounted:
	var at := Vector2.ZERO
	var fade := 1.0
	var heading := 0.0
	var own := false

	func _init(where: Vector2, how_bright := 1.0, way := 0.0, its_own := false) -> void:
		at = where
		fade = how_bright
		heading = way
		own = its_own


## The scope at a moment: its sweep's clock and angle, its range rings, what crosses and its clutter; and once the contact is
## `found`, where it was last painted (`at`), the place it last came to, how long `since`, its ring's length and the paints
## before it, fading.
class Shown extends RefCounted:
	var t := 0.0
	var sweep := 0.0
	var rings := 0
	var planes: Array[Paint] = []
	var clutter: Array[Paint] = []
	var found := false
	var at := Vector2.ZERO
	var place := ""
	var since := 0.0
	var ring := 0.0
	var trail: Array[Paint] = []


## How its picture is laid out and lettered (its row's `glass`): `size` the picture's (px), `middle` the scope's on it.
class Setting extends RefCounted:
	var face := ""
	var size := Vector2.ONE
	var middle := Vector2.ZERO
	var radius := 1.0
	var degrees := 1.0
	var turns_at := 0.0
	var foot := 1.0
	var words: Callout

	func _init(of_row: Dictionary) -> void:
		face = String(of_row["face"])
		radius = float(of_row["radius"])
		degrees = float(of_row["degrees"])
		turns_at = float(of_row["turns_at"])
		foot = float(of_row["foot"])
		words = Callout.new(of_row["words"])
		var s: Array = (Data.read("faces", face) as Dictionary)["size"]
		size = Vector2(float(s[0]), float(s[1]))
		middle = size * 0.5


	## Where [param at] on the scope is on the picture (px).
	func px(at: Vector2) -> Vector2:
		return middle + at * radius


	## The coordinates written beside a contact at [param at] on the scope: its latitude and longitude.
	func coordinates(at: Vector2) -> PackedStringArray:
		return PackedStringArray([_degrees(-at.y * degrees, "N", "S", 2), _degrees(at.x * degrees, "E", "W", 3)])


	static func _degrees(deg: float, plus: String, minus: String, digits: int) -> String:
		var a := absf(deg)
		var d := floori(a)
		var m := "%.3f" % ((a - float(d)) * 60.0)
		return "%s %s°%s'" % [plus if deg >= 0.0 else minus, str(d).pad_zeros(digits), m.pad_zeros(2)]


	## [param place] in its box at the scope's foot.
	func held(place: String) -> Callout.Held:
		return words.held(place, middle + Vector2(0.0, foot * radius))


	## The coordinates beside a contact at [param at], clear of its [param place]'s box with what hides them drawn round them.
	func beside(at: Vector2, place := "") -> Array[Callout.Line]:
		return words.beside(px(at), coordinates(at), middle.x + turns_at * radius,
			Rect2() if place.is_empty() else held(place).rect, Vector2(Redaction.PAD_X, Redaction.HALF_H) * words.line)


var glass: Setting
var _sounds := {}                # what it does -> its sounds (its row's `heard`)
var _given := FacePlay.Given.new()
var _turn_of := {}               # a gain act -> its turn
var _leg_known := {}             # a ping nothing set off for -> the show time a plan first placed it
var _named := ""                 # what its coordinates are known by
var _sized := {}                 # its letters' sizes, as its face takes them
var gain_least := 0
## Draws the clutter and what crosses of its own accord ([method reseed]).
var seed := 1
var rings := 4.0
var legs: Array[Leg] = []
var turns: Array[Turn] = []
var crossings: Array[Crossing] = []
var overhead: Array[Overhead] = []
var _stands: Array = []          # where the clutter stands ([method clutter_of])
var _sweep := 0.0
var _trail := 0
var _paint_jitter := 0.0
var _cross_secs := 0.0
var _cross_every := 0.0
var _cross_in := 0.0
var _cross_off := 0.0
var _clutter_most := 0
var _clutter_curve := 0.0
var _clutter_moving := 0
var _clutter_drift := 0.0
var _clutter_fade := 0.0
var _clutter_jitter := 0.0
var _own_gain := 0
var _own_at := Vector2.ZERO
var gain_rest := 0
var gain_most := 0


func _init(of_row: Dictionary) -> void:
	row = Schema.filled(of_row, SCHEMA)
	_sweep = float(row["sweep"])
	_trail = int(row["trail"])
	_paint_jitter = float(row["paint_jitter"])
	_cross_secs = float(row["cross_secs"])
	_cross_every = float(row["cross_every"])
	_cross_in = float(row["cross_in"])
	_cross_off = float(row["cross_off"])
	_clutter_most = int(row["clutter_most"])
	_clutter_curve = float(row["clutter_curve"])
	_clutter_moving = int(row["clutter_moving"])
	_clutter_drift = float(row["clutter_drift"])
	_clutter_fade = float(row["clutter_fade"])
	_clutter_jitter = float(row["clutter_jitter"])
	_own_gain = int(row["own_gain"])
	_own_at = _pair("own_at")
	gain_rest = int(row["gain_rest"])
	gain_most = int(row["gain_most"])
	gain_least = int(row["gain_least"])
	glass = Setting.new(row["glass"])
	_sounds = Schema.filled(row["heard"], (SCHEMA["fields"] as Dictionary)["heard"])
	_sized = {"type": glass.words.size, "held_type": glass.words.held_size}
	rings = float(row["rings"])
	_named = String(row["label"]).to_lower() + " coordinates"
	reseed(1)


func _pair(key: String) -> Vector2:
	return Vector2(float(row[key][0]), float(row[key][1]))


## Its clutter and what crosses of its own accord drawn by number [param by], never when anything happens.
func reseed(by: int) -> void:
	seed = by
	_stands = clutter_of(by)


## Where the contact is on the scope at [param t] - between two places on a leg, eased - or Vector2(INF, INF) before it is found.
func target_at(t: float) -> Vector2:
	var at := Vector2(INF, INF)
	for leg in legs:
		if leg.t0 > t:
			break
		if t >= leg.t1:
			at = leg.to
			continue
		var u := clampf((t - leg.t0) / maxf(leg.t1 - leg.t0, 0.001), 0.0, 1.0)
		return leg.from.lerp(leg.to, u * u * (3.0 - 2.0 * u))
	return at


## When the sweep passes the contact between [param t0] and [param t1]: once a round, where it is as the sweep comes round.
func passes(t0: float, t1: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if t1 == INF or t0 == INF:
		return out
	var sweep := float(row["sweep"])
	for n in range(int(floor(t0 / sweep)), int(ceil(t1 / sweep)) + 1):
		var p := target_at(float(n) * sweep)
		if p.x == INF:
			p = target_at(float(n + 1) * sweep)
		if p.x == INF:
			continue
		var swept := (float(n) + fposmod(p.angle() + PI * 0.5, TAU) / TAU) * sweep
		if swept >= t0 and swept <= t1 and target_at(swept).x < INF:
			out.append(swept)
	return out


## The sweep's angle at [param t] (radians, the scope's top -PI/2).
func sweep_at(t: float) -> float:
	return fposmod(t / _sweep, 1.0) * TAU - PI * 0.5


## The scope at [param t]: the contact as the sweep paints it (where it was as it was last passed, the paints before it fading
## behind, a step apart where it is moving), with the place it last came to; what crosses; the range rings; with the gain past its
## rest, the clutter round it ([method clutter_at]).
func at(t: float) -> Shown:
	var st := Shown.new()
	var sweep := sweep_at(t)
	var now := target_at(t)
	if now.x < INF:
		var swept := t - fposmod(sweep - now.angle(), TAU) / TAU * _sweep
		var then := target_at(swept)
		if then.x < INF:
			swept = t - fposmod(sweep - then.angle(), TAU) / TAU * _sweep
		var paints := PackedVector2Array()
		for k in _trail + 1:
			var tk := swept - float(k) * _sweep
			var pk := target_at(tk)
			if pk.x == INF:
				break
			var n := int(floor(tk / _sweep))
			pk += Vector2(_unit(seed + 43, n) - 0.5, _unit(seed + 47, n) - 0.5) * 2.0 * _paint_jitter
			paints.append(pk)
		var came: Leg = null
		for leg in legs:
			if leg.t1 <= t:
				came = leg
		if not paints.is_empty() and came != null:
			st.found = true
			st.at = paints[0]
			st.place = came.place.to_upper()
			st.since = t - came.t1
			st.ring = came.rings
			for k in range(1, paints.size()):
				st.trail.append(Paint.new(paints[k], 1.0 - float(k) / float(_trail + 1)))
	var k0 := int(floor((t - _cross_secs) / _cross_every))
	for k in range(maxi(k0, 0), int(floor(t / _cross_every)) + 1):
		var start := float(k) * _cross_every + _unit(seed + 31, k) * _cross_every * 0.5
		var u := (t - start) / _cross_secs
		if u < 0.0 or u > 1.0:
			continue
		var ang := _unit(seed + 37, k) * TAU
		var off := (_unit(seed + 41, k) - 0.5) * 1.2
		var d := Vector2.from_angle(ang)
		st.planes.append(Paint.new(d * lerpf(-1.05, 1.05, u) + d.orthogonal() * off, 1.0, ang))
	for o in overhead:
		if t >= o.t0 and t < o.t1:
			# overhead as it is heard nearest; on past the scope's edge while its tail is heard
			var u := (t - o.t0) / (2.0 * o.closest)
			st.planes.append(Paint.new(Vector2(lerpf(-1.0, 1.0, u), 0.06)))
	for c in crossings:
		if c.t <= t:
			var mark := crossing_at(c, t)
			if mark != null:
				st.planes.append(mark)
	st.rings = roundi(rings)
	st.clutter = clutter_at(t)
	st.t = snappedf(t, 1.0 / 30.0)
	st.sweep = sweep_at(st.t)
	return st


## The gain knob at [param t]: where it stands (`gain_rest` when the show begins), turned steadily from step to step while a
## `gain` act turns it.
func gain_at(t: float) -> float:
	var level := float(gain_rest)
	for turn in turns:
		if turn.t <= t:
			level = lerpf(float(turn.from), float(turn.to), clampf((t - turn.begins) / maxf(turn.secs, 0.001), 0.0, 1.0))
	return level


## When gain act [param i] turns the knob onto step [param d]: its click.
static func step_at(turn: Turn, d: int) -> float:
	if turn.to == turn.from:
		return turn.begins
	return turn.begins + turn.secs * float(d - turn.from) / float(turn.to - turn.from)


## The step of the gain knob [param said] names, held to what it goes to; -1 for no number.
func gain_said(said: String) -> int:
	var a := said.strip_edges()
	return clampi(roundi(float(a)), gain_least, gain_most) if a.is_valid_float() else -1


## How long the knob takes to turn from step [param from] to [param to].
func gain_turn(from: int, to: int) -> float:
	return float(row["gain_step"]) * float(absi(to - from))


## How far round the knob is at [param level], from its lowest step (0) to its highest (1).
func gain_share(level: float) -> float:
	return (level - float(gain_least)) / float(gain_most - gain_least)


## How many clutter blips the scope paints with its gain at [param level]: none at its rest or under, all `clutter_most` at its
## most.
func clutter_n(level: int) -> int:
	var u := clampf(float(level - gain_rest) / float(maxi(gain_most - gain_rest, 1)), 0.0, 1.0)
	return roundi(float(_clutter_most) * pow(u, _clutter_curve))


## Where the clutter stands round the contact by number [param by]: offsets on the scope, nearest first (the rooms of one building
## turned its own way, the contact in it off its middle), so each step the knob is turned up paints the next nearest. The same
## every time.
func clutter_of(by: int) -> Array:
	var building := _pair("clutter_room")
	var nearest := float(row["clutter_near"])
	var turn := _unit(by + 51, 0) * PI
	var off := (Vector2(_unit(by + 53, 0), _unit(by + 53, 1)) - Vector2(0.5, 0.5)) * building * 0.6
	var out: Array = []
	for k in int(row["clutter_most"]):
		var p := (Vector2(_unit(by + 55, k), _unit(by + 57, k)) - Vector2(0.5, 0.5)) * building
		var at := (p + off).rotated(turn)
		if at.length() < nearest:
			at = (at if at.length() > 1e-4 else Vector2.RIGHT).normalized() * nearest
		out.append(at)
	out.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.length() < y.length())
	return out


## Where called crossing [param c] is at [param t], as the ones passing now and then: on a line across the scope
## drawn from the seed, on its edge `cross_in` after the call, at the pace they cross; null once it is gone.
func crossing_at(c: Crossing, t: float) -> Paint:
	var off_most := _cross_off
	var ang := _unit(seed + 43, c.i) * TAU
	var off := (_unit(seed + 47, c.i) * 2.0 - 1.0) * off_most
	var d := Vector2.from_angle(ang)
	# along its line, the glass's edge is where its distance from the middle comes to 1
	var edge := -sqrt(1.0 - off * off)
	var u := (edge + 1.05) / 2.1 + (t - c.t - _cross_in) / _cross_secs
	if u > 1.0:
		return null
	return Paint.new(d * lerpf(-1.05, 1.05, u) + d.orthogonal() * off, 1.0, ang)


## The clutter on the scope at [param t] - each blip the gain reaches, round where the contact was when the knob was turned up
## past its rest, and from `own_gain` what stands at the scope's own middle ([member Paint.own]); each painted once the sweep has
## passed it since the knob reached it and a little off where it was each round (the few that move drift); a blip the knob no
## longer reaches fades over a sweep or two and is never painted again.
func clutter_at(t: float) -> Array[Paint]:
	const OWN := -1                      # its own middle's key among the blips
	var own_gain := _own_gain
	var on := {}                         # a blip -> when the knob reached it
	var off := {}                        # ...and when it no longer did
	var mid := Vector2.ZERO
	var n := 0
	var own_on := false                  # that painted at the knob's last step
	for turn in turns:
		if turn.t > t:
			continue
		var from := turn.from
		var to := turn.to
		if n == 0 and clutter_n(to) > 0:
			var here := target_at(turn.t)
			mid = here if here.x < INF else Vector2.ZERO
		var d := from
		while d != to:
			d += signi(to - from)
			var at := step_at(turn, d)
			if at > t:
				break
			var m := clutter_n(d)
			for k in range(n, m):
				on[k] = at
				off.erase(k)
			for k in range(m, n):
				off[k] = at
			n = m
			if (d >= own_gain) != own_on:
				own_on = d >= own_gain
				if own_on:
					on[OWN] = at
					off.erase(OWN)
				else:
					off[OWN] = at
	var out: Array[Paint] = []
	var sweep_secs := _sweep
	var sweep := sweep_at(t)
	var most := _clutter_most
	var moving := _clutter_moving
	var drift := _clutter_drift
	var fade_secs := _clutter_fade
	var jitter := _clutter_jitter
	var own_at := _own_at
	for key: Variant in on:
		var k := int(key)
		var fade := 1.0 - clampf((t - float(off[k])) / fade_secs, 0.0, 1.0) if off.has(k) else 1.0
		if fade <= 0.0:
			continue
		var at: Vector2 = own_at if k == OWN else mid + (_stands[k] as Vector2)
		if k % moving == 1:
			var w := TAU / lerpf(50.0, 110.0, _unit(seed + 63, k))
			at += Vector2(sin(t * w + _unit(seed + 65, k) * TAU), sin(t * w * 0.7 + _unit(seed + 67, k) * TAU)) * drift
		var swept := t - fposmod(sweep - at.angle(), TAU) / TAU * sweep_secs
		if swept < float(on[k]):
			continue
		var rnd := int(floor(swept / sweep_secs)) * most + maxi(k, 0)
		var s := seed + (73 if k == OWN else 69)
		at += (Vector2(_unit(s, rnd), _unit(s + 2, rnd)) - Vector2(0.5, 0.5)) * 2.0 * jitter
		out.append(Paint.new(at, fade, 0.0, k == OWN))
	return out


## Where each ping's place is on the scope (its middle nought, its edge 1), from the acts alone - [param stops] `[{place, words,
## bearing?, range?}]` in order. A place given a bearing and a range is where it is reported: the bearing clockwise from the
## scope's top, the range in [param of_rings] range rings out from the middle ([method scope_at]); named again bare, it is that
## same spot, and one whose head (before a comma) was placed is a little off it. A place given no numbers is laid out from the
## words: the first its own spot ([method place_on_scope]); each after it a step on from the last, as long as the walk its words
## give it (`track_pace` a second, `walk_word` seconds a word; `step_bare` with none), turning at most `turn_most` from the way it
## was going (a compass word sets the way: north is up). A track with no numbers at all is then centered on the scope, made
## smaller only if it would run off it. Nothing is to scale.
func track_of(stops: Array, of_rings := 4.0) -> Array:
	var out: Array = []
	var seen := {}
	var way := 0.0
	var fixed := false
	for k in stops.size():
		var stop: Dictionary = stops[k]
		var place := String(stop["place"]).strip_edges()
		var key := place.to_lower()
		var head := key.get_slice(",", 0).strip_edges()
		var rng := float(stop.get("range", INF))
		var at: Vector2
		if rng < INF:
			at = scope_at(float(stop.get("bearing", 0.0)), rng, of_rings)
			fixed = true
			seen[key] = at
		elif seen.has(key):
			at = seen[key]
		elif key != head and seen.has(head):
			at = (seen[head] as Vector2) + Vector2.from_angle(_unit(key.hash(), 3) * TAU) * float(row["step_off"])
		elif out.is_empty():
			at = place_on_scope(place)
			way = _unit(key.hash(), 4) * TAU
		else:
			var prev: Vector2 = out.back()
			var words := int(stop.get("words", 0))
			var step := clampf(float(words) * float(row["walk_word"]) * float(row["track_pace"]),
				float(row["step_least"]), float(row["step_most"])) if words > 0 else float(row["step_bare"])
			var compass := compass_of(key)
			way = compass if not is_nan(compass) else way + (_unit(key.hash(), 5) - 0.5) * 2.0 * float(row["turn_most"])
			at = prev + Vector2.from_angle(way) * step
		if not out.is_empty() and ((out.back() as Vector2) - at).length() > 1e-4:
			way = (at - (out.back() as Vector2)).angle()
		if not seen.has(key):
			seen[key] = at
		if not seen.has(head):
			seen[head] = at
		out.append(at)
	# a track laid out from words alone: its middle at the scope's, made smaller only where it would run off, keeping its shape
	# and its compass
	if out.is_empty() or fixed:
		return out
	var box := Rect2(out[0], Vector2.ZERO)
	for p: Variant in out:
		box = box.expand(p)
	var mid := box.get_center()
	var reach := 0.0
	for p: Variant in out:
		reach = maxf(reach, ((p as Vector2) - mid).length())
	var fit := minf(1.0, float(row["track_edge"]) / reach) if reach > 0.0 else 1.0
	for k in out.size():
		out[k] = ((out[k] as Vector2) - mid) * fit
	return out


## Where a contact at [param bearing] (degrees clockwise from the scope's top) and [param range] (range rings out from the middle,
## of [param rings]) is on the scope: its middle nought, its edge 1.
static func scope_at(bearing: float, range: float, rings: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(bearing) - PI * 0.5) * clampf(range / maxf(rings, 1.0), 0.0, 1.0)


## The way a compass word in [param words] points on the scope (radians, north up), NAN for none.
static func compass_of(words: String) -> float:
	for w in words.to_lower().split(" ", false):
		match w.strip_edges().trim_suffix(","):
			"north", "northward", "northbound":
				return -PI * 0.5
			"south", "southward", "southbound":
				return PI * 0.5
			"east", "eastward", "eastbound":
				return 0.0
			"west", "westward", "westbound":
				return PI
	return NAN


## Where a place is on the scope (its middle nought, its edge 1): from the place's words, the same every time - its first clause
## the spot, what follows a little off it. Nothing is to scale.
static func place_on_scope(place: String) -> Vector2:
	var head := place.get_slice(",", 0).strip_edges().to_lower()
	var a := _unit(head.hash(), 1) * TAU
	var r := lerpf(0.22, 0.82, _unit(head.hash(), 2))
	var at := Vector2.from_angle(a) * r
	if place.contains(","):
		var tail := place.get_slice(",", 1).strip_edges().to_lower()
		at += Vector2.from_angle(_unit(tail.hash(), 3) * TAU) * 0.06
	return at


## A number from 0 to 1 for [param by] and [param k], the same every time.
static func _unit(by: int, k: int) -> float:
	return float(absi(hash([by, k])) % 100003) / 100003.0

# --- a thing's play ([FacePlay]) ----------------------------------------------------------------------------------------------

## Its track is laid out from every place it is found at, those still to come among them.
func awaits() -> bool:
	return true


func face() -> String:
	return glass.face


func begin(parsed: Dictionary, by: int) -> void:
	super(parsed, by)
	var said := float(parsed.get("rings", NAN))
	rings = said if not is_nan(said) else float(row["rings"])
	_leg_known = {}


func take(given: FacePlay.Given) -> void:
	_given = given
	turns.clear()
	crossings.clear()
	overhead.clear()
	_turn_of.clear()
	for n in given.acts.size():
		var a := given.acts[n]
		if given.at[n] == INF:
			continue
		match String(a["kind"]):
			"plane":
				var c := Crossing.new()
				c.i = given.i[n]
				c.t = given.at[n]
				crossings.append(c)
			"gain":
				var turn := Turn.new()
				turn.i = given.i[n]
				turn.t = given.at[n]
				turn.begins = given.at[n] + float(a.get("reach", 0.0)) / given.sp[n]
				turn.secs = float(a.get("turn", 0.0)) / given.sp[n]
				turn.from = int(a["from"])
				turn.to = int(a["to"])
				turns.append(turn)
				_turn_of[turn.i] = turn
	for o: Dictionary in given.told.get("overhead", []):
		var over := Overhead.new()
		over.t0 = float(o["t0"])
		over.t1 = float(o["t1"])
		over.closest = float(o["closest"])
		overhead.append(over)
	_track(given.now)


## The contact's track: each ping's place a spot laid out from the acts alone ([method Swept.track_of]), and a leg to it under the
## voice
## - from the `moving` since the last ping, else over the moments before it (`leg_most` at most), arriving as it pings; the first
## found where he is. A live plan's leg without a `moving` never begins before the plan knew of its ping.
func _track(now: float) -> void:
	var stops: Array = []
	var idx: Array = []
	var set_off := -1
	var offs: Array = []
	for i in _given.acts.size():
		var a := _given.acts[i]
		match String(a["kind"]):
			"moving":
				if set_off < 0:
					set_off = i
			"ping":
				var words := int(a["after"]) - int(_given.acts[set_off]["after"]) if set_off >= 0 else 0
				stops.append({"place": String(a["place"]), "words": words, "bearing": float(a.get("bearing", INF)),
					"range": float(a.get("range", INF))})
				idx.append(i)
				offs.append(set_off)
				set_off = -1
	var spots := track_of(stops, rings)
	legs.clear()
	var arrived := -INF
	for k in idx.size():
		var i: int = idx[k]
		var t0 := _given.at[i]
		var leave := t0
		if t0 < INF and k > 0 and not bool(_given.acts[i].get("jump", false)):
			var off: int = offs[k]
			if off >= 0 and _given.at[off] < t0:
				leave = maxf(_given.at[off] + float(_given.acts[off].get("leave", 0.0)) / _given.sp[off], arrived)
			else:
				var known := float(_leg_known.get_or_add(_given.i[i], now))
				leave = maxf(maxf(arrived, t0 - float(row["leg_most"])), minf(known, t0))
		var leg := Swept.Leg.new()
		leg.i = _given.i[i]
		leg.place = String((stops[k] as Dictionary)["place"])
		leg.from = spots[maxi(k - 1, 0)]
		leg.to = spots[k]
		leg.t0 = leave
		leg.t1 = t0
		leg.rings = float(_given.acts[i].get("len", 0.0))
		legs.append(leg)
		if t0 < INF:
			arrived = t0


func shown(t: float) -> FacePlay.Told:
	var out := told_of(at(t))
	out.feeds = {"gain": gain_at(t)}
	return out


## What its face is told of scope [param st]: the coordinates beside the contact and the name of its place laid out here, as what hides them
## reads where they are.
func told_of(st: Shown) -> FacePlay.Told:
	var out := FacePlay.Told.new()
	var beside: Array[Callout.Line] = []
	if st.found:
		beside = glass.beside(st.at, st.place)
	var now := {"sweep": st.sweep, "rings": st.rings, "planes": _headings(st.planes), "clutter": _fades(st.clutter),
		"trail": _fades(st.trail), "found": 0.0, "ping": -1.0, "beside": _lines(beside), "place": [], "held": []}
	if st.found:
		now["found"] = 1.0
		now["blip_x"] = st.at.x
		now["blip_y"] = st.at.y
		now["fresh"] = clampf(1.0 - st.since / FRESH, 0.0, 1.0)
		if st.since < st.ring:
			now["ping"] = st.since / st.ring
		if not st.place.is_empty():
			var held := glass.held(st.place)
			now["held"] = [{"x": held.rect.position.x, "y": held.rect.position.y, "wide": held.rect.size.x,
				"tall": held.rect.size.y}]
			now["place"] = _lines(held.lines)
	now.merge(_sized)
	out.fill = now
	for k in beside.size():
		out.hides.append({"rect": beside[k].rect, "key": hash([_named, k]), "line": glass.words.line, "size": glass.size})
	return out


static func _headings(of: Array[Swept.Paint]) -> Array:
	var out: Array = []
	for m in of:
		out.append({"x": m.at.x, "y": m.at.y, "heading": m.heading})
	return out


static func _fades(of: Array[Swept.Paint]) -> Array:
	var out: Array = []
	for m in of:
		out.append({"x": m.at.x, "y": m.at.y, "fade": m.fade})
	return out


static func _lines(of: Array[Callout.Line]) -> Array:
	var out: Array = []
	for l in of:
		out.append({"x": l.base.x, "y": l.base.y, "said": l.said})
	return out


## The contact found, the sweep passing it on the way there, the contact setting off (silent passing through a place on the way), each
## step the knob turns.
func heard(_until: float) -> Array:
	var out: Array = []
	for n in _given.acts.size():
		var a := _given.acts[n]
		var t := _given.at[n]
		if t == INF:
			continue
		match String(a["kind"]):
			"ping":
				_heard(out, "found", t)
				# ...the sweeps of this reading alone: a leg set off on before a mid-way start begins far in the past
				# ([constant ReadingFollower.START_PAST]), forty thousand sweeps ago, and none of those is heard
				for leg in legs:
					if leg.i == _given.i[n] and leg.t0 < t:
						for passed in passes(maxf(leg.t0, 0.0), t):
							_heard(out, "passed", passed)
			"moving":
				if not bool(a.get("passing", false)):
					_heard(out, "leaves", t)
			"gain":
				var from := int(a["from"])
				var to := int(a["to"])
				var d := from
				while d != to:
					d += signi(to - from)
					_heard(out, "turned", step_at(_turn_of[_given.i[n]], d))
	return out


## What [param doing] at [param t] is heard as, laid on [param out].
func _heard(out: Array, doing: String, t: float) -> void:
	for s: Dictionary in _sounds[doing]:
		out.append({"t": t + float(s["after"]), "what": String(s["what"])})


## Found, it holds the eye a while, to the end of a sentence ([method _found_until]); setting off, it is watched on its way to where it
## arrives, `leaves_look_most` at most.
func look(i: int, look: Dictionary) -> void:
	var n := _given.i.find(i)
	if n < 0:
		return
	var a := _given.acts[n]
	var t := _given.at[n]
	match String(a["kind"]):
		"ping":
			look["hold"] = _found_until(int(a["after"]), t, t + float(a["len"]) / _given.sp[n])
		"moving":
			var arrive := t + float(row["leaves_look"])
			for k in range(n + 1, _given.acts.size()):
				if String(_given.acts[k]["kind"]) == "ping":
					if _given.at[k] < INF:
						arrive = maxf(arrive, _given.at[k])
					break
			look["t1"] = minf(arrive, t + float(row["leaves_look_most"]))


## Until when the contact found at [param t], after word [param after], holds the eye, its ring over at [param e]: `found_look`, on to the
## end of the sentence being said then if it ends by `found_look_most`, never before its ring is over.
func _found_until(after: int, t: float, e: float) -> float:
	var least := maxf(t + float(row["found_look"]), e + 0.5)
	return float(_given.sentence_end.call(after, least, maxf(t + float(row["found_look_most"]), least))) \
		if _given.sentence_end.is_valid() else least


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The `play` a row of data/plays/ names it by ([constant FacePlaysPart.PLAYS]).
const PLAY := "sweep"
## The marks of a script it answers.
const MARKS := {"ping": "mark_ping", "moving": "mark_moving", "gain": "mark_gain"}
## A ping's words: `{place, bearing, range, travel, bad?}` - a comma inside the place kept (`the store, aisle seven`); after
## a bar, its bearing (degrees clockwise from the scope's top) and range (range rings from the middle), INF without (`bad` for
## a bar with no such numbers); a number after its place's last comma is taken off it (`travel`) and not read - where it
## sets off is a `moving` mark - so the parse can say so.
static func ping_of(arg: String) -> Dictionary:
	var place := arg.strip_edges()
	var out := {"bearing": INF, "range": INF, "travel": 0.0}
	if place.contains("|"):
		var m := ScriptWalk.rx("^\\s*(?:bearing\\s+)?(-?[0-9]+(?:\\.[0-9]+)?)\\s*,\\s*(?:range\\s+)?([0-9]+(?:\\.[0-9]+)?)\\s*$") \
			.search(place.get_slice("|", 1).to_lower())
		if m != null:
			out["bearing"] = fposmod(float(m.get_string(1)), 360.0)
			out["range"] = float(m.get_string(2))
		else:
			out["bad"] = true
		place = place.get_slice("|", 0).strip_edges()
	var cut := place.rfind(",")
	if cut >= 0:
		var m := ScriptWalk.rx("^\\s*([0-9]+(?:\\.[0-9]+)?)\\s*(?:s|secs?|seconds)?\\s*$").search(place.substr(cut + 1))
		if m != null:
			out["travel"] = float(m.get_string(1))
			place = place.substr(0, cut).strip_edges()
	out["place"] = place
	return out


## What a script has left it as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var swept: Swept             # the sweep its definition names, for how long its acts take
	var gain := 0                # where the gain knob stands
	var placed: Dictionary = {}  # the places a ping has given a bearing and range


static func walk_state(c: ScriptWalk) -> Marks:
	var out := Marks.new()
	out.swept = Swept.new(Data.read("plays", String(thing_in(c, PLAY)["plays"])))
	out.gain = out.swept.gain_rest
	return out


## The `ping` mark ([ScriptWalk]).
static func mark_ping(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var m := c.of(key_in(c, PLAY)) as Marks
	var stop := ping_of(arg)
	if float(stop["travel"]) > 0.0:
		c.warnings.append("ping: %s - seconds are not read; mark where it sets off with <!-- moving -->" % arg)
	if bool(stop.get("bad", false)):
		c.warnings.append("ping: %s - after the bar, a bearing in degrees and a range in rings: | 110, 2.9"
			% arg)
	var key := String(stop["place"]).to_lower()
	if float(stop["range"]) < INF:
		m.placed[key] = true
	elif not m.placed.has(key) and not m.placed.has(key.get_slice(",", 0).strip_edges()):
		c.warnings.append("ping: %s has no bearing and range (| 110, 2.9): laid out from its words"
			% String(stop["place"]))
		m.placed[key] = true
	c.act(at,
		{"kind": "ping", "place": String(stop["place"]), "bearing": float(stop["bearing"]),
		"range": float(stop["range"]), "jump": c.jump}, float(m.swept.row["found_rest"]), float(m.swept.row["found_ring"]))
	c.jump = false

## The `moving` mark ([ScriptWalk]).
static func mark_moving(c: ScriptWalk, _blk: Dictionary, _bi: int) -> void:
	var at := c.spoken.size()
	var row := (c.of(key_in(c, PLAY)) as Marks).swept.row
	# straight after a ping, in the same silence: it passes through and goes on - no alarm, no wait
	var passing := not c.gap.is_empty() and int((c.gap.back() as Array)[1]) >= 0 \
		and String((c.actions[int((c.gap.back() as Array)[1])] as Dictionary)["kind"]) == "ping"
	c.act(at, {"kind": "moving", "passing": passing, "leave": float(row["leaves_after"])},
		0.0 if passing else float(row["leaves_rest"]), float(row["leaves_ring"]))

## The `gain` mark ([ScriptWalk]).
static func mark_gain(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var m := c.of(key_in(c, PLAY)) as Marks
	var to := m.swept.gain_said(arg)
	if to < 0:
		c.warnings.append("gain: %s is no number from %d to %d" % [arg, m.swept.gain_least, m.swept.gain_most])
		return
	var reach := float(m.swept.row["gain_reach"])
	var turn := m.swept.gain_turn(m.gain, to)
	var all := reach + turn + float(m.swept.row["gain_beat"])
	c.act(at, {"kind": "gain", "from": m.gain, "to": to, "reach": reach, "turn": turn}, all, all)
	m.gain = to


## What the read says of the scope: how many range rings it has, as the note's own block says (`rings`), else its row's. A
## contact's range is in rings, the scope's edge the last.
static func read_out(c: ScriptWalk) -> Dictionary:
	var bare := (c.of(key_in(c, PLAY)) as Marks).swept.rings
	var said: Variant = c.block.get("rings", bare)
	return {"rings": maxf(float(said), 1.0) if str(said).is_valid_float() else bare}
