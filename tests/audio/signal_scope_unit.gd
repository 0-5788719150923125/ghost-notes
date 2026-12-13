extends "res://tests/unit_ok_case.gd"

## signal_scope_unit - what an oscilloscope draws of a signal ([SignalScope]), with no renderer, on a fixture's numbers: a tuner's
## scope, no receiver's. It holds:
##
## - every scope of data/scopes/ is as its schema says;
## - triggered: a held tone stands still from frame to frame (the control: below the trigger, run free, it does not);
## - the gain: a faint signal brought up to the glass, a loud one brought down; quick down, slow up;
## - the figure: a tone against itself a quarter period behind is a ring (the control: with no delay, a line); the morphed copy
##   is the signal read at its rate and delay (the control: read at one, it is not); turned further, another view; the beam
##   brightest where it moves slowest; its drift the same at a moment and moving on;
## - the worker's drawing taken in, waited for as a render waits, the one before it fading; a sweep, told so.
##
##     a unit of tests/audio/audio_units_check.gd (`-- --only=signal_scope_unit`)

const TUNER := {"label": "Tuner", "level": 0.4, "gain": [0.1, 50], "sweep": {"span": 0.01, "points": 64, "trigger": 0.2},
	"figure": {"points": 256, "size": 1.0, "tone": 2000, "rates": [1.0, 2.0], "trails": 1}}


