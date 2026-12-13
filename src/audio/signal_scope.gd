extends RefCounted
class_name SignalScope

## SignalScope - what an oscilloscope draws of a signal, as data (data/scopes/, [constant SCHEMA]): never a drawn pattern, the
## signal itself, handed by whoever makes it (`func(span: float) -> PackedFloat32Array`: its last [param span] seconds at
## [constant RATE]; called on a worker, so it reads only what it captured). Levelled as a set's own gain levels it - brought up to
## the glass when little is there, down when something is, and back up over a moment after.
##
## Drawn one of two ways ([member mode]): a `sweep`, the signal over time, triggered on a rising edge so a held tone stands still
## and noise runs ([method swept]); or a `figure`, the scope in XY ([method figured]): the signal against two copies of itself -
## one delayed, one delayed and read at another rate - three channels tracing a shape in three dimensions (its phase portrait),
## shown turning in depth, through a low tone so its loops are smooth. A held vowel draws a knot of loops, a rate near one sets it
## precessing, another ties it into a Lissajous knot; noise draws a fuzzy ball and a pop a ring that dies away. The delays, the
## rate and the turn drift with show time from [member seed] ([method params]). The beam glows brightest where it moves slowest,
## and nearest; what it drew before fades on the phosphor.
##
## Worked out on a worker ([method tick]), a frame behind what is heard; in a render waited for, so each frame draws its own. A
## face draws it ([method shown], data/faces/).
##
## Test: tests/audio/signal_scope_unit.gd.

## The signal's samples a second (the heard waveform's).
const RATE := AudioFeatures.WAVE_RATE
const SECS := {"type": "number", "min": 0.00001, "max": 60.0}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"window": {"type": "number", "min": 0.001, "max": 0.09, "default": 0.04,
		"blurb": "How much of the signal it is levelled by, and a sweep is found in (s)."},
	"level": {"type": "number", "min": 0.01, "max": 2.0, "default": 0.25,
		"blurb": "The signal's RMS its gain holds, the glass's half height 1."},
	"gain": {"type": "vec2", "default": [0.05, 120.0], "blurb": "Its least and its most gain."},
	"down": {"type": "number", "min": 0.001, "max": 10.0, "default": 0.04, "blurb": "How quickly its gain comes down (s)."},
	"up": {"type": "number", "min": 0.001, "max": 10.0, "default": 0.7, "blurb": "...and goes back up (s)."},
	"sweep": {"type": "record", "default": {}, "blurb": "The signal over time.", "fields": {
		"span": {"type": "number", "min": 0.0005, "max": 0.08, "default": 0.02,
			"blurb": "How long the beam takes across the glass (s)."},
		"points": {"type": "count", "min": 2, "max": 2000, "default": 200, "blurb": "The points it is drawn through."},
		"trigger": {"type": "number", "min": -1.0, "max": 1.0, "default": 0.12, "blurb": "The level, rising, it starts at."}}},
	"figure": {"type": "record", "default": {}, "blurb": "The signal against its own copies.", "fields": {
		"span": {"type": "number", "min": 0.0005, "max": 0.08, "default": 0.022, "blurb": "How much of the signal it draws (s)."},
		"history": {"type": "number", "min": 0.001, "max": 0.09, "default": 0.05,
			"blurb": "How much is asked for it: its span and as far back as its copies read (s)."},
		"points": {"type": "count", "min": 2, "max": 4000, "default": 520, "blurb": "The points it is drawn through."},
		"size": {"type": "number", "min": 0.1, "max": 5.0, "default": 1.35, "blurb": "How large, for the gain's level."},
		"tone": {"type": "hertz", "default": 800.0, "blurb": "The low tone it is drawn through, so its loops are smooth."},
		"most": {"type": "number", "min": 0.1, "max": 10000.0, "default": 480.0,
			"blurb": "Its most gain: its tone takes most of a hiss away."},
		"delay": {"type": "vec2", "default": [0.0003, 0.0035], "blurb": "What the first copy's delay wanders between (s)."},
		"morph_delay": {"type": "vec2", "default": [0.0008, 0.006], "blurb": "...and the copy's read at another rate (s)."},
		"wander": {"type": "number", "min": 0.1, "max": 600.0, "default": 7.0,
			"blurb": "How long between a wandering number's turns (s)."},
		"rates": {"type": "list", "of": {"type": "number", "min": 0.05, "max": 8.0}, "default": [1.0],
			"blurb": "The rates that copy is read at, one drawn at a time: near 1 it precesses, others tie knots."},
		"hold": {"type": "number", "min": 0.1, "max": 600.0, "default": 6.0, "blurb": "How long a rate is held (s)."},
		"ease": {"type": "number", "min": 0.01, "max": 600.0, "default": 1.5, "blurb": "How long the next is eased into (s)."},
		"turn": {"type": "number", "min": -10.0, "max": 10.0, "default": 0.3,
			"blurb": "How fast it turns about the upright (radians a second)."},
		"tilt": {"type": "vec2", "default": [0.45, 0.25],
			"blurb": "Its tilt toward the eye, and how much it gives either way (radians)."},
		"beam": {"type": "vec2", "default": [0.03, 0.1],
			"blurb": "A step this long glows fully; a longer one dimmer, down to the second."},
		"depth": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.45,
			"blurb": "How much brighter its near side is than its far."},
		"trails": {"type": "count", "max": 2, "default": 2, "blurb": "How many figures before it still glow."}}}}}

