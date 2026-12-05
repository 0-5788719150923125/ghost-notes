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
##                                                         a phase: the mapped value summed over time, from the first frame
##   {"signal": "mod", "channel": "rate", "unit": true}    one of the scene's organic channels ([ModBank]), 0..1 when `unit`
##   {"signal": "tonal"}                                   how tonal the music is now, 0..1 ([method GhostScene.chroma_hue])
##   {"signal": "key", "smooth": 1.2}                      the music's key as Vector2(hue, how tonal), eased as a vector
##                                                         from none: a change of key sweeps through the middle, never
##                                                         turning half the wheel at once; read alone, unmapped
##   {"mix": [0.07, {"signal": "treble", "times": 0.35}]}  values added in the order written, then mapped
##   {"keys": [{"t": 0, "v": 0}, {"t": 2, "v": 1, "ease": "out"}], "repeat": 4}
##                                                         keys read at show time (holds and jumps as written), taken
##                                                         round every 4 s when told to repeat
##
## The mapping comes after the source, in this order: `times`, `over`, `plus`, then for a signal `sum`, then `wrap` (taken
## round, as a hue in turns), `min` and `max`. A row's `type` ([Types]) says how keys go between and whether the value is
## whole (cut toward zero, as `int()` does). [method map] puts a number worked out elsewhere (an element's own) through it.
##
## Built once from its row ([method of]); [method at] reads typed fields only. A signal that eases or sums keeps its state and
## moves once per frame ([member Now.frame]), however often it is read. AN UNKNOWN SOURCE OR SIGNAL IS AN ERROR, reported and
## named in [member error]; the value is then 0.
##
## Test: tests/motion/show_value_unit.gd.

## Where a value comes from.
enum Source { CONSTANT, SIGNAL, CHANNEL, MIX }

## The signals a value may follow, by name: show time, the features of [AudioFeatures], one band of its spectrum, how tonal
## the music is ([member Now.tonal]), an organic channel of the scene's ([member Now.mod]) and the music's key.
const SIGNALS := ["time", "energy", "bass", "low_mid", "mid", "high", "treble", "beat", "flux", "movement", "band", "tonal",
	"mod", "key"]
## The `key` signal's index in [constant SIGNALS].
const KEY := 13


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
	## The music's tonal color: its hue and how tonal it is, each 0..1 ([method GhostScene.chroma_hue]).
	var tonal := Vector2.ZERO
	## The scene's organic channels, read by the `mod` signal; null for none.
	var mod: ModBank


## What was wrong with the row: "" for nothing.
var error := ""

var _source: Source = Source.CONSTANT
var _value: Variant = 0.0             # CONSTANT's value, mapped
var _signal := 0                      # SIGNAL: an index of SIGNALS
var _band := 0
var _channel_name := ""               # the `mod` signal's channel
var _unit := false                    # the `mod` signal taken 0..1
var _mix: Array[ShowValue] = []
var _period := 0.0                    # time taken round (a signal's `period`, a channel's `repeat`); 0 never
var _smooth := 0.0                    # seconds an eased signal takes to come most of the way
var _sums := false
var _channel: Channel
var _frame := -1                      # the frame a signal last moved on
var _eased := 0.0
var _summed := 0.0
var _held: Variant = 0.0              # a signal's value this frame
var _vec := Vector2.ZERO              # the `key` signal eased, as a vector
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
		s._channel_name = String(d.get("channel", ""))
		s._unit = bool(d.get("unit", false))
		if String(d["signal"]) == "mod" and s._channel_name.is_empty():
			s._fail("the signal 'mod' names its `channel`")
		s._period = float(d.get("period", 0.0))
		s._smooth = float(d.get("smooth", 0.0))
		s._sums = bool(d.get("sum", false))
		for k: String in ["times", "over", "plus", "sum", "wrap", "min", "max", "period"]:
			if s._signal == KEY and d.has(k):
				s._fail("the signal 'key' is a hue and how tonal, eased and read alone: it takes no '%s'" % k)
	elif d.has("keys"):
		s._source = Source.CHANNEL
		s._channel = Channel.from_keys(d["keys"] if d["keys"] is Array else [], t)
		s._period = float(d.get("repeat", 0.0))
		if not s._channel.error.is_empty():
			s._fail(s._channel.error)
	elif d.has("mix"):
		s._source = Source.MIX
		s._smooth = float(d.get("smooth", 0.0))
		s._sums = bool(d.get("sum", false))
		for item: Variant in (d["mix"] if d["mix"] is Array else []):
			var part := ShowValue.of(item)
			if not part.error.is_empty():
				s._fail(part.error)
			if part._signal == KEY:
				s._fail("the signal 'key' is read alone, never in a mix")
			s._mix.append(part)
		if s._mix.is_empty():
			s._fail("a mix lists the values it adds: %s" % JSON.stringify(d))
	elif d.has("v"):
		s._value = s._mapped(d["v"])
	else:
		s._fail("a value is a constant, a `signal`, a `mix` or `keys`: %s" % JSON.stringify(d))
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
		Source.SIGNAL, Source.MIX:
			if now.frame != _frame:
				_move(now)
			return _held
		Source.CHANNEL:
			return _mapped(_channel.at(fposmod(now.t, _period) if _period > 0.0 else now.t))
	return _value


## Whether it moves as the show plays: a signal, a mix or keys.
func moves() -> bool:
	return _source != Source.CONSTANT


## [param x], a number worked out elsewhere (an element's own band, say), through this value's mapping: its scaled part
## (after `times` and `over`) multiplied by [param by] (an element's gate) before `plus`.
func map(x: float, by := 1.0) -> Variant:
	return _bounded(x * _times / _over * by + _plus)


func _move(now: Now) -> void:
	var first := _frame < 0
	_frame = now.frame
	if _signal == KEY:
		var want := Vector2(cos(now.tonal.x * TAU), sin(now.tonal.x * TAU)) * now.tonal.y
		_vec = _vec.lerp(want, 1.0 - exp(-now.dt / _smooth)) if _smooth > 0.0 else want
		_held = Vector2(fposmod(_vec.angle() / TAU, 1.0), clampf(_vec.length(), 0.0, 1.0))
		return
	var x := _heard(now) if _source == Source.SIGNAL else _added(now)
	if _smooth > 0.0:
		_eased = x if first else lerpf(_eased, x, 1.0 - exp(-now.dt / _smooth))
		x = _eased
	x = x * _times / _over + _plus
	if _sums:
		_summed += x * now.dt
		x = _summed
	_held = _bounded(x)


func _added(now: Now) -> float:
	var x := float(_mix[0].at(now))
	for i in range(1, _mix.size()):
		x += float(_mix[i].at(now))
	return x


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
		11:
			return now.tonal.y
		12:
			if now.mod == null:
				return 0.0
			return now.mod.unit(_channel_name) if _unit else now.mod.value(_channel_name)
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