func _init() -> void:
	var wrong := PackedStringArray()
	for name: String in Data.keys("scopes"):
		wrong.append_array(Schema.problems(JSON.parse_string(FileAccess.get_file_as_string("res://data/scopes/%s.json" % name)),
			SignalScope.SCHEMA, name))
	wrong.append_array(Schema.problems(TUNER, SignalScope.SCHEMA, "tuner"))
	_ok(wrong.is_empty(), "the scopes are as their schema says (%s)" % ", ".join(wrong))
	var row: Dictionary = Schema.filled(TUNER, SignalScope.SCHEMA)
	var fig: Dictionary = row["figure"]
	var frame := 1.0 / 60.0
	var a := SignalScope.worked(row, 1.0, _source(1.0, 0.5), 1.0, -1.0)
	var b := SignalScope.worked(row, 1.0 + frame, _source(1.0 + frame, 0.5), float(a["gain"]), frame)
	var still := _apart(a["trace"], b["trace"]) / (0.5 * float(a["gain"]))
	var runs := _apart(SignalScope.swept(row["sweep"], _source(1.0, 0.5).call(0.04), 0.2),
		SignalScope.swept(row["sweep"], _source(1.0 + frame, 0.5).call(0.04), 0.2)) / 0.1
	_ok(still < 0.3 and runs > 0.6,
		"a held tone stands still from frame to frame (%.2f of its size apart; control, below the trigger, %.2f)" % [still, runs])
	var faint := SignalScope.worked(row, 1.0, _source(1.0, 0.02), 1.0, -1.0)
	_ok(float(faint["gain"]) > 10.0 and _peak(faint["trace"]) > 0.3 and float(a["gain"]) < 2.0,
		"a faint signal is brought up to the glass, a loud one down (%.1f, %.2f)" % [float(faint["gain"]), float(a["gain"])])
	var down := SignalScope.worked(row, 1.0, _source(1.0, 0.5), 40.0, 0.02)
	var up := SignalScope.worked(row, 1.0, _source(1.0, 0.02), 1.0, 0.02)
	_ok(float(down["gain"]) < 15.0 and float(up["gain"]) < 2.0,
		"the gain comes down quickly and goes back up slowly (%.1f from 40, %.2f from 1)"
		% [float(down["gain"]), float(up["gain"])])
	var ring: PackedFloat32Array = _source(0.0, 0.5, 250.0).call(0.05)
	var flat := {"delay": 0.001, "morph_delay": 0.0, "rate": 1.0, "turn": 0.0, "tilt": 0.0}
	var circle: PackedVector2Array = SignalScope.figured(fig, ring, 1.0, flat)["points"]
	var line: PackedVector2Array = SignalScope.figured(fig, ring, 1.0, flat.merged({"delay": 0.0}, true))["points"]
	var radii := _radii(circle)
	_ok(radii.x > 0.4 and radii.y - radii.x < 0.08 and _off_diagonal(line) < 0.01 and _off_diagonal(circle) > 0.3,
		"a tone against itself a quarter period behind is a ring (radius %.3f to %.3f; control, no delay, a line)"
		% [radii.x, radii.y])
	var quarter := {"delay": 0.0, "morph_delay": 0.002, "rate": 1.5, "turn": PI * 0.5, "tilt": 0.0}
	var off := _morph_error(fig, SignalScope.figured(fig, ring, 1.0, quarter)["points"], 250.0, 1.5, 0.002)
	var plain := _morph_error(fig, SignalScope.figured(fig, ring, 1.0, quarter.merged({"rate": 1.0}, true))["points"], 250.0, 1.5,
		0.002)
	_ok(off < 0.02 and plain > 0.2,
		"the morphed copy is the signal read at its rate and delay (off by %.4f; control, read at one, %.2f)" % [off, plain])
	var turned := SignalScope.figured(fig, ring, 1.0,
		{"delay": 0.001, "morph_delay": 0.003, "rate": 1.25, "turn": 0.8, "tilt": 0.4})
	var on := SignalScope.figured(fig, ring, 1.0, {"delay": 0.001, "morph_delay": 0.003, "rate": 1.25, "turn": 1.4, "tilt": 0.4})
	var p: PackedVector2Array = turned["points"]
	var q: PackedVector2Array = on["points"]
	var glow: PackedFloat32Array = turned["glow"]
	var most := 0.0
	var slow := 1
	var fast := 1
	for i in range(1, p.size() - 1):
		most = maxf(most, p[i].distance_to(q[i]))
		slow = i if p[i + 1].distance_to(p[i - 1]) < p[slow + 1].distance_to(p[slow - 1]) else slow
		fast = i if p[i + 1].distance_to(p[i - 1]) > p[fast + 1].distance_to(p[fast - 1]) else fast
	_ok(most > 0.2 and glow[slow] > glow[fast],
		"turned further it is another view, its beam brightest where it moves slowest (%.2f against %.2f)"
		% [glow[slow], glow[fast]])
	_ok(SignalScope.params(fig, 57, 30.0) == SignalScope.params(fig, 57, 30.0) and SignalScope.params(fig, 57, 30.0)
		!= SignalScope.params(fig, 57, 50.0), "its drift is the same at the same moment, and moves on")
	var scope := SignalScope.new(row)
	var landed := scope.tick(1.0, _source(1.0, 0.5), true) and scope.tick(1.1, _source(1.1, 0.5), true) \
		and scope.tick(1.2, _source(1.2, 0.5), true)
	_ok(landed and scope.figure.size() == 256 and scope.trails.size() == 1 and scope.shown().has("figure"),
		"the worker's figure is taken in, as many before it fading as its numbers say")
	scope.mode = "sweep"
	_ok(scope.tick(1.3, _source(1.3, 0.5), true) and scope.trace.size() == 64 and scope.figure.is_empty(),
		"...and a sweep, told so")
	print("signal_scope_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A tone of [param hz] at [param amp], its last sample at [param t].
static func _source(t: float, amp: float, hz := 200.0) -> Callable:
	return func(span: float) -> PackedFloat32Array:
		var w := PackedFloat32Array()
		w.resize(int(span * float(SignalScope.RATE)))
		for i in w.size():
			w[i] = amp * sin(TAU * hz * (t - float(w.size() - 1 - i) / float(SignalScope.RATE)))
		return w


## The least and most distance of [param p]'s points from the glass's middle.
func _radii(p: PackedVector2Array) -> Vector2:
	var lo := INF
	var hi := 0.0
	for q in p:
		lo = minf(lo, q.length())
		hi = maxf(hi, q.length())
	return Vector2(lo, hi)


## How far [param p]'s points stray from the diagonal at most.
func _off_diagonal(p: PackedVector2Array) -> float:
	var most := 0.0
	for q in p:
		most = maxf(most, absf(q.x - q.y) / sqrt(2.0))
	return most


## How far a figure turned a quarter ([param p]: its X the morphed copy, of a tone of [param hz] at 0.5 whose last sample is time
## 0) strays from that tone read at [param rate] and [param delay] behind.
func _morph_error(by: Dictionary, p: PackedVector2Array, hz: float, rate: float, delay: float) -> float:
	var most := 0.0
	for i in p.size():
		var back := float(by["span"]) * (1.0 - float(i) / float(p.size() - 1))
		var want := 0.5 * sin(TAU * hz * (-(back * rate + delay))) * float(by["size"])
		most = maxf(most, absf(p[i].x - clampf(want, -1.3, 1.3)))
	return most


func _apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var most := 0.0
	for i in mini(a.size(), b.size()):
		most = maxf(most, absf(a[i] - b[i]))
	return most


func _peak(s: PackedFloat32Array) -> float:
	var most := 0.0
	for v in s:
		most = maxf(most, absf(v))
	return most
