extends RefCounted
class_name RadioBand

## RadioBand - what comes in on a receiver tuned to a band, as its two screens draw it: its output, what a scope traces
## ([SignalScope], [method output]), and the band round the dial, a row of a software radio's waterfall ([Waterfall], [method
## rows_at]). Which band, through what filter, is a row ([constant SCHEMA], data/bands/).
##
## Drawn from what the receiver sounds ([ReceiverSound]): the band's hiss inside the receiver's filter (bright in its passband,
## dark past its edges), a storm laid over it - pops as short streaks across the band, the very pops the sound plays, or swells of
## noise - and a voice that comes in on it as a station: its carrier a line down the middle, keyed up a beat before the first word
## and down after the last, and the voice's own spectrum mirrored either side of it, read off the heard audio's bands
## ([AudioFeatures]) only while that voice is speaking. So a voice in the room never reaches it.
##
## Both are pure functions of their moment and what they are handed: a worker's. With the power down there is neither. Levels are
## display decibels, the row's `black` the screen's bottom and `white` its top.
##
## Test: tests/world/radio_band_unit.gd; on a desk's receiver, tests/legacy/bespoke/dispatch_spectrum_unit.gd and
## dispatch_scope_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What band it is, and through what, in a sentence."},
	"span": {"type": "number", "min": 1.0, "max": 1000000.0, "required": true,
		"blurb": "How much of the band is across the screen (Hz), the dial in its middle."},
	"columns": {"type": "count", "min": 3, "max": 4096, "required": true,
		"blurb": "Its columns, the middle one the carrier's: as many as its waterfall's."},
	"black": {"type": "number", "min": -300.0, "max": 100.0, "required": true, "blurb": "The screen's bottom (display dB)."},
	"white": {"type": "number", "min": -300.0, "max": 100.0, "required": true, "blurb": "...and its top."},
	"floor": {"type": "number", "min": -300.0, "max": 100.0, "required": true,
		"blurb": "The radio's own floor, off the receiver's filter."},
	"level": {"type": "number", "min": -300.0, "max": 100.0, "required": true,
		"blurb": "Where a receiver's full scale is on the screen's: 20 log10 of an amplitude, plus this."},
	"filter": {"type": "record", "required": true, "blurb": "The receiver's filter, either side of the carrier.", "fields": {
		"flat": {"type": "number", "min": 0.0, "max": 1000000.0, "required": true, "blurb": "Flat to here (Hz)."},
		"edge": {"type": "number", "min": 0.0, "max": 1000000.0, "required": true, "blurb": "...and rolled off by here."},
		"sag": {"type": "number", "min": -300.0, "max": 0.0, "default": 0.0,
			"blurb": "How far it sags where it stops being flat (dB)."},
		"out": {"type": "number", "min": -300.0, "max": 0.0, "default": -20.0, "blurb": "...and how far down it ends."}}},
	"swells": {"type": "map", "of": {"type": "number", "min": 0.0, "max": 1.0}, "default": {},
		"blurb": "The storms ([ReceiverSound]) that are swells of noise, each its amplitude at a crest; every other is pops."},
	"pop_frame": {"type": "number", "min": 0.0001, "max": 1.0, "default": 0.004,
		"blurb": "A pop is held in a row as a frame this long would hold it (s)."},
	"voice": {"type": "record", "required": true, "blurb": "A voice that comes in on it.", "fields": {
		"level": {"type": "number", "min": -300.0, "max": 100.0, "required": true,
			"blurb": "A heard band's decibels on the screen's scale, plus this."},
		"low": {"type": "number", "min": 1.0, "max": 1000000.0, "required": true,
			"blurb": "Its audio is eased in over the octave from here (Hz)..."},
		"top": {"type": "number", "min": 1.0, "max": 1000000.0, "required": true, "blurb": "...and out from here..."},
		"high": {"type": "number", "min": 1.0, "max": 1000000.0, "required": true, "blurb": "...to here."},
		"in": {"type": "number", "min": 0.001, "max": 60.0, "default": 0.04,
			"blurb": "How long before each word it is taken (s)..."},
		"out": {"type": "number", "min": 0.001, "max": 60.0, "default": 0.12, "blurb": "...and how long after."}}},
	"carrier": {"type": "record", "required": true, "blurb": "The line its station stands on.", "fields": {
		"level": {"type": "number", "min": -300.0, "max": 100.0, "required": true, "blurb": "How bright (display dB)."},
		"ease": {"type": "number", "min": 0.001, "max": 60.0, "default": 0.25,
			"blurb": "How long it takes to come up, and go down (s)."},
		"sides": {"type": "list", "of": {"type": "number", "min": -300.0, "max": 0.0}, "default": [],
			"blurb": "How far down each column beside it reads, nearest first (dB)."}}}}}