var row := {}                        # its numbers ([constant SCHEMA])
var mode := "figure"                 # `figure` or `sweep`
var seed := 0                        # what its figure's drift is drawn from
var trace := PackedFloat32Array()    # a sweep: its values, the glass's half height 1
var was := PackedFloat32Array()      # ...and the sweep before it, fading on the phosphor
var figure := PackedVector2Array()   # a figure: its points on the glass's scale
var glow := PackedFloat32Array()     # ...how brightly the beam draws each
var trails: Array = []               # ...and the figures before it, newest first: [points, glow]
var _gain := 1.0
var _t := NAN                        # the moment the drawing is of
var _asked := NAN                    # the moment last asked of the worker
var _task := -1
var _box := {}


func _init(numbers: Dictionary) -> void:
	row = numbers


## The drawing at show time [param t] asked of a worker, and the one it finished taken in: of [param source]'s signal up to then
## (the class's header); [param wait] (a render) waits for it. True when it changed.
func tick(t: float, source: Callable, wait: bool) -> bool:
	var changed := _land(false)
	if _task < 0 and t != _asked:
		_asked = t
		var dt := t - _t if is_finite(_t) and absf(t - _t) < 1.0 else -1.0
		var box := {}
		_box = box
		var gain := _gain
		var how := mode
		var number := seed
		var numbers := row
		_task = WorkerThreadPool.add_task(func() -> void:
			box["out"] = worked(numbers, t, source, gain, dt, how, number), false, "a scope's drawing")
		if wait:
			changed = _land(true) or changed
	return changed


## What its face draws ([method Faces.Shown.fill]): the figure and the two before it, each its points and their glow; or the sweep
## and the one before it, their points.
func shown() -> Dictionary:
	var out := {"figure": figure, "glow": glow, "sweep": across(trace), "swept": across(was)}
	for k in 2:
		var old: Array = trails[k] if k < trails.size() else [PackedVector2Array(), PackedFloat32Array()]
		out[["before", "older"][k]] = old[0]
		out[["before_glow", "older_glow"][k]] = old[1]
	return out


