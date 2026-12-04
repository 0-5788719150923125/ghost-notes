extends RefCounted
class_name ShowValue

## ShowValue - one property's value as the show plays, whatever its source: a constant, a signal (an audio feature or show
## time through a mapping), or a [Channel] of keys. Every property is read by the one call, [method at], so a scene's looping,
## signal-driven motion and a cartoon's authored keys play through the same read.
##
##   0.4                                                   a constant
##   {"signal": "energy", "smooth": 0.5, "times": 0.3}     a feature now, eased over half a second, then mapped
##   {"signal": "band", "band": 12}                        one band of the spectrum
##   {"signal": "time", "period": 8, "over": 8}            show time looped every 8 s: a loop is a signal
##   {"signal": "energy", "times": 0.3, "plus": 0.15, "sum": true}
##                                                         a phase: the mapped value summed over time
##   {"keys": [{"t": 0, "v": 0}, {"t": 2, "v": 1, "ease": "out"}], "repeat": 4}
##                                                         keys read at show time (holds and jumps as written), taken
##                                                         round every 4 s when told to repeat
##
## The mapping comes after the source, in this order: `times`, `over`, `plus`, then for a signal `sum`, then `wrap` (taken
## round, as a hue in turns), `min` and `max`. A row's `type` ([Types]) says how keys go between and whether the value is
## whole (cut toward zero, as `int()` does).
##
## Built once from its row ([method of]); [method at] reads typed fields only. A signal that eases or sums keeps its state and
## moves once per frame ([member Now.frame]), however often it is read. AN UNKNOWN SOURCE OR SIGNAL IS AN ERROR, reported and
## named in [member error]; the value is then 0.
##
## Test: tests/motion/show_value_unit.gd.

## Where a value comes from.
enum Source { CONSTANT, SIGNAL, CHANNEL }

## The signals a value may follow, by name: show time, the features of [AudioFeatures], one band of its spectrum.
const SIGNALS := ["time", "energy", "bass", "low_mid", "mid", "high", "treble", "beat", "flux", "movement", "band"]


## What a value is read at: the show's time and the frame's audio, handed to every [method at] of a frame.
class Now:
	extends RefCounted
	## Show time, in seconds.
	var t := 0.0
	## The frame's length, in seconds.
	var dt := 0.0
	## Counts frames: a value that eases or sums moves once per count.
	var frame := 0
	## The frame's audio.
	var features := AudioFeatures.new()


## What was wrong with the row: "" for nothing.
var error := ""

var _source: Source = Source.CONSTANT
var _value: Variant = 0.0             # CONSTANT's value, mapped
var _signal := 0                      # SIGNAL: an index of SIGNALS
var _band := 0
var _period := 0.0                    # time taken round (a signal's `period`, a channel's `repeat`); 0 never
var _smooth := 0.0                    # seconds an eased signal takes to come most of the way
var _sums := false
var _channel: Channel
var _frame := -1                      # the frame a signal last moved on
var _eased := 0.0
var _summed := 0.0
var _held := 0.0                      # a signal's value this frame
var _times := 1.0
var _over := 1.0
var _plus := 0.0
var _wrap := 0.0
var _lo := -INF
var _hi := INF
var _whole := false


## A value from [param row]: a constant (anything but a Dictionary, or `{"v": value}`), a signal (`signal`) or keys (`keys`),
## of type [param type] where the row names none.
static func of(row: Variant, type := "number") -> ShowValue:
	var s := ShowValue.new()
	if not row is Dictionary:
		s._value = row
		return s
	var d: Dictionary = row
	var t := String(d.get("type", type))
	s._map_from(d, t)
	if d.has("signal"):
		s._source = Source.SIGNAL
		s._signal = SIGNALS.find(String(d["signal"]))
		if s._signal < 0:
			s._fail("no signal named '%s' (ShowValue.SIGNALS)" % d["signal"])
			s._source = Source.CONSTANT
		s._band = clampi(int(d.get("band", 0)), 0, AudioFeatures.BAND_COUNT - 1)
		s._period = float(d.get("period", 0.0))
		s._smooth = float(d.get("smooth", 0.0))
		s._sums = bool(d.get("sum", false))
	elif d.has("keys"):
		s._source = Source.CHANNEL
		s._channel = Channel.from_keys(d["keys"] if d["keys"] is Array else [], t)
		s._period = float(d.get("repeat", 0.0))
		if not s._channel.error.is_empty():
			s._fail(s._channel.error)
	elif d.has("v"):
		s._value = s._mapped(d["v"])
	else:
		s._fail("a value is a constant, a `signal` or `keys`: %s" % JSON.stringify(d))
	return s


## A constant [param v], as it is.
static func constant(v: Variant) -> ShowValue:
	var s := ShowValue.new()
	s._value = v
	return s


## [param x] through the mapping [param row] writes (`times`, `over`, `plus`, `wrap`, `min`, `max`, and its `type`'s whole),
## each a number: what a value worked out once, at a build, is mapped by.
static func mapped(x: Variant, row: Dictionary, type := "number") -> Variant:
	var s := ShowValue.new()
	s._map_from(row, String(row.get("type", type)))
	return s._mapped(x)


## The value at [param now]: the same call whatever the source.
func at(now: Now) -> Variant:
	match _source:
		Source.SIGNAL:
			if now.frame != _frame:
				_move(now)
			return _held
		Source.CHANNEL:
			return _mapped(_channel.at(fposmod(now.t, _period) if _period > 0.0 else now.t))
	return _value


## Whether it moves as the show plays: a signal or keys.
func moves() -> bool:
	return _source != Source.CONSTANT


func _move(now: Now) -> void:
	var first := _frame < 0
	var dt := 0.0 if first else now.dt
	_frame = now.frame
	var x := _heard(now)
	if _smooth > 0.0:
		_eased = x if first else lerpf(_eased, x, 1.0 - exp(-dt / _smooth))
		x = _eased
	x = x * _times / _over + _plus
	if _sums:
		_summed += x * dt
		x = _summed
	_held = _bounded(x)


func _heard(now: Now) -> float:
	var f := now.features
	match _signal:
		0:
			return fposmod(now.t, _period) if _period > 0.0 else now.t
		1:
			return f.energy
		2:
			return f.bass
		3:
			return f.low_mid
		4:
			return f.mid
		5:
			return f.high
		6:
			return f.treble
		7:
			return f.beat
		8:
			return f.flux
		9:
			return f.movement
		10:
			return f.bands[_band] if _band < f.bands.size() else 0.0
	return 0.0


func _map_from(d: Dictionary, type: String) -> void:
	_times = float(d.get("times", 1.0))
	_over = float(d.get("over", 1.0))
	_plus = float(d.get("plus", 0.0))
	_wrap = float(d.get("wrap", 0.0))
	_lo = float(d["min"]) if d.has("min") else -INF
	_hi = float(d["max"]) if d.has("max") else INF
	_whole = bool(Types.of(type).get("whole", false)) if Types.known(type) else false
	if not Types.known(type):
		_fail("no type named '%s'" % type)


## A number through the mapping; anything else as it is.
func _mapped(v: Variant) -> Variant:
	if not (v is float or v is int):
		return v
	return _bounded(float(v) * _times / _over + _plus)


func _bounded(x: float) -> Variant:
	if _wrap > 0.0:
		x = fposmod(x, _wrap)
	x = clampf(x, _lo, _hi)
	return int(x) if _whole else x


func _fail(why: String) -> void:
	error = why if error.is_empty() else error + "; " + why
	push_error("ghost: ShowValue - %s" % why)