## How many noise draws a cell picks among ([method _lay]); decibels to power and back by [method exp] and [method log].
const SPECKLE := 4096
const SPECKLE_MASK := SPECKLE - 1
const DB_E := 0.2302585093
const E_DB := 4.3429448190

var columns := 0
var span := 0.0
var _black := 0.0
var _white := 0.0
var _floor := 0.0
var _level := 0.0
var _flat := 0.0
var _edge := 0.0
var _sag := 0.0
var _out := 0.0
var _swells := {}
var _pop_frame := 0.0
var _voice := 0.0
var _voice_low := 0.0
var _voice_top := 0.0
var _voice_high := 0.0
var _voice_in := 0.0
var _voice_out := 0.0
var _carrier := 0.0
var _carrier_ease := 0.0
var _sides := PackedFloat32Array()     # the carrier's column, then each beside it (dB down)
# what each column keeps from row to row ([method _lay]); nothing is written after it is made, so a worker reads it freely
var _if_g := PackedFloat32Array()
var _voice_w := PackedFloat32Array()
var _at_band := PackedFloat32Array()
var _speckle := PackedFloat32Array()


## The band of row [param of_row] ([constant SCHEMA]).
func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	columns = int(row["columns"])
	span = float(row["span"])
	_black = float(row["black"])
	_white = float(row["white"])
	_floor = float(row["floor"])
	_level = float(row["level"])
	_flat = float(row["filter"]["flat"])
	_edge = float(row["filter"]["edge"])
	_sag = float(row["filter"]["sag"])
	_out = float(row["filter"]["out"])
	_swells = row["swells"]
	_pop_frame = float(row["pop_frame"])
	_voice = float(row["voice"]["level"])
	_voice_low = float(row["voice"]["low"])
	_voice_top = float(row["voice"]["top"])
	_voice_high = float(row["voice"]["high"])
	_voice_in = float(row["voice"]["in"])
	_voice_out = float(row["voice"]["out"])
	_carrier = float(row["carrier"]["level"])
	_carrier_ease = float(row["carrier"]["ease"])
	_sides = PackedFloat32Array([0.0])
	_sides.append_array(PackedFloat32Array(row["carrier"]["sides"] as Array))
	_lay()


## What the receiver is open on as a row reads it, taken once from its stretches (`{t, t1, storm, seed, under, words}`, [method
## ReceiverPart.stretches]): each one's start and end, its record (what the receiver's sound reads), its storm and seed, and its
## voice's turns and words (`[from, to]` pairs, seconds into it).
class Stretches:
	var t := PackedFloat64Array()
	var t1 := PackedFloat64Array()
	var o: Array = []
	var storm := PackedStringArray()
	var seed := PackedInt32Array()
	var under: Array = []
	var words: Array = []

	static func of(open: Array) -> Stretches:
		var st := Stretches.new()
		for d: Dictionary in open:
			st.t.append(float(d["t"]))
			st.t1.append(float(d["t1"]))
			st.o.append(d)
			st.storm.append(String(d.get("storm", "")))
			st.seed.append(int(d.get("seed", 0)))
			st.under.append(RadioBand._spans(d.get("under", [])))
			st.words.append(RadioBand._spans(d.get("words", [])))
		return st

	## The first stretch open at [param at] (-1 for none).
	func at(when: float) -> int:
		for k in t.size():
			if t[k] <= when and when < t1[k]:
				return k
		return -1


## The receiver's output over the [param secs] seconds up to [param t] at [constant SignalScope.RATE]: its own static, and the
## heard voice where one comes in on it, eased in and out with its words.
func output(t: float, open: Array, features: AudioFeatures, powered: bool, share: float,
		secs: float) -> PackedFloat32Array:
	var n := int(secs * float(SignalScope.RATE))
	var s := ReceiverSound.receiver_wave(open, t, n, SignalScope.RATE, share, powered)
	if not powered or features == null:
		return s
	var g := [heard_at(t - secs, open), heard_at(t - secs * 0.5, open),
		heard_at(t, open)]
	if float(g[0]) + float(g[1]) + float(g[2]) <= 0.0:
		return s
	var wave := features.wave()
	if wave.size() < n:
		return s
	var off := wave.size() - n
	for i in n:
		var u := float(i) / float(n - 1) * 2.0
		var k := mini(int(u), 1)
		s[i] += wave[off + i] * lerpf(float(g[k]), float(g[k + 1]), u - float(k))
	return s