## [param v] as points: each across by its place in the list, 0 to 1, and up by its value.
static func across(v: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(v.size())
	for k in v.size():
		out[k] = Vector2(float(k) / float(v.size() - 1), v[k])
	return out


## The worker let go, never waited for, as this goes: it writes only into its box ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)


## The worker's drawing taken in, where it is done (or waited for, [param wait]).
func _land(wait: bool) -> bool:
	if _task < 0:
		return false
	if not wait and not WorkerThreadPool.is_task_completed(_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var out: Dictionary = _box.get("out", {})
	if out.is_empty():
		return false
	if out.has("figure"):
		if not figure.is_empty():
			trails.push_front([figure, glow])
		trails.resize(mini(trails.size(), int((row["figure"] as Dictionary)["trails"])))
		figure = out["figure"]
		glow = out["glow"]
		trace = PackedFloat32Array()
		was = PackedFloat32Array()
	else:
		was = trace
		trace = out["trace"]
		figure = PackedVector2Array()
		trails = []
	_gain = float(out["gain"])
	_t = float(out["t"])
	return true


## The drawing at [param t] by [param numbers] and the gain after it: [param source]'s signal (for a figure through its tone,
## [method toned]), levelled from [param gain] toward its target over [param dt] seconds (below 0: at once, after a jump), then
## figured ([param how] `figure`: `{figure, glow, gain, t}`, its drift drawn from [param number]) or swept (`{trace, gain, t}`). A
## worker's.
static func worked(numbers: Dictionary, t: float, source: Callable, gain: float, dt: float, how := "sweep",
	number := 0) -> Dictionary:
	var fig: Dictionary = numbers["figure"]
	var s: PackedFloat32Array = source.call(float(fig["history"]) if how == "figure" else float(numbers["window"]))
	if how == "figure":
		s = toned(s, float(fig["tone"]))
	var n := mini(s.size(), int(float(numbers["window"]) * float(RATE)))
	var sum := 0.0
	for i in range(s.size() - n, s.size()):
		sum += s[i] * s[i]
	var rms := sqrt(sum / float(maxi(n, 1)))
	var held: Array = numbers["gain"]
	var want := clampf(float(numbers["level"]) / maxf(rms, 1e-7), float(held[0]), float(fig["most"]) if how == "figure"
		else float(held[1]))
	var g := want
	if dt >= 0.0:
		var k := 1.0 - exp(-dt / float(numbers["down" if want < gain else "up"]))
		g = exp(lerpf(log(maxf(gain, 1e-6)), log(want), k))
	if how == "figure":
		var f := figured(fig, s, g, params(fig, number, t))
		return {"figure": f["points"], "glow": f["glow"], "gain": g, "t": t}
	return {"trace": swept(numbers["sweep"], s, g), "gain": g, "t": t}


## [param s] as the glass draws it at [param gain], by a scope's `sweep` [param by]: from the latest rising pass through the
## trigger's level that leaves a whole sweep after it (the newest sweep where nothing passes it, as a scope's auto mode runs
## free), each point on the glass's scale.
static func swept(by: Dictionary, s: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var points := int(by["points"])
	out.resize(points)
	var sweep := int(float(by["span"]) * float(RATE))
	var n := s.size()
	if n < sweep + 2:
		return out
	var level := float(by["trigger"]) / maxf(gain, 1e-6)
	var start := n - sweep - 2
	var k := start
	while k > 0:
		if s[k - 1] < level and s[k] >= level:
			start = k
			break
		k -= 1
	for i in points:
		var x := float(start) + float(i) / float(points - 1) * float(sweep)
		var j := mini(int(x), n - 2)
		out[i] = clampf(lerpf(s[j], s[j + 1], x - float(j)) * gain, -1.2, 1.2)
	return out


## [param s] through a low pass at [param hz] (two poles, Butterworth), begun at its first sample.
static func toned(s: PackedFloat32Array, hz: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(s.size())
	if s.is_empty():
		return out
	var w := TAU * hz / float(RATE)
	var alpha := sin(w) / (2.0 * 0.7071)
	var a0 := 1.0 + alpha
	var b1 := (1.0 - cos(w)) / a0
	var b0 := b1 * 0.5
	var a1 := -2.0 * cos(w) / a0
	var a2 := (1.0 - alpha) / a0
	var x1 := s[0]
	var x2 := s[0]
	var y1 := s[0]
	var y2 := s[0]
	for i in s.size():
		var x := s[i]
		var y := b0 * x + b1 * x1 + b0 * x2 - a1 * y1 - a2 * y2
		out[i] = y
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
	return out


## Figure [param by]'s drift at show time [param t] for [param number]: `{delay, morph_delay, rate, turn, tilt}` - each wandering
## smoothly, the rate held and eased from one of its `rates` to the next. The same every time.
static func params(by: Dictionary, number: int, t: float) -> Dictionary:
	var rates: Array = by["rates"]
	var hold := float(by["hold"])
	var wander := float(by["wander"])
	var tilt: Array = by["tilt"]
	var k := floori(t / hold)
	var now := float(rates[int(_h01(number, 5, k) * float(rates.size())) % rates.size()])
	var before := float(rates[int(_h01(number, 5, k - 1) * float(rates.size())) % rates.size()])
	var u := smoothstep(0.0, 1.0, (t - float(k) * hold) / float(by["ease"]))
	return {"delay": lerpf(float(by["delay"][0]), float(by["delay"][1]), _drift(number, 1, t, wander)),
		"morph_delay": lerpf(float(by["morph_delay"][0]), float(by["morph_delay"][1]), _drift(number, 2, t, wander * 1.3)),
		"rate": exp(lerpf(log(before), log(now), u)),
		"turn": float(by["turn"]) * t + TAU * _h01(number, 3, 0),
		"tilt": float(tilt[0]) + float(tilt[1]) * (2.0 * _drift(number, 4, t, wander * 1.7) - 1.0)}


## Figure [param by] of [param s] (its last sample the moment) at [param gain] with drift [param p] ([method params]): `{points,
## glow}` - the last of its `span` of it against a copy [code]delay[/code] behind and a copy read at [code]rate[/code] and
## [code]morph_delay[/code] behind, turned [code]turn[/code] about the upright and tilted [code]tilt[/code] toward the eye, each
## point on the glass's scale; the beam brightest where it moves slowest, and nearest.
static func figured(by: Dictionary, s: PackedFloat32Array, gain: float, p: Dictionary) -> Dictionary:
	var points := int(by["points"])
	var span := float(by["span"])
	var beam := float(by["beam"][0])
	var least := float(by["beam"][1])
	var deep := float(by["depth"])
	var pts := PackedVector2Array()
	pts.resize(points)
	var depth := PackedFloat32Array()
	depth.resize(points)
	var end := float(s.size() - 1)
	var d1 := float(p["delay"]) * float(RATE)
	var d2 := float(p["morph_delay"]) * float(RATE)
	var rate := float(p["rate"])
	var ct := cos(float(p["turn"]))
	var st := sin(float(p["turn"]))
	var cl := cos(float(p["tilt"]))
	var sl := sin(float(p["tilt"]))
	var size := gain * float(by["size"])
	for i in points:
		var back := span * float(RATE) * (1.0 - float(i) / float(points - 1))
		var a := _at(s, end - back)
		var b := _at(s, end - back - d1)
		var c := _at(s, end - back * rate - d2)
		var x := a * ct + c * st
		var z := c * ct - a * st
		pts[i] = Vector2(clampf(x * size, -1.3, 1.3), clampf((b * cl - z * sl) * size, -1.3, 1.3))
		depth[i] = (b * sl + z * cl) * size
	var lit := PackedFloat32Array()
	lit.resize(points)
	for i in points:
		var step := pts[mini(i + 1, points - 1)].distance_to(pts[maxi(i - 1, 0)]) * 0.5
		var near := 1.0 - deep * 0.5 * clampf(depth[i], -1.0, 1.0)
		lit[i] = clampf(beam / maxf(step, 1e-6), least, 1.0) * near
	return {"points": pts, "glow": lit}


## [param s] at fractional sample [param x], through the four samples round it (Catmull-Rom): silence before its start.
static func _at(s: PackedFloat32Array, x: float) -> float:
	if x < 0.0:
		return 0.0
	var n := s.size()
	var i := int(x)
	var f := x - float(i)
	var p0 := s[clampi(i - 1, 0, n - 1)]
	var p1 := s[clampi(i, 0, n - 1)]
	var p2 := s[clampi(i + 1, 0, n - 1)]
	var p3 := s[clampi(i + 2, 0, n - 1)]
	return 0.5 \
		* (2.0 * p1 + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f)


## A value wandering smoothly in [0, 1] with [param t], a new one every [param every] seconds, eased between: the same every time
## for [param number] and [param salt].
static func _drift(number: int, salt: int, t: float, every: float) -> float:
	var x := t / every
	var k := floori(x)
	return lerpf(_h01(number, salt, k), _h01(number, salt, k + 1), smoothstep(0.0, 1.0, x - float(k)))


## A number in [0, 1) from [param number], [param salt] and [param k], the same every time: an integer mix.
static func _h01(number: int, salt: int, k: int) -> float:
	var h := (number * 73856093) ^ (salt * 19349663) ^ (k * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0