## What a scope draws of it at show time [param t] ([method SignalScope.tick]): the output for as long as it is asked ([method
## output]).
func source(t: float, open: Array, features: AudioFeatures, powered: bool, share: float) -> Callable:
	return func(secs: float) -> PackedFloat32Array: return output(t, open, features, powered, share, secs)


## One row at show time [param t]: each column's level on the screen's scale (0-1), its frequency
## [method freq_of]. [param open]: the receiver's stretches (`{t, t1, storm, seed, under, words}`); [param bands]: the heard
## audio's (empty for none); dark where not [param powered].
func row_at(t: float, open: Array, bands: PackedFloat32Array, powered: bool, every := 1.0 / 24.0) -> PackedFloat32Array:
	return rows_at(t, bands, Stretches.of(open), powered, every)


## [method row_at] on the stretches as a row reads them ([Stretches]), as a waterfall asks for one ([method Waterfall.tick]): the
## moment, the bands heard then (null for none), each row lasting [param every] seconds.
func rows_at(t: float, heard_then: Variant, open: Stretches, powered: bool, every: float) -> PackedFloat32Array:
	var bands: PackedFloat32Array = heard_then if heard_then is PackedFloat32Array else PackedFloat32Array()
	var out := PackedFloat32Array()
	out.resize(columns)
	if not powered:
		return out
	var k := open.at(t)
	var u := t - (open.t[k] if k >= 0 else 0.0)
	var lv := ReceiverSound.receiver_level(open.o[k], u) if k >= 0 else 0.0
	var storm := open.storm[k] if k >= 0 else ""
	var hiss := ReceiverSound.HISS_OPEN * lv * 0.6 + ReceiverSound.HISS if k >= 0 else ReceiverSound.HISS
	var p_rx := hiss * hiss
	if _swells.has(storm):
		p_rx += pow(float(_swells[storm]) * lv, 2.0)
	elif k >= 0:
		var pop := _pop(open.seed[k], u, every, lv)
		p_rx += pop * pop * ReceiverSound.POP_LEN / (2.0 * _pop_frame)
	var rx_db := log(maxf(p_rx, 1e-20)) * E_DB + _level
	var none := PackedFloat64Array()
	var gate := _gate(open.words[k] if k >= 0 else none, u) if not bands.is_empty() else 0.0
	var key := _key(open.under[k] if k >= 0 else none, u)
	var row := int(round(t / every))
	var ifg := _if_g
	var heard := _voice_w
	var at_band := _at_band
	var spk := _speckle
	var whole := bands.size() == AudioFeatures.BAND_COUNT
	var mid := columns / 2
	for c in columns:
		# one mix a cell: the floor's speckle, the band's, and the voice's give from its parts
		var h := (row * 73856093) ^ (c * 19349663)
		h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
		h = h ^ (h >> 16)
		var p := exp((_floor + spk[h & SPECKLE_MASK]) * DB_E) + exp((rx_db + ifg[c] + spk[(h >> 12) & SPECKLE_MASK]) * DB_E)
		var w := heard[c] * gate
		if w > 0.0:
			var b := 0.0
			if whole:
				var x := at_band[c]
				var i := int(x)
				b = lerpf(bands[i], bands[mini(i + 1, AudioFeatures.BAND_COUNT - 1)], x - float(i))
			else:
				b = band_at(bands, absf(freq_of(c)))
			p += exp((b * AudioFeatures.DB_FLOOR - AudioFeatures.DB_FLOOR + _voice) * DB_E) * w \
				* (0.75 + 0.5 * float((h >> 24) & 255) / 255.0)
		var off := absi(c - mid)
		if key > 0.0 and off < _sides.size():
			p += exp((_carrier + _sides[off]) * DB_E) * key
		out[c] = clampf((log(p) * E_DB - _black) / (_white - _black), 0.0, 1.0)
	return out


## What a waterfall asks for its rows ([method Waterfall.tick]): [method rows_at] on [param open]. It holds this band, which a
## method's own Callable does not: a worker may be making a row as the show it is for goes.
func rows(open: Stretches, powered: bool, every: float) -> Callable:
	return func(t: float, heard_then: Variant) -> PackedFloat32Array: return self.rows_at(t, heard_then, open, powered, every)


## How much of the heard audio is the receiver's voice at show time [param t]: 1 round each of its words
## (the row's `in` before, `out` after), eased, nothing between them or with no voice on it.
func heard_at(t: float, open: Array) -> float:
	return heard_on(Stretches.of(open), t)


func heard_on(open: Stretches, t: float) -> float:
	var k := open.at(t)
	return _gate(open.words[k], t - open.t[k]) if k >= 0 else 0.0


## Column [param c]'s frequency, off the carrier (Hz): the middle column 0, the edges half of its `span` either side.
func freq_of(c: int) -> float:
	return (float(c) - float(columns / 2)) * span / float(columns - 1)


## The receiver's filter at [param f] Hz off the carrier (dB): flat, sagging a little toward its edge, rolled off past it.
func if_gain(f: float) -> float:
	var a := absf(f)
	if a <= _flat:
		return _sag * pow(a / _flat, 4.0)
	var w := clampf((a - _flat) / (_edge - _flat), 0.0, 1.0)
	return lerpf(_sag, _out, 0.5 - 0.5 * cos(PI * w))


## The loudest pop the receiver's sound ([ReceiverSound]) plays in the [param span] seconds from [param u] into stretch [param o]
## at its level [param lv] (full scale; 0 for none) - its own slots and draws, so what is seen is what is heard.
static func pop_in(o: Dictionary, u: float, span: float, lv: float) -> float:
	return _pop(int(o.get("seed", 0)), u, span, lv)


static func _pop(seed: int, u: float, span: float, lv: float) -> float:
	var p := ReceiverSound.POP_RATE * ReceiverSound.POP_SLOT * lv
	var most := 0.0
	for slot in range(int(floor(u / ReceiverSound.POP_SLOT)), int(floor((u + span) / ReceiverSound.POP_SLOT))):
		if ReceiverSound.unit(seed, slot) < p:
			most = maxf(most, ReceiverSound.POP * lerpf(0.3, 1.0, ReceiverSound.unit(seed + 7, slot)))
	return most


func _gate(words: PackedFloat64Array, u: float) -> float:
	var g := 0.0
	for j in range(0, words.size(), 2):
		var a := words[j] - _voice_in
		var b := words[j + 1] + _voice_out
		if u > a - _voice_in and u < b + _voice_out:
			g = maxf(g, clampf((u - a) / _voice_in + 1.0, 0.0, 1.0) * clampf((b - u) / _voice_out + 1.0, 0.0, 1.0))
	return smoothstep(0.0, 1.0, g)


func _key(under: PackedFloat64Array, u: float) -> float:
	var k := 0.0
	for j in range(0, under.size(), 2):
		var a := under[j]
		var b := under[j + 1]
		k = maxf(k, clampf((u - a) / _carrier_ease, 0.0, 1.0) * clampf((b - u) / _carrier_ease, 0.0, 1.0))
	return smoothstep(0.0, 1.0, k)


## Spans `[[from, to], ...]` as one packed list, each pair in turn.
static func _spans(spans: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for s: Variant in spans:
		out.append(float((s as Array)[0]))
		out.append(float((s as Array)[1]))
	return out


## [param bands] ([constant AudioFeatures.BAND_COUNT] log-spaced, [constant AudioFeatures.FREQ_MIN] to [constant
## AudioFeatures.FREQ_MAX]) read at [param hz], between the two bands round it.
static func band_at(bands: PackedFloat32Array, hz: float) -> float:
	var n := bands.size()
	if n == 0:
		return 0.0
	var x := float(n) * log(hz / AudioFeatures.FREQ_MIN) / log(AudioFeatures.FREQ_MAX / AudioFeatures.FREQ_MIN) - 0.5
	var i := clampi(int(floor(x)), 0, n - 1)
	var j := mini(i + 1, n - 1)
	return lerpf(bands[i], bands[j], clampf(x - float(i), 0.0, 1.0))


## What each column keeps from row to row, made once: the receiver's filter there (dB), how much of a voice's bands it
## shows, where it reads them (a band's index and its share of the next); and a noise's power in a cell as an FFT reads it, in dB
## about its mean (an exponential draw), for a cell's number of [constant SPECKLE].
func _lay() -> void:
	var n := float(AudioFeatures.BAND_COUNT)
	for c in columns:
		var a := absf(freq_of(c))
		_if_g.append(if_gain(a))
		_voice_w.append(smoothstep(_voice_low, _voice_low * 2.0, a) * (1.0 - smoothstep(_voice_top, _voice_high, a)))
		var x := n * log(maxf(a, 1.0) / AudioFeatures.FREQ_MIN) / log(AudioFeatures.FREQ_MAX / AudioFeatures.FREQ_MIN) - 0.5
		_at_band.append(clampf(x, 0.0, n - 1.0))
	for k in SPECKLE:
		_speckle.append(log(-log((float(k) + 0.5) / float(SPECKLE))) * E_DB)
