extends RefCounted
class_name SynthPlace

## SynthPlace - the one synthesizer playing a place: what a [Soundscape] hears, sample by sample from noise and a few sines, every
## part of its `sound` a recipe of the set `data/sounds/environment.json` ([Synth], next/formats_as_data.md step 7). A recipe's
## `play` is a row of [constant Synth.PLAYS] whose `when` is `place`; its numbers are the recipe's, its row (`by`, `each`) laid
## over the rest. The true algorithms are this script's primitives: a [SynthPlace.Band] (filtered noise following a control,
## struck or steady), a [SynthPlace.Eddy] of the wind's body, a bubble (a sine rising as it dies), a [SynthPlace.Call] (a
## creature's), the space round them, the dial and the limiter.
##
## Every part draws from one generator in the order the set says (`made`, then `heard` each block), so a seed is a place. Its
## state is its own, so a worker rendering ahead holds it: the Soundscape is let go without waiting ([method Workers.release]),
## the block it was making finishing into a box nobody reads. What it renders is [method render_ahead], in whole blocks of
## [constant Soundscape.CR].
##
## Test: tests/table/soundscape_check.gd, tests/table/soundscape_pulse_unit.gd, tests/table/creatures_check.gd.

## The sound set a place is made from.
const SET := "environment"


## [param n] samples on from where the last stopped (whole blocks of [constant Soundscape.CR], at least [param n]): `[left,
## right]`.
func render_ahead(n: int) -> Array:
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	for i in ceili(float(n) / float(Soundscape.CR)):
		_block()
		l.append_array(_bl)
		r.append_array(_br)
	return [l, r]



## One filtered noise: a source (white, or brown - white integrated), a state-variable filter (Simper's, stable under modulation),
## a level for each ear eased across the block, an envelope struck by events (a difference of two exponentials - an attack and a
## decay) and an optional pulse (a flap, a buzz).
class Band:
	var part := ""         # the part of the place it sounds for ([member _gains]: its volume)
	var src := 0           # 0 white, 1 brown
	var leak := Soundscape.BROWN      # brown's leak and its input (see BROWN)
	var leak_in := Soundscape.BROWN_IN
	var mode := 1          # 0 low-pass, 1 band-pass (unit peak), 2 high-pass, 3 band-pass (peak = q)
	var fc := 1000.0
	var tone := 1.0        # its part's tone: what its filter's center is moved by ([constant TONE])
	var q := 0.7
	var wide := false      # its own noise and filter for each ear
	var gl := 0.0          # each ear's level this block (eased from the last)
	var gr := 0.0
	var _gl0 := 0.0
	var _gr0 := 0.0
	var steady := 1.0      # the bed's share: a band that only rings when struck has 0
	var e1 := 0.0          # the struck envelope: e1 - e2
	var e2 := 0.0
	var k1 := 0.999        # its decay and its attack, per sample
	var k2 := 0.9
	var am_rate := 0.0     # a pulse over it (Hz; 0 none), how deep, and its phase
	var am_depth := 0.0
	var am_ph := 0.0
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # svf L (2), svf R (2), brown L, brown R

	func strike(amount: float, decay: float, attack: float, sr: float) -> void:
		k1 = exp(-1.0 / maxf(1.0, decay * sr))
		k2 = exp(-1.0 / maxf(1.0, attack * sr))
		# the peak of e1 - e2 struck at 1 is under 1: scaled so `amount` is the peak
		var tp := log(k2 / k1) / (log(k2) - log(k1)) if absf(log(k2) - log(k1)) > 1e-9 else 0.0
		var peak := maxf(0.05, pow(k1, tp) - pow(k2, tp))
		e1 += amount / peak
		e2 += amount / peak

	## Struck to a peak: as [method strike], with [param peak] the height the envelope really reaches. ([method strike]'s own
	## scale is the envelope one sample after the strike, floored at 0.05 - so its `amount` is a fraction of the peak, about a
	## fourteenth for a slap. This one is for a level worked out, not tuned.)
	func hit(peak: float, decay: float, attack: float, sr: float) -> void:
		k1 = exp(-1.0 / maxf(1.0, decay * sr))
		k2 = exp(-1.0 / maxf(1.0, attack * sr))
		var l1 := log(k1)
		var l2 := log(k2)
		var top := 1.0
		if l1 - l2 > 1e-9:
			var tp := log(l2 / l1) / (l1 - l2)
			top = maxf(0.05, pow(k1, tp) - pow(k2, tp))
		e1 += peak / top
		e2 += peak / top


## One eddy of the wind's body: pink noise, a 24 dB low-pass (two state-variable stages), its own slow drift of cutoff and level
## and its own place.
class Eddy:
	var part := ""         # the part of the place it sounds for ([member _gains]: its volume)
	var share := 1.0       # its cutoff, beside the wind's (EDDIES)
	var tau := 2.0         # how slowly it drifts (EDDY_DRIFT)
	var drift := 0.0       # its course, smoothed noise of unit size
	var place := 0.0       # where it wanders, -1 to 1
	var fc := 600.0
	var tone := 1.0        # the wind's tone ([constant TONE])
	var gl := 0.0
	var gr := 0.0
	var gl0 := 0.0
	var gr0 := 0.0
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # two svf stages, three pink poles


## One call sounding ([method _run_call]): its source - a tone (a sine with a little of its octave: chirps, trills, squeaks), a
## voice (a sawtooth with its edges smoothed so a high one does not alias: coos, croaks) or breath (noise: huffs, purrs, snores) -
## through two formants, its pitch and its level each a closed form of the call's own time (its recipe's `shape`), and its ears.
## Its own dice ([member rng]), so a call sounds the same whatever else is sounding.
class Call:
	var kind := ""
	var pitch := ""          # its shapes, by name ([method SynthPlace._pitch_at] and the rest): "" the plain one
	var level := ""
	var rattle := ""
	var formant := ""
	var start := 0           # the sample it starts on, counted from the soundscape's first
	var dur := 0.0
	var parts := PackedFloat32Array()   # a purr's breaths; a snore's breath in, out and rest, again
	var f0 := 440.0          # its pitch at the start (Hz), and how far it slides over the call
	var glide := 1.0
	var fm := 0.0            # a trill's warble (Hz), and how deep
	var fm_depth := 0.0
	var am := 0.0            # a purr's or a snore's rattle (Hz)
	var tone := 1.0          # how much of it is the tone or the voice, and how much breath
	var air := 0.0
	var voiced := false      # a sawtooth, else a sine
	var tonal := false       # its first formant follows its pitch: a whistle
	var jitter := 0.0        # a croak's roughness: each period its own length and level
	var f1 := 500.0
	var q1 := 2.0
	var f2 := 1500.0
	var q2 := 3.0
	var g2 := 0.0
	var amp := 0.3
	var attack := 0.01
	var release := 0.05
	var dull := 0.5          # a one-pole low-pass for distance, per sample
	var gl := 0.5
	var gr := 0.5
	var ph := 0.0            # the source's phase, 0-1
	var am_ph := 0.0
	var per_amp := 1.0       # this period's level and length beside the pitch (a croak's jitter)
	var per_len := 1.0
	var rng := 1
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])   # two svf (two each), the low-pass


var _sr := 22050.0
var _t0 := 0.0
var _n := 0                       # samples rendered, whole blocks
var _rng := 0x9e3779b9
var _sound := {}
var _wind := {}
var _set := {}                    # the sound set ([constant SET])
var _state := {}                  # each part's recipe (its row laid over it) and its own state, by part
var _bands: Array[Band] = []
var _eddies: Array[Eddy] = []
var _bubbled := false             # a part that sounds by bubbles alone (crickets)
var _bl := PackedFloat32Array()   # this block
var _br := PackedFloat32Array()
var _gain := 0.0                  # the dial: level, how hard the moving parts hit, brightness
var _gain0 := 0.0
var _contrast := 1.0
var _snap := 1.0
var _bright := 1.0
var _lp := Vector2.ZERO
var _limit := 1.0
var _wet := 0.3                   # how much of the place is its space (SPACE_WET)
var _lines: Array[PackedFloat32Array] = []
var _line_at := PackedInt32Array()
var _line_g := PackedFloat32Array()
var _line_lp := PackedFloat32Array()
var _line_a := 0.5
var _floor := 0.3                 # how far a place may ebb below its typical loudness (see _ebb)
var _speed := 0.0                 # the wind heard, 0 still to ~1.3 a strong gust (eased per block)
var _gust := 0.0                  # how much of it is gust, 0-1
var _turb := 0.0                  # the air's slow raggedness, about -1 to 1
var _drift := 0.0                 # its two smoothed noises (see _air)
var _shimmer := 0.0
var _held := -1.0                 # the wind heard (m/s): quick to rise, slow to let go
var _log1 := INF                  # its two smoothing stages, in the log of the speed
var _log2 := INF
var _breath := Vector3.ZERO       # the phases of the sound's own slow swells
var _lag := 0.0                   # the leaves' wind: a moment behind the air's
var _side := 0.0                  # where the air comes from now: -1 the reader's left, 1 their right
# the sine voices (bubbles, chirps): phase step, its glide, envelope, ears
const VOICES := 32
var _vw := PackedFloat64Array()
var _vg := PackedFloat64Array()
var _ve1 := PackedFloat64Array()
var _ve2 := PackedFloat64Array()
var _vk1 := PackedFloat64Array()
var _vk2 := PackedFloat64Array()
var _vph := PackedFloat64Array()
var _vl := PackedFloat64Array()
var _vr := PackedFloat64Array()
var _ride := {}                   # the table's ride (Rides.plan), heard when the sound names it
var _seed := 0                    # the place's seed, as made: the creatures' plan is drawn from it
var _cr: Array = []               # the creatures heard: [{c, ci, bodies, next_k, queue}]
# each part's volume, linear (its `volume`, dB): what its bands, eddies, bubbles and calls are scaled by
var _gains := {}
# each part's tone, as a ratio (its `tone`): what its bands', eddies' and bubbles' frequencies are moved by
var _tones := {}
var _making := ""                 # the part whose bands and bubbles are being made now
var _calls: Array[Call] = []      # their calls sounding now
var _crng := 1                    # the creatures' own dice: a creature added changes nothing else in a place
static var _noise := PackedFloat32Array()
static var _noise_lock := Mutex.new()


## The synthesizer for [param sound] ([method Soundscape.sanitize]d) with the wind [param wind] and the ride [param ride], at
## [param sample_rate], its first sample at show time [param t0], drawn from [param seed] ([method Soundscape._init]).
func _init(sound: Dictionary, wind: Dictionary, seed: int, sample_rate: int, t0 := 0.0, ride := {}) -> void:
	_sr = float(maxi(8000, sample_rate))
	_t0 = t0
	_sound = sound
	_wind = wind
	_ride = ride
	_set = Synth.SETS.get(SET, {})
	_rng = (hash([seed, "sound"]) & 0x7FFFFFFF) | 1
	_seed = seed
	_crng = (hash([seed, "creatures"]) & 0x7FFFFFFF) | 1
	_breath = Vector3(_rand() * TAU, _rand() * TAU, _rand() * TAU)
	_bl.resize(Soundscape.CR)
	_br.resize(Soundscape.CR)
	# one by one: a packed array put in an Array literal is a copy, and resizing it there resizes nothing
	_vw.resize(VOICES)
	_vg.resize(VOICES)
	_ve1.resize(VOICES)
	_ve2.resize(VOICES)
	_vk1.resize(VOICES)
	_vk2.resize(VOICES)
	_vph.resize(VOICES)
	_vl.resize(VOICES)
	_vr.resize(VOICES)
	_table()
	_space()
	_setup()
	set_level(0.5)


## Whether there is anything to hear.
func active() -> bool:
	return not _bands.is_empty() or _bubbled or not _cr.is_empty()


## Part [param part]'s state ({} while it is not heard): its recipe `r`, its bands and what it keeps.
func state(part: String) -> Dictionary:
	return _state.get(part, {})


## THE DIAL, 0-1: the level, how hard what moves strikes, and how bright it is - distance, in one.
func set_level(d: float) -> void:
	d = clampf(d, 0.0, 1.0)
	_gain = 0.0 if d <= 0.0 else db_to_linear(Soundscape.level_db(d)) * smoothstep(0.0, Soundscape.FADE_IN, d)
	_contrast = lerpf(0.55, 1.5, d)
	_snap = lerpf(0.4, 1.25, d)
	# the floor sinks as the dial rises - more contrast, never silence: -6 dB low, -11 dB at the top
	_floor = db_to_linear(lerpf(Soundscape.FLOOR_DB.x, Soundscape.FLOOR_DB.y, d))
	_wet = lerpf(Soundscape.SPACE_WET.x, Soundscape.SPACE_WET.y, d)
	var fc := lerpf(2400.0, 12000.0, d)
	_bright = 1.0 - exp(-TAU * minf(fc, _sr * 0.45) / _sr)
	if _n == 0:
		_gain0 = _gain


static func _table() -> PackedFloat32Array:
	_noise_lock.lock()
	if _noise.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 0x5ca9e
		var t := PackedFloat32Array()
		t.resize(Soundscape._NM + 1)
		for i in t.size():
			t[i] = r.randf_range(-1.0, 1.0) * 1.7320508     # unit variance
		_noise = t
	_noise_lock.unlock()
	return _noise


func _rand() -> float:
	var x := _rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	_rng = x
	return float(x) / 4294967296.0


func _range(a: float, b: float) -> float:
	return a + (b - a) * _rand()


## Log-normal around 1: how hard a drop, a crackle or a slap is.
func _hard(spread: float) -> float:
	var u := maxf(1e-6, _rand())
	return exp(spread * sqrt(-2.0 * log(u)) * cos(TAU * _rand()) - 0.5 * spread * spread)


func _band(src: int, mode: int, fc: float, q: float, wide: bool) -> Band:
	var b := Band.new()
	b.src = src
	b.mode = mode
	b.fc = fc
	b.q = q
	b.wide = wide
	b.part = _making
	b.tone = float(_tones.get(_making, 1.0))
	_bands.append(b)
	return b


## Constant-power ears for a sound at [param from] degrees (90 the reader's right), never hard to one side.
static func _ears(from: float, width := 0.8) -> Vector2:
	return _pan(sin(deg_to_rad(from)) * width)


## The ears for a balance [param p], -1 the left to 1 the right: the far ear never more than [constant MOST_APART] dB under the
## near one, and the power the same wherever it is. A sound to one side is heard in both ears, quieter in the far one - the head
## shadows it by some 6-10 dB, not wholly. The voice's own Lean holds the same line (never past 70/30, [VoiceFX]).
static func _pan(p: float) -> Vector2:
	p = clampf(p, -1.0, 1.0)
	var far := db_to_linear(-Soundscape.MOST_APART * absf(p))
	var near := sqrt(2.0 / (1.0 + far * far))
	far *= near
	return Vector2(far, near) if p >= 0.0 else Vector2(near, far)


## A band made by spec [param spec]: `[source (0 white, 1 brown), mode (0 low-pass, 1 band, 2 high-pass, 3 band of peak q), hz,
## q, wide]`.
func _band_of(spec: Array) -> Band:
	return _band(int(spec[0]), int(spec[1]), float(spec[2]), float(spec[3]), bool(spec[4]))


## A pair of numbers written `[a, b]` as the engine keeps it (single precision, as a constant `Vector2` is).
static func _pair(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## A number drawn between the two written as [param v] (`[lo, hi]`).
func _drawn(v: Variant) -> float:
	return _range(float(v[0]), float(v[1]))


## Part [param part]'s recipe, its row (`by` the part's field, read from the plan `of` names, else its own) laid over it; {} for
## none, said.
func _recipe(part: String) -> Dictionary:
	var r: Dictionary = Synth.sound(SET, part)
	if r.is_empty() or not r.has("by"):
		return r
	var of := String(r.get("of", ""))
	var src: Dictionary = _sound[part] if of == "" else _plan(of)
	var pick := String(src.get(String(r["by"]), ""))
	var rows: Dictionary = r["each"]
	if not rows.has(pick):
		push_error("SynthPlace: the recipe '%s' has no row '%s' (%s)" % [part, pick, ", ".join(PackedStringArray(rows.keys()))])
		return {}
	var out := r.duplicate()
	out.merge(rows[pick], true)
	return out


## The plan named [param name]: the table's wind or its ride.
func _plan(name: String) -> Dictionary:
	match name:
		"wind":
			return _wind
		"ride":
			return _ride
	push_error("SynthPlace: no plan '%s' (wind, ride)" % name)
	return {}


func _setup() -> void:
	for part in Soundscape.LAYERS:
		if _sound.get(part) is Dictionary:
			_gains[part] = db_to_linear(float((_sound[part] as Dictionary).get("volume", 0.0)))
			_tones[part] = Soundscape.tone_ratio(float((_sound[part] as Dictionary).get("tone", 0.0)))
	for part in _set.get("made", []):
		var v: Variant = _sound.get(part)
		if not (v is Dictionary or v is Array):
			continue
		var needs := String((_set["sounds"][part] as Dictionary).get("needs", ""))
		if needs != "" and _plan(needs).is_empty():
			continue
		var r := _recipe(part)
		if r.is_empty():
			continue
		_making = part
		var st := {"r": r}
		match String(r["play"]):
			"rush":
				_make_rush(st, r, v)
			"breakers", "slaps":
				_make_water(st, r, v)
			"patter", "plinks":
				_make_rain(st, r, v)
			"fire":
				_make_fire(st, r, v)
			"babble":
				_make_stream(st, r, v)
			"ride":
				_make_ride(st, r, v)
			"chirps", "chorus":
				_make_insects(st, r, v)
			"calls":
				_make_creatures(r, v)
			_:
				push_error("SynthPlace: the part '%s' is played by '%s', which plays no place" % [part, String(r["play"])])
				continue
		_state[part] = st


# --- a block ------------------------------------------------------------------------------------------


func _block() -> void:
	var t := _t0 + float(_n) / _sr
	var dt := float(Soundscape.CR) / _sr
	_bl.fill(0.0)
	_br.fill(0.0)
	for b in _bands:
		b._gl0 = b.gl
		b._gr0 = b.gr
	_air(t, dt)
	for part in _set.get("heard", []):
		var st: Dictionary = _state.get(part, {})
		if st.is_empty():
			continue
		_making = part
		var r: Dictionary = st["r"]
		match String(r["play"]):
			"rush":
				_rush(st, r, dt)
			"breakers":
				_breakers(st, r, t, dt)
			"slaps":
				_slaps(st, r, t, dt)
			"patter", "plinks":
				_rain(st, r, t, dt)
			"fire":
				_fire(st, r, t, dt)
			"babble":
				_stream(st, r, dt)
			"chirps":
				_chirps(st, r, t)
			"chorus":
				_chorus(st, r, t)
			"ride":
				_ride_block(st, r, t, dt)
			"calls":
				_creatures_block(t, dt)
	for b in _bands:
		_run(b)
	for e in _eddies:
		_run_eddy(e)
	_run_voices()
	_run_space()
	# the dial: level eased across the block, then the brightness of distance
	# the dial's level, and the fade in at the start (a smoothstep, eased across the block)
	var fn := Soundscape.FADE * _sr
	var f0 := smoothstep(0.0, fn, float(_n))
	var f1 := smoothstep(0.0, fn, float(_n + Soundscape.CR))
	var g0 := _gain0 * f0
	var dg := (_gain * f1 - _gain0 * f0) / float(Soundscape.CR)
	var a := _bright
	var lp := _lp
	var peak := 0.0
	for i in Soundscape.CR:
		var g := g0 + dg * float(i)
		lp.x += a * (_bl[i] * g - lp.x)
		lp.y += a * (_br[i] * g - lp.y)
		_bl[i] = lp.x
		_br[i] = lp.y
		peak = maxf(peak, maxf(absf(lp.x), absf(lp.y)))
	_lp = lp
	# THE LIMITER: closes on a block that would pass the ceiling (eased in across it), opens slowly
	var lim0 := _limit
	var lim := minf(lim0 + (1.0 - lim0) * (1.0 - exp(-dt / Soundscape.LIMIT_RELEASE)), Soundscape.CEILING / maxf(peak, 1e-9))
	if lim < 1.0 or lim0 < 1.0:
		var dl := (lim - lim0) / float(Soundscape.CR)
		for i in Soundscape.CR:
			var l := minf(lim0 + dl * float(i), Soundscape.CEILING / maxf(1e-9, maxf(absf(_bl[i]), absf(_br[i]))))
			_bl[i] *= l
			_br[i] *= l
	_limit = lim
	_gain0 = _gain
	_n += Soundscape.CR
	# On a worker, a breath now and then: GDScript calls in a tight worker loop can starve the main thread (TablePart._breathe).
	if (_n / Soundscape.CR) % 16 == 0 and OS.get_thread_caller_id() != OS.get_main_thread_id():
		OS.delay_usec(0)


## The wind heard at [param t]: the table's plan, with the quick turbulence real air has over it (the plan's breeze and gusts are
## seconds long; a gust is ragged within).
func _air(t: float, dt: float) -> void:
	if _wind.is_empty():
		return
	var s := Winds.speed_at(_wind, t + Soundscape.LEAD)
	var breeze := Winds.breeze_at(_wind, t + Soundscape.LEAD)
	# Real air is ragged - slowly: a drift over a second or two and a little shimmer, each a smoothed noise scaled back to unit
	# size (a faster, deeper noise moves the level and the rush's pitch and churns in a gust).
	var k1 := 1.0 - exp(-dt / 1.5)
	var k2 := 1.0 - exp(-dt / 0.35)
	_drift += (_rand() * 2.0 - 1.0 - _drift) * k1
	_shimmer += (_rand() * 2.0 - 1.0 - _shimmer) * k2
	var drift := clampf(_drift / sqrt(k1 / 6.0), -2.0, 2.0)
	var shimmer := clampf(_shimmer / sqrt(k2 / 6.0), -2.0, 2.0)
	_turb = drift * 0.5
	var target := log(maxf(0.01, s * (1.0 + 0.12 * drift + 0.04 * shimmer)))
	if _log2 == INF:
		_log1 = target
		_log2 = target
	var k := 1.0 - exp(-dt / (Soundscape.HOLD.x if target > _log2 else Soundscape.HOLD.y))
	_log1 += (target - _log1) * k
	var was := _log2
	_log2 += (_log1 - _log2) * k
	# the dial's contrast steepens the loudness a speed makes: the limit is on the loudness, at every setting
	_log2 = minf(_log2, was + Soundscape.RISE_MOST / maxf(1.0, _contrast) * dt)
	_held = exp(_log2)
	var breath := 1.0 + Soundscape.BREATH * (0.5 * sin(TAU * t / float(Soundscape.BREATHS[0]) + _breath.x)
		+ 0.3 * sin(TAU * t / float(Soundscape.BREATHS[1]) + _breath.y) + 0.2
			* sin(TAU * t / float(Soundscape.BREATHS[2]) + _breath.z))
	var w := maxf(0.0, _held / Winds.FULL * breath)
	_speed = w
	_gust = clampf((_held - breeze) / Winds.FULL, 0.0, 1.0)
	_lag += (w - _lag) * (1.0 - exp(-dt / 0.35))
	# Which way it blows now: the breeze's way and each gust's own, by how hard each blows - so a gust that veers moves the
	# balance with it. The air comes from the opposite way it goes.
	var v: Vector2 = (_wind["dir"] as Vector2) * breeze
	var span := Winds._blowing(_wind, t)
	var dirs: PackedVector2Array = _wind["dirs"]
	var peaks: PackedFloat32Array = _wind["peaks"]
	for i in range(span.x, span.y):
		v += dirs[i] * peaks[i] * Winds.swell(_wind, i, t)
	var side := -v.x / v.length() if v.length() > 1e-5 else 0.0
	_side += (side - _side) * (1.0 - exp(-dt / 0.3))


## A place ebbs and flows, never to nothing: [param rel] is how hard it is now beside how hard it usually is (1 its typical gust
## or wave), shaped by [param e] (the dial's contrast), with a floor [param f] under it - the two added as powers, so the floor is
## a soft knee and not a corner. (A loudness that is a power of the wind's speed alone falls silent between gusts, since a breeze
## is a quarter of a gust's speed.)
##
## Above its typical gust a place swells more gently than below it (a square root of the excess), so the strongest gust of a show
## stands out without leaping 20 dB over the rest.
static func _ebb(rel: float, e: float, f: float) -> float:
	var r := clampf(rel, 0.0, 3.0)
	if r > 1.0:
		r = 1.0 + sqrt(r - 1.0) * 0.45
	return sqrt(pow(r, 2.0 * e) + f * f)


# --- the wind ---------------------------------------------------------------------------------------


## The wind's body made: its rumble, its eddies (each at its own place), and what it blows through (its row's `over`).
func _make_rush(st: Dictionary, r: Dictionary, w: Dictionary) -> void:
	# This wind's typical gust, as the sound reckons speed: its breeze and an average gust over it
	var peaks: PackedFloat32Array = _wind["peaks"]
	var mean := 0.0
	for p in peaks:
		mean += p
	mean = mean / float(peaks.size()) * float(r["gust_mean"]) if not peaks.is_empty() else 0.0
	st.merge({"level": float(w["level"]), "at": w.get("from"),
		"ref": maxf(float(r["least_ref"]), (float(_wind["breeze"]) + mean) / Winds.FULL), "low": _band_of(r["low"])})
	var shares: Array = r["eddies"]
	for i in shares.size():
		var e := Eddy.new()
		e.part = _making
		e.share = float(shares[i])
		e.tone = float(_tones.get(_making, 1.0))
		e.tau = float(r["eddy_drift"][i])
		e.place = _rand() * 2.0 - 1.0
		_eddies.append(e)
	st["eddies"] = _eddies.slice(_eddies.size() - shares.size())
	match String(r["over"]):
		"leaves":
			st["leaves"] = _band_of(r["band"])
			st["fl"] = Vector2.ZERO
		"singing":
			var tones: Array = []
			for i in (r["places"] as Array).size():
				var b := _band_of(r["band"])
				tones.append([b, _drawn(r["hz"]), float(r["places"][i])])
			st["tones"] = tones
		"hollow":
			var f0 := _drawn(r["hz"])
			var modes: Array = []
			for m in r["modes"]:
				var f := f0 * float(m[0])
				modes.append([_band(0, 3, f, float(m[1]), false), f, float(m[2])])
			st["modes"] = modes
		"moan":
			var tones: Array = []
			for tn in r["tones"]:
				tones.append([_band_of(tn["band"]), tn])
			st["tones"] = tones
		"flaps":
			# struck, never steady, and two of each in turn: a flap's tail is still sounding when the next one lands
			var flaps: Array = []
			var snaps: Array = []
			for i in 2:
				flaps.append(_band_of(r["flap"]["band"]))
			for i in 2:
				snaps.append(_band_of(r["snap"]["band"]))
			for b in flaps + snaps:
				(b as Band).steady = 0.0
			st["flaps"] = flaps
			st["snaps"] = snaps
			st["flap_in"] = _drawn(r["first"])
			st["flap_k"] = 0
			st["flap_back"] = 0.0


## The wind heard, by what it blows through. Its loudness follows the wind beside the wind's own typical gust (`ref`, from its
## plan), so a light breeze ebbs and swells as much as a gale does; how strong the wind is sets the place's level only gently (its
## square root), and the agent's `level` is the volume. What sounds only in a gust (a moan, rigging singing, canvas flapping)
## waits for this wind's gusts, not for some absolute speed a breeze never reaches. The pitches follow the real speed.
func _rush(st: Dictionary, r: Dictionary, dt: float) -> void:
	# the agent's level, gently: 0.3 is quieter than the rest, not a tenth as loud
	var lvl := pow(float(st["level"]), float(r["loud"][0])) * float(r["loud"][1])
	var w := _speed
	var c := _contrast
	var ref := float(st["ref"])
	var rel := w / ref
	var top := float(r["fastest"])
	var size := sqrt(minf(ref, top))
	var low: Band = st["low"]
	# Where it is heard: at the opening it gets in by, or louder on the side it blows from
	var at: Variant = st.get("at")
	var lean := float(r["lean"])
	var ears := _ears(float(at), float(r["width"])) if at != null else _pan(lean * _side)
	var rg := lvl * float(r["rush"]) * size * _ebb(rel, float(r["rush_ebb"]) * c, _floor)
	# the wind's cutoff: brighter as it blows harder, darker through walls and in a passage
	var curve := _pair(r["curve"])
	rg *= float(r["thin"])
	var fw := curve.x + curve.y * minf(w, top)
	# A gust brightens as much as it swells: a low-pass on pink noise passes more as its cutoff rises, so the eddies give some of
	# that back, or a gust's brightening would come in as loudness on top of its own
	rg *= pow(fw / (curve.x + curve.y * minf(ref, top)), float(r["brighten"]))
	# The eddies: each drifting on its own course round the wind's cutoff and level, at its own place round where the wind is
	# heard
	var centre := (float(at) if at != null else 0.0)
	var eddies: Array = st["eddies"]
	var wander := float(r["eddy_wander"])
	var step := float(r["eddy_step"])
	var octaves := float(r["eddy_octaves"])
	var share := float(r["eddy_level"])
	var swing := float(r["eddy_swing"])
	var el: Array = r["eddy_lean"]
	for e in eddies:
		var ed: Eddy = e
		var k := 1.0 - exp(-dt / ed.tau)
		ed.drift += (_rand() * 2.0 - 1.0 - ed.drift) * k
		var m := clampf(ed.drift / sqrt(k / 6.0), -2.0, 2.0)
		ed.place = clampf(ed.place + (_rand() * 2.0 - 1.0) * sqrt(dt) * step, -1.0, 1.0)
		# slow and shallow: a quick, deep drift is itself a gust
		ed.fc = fw * ed.share * pow(2.0, octaves * m)
		var eg := rg * share / sqrt(float(eddies.size())) * (1.0 + swing * m)
		var pe := _pan(clampf(lean * _side + wander * ed.place, -1.0, 1.0)) if at == null \
			else _pan(clampf(sin(deg_to_rad(centre)) * float(el[0]) + float(el[1]) * ed.place, -1.0, 1.0))
		ed.gl = eg * pe.x
		ed.gr = eg * pe.y
	# The rumble: under the rush, and up only in a real gust
	low.fc = float(r["low_hz"][0]) + float(r["low_hz"][1]) * minf(w, top)
	var lg := lvl * float(r["rumble"]) * size * _ebb(rel, float(r["rumble_ebb"]) * c, _floor * float(r["rumble_floor"]))
	low.gl = lg * ears.x
	low.gr = lg * ears.y
	match String(r["over"]):
		"leaves":
			_leaves(st, r, lvl, size, ears)
		"singing":
			_singing(st, r, lvl, size, rel, ears)
		"moan":
			_moan(st, r, lvl, size, rel, ears)
		"flaps":
			_flaps(st, r, lvl, size, rel, ears, dt)
		"hollow":
			_hollow(st, r, lvl, size, rel, ears)


## Leaves (trees, grass): they clatter, each ear's own flutter, sparse in a breath and dense in a gust - a moment after the air.
func _leaves(st: Dictionary, r: Dictionary, lvl: float, size: float, ears: Vector2) -> void:
	var leaves: Band = st["leaves"]
	var fl: Vector2 = st["fl"]
	var k := float(r["flutter"])
	fl.x += (_rand() * _rand() * 2.2 - fl.x) * k
	fl.y += (_rand() * _rand() * 2.2 - fl.y) * k
	st["fl"] = fl
	var lw := minf(_lag, 1.4)
	var lrel := _lag / float(st["ref"])
	leaves.fc = float(r["hz"][0]) + float(r["hz"][1]) * lw
	var depth := clampf(0.8 - 0.35 * lrel, 0.2, 0.8)
	var base := lvl * float(r["leaves"]) * size * _ebb(lrel, float(r["leaves_ebb"]) * _contrast, _floor)
	# leaves are all round: they lean with the wind, but less
	var le := _pan(float(r["leaves_lean"]) * _side) if st.get("at") == null else ears
	leaves.gl = base * (1.0 - depth + depth * fl.x) * le.x
	leaves.gr = base * (1.0 - depth + depth * fl.y) * le.y


## Rigging: a few thin tones that sing and rise in the gusts.
func _singing(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2) -> void:
	var sweep: Array = r["sweep"]
	var top := float(r["fastest"])
	for tone in st["tones"]:
		var b: Band = tone[0]
		b.fc = float(tone[1]) * (float(sweep[0]) + float(sweep[1]) * minf(_speed, top)) * (1.0 + 0.01 * _turb)
		var tg := lvl * float(r["sings"]) * size * pow(smoothstep(float(r["gust"][0]), float(r["gust"][1]), rel),
			float(r["steep"]) * _contrast)
		var e := _pan(float(tone[2]) + 0.3 * _side) if st.get("at") == null else ears
		b.gl = tg * e.x
		b.gr = tg * e.y


## Eaves: a muffled rush that moans in a gust, and a whistle through a gap in a harder one - each a tone rising with the air.
func _moan(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2) -> void:
	var top := float(r["fastest"])
	for tone in st["tones"]:
		var b: Band = tone[0]
		var tn: Dictionary = tone[1]
		b.fc = float(tn["from"]) + float(tn["per"]) * minf(_speed, top)
		var g := lvl * float(tn["level"]) * size * pow(smoothstep(float(tn["gust"][0]), float(tn["gust"][1]), rel),
			float(tn["steep"]) * _contrast)
		b.gl = g * ears.x
		b.gr = g * ears.y


## Canvas: cloth flaps one flap at a time - each a thump of its own strength and pitch, the gaps between them uneven, now and then
## the cloth filling and holding (a lull), now and then coming straight back (a double). Quicker and harder as the wind rises.
func _flaps(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2, dt: float) -> void:
	var fr: Dictionary = r["flap"]
	var sr: Dictionary = r["snap"]
	var c := _contrast
	var fg := lvl * float(fr["level"]) * size \
		* pow(smoothstep(float(fr["gust"][0]), float(fr["gust"][1]), rel), float(fr["steep"]) * c)
	var sg := lvl * float(sr["level"]) * _snap * size * pow(smoothstep(float(sr["gust"][0]), float(sr["gust"][1]), rel),
		float(sr["steep"]) * c)
	var left := float(st["flap_in"]) - dt
	if left <= 0.0:
		var k := int(st["flap_k"])
		st["flap_k"] = k + 1
		var back := float(st["flap_back"])
		var hit := (back if back > 0.0 else _drawn(r["hit"][0]) * _drawn(r["hit"][1]))
		# as loud at its hardest as a pulse's own peaks would be (twice its level)
		if fg * hit > 1e-5:
			var flap: Band = (st["flaps"] as Array)[k % 2]
			flap.fc = _drawn(fr["pitch"])
			flap.gl = ears.x
			flap.gr = ears.y
			flap.hit(2.0 * fg * hit, _drawn(fr["decay"]), _drawn(fr["attack"]), _sr)
		if hit > float(sr["over"]) and sg * hit > 1e-5:
			var snap: Band = (st["snaps"] as Array)[k % 2]
			snap.fc = _drawn(sr["pitch"])
			snap.gl = ears.x
			snap.gr = ears.y
			snap.hit(2.0 * sg * hit, _drawn(sr["decay"]), float(sr["attack"]), _sr)
		var rate := (float(r["rate"][0]) + float(r["rate"][1]) * minf(_speed, float(r["fastest"]))) \
			* (1.0 + float(r["rag"]) * _turb)
		# the wait for the next: never at once, and as likely short as long (an exponential wait, as of things that happen by
		# chance) - its long ones are the cloth filling and holding
		left = (float(r["wait"][0]) + float(r["wait"][1]) * -log(maxf(_rand(), 1e-4))) / rate
		st["flap_back"] = 0.0
		if back <= 0.0 and _rand() < float(r["back_odds"]):
			left = _drawn(r["back_in"])                  # ...and straight back, softer
			st["flap_back"] = hit * _drawn(r["back"])
	st["flap_in"] = left


## A tunnel: the passage's own modes, a low howl that rises with the air and booms in a gust.
func _hollow(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2) -> void:
	var top := float(r["fastest"])
	for mode in st["modes"]:
		var b: Band = mode[0]
		b.fc = float(mode[1]) * (1.0 + float(r["rise"]) * minf(_speed, top) + 0.01 * _turb)
		var tg := lvl * float(mode[2]) * float(r["level"]) * size * pow(smoothstep(float(r["gust"][0]), float(r["gust"][1]), rel),
			float(r["steep"]) * _contrast)
		b.gl = tg * ears.x
		b.gr = tg * ears.y


# --- the water --------------------------------------------------------------------------------------


func _make_water(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	st.merge({"size": float(x["size"]), "from": float(x["from"]), "ears": _ears(float(x["from"])), "far": float(x["distance"]),
		"next": _drawn(r["first"]), "waves": [], "ph": Vector2(_rand() * TAU, _rand() * TAU), "plinks": []})
	var bands: Dictionary = r["bands"]
	if String(r["play"]) == "breakers":
		st["body"] = _band_of(bands["body"])
		st["roar"] = _band_of(bands["roar"])
		st["fizz"] = _band_of(bands["fizz"])
		return
	st["swell"] = _band_of(bands["swell"])
	st["wash"] = _band_of(bands["wash"])
	st["slaps"] = [_band_of(bands["slap"]), _band_of(bands["slap"])]
	# broad and unpulsed: the water running back off the hull, not a sound of its own
	st["sloshes"] = [_band_of(bands["slosh"]), _band_of(bands["slosh"])]
	for b in (st["slaps"] as Array) + (st["sloshes"] as Array):
		(b as Band).steady = 0.0
	var spray := _band_of(bands["spray"])
	spray.steady = 0.0
	st["spray"] = spray
	st["k"] = 0


## Waves breaking on a shore: each gathers, breaks, and washes away; the next often arrives before the last is gone.
func _breakers(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var size := float(st["size"])
	var e: Vector2 = st["ears"]
	var far := float(st["far"])
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), far)
	var dull := lerpf(float(r["dull"][0]), float(r["dull"][1]), far)
	var c := _contrast
	var waves: Array = st["waves"]
	if t >= float(st["next"]):
		var amp := _drawn(r["big"]) * (float(r["scale"][0]) + float(r["scale"][1]) * size)
		if _rand() < float(r["rare"]):
			amp = minf(float(r["rare_most"]), amp * float(r["rare_by"]))
		waves.append({"t0": t, "build": _drawn(r["build"]), "brk": _drawn(r["brk"]), "wash": _drawn(r["wash"])
			* (float(r["wash_size"][0]) + float(r["wash_size"][1]) * size), "amp": amp})
		st["next"] = t + lerpf(float(r["every"][0]), float(r["every"][1]), size) * _drawn(r["every_by"])
	var body := 0.0
	var bright := 0.0
	var fizz := 0.0
	var keep: Array = []
	for wv in waves:
		var d: Dictionary = wv
		var tau := t - float(d["t0"])
		var a := float(d["amp"])
		var build := float(d["build"])
		var brk := float(d["brk"])
		var wash := float(d["wash"])
		if tau < build:
			var u := tau / build
			body += a * 0.45 * u * u
			bright += a * 0.15 * u
		elif tau < build + brk:
			var v := (tau - build) / brk
			body += a * (0.45 + 0.55 * v)
			bright += a * (0.15 + 0.85 * v)
			fizz += a * 0.7 * v
		else:
			var x := tau - build - brk
			body += a * exp(-x / (wash * 0.3))
			bright += a * exp(-x / (wash * 0.22))
			fizz += a * 0.7 * exp(-x / wash)
			if x > wash * 4.0:
				continue
		keep.append(d)
	st["waves"] = keep
	# A breaker holds: the water heard follows the waves up at once and lets go slowly, so a wash falls back to half or so before
	# the next set rather than to the bed
	var held := float(st.get("held", body))
	held += (body - held) * (1.0 - exp(-dt / (float(r["hold"][0]) if body > held else float(r["hold"][1]))))
	st["held"] = held
	body = held
	var bed := float(r["bed"][0]) + float(r["bed"][1]) * size
	var ph: Vector2 = st["ph"]
	bed *= 1.0 + 0.2 * sin(0.21 * t + ph.x) + 0.12 * sin(0.53 * t + ph.y) + 0.1 * sin(0.083 * t + ph.x * 1.7)
	var bb: Band = st["body"]
	var rr: Band = st["roar"]
	var fz: Band = st["fizz"]
	bb.fc = (float(r["bright"][0]) + float(r["bright"][1]) * minf(bright, 1.2)) * dull
	# beside a typical breaker, and never below the floor between them
	var typical := float(r["typical"]) * (float(r["scale"][0]) + float(r["scale"][1]) * size)
	var floor := float(r["floor"])
	var bg := float(r["body_level"]) * near * typical * _ebb((body + bed) / typical, c, _floor * floor)
	bb.gl = bg * e.x
	bb.gr = bg * e.y
	var rg := float(r["roar_level"]) * near * typical * _ebb((body * float(r["roar_body"]) + bed) / typical, c, _floor * floor)
	rr.gl = rg * e.x
	rr.gr = rg * e.y
	fz.fc = float(r["fizz_hz"]) * dull
	var fg := float(r["fizz_level"]) * near * _snap * pow(minf(fizz, 1.2), c) * (0.7 + 0.6 * _rand())
	fz.gl = fg * (0.6 + 0.4 * e.x)
	fz.gr = fg * (0.6 + 0.4 * e.y)
	# the wash's bubbles, a few for every fizz
	var rate := float(r["bubbles"]) * fizz * near
	if _rand() < rate * dt:
		_bubble(_drawn(r["bubble_hz"]) * dull, _drawn(r["bubble_decay"]), _drawn(r["bubble_rise"]),
			float(r["bubble"]) * near * _hard(float(r["bubble_hard"])),
			_ears(float(st["from"]) + _range(-float(r["bubble_wander"]), float(r["bubble_wander"])), 0.8))


## Against a hull or a piling: the swell under it, and slaps as each wave meets it - each with the wash after it and a gurgle of
## bubbles, spray off a big one where the row has it.
func _slaps(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var size := float(st["size"])
	var e: Vector2 = st["ears"]
	var far := float(st["far"])
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), far)
	var dull := lerpf(float(r["dull"][0]), float(r["dull"][1]), far)
	var c := _contrast
	var rough := size * (float(r["rough"][0]) + float(r["rough"][1]) * _gust)
	var ph2: Vector2 = st["ph"]
	# the swell rises and falls on three periods that never line up, and drifts besides
	var sdrift := float(st.get("drift", 0.0))
	sdrift += (_rand() * 2.0 - 1.0 - sdrift) * (1.0 - exp(-dt / 4.0))
	st["drift"] = sdrift
	var swell := 0.6 + 0.2 * sin(TAU * t / 8.5 + ph2.x) + 0.12 * sin(TAU * t / 5.3 + ph2.y) + 0.08 \
		* sin(TAU * t / 13.7 + ph2.x * 2.3) \
		+ 0.1 * clampf(sdrift / sqrt((1.0 - exp(-dt / 4.0)) / 6.0), -2.0, 2.0) * 0.5
	var sw: Band = st["swell"]
	var wash: Band = st["wash"]
	sw.fc = float(r["swell_hz"])
	var sg := float(r["swell"]) * near * (0.4 + 0.6 * rough) * 0.6 * _ebb(swell / 0.6, c, _floor * 1.4)
	sw.gl = sg
	sw.gr = sg
	wash.fc = float(r["wash_hz"]) * dull
	var wg := float(r["wash"]) * near * (0.3 + 0.7 * rough) * 0.5 * _ebb(swell / 0.6, 1.5 * c, _floor * 1.4)
	wash.gl = wg * (0.7 + 0.3 * e.x)
	wash.gr = wg * (0.7 + 0.3 * e.y)
	if t >= float(st["next"]):
		var amp := _drawn(r["slap_amp"]) * (0.45 + 0.55 * rough)
		var k := int(st["k"])
		st["k"] = k + 1
		var slap: Band = (st["slaps"] as Array)[k % 2]
		var slosh: Band = (st["sloshes"] as Array)[k % 2]
		var side := _ears(float(st["from"]) + _range(-float(r["slap_wander"]), float(r["slap_wander"])), 0.9)
		slap.fc = _drawn(r["slap_hz"]) * float(r["slap_by"]) * dull
		slap.gl = side.x
		slap.gr = side.y
		slap.strike(amp * _snap * float(r["slap"]) * near, _drawn(r["slap_decay"]), float(r["slap_attack"]), _sr)
		# The wash after it, under it: the slap's real peak is about twice `amp * near` (see [method Band.strike]), and this comes
		# to about half of that once its wider band is counted
		slosh.fc = _drawn(r["slosh_hz"]) * dull
		slosh.gl = side.x
		slosh.gr = side.y
		slosh.hit(amp * float(r["slosh"]) * near, _drawn(r["slosh_decay"]), _drawn(r["slosh_attack"]), _sr)
		# ...and the gurgle: bubbles through the next second, each its own pitch
		var plinks: Array = st["plinks"]
		var count := int(r["gurgles"][0]) + int(_rand() * float(r["gurgles"][1]))
		for j in count:
			plinks.append([t + _drawn(r["gurgle_in"]), side])
		if bool(r["spray"]) and amp > 0.8 and size > 0.5:
			var spray: Band = st["spray"]
			spray.gl = 1.0
			spray.gr = 1.0
			spray.strike(float(r["spray_level"]) * near * amp, float(r["spray_decay"]), float(r["spray_attack"]), _sr)
		var gap := _drawn(r["gap"]) / (0.7 + 0.6 * size) / (1.0 + 0.5 * _gust)
		st["next"] = t + gap
	var due: Array = []
	for p in st["plinks"]:
		if t >= float(p[0]):
			_bubble(_drawn(r["plink_hz"]) * float(r["plink_by"]), _drawn(r["plink_decay"]), _drawn(r["plink_rise"]),
				float(r["plink"]) * near * _hard(0.5), p[1])
		else:
			due.append(p)
	st["plinks"] = due


# --- the rain ---------------------------------------------------------------------------------------


func _make_rain(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	st.merge({"strength": float(x["strength"]), "next": 0.0, "k": 0,
		"hiss": _band(0, 1, float(r["hiss"]), float(r["hiss_q"]), true), "drops": []})
	for i in int(r["drops"]):
		var b := _band(0, 1, float(r["hz"]), float(r["q"]), false)
		b.steady = 0.0
		(st["drops"] as Array).append(b)


## Rain: a hiss and drops struck at the rate it falls, each through a resonance tuned by what it falls on - or, on water, a small
## splash and, now and then, the plink of its bubble.
func _rain(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var on_water := String(r["play"]) == "plinks"
	var strength := float(st["strength"])
	var hiss: Band = st["hiss"]
	var hg := float(r["hiss_level"]) * pow(strength, float(r["hiss_curve"])) * (1.0 + float(r["hiss_gust"]) * _gust) \
		* float(r["muffled"])
	hiss.gl = hg
	hiss.gr = hg
	var rate := (float(r["rate"][0]) + float(r["rate"][1]) * pow(strength, float(r["rate_curve"]))) \
		* (1.0 + float(r["rate_gust"]) * _gust)
	var next := float(st["next"])
	if next <= 0.0:
		next = t
	var drops: Array = st["drops"]
	var struck := 0
	while next < t + dt and struck < drops.size():
		var k := int(st["k"])
		st["k"] = k + 1
		var b: Band = drops[k % drops.size()]
		var e := _ears(_range(0.0, 360.0), float(r["width"]))
		var hard := _hard(float(r["hard"])) * _snap
		if on_water:
			b.fc = _drawn(r["pitch"])
			b.gl = e.x
			b.gr = e.y
			b.strike(float(r["drop"]) * hard, float(r["ring"]), float(r["attack"]), _sr)
			if _rand() < float(r["bubble_odds"]):
				_bubble(_drawn(r["bubble_hz"]), _drawn(r["bubble_decay"]), _drawn(r["bubble_rise"]), float(r["bubble"]) * hard, e)
		else:
			b.fc = float(r["hz"]) * pow(2.0, _range(-1.0, 1.0) * float(r["spread"]))
			b.gl = e.x
			b.gr = e.y
			var amt := float(r["drop"]) * hard
			b.strike(amt, float(r["ring"]) * _drawn(r["ring_by"]), float(r["attack"]), _sr)
		struck += 1
		next += -log(maxf(1e-6, _rand())) / rate
	st["next"] = maxf(next, t + dt) if struck >= drops.size() else next


# --- the fire ---------------------------------------------------------------------------------------


func _make_fire(st: Dictionary, r: Dictionary, f: Dictionary) -> void:
	var bands: Dictionary = r["bands"]
	st.merge({"size": float(f["size"]), "from": float(f["from"]), "ears": _ears(float(f["from"]), float(r["width"])),
		"far": float(f["distance"]), "roar": _band_of(bands["roar"]), "hiss": _band_of(bands["hiss"]), "flame": 0.0, "flick": 0.0,
		"next": _drawn(r["first"]), "k": 0, "crackles": [], "follow": 0})
	for i in int(r["crackles"]):
		var b := _band_of(bands["crackle"])
		b.steady = 0.0
		(st["crackles"] as Array).append(b)


## A fire: a low roar, a flickering hiss, and crackles - in clusters, a pop now and then; a gust fans it.
func _fire(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var size := float(st["size"])
	var e: Vector2 = st["ears"]
	var far := float(st["far"])
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), far)
	var dull := lerpf(float(r["dull"][0]), float(r["dull"][1]), far)
	var fan := 1.0 + float(r["fan"]) * _gust
	var flame := float(st["flame"]) + (_rand() * 2.0 - 1.0 - float(st["flame"])) * float(r["flame"])
	var flick := float(st["flick"]) + (_rand() - float(st["flick"])) * float(r["flick"])
	st["flame"] = flame
	st["flick"] = flick
	var roar: Band = st["roar"]
	var rh: Array = r["roar_hz"]
	roar.fc = (float(rh[0]) + float(rh[1]) * size) * (1.0 + float(rh[2]) * _gust)
	var rg := float(r["roar"]) * near * size * fan * (float(r["roar_flame"][0]) + float(r["roar_flame"][1]) * flame)
	roar.gl = rg * e.x
	roar.gr = rg * e.y
	var hiss: Band = st["hiss"]
	hiss.fc = float(r["hiss_hz"]) * dull
	var hf: Array = r["hiss_flick"]
	var hg := float(r["hiss"]) * near * (float(r["hiss_size"][0]) + float(r["hiss_size"][1]) * size) \
		* (float(hf[0]) + float(hf[1]) * flick * flick) * fan
	hiss.gl = hg * (0.5 + 0.5 * e.x)
	hiss.gr = hg * (0.5 + 0.5 * e.y)
	var crackles: Array = st["crackles"]
	var struck := 0
	while t >= float(st["next"]) and struck < crackles.size():
		var k := int(st["k"])
		st["k"] = k + 1
		var b: Band = crackles[k % crackles.size()]
		var pop := _rand() < float(r["pop_odds"])
		b.fc = (_drawn(r["pop_hz"]) if pop else exp(_range(log(float(r["crack_hz"][0])), log(float(r["crack_hz"][1]))))) * dull
		b.q = float(r["pop_q"]) if pop else float(r["crack_q"])
		var side := _ears(float(st["from"]) + _range(-float(r["wander"]), float(r["wander"])), float(r["crackle_width"]))
		b.gl = side.x
		b.gr = side.y
		var amt := (float(r["pop"]) if pop else float(r["crack"])) * near * _snap * _hard(float(r["hard"]))
		b.strike(amt, _drawn(r["pop_ring"]) if pop else _drawn(r["crack_ring"]), float(r["attack"]), _sr)
		struck += 1
		# Crackles come in clusters: a split log often fires again a few tens of milliseconds later
		var follow := int(st["follow"])
		if follow > 0:
			st["follow"] = follow - 1
			st["next"] = t + _drawn(r["again"])
		else:
			if _rand() < float(r["cluster_odds"]):
				st["follow"] = 1 + int(_rand() * float(r["cluster"]))
			var rate := (float(r["rate"][0]) + float(r["rate"][1]) * size) * fan
			st["next"] = t + -log(maxf(1e-6, _rand())) / rate


# --- the stream -------------------------------------------------------------------------------------


func _make_stream(st: Dictionary, r: Dictionary, s: Dictionary) -> void:
	var bands: Dictionary = r["bands"]
	st.merge({"size": float(s["size"]), "from": float(s["from"]), "ears": _ears(float(s["from"]), float(r["width"])),
		"far": float(s["distance"]), "burble": _band_of(bands["burble"]), "low": _band_of(bands["low"]), "next": 0.0, "mod": 0.0})


## Running water: a burble wandering in pitch and level, a low wash, and the babble - bubbles, many a second, each its own size.
func _stream(st: Dictionary, r: Dictionary, dt: float) -> void:
	var size := float(st["size"])
	var e: Vector2 = st["ears"]
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"]))
	var mod := float(st["mod"]) + (_rand() * 2.0 - 1.0 - float(st["mod"])) * float(r["mod"])
	st["mod"] = mod
	var bb: Band = st["burble"]
	var bh: Array = r["burble_hz"]
	bb.fc = float(bh[0]) + float(bh[1]) * size + float(bh[2]) * mod
	var bg := float(r["burble"]) * near * (float(r["burble_size"][0]) + float(r["burble_size"][1]) * size) \
		* (float(r["burble_mod"][0]) + float(r["burble_mod"][1]) * mod)
	var be: Array = r["burble_ears"]
	bb.gl = bg * (float(be[0]) + float(be[1]) * e.x)
	bb.gr = bg * (float(be[0]) + float(be[1]) * e.y)
	var low: Band = st["low"]
	var lg := float(r["low"]) * near * size
	low.gl = lg * e.x
	low.gr = lg * e.y
	# The babble: bubbles, many a second, each its own size
	var rate := (float(r["rate"][0]) + float(r["rate"][1]) * size) * near
	var n := 0
	var p := rate * dt
	var most := int(r["most"])
	while _rand() < p and n < most:
		n += 1
		p *= float(r["fewer"])
		var f := exp(_range(log(float(r["hz"][0])), log(float(r["hz"][1])))) \
			* (float(r["hz_size"][0]) - float(r["hz_size"][1]) * size)
		_bubble(f, _drawn(r["decay"]), _drawn(r["rise"]), float(r["bubble"]) * near * _hard(float(r["hard"])),
			_ears(float(st["from"]) + _range(-float(r["wander"]), float(r["wander"])), float(r["bubble_width"])))


# --- the ride ---------------------------------------------------------------------------------------


func _make_ride(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	st.merge({"level": float(x["level"]), "row": Rides.ON[String(_ride["on"])],
		"rumble": _band(1, 0, float(r["rumble"]), 0.7, false), "k": 0, "rattle": []})
	for k in ["knock", "knock_ring", "clack", "bump", "bump_ring"]:
		st[k] = _pair(r[k])
	if float(r["roll"]) > 0.0:
		st["roll"] = _band(0, 1, float(r["roll"]), 0.6, true)
	# struck, in turn, so a tail still rings when the next knock lands
	for part in ["thumps", "ticks"]:
		var bs: Array = []
		for i in 3:
			var b := _band(0, 1, float(r["thump"] if part == "thumps" else maxf(float(r["tick"]), 1000.0)),
				1.3 if part == "thumps" else 1.8, false)
			b.steady = 0.0
			bs.append(b)
		st[part] = bs
	var thud := _band(1, 0, float(r["thump"]) * 0.55, 0.9, false)
	thud.steady = 0.0
	st["thud"] = thud


## The ride heard at [param t]: the rumble and the roll, steady at how hard and how fast it goes, and every jolt of the plan in
## this block struck where it falls - the same jolts that move the camera and the table's things ([method Rides.jolts]).
func _ride_block(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var lv := float(st["level"])
	var row: Dictionary = st["row"]
	var speed := float(_ride["speed"])
	var shake := sqrt(float(_ride["buzz"]) / float(row["buzz"]))
	var knock: Vector2 = st["knock"]
	var knock_ring: Vector2 = st["knock_ring"]
	var clack: Vector2 = st["clack"]
	var clack_ring: Array = r["clack_ring"]
	var bump: Vector2 = st["bump"]
	var bump_ring: Vector2 = st["bump_ring"]
	var tick_hz := float(r["tick"])
	var rumble: Band = st["rumble"]
	var rg := float(r["low"]) * lv * (0.3 + 0.7 * shake)
	rumble.gl = rg
	rumble.gr = rg
	if st.has("roll"):
		var roll: Band = st["roll"]
		var og := float(r["rolls"]) * lv * speed * (0.5 + 0.5 * shake)
		roll.gl = og
		roll.gr = og
	var thumps: Array = st["thumps"]
	var ticks: Array = st["ticks"]
	for j in Rides.jolts(_ride, t, t + dt):
		var kind := int(j[2])
		var s := (j[1] as Vector3).length()
		var k := int(st["k"])
		st["k"] = k + 1
		var thump: Band = thumps[k % thumps.size()]
		var tick: Band = ticks[k % ticks.size()]
		var side := _pan(_range(-0.25, 0.25))
		for b in [thump, tick]:
			(b as Band).gl = side.x
			(b as Band).gr = side.y
		thump.fc = float(r["thump"]) * _range(0.85, 1.15)
		match kind:
			1:
				# A wheel over a rail joint: a thump and a steel tick
				var a := lv * minf(s / maxf(float(row["knock"]), 1e-4), 1.5)
				thump.hit(knock.x * a, knock_ring.x, 0.002, _sr)
				if tick_hz > 0.0:
					tick.fc = tick_hz * _range(0.8, 1.2)
					tick.hit(knock.y * a, knock_ring.y, 0.0005, _sr)
			2:
				# A wheel over a stone: a clack
				if bool(r["stones"]):
					var a := lv * minf(s / maxf((row["patter"] as Vector2).y, 1e-4), 1.5)
					thump.hit(clack.x * a, float(clack_ring[0]), 0.002, _sr)
					tick.fc = tick_hz * _range(0.7, 1.4)
					tick.hit(clack.y * a, float(clack_ring[1]), 0.0005, _sr)
			_:
				# A hard jolt: a thud through the floor, and what is loose rattling after it
				var a := lv * minf(s / maxf((row["bump"] as Vector2).y, 1e-4), 1.5)
				var thud: Band = st["thud"]
				thud.gl = side.x
				thud.gr = side.y
				thud.hit(bump.x * a, bump_ring.x, 0.004, _sr)
				thump.hit(knock.x * a * 0.8, knock_ring.x * 1.4, 0.002, _sr)
				# the impact itself, sharp, before the rattle
				tick.fc = maxf(tick_hz, 900.0) * _range(0.8, 1.2)
				tick.hit(bump.y * a * 1.3, bump_ring.y * 1.5, 0.0004, _sr)
				var at := t
				for i in 2 + int(_rand() * 3.0 * minf(a / maxf(lv, 1e-3), 1.0)):
					at += _range(0.02, 0.09)
					(st["rattle"] as Array).append([at, bump.y * a * pow(0.7, float(i)) * _hard(0.4)])
	# the rattle's ticks, each in its block
	var left: Array = []
	for rt in st["rattle"]:
		if float(rt[0]) >= t + dt:
			left.append(rt)
			continue
		var k := int(st["k"])
		st["k"] = k + 1
		var tick: Band = ticks[k % ticks.size()]
		tick.fc = maxf(tick_hz, 1200.0) * _range(0.7, 1.5)
		tick.hit(float(rt[1]), bump_ring.y, 0.0004, _sr)
	st["rattle"] = left


# --- the insects ------------------------------------------------------------------------------------


func _make_insects(st: Dictionary, r: Dictionary, i: Dictionary) -> void:
	var strength := float(i["strength"])
	# how many (none told: as drawn), how high (an octave and a half round their own) and how quickly (a third to three times)
	var amount := float(i.get("amount", -1.0))
	var pitch := pow(2.0, (float(i.get("pitch", 0.5)) - 0.5) * float(r["pitch"]))
	var pace := pow(float(r["pace"]), (float(i.get("pace", 0.5)) - 0.5) * 2.0)
	st["strength"] = strength
	if String(r["play"]) == "chirps":
		_bubbled = true
		var crickets: Array = []
		var n := int(r["drawn"][0]) + int(_rand() * float(r["drawn"][1]))
		if amount >= 0.0:
			n = maxi(1, roundi(lerpf(1.0, float(Soundscape.CRICKETS_MOST), amount)))
		# many sing as a field does, not louder for each one more
		var each := sqrt(4.0 / float(n)) if amount >= 0.0 else 1.0
		for c in n:
			crickets.append({"f": _drawn(r["hz"]) * pitch, "every": _drawn(r["every"]) / pace, "pulses": int(r["pulses"][0])
				+ int(_rand() * float(r["pulses"][1])),
				"gap": _drawn(r["gap"]) / sqrt(pace), "amp": _drawn(r["amp"]) * each,
					"ears": _ears(_range(0.0, 360.0), float(r["width"])),
				"next": _range(0.0, 1.0), "sing": _drawn(r["sing"])})
		st["crickets"] = crickets
		return
	# A chorus in the trees, never two whines: each of two groups swelling and fading in turn is several cicadas at once, each its
	# own broad band and its own shallow pulse, so the pulses blur into the shimmer of a chorus some way off (two narrow bands
	# chopped at one rate screech).
	var bands: Array = []
	var each := int(r["voices"])
	var voices_n := each if amount < 0.0 else maxi(1, roundi(lerpf(1.0, float(each * 3), amount)))
	var wander := float(r["wander"])
	for c in 2:
		var from := _range(0.0, 360.0)
		var voices: Array = []
		for v in voices_n:
			var b := _band(0, 1, _drawn(r["hz"]) * pitch, _drawn(r["q"]), false)
			b.am_rate = _drawn(r["pulse"]) * pace
			b.am_depth = _drawn(r["depth"])
			voices.append({"band": b, "ears": _ears(from + _range(-wander, wander), float(r["width"]))})
		bands.append({"voices": voices, "t": _drawn(r["start"]), "rise": float(r["rise"]) / pace,
			"hold": _drawn(r["hold"]) / pace, "fall": float(r["fall"]) / pace, "rest": _drawn(r["rest"]) / pace})
	st["cicadas"] = bands


## Crickets: each sings a while, then rests; a chirp is a few short tone pulses, chirp after chirp.
func _chirps(st: Dictionary, r: Dictionary, t: float) -> void:
	var strength := float(st["strength"])
	for c in st["crickets"]:
		var d: Dictionary = c
		# each sings a while, then rests
		if t >= float(d["sing"]):
			d["sing"] = t + _drawn(r["sings"])
			d["rest_until"] = t + (_drawn(r["rest"]) if _rand() < float(r["rest_odds"]) else 0.0)
		if t < float(d.get("rest_until", 0.0)):
			continue
		if t >= float(d["next"]):
			var f := float(d["f"]) * (1.0 + float(r["wobble"]) * (_rand() - 0.5))
			var queue: Array = d.get("queue", [])
			for p in int(d["pulses"]):
				queue.append(t + float(d["gap"]) * float(p))
			d["queue"] = queue
			d["next"] = t + float(d["every"]) * _drawn(r["every_by"])
			d["f_now"] = f
		var q: Array = d.get("queue", [])
		var left: Array = []
		for at in q:
			if t >= float(at):
				_bubble(float(d.get("f_now", d["f"])), float(r["decay"]), 0.0, float(r["level"]) * strength * float(d["amp"]),
					d["ears"],
					float(r["attack"]))
			else:
				left.append(at)
		d["queue"] = left


## Cicadas: two groups swelling and fading in turn, each a chorus of broad pulsing bands.
func _chorus(st: Dictionary, r: Dictionary, t: float) -> void:
	var strength := float(st["strength"])
	for c in st["cicadas"]:
		var d: Dictionary = c
		var u := t - float(d["t"])
		var rise := float(d["rise"])
		var hold := float(d["hold"])
		var fall := float(d["fall"])
		var g := 0.0
		if u < 0.0:
			g = 0.0
		elif u < rise:
			g = smoothstep(0.0, 1.0, u / rise)
		elif u < rise + hold:
			g = 1.0
		elif u < rise + hold + fall:
			g = 1.0 - smoothstep(0.0, 1.0, (u - rise - hold) / fall)
		elif u > rise + hold + fall + float(d["rest"]):
			d["t"] = t
			d["hold"] = _drawn(r["hold"])
			d["rest"] = _drawn(r["rest"])
		var voices: Array = d["voices"]
		var gg := float(r["level"]) * strength * g / sqrt(float(voices.size()))
		for v in voices:
			var e: Vector2 = (v as Dictionary)["ears"]
			var b: Band = (v as Dictionary)["band"]
			b.gl = gg * e.x
			b.gr = gg * e.y


# --- what every part rings with ---------------------------------------------------------------------


## A sine that rises as it dies: [param f] Hz, decaying over [param decay] seconds while its pitch climbs by [param rise] (a
## fraction) over that time - a bubble closing (Minnaert). A chirp is one that does not rise.
func _bubble(f: float, decay: float, rise: float, amp: float, ears: Vector2, attack := 0.0004) -> void:
	amp *= float(_gains.get(_making, 1.0))
	f *= float(_tones.get(_making, 1.0))
	if f >= _sr * 0.45 or amp <= 0.0:
		return
	# The quietest voice is taken, never one still sounding: cut short mid-ring, a bubble clicks
	var i := 0
	var least := INF
	for v in VOICES:
		if _ve1[v] < least:
			least = _ve1[v]
			i = v
	_vw[i] = TAU * f / _sr
	_vg[i] = pow(1.0 + rise, 1.0 / maxf(1.0, decay * _sr))
	_vk1[i] = exp(-1.0 / maxf(1.0, decay * _sr))
	_vk2[i] = exp(-1.0 / maxf(1.0, attack * _sr))
	_ve1[i] = amp
	_ve2[i] = amp
	_vph[i] = 0.0
	_vl[i] = ears.x
	_vr[i] = ears.y


## One eddy over the block: pink noise (two of Kellet's poles), a high-pass at ~60 Hz, two low-pass stages, its ears eased. Pink
## noise is heaviest at the very bottom and a low-pass keeps all of that, so the darkest eddy is high-passed (without it, it is
## near-subsonic and churns).
func _run_eddy(e: Eddy) -> void:
	if maxf(maxf(e.gl, e.gr), maxf(e.gl0, e.gr0)) < 1e-7:
		e.gl0 = e.gl
		e.gr0 = e.gr
		return
	var g := tan(PI * clampf(e.fc * e.tone, 20.0, _sr * 0.45) / _sr)
	var k := 1.0 / 0.75           # a little resonance: hollow, never a whistle
	var a1 := 1.0 / (1.0 + g * (g + k))
	var a2 := g * a1
	var a3 := g * a2
	var s := e.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var p0 := s[4]
	var p1 := s[5]
	var p2 := s[6]
	var vol := float(_gains.get(e.part, 1.0))
	var gl := e.gl0 * vol
	var gr := e.gr0 * vol
	var dgl := (e.gl - e.gl0) * vol / float(Soundscape.CR)
	var dgr := (e.gr - e.gr0) * vol / float(Soundscape.CR)
	var nz := _noise
	var o := int(_rand() * 65536.0)
	var obl := _bl
	var obr := _br
	var hk := 1.0 - exp(-TAU * 60.0 / _sr)
	for i in Soundscape.CR:
		var x := nz[(o + i) & Soundscape._NM]
		p1 = 0.96300 * p1 + x * 0.2965164
		p2 = 0.57000 * p2 + x * 1.0526913
		x = (p1 + p2 + x * 0.1848) * 0.42
		p0 += hk * (x - p0)
		x -= p0
		var v3 := x - s2
		var v1 := a1 * s1 + a2 * v3
		var v2 := s2 + a2 * s1 + a3 * v3
		s1 = 2.0 * v1 - s1
		s2 = 2.0 * v2 - s2
		var w3 := v2 - s4
		var w1 := a1 * s3 + a2 * w3
		var w2 := s4 + a2 * s3 + a3 * w3
		s3 = 2.0 * w1 - s3
		s4 = 2.0 * w2 - s4
		obl[i] += w2 * gl
		obr[i] += w2 * gr
		gl += dgl
		gr += dgr
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = p0
	s[5] = p1
	s[6] = p2
	e.gl0 = e.gl
	e.gr0 = e.gr


func _space() -> void:
	var scale := _sr / 22050.0
	for n in Soundscape.SPACE_LINES:
		var line := PackedFloat32Array()
		line.resize(maxi(16, int(float(n) * scale)))
		_lines.append(line)
		_line_at.append(0)
		_line_g.append(pow(10.0, -3.0 * float(line.size()) / (_sr * Soundscape.SPACE_TAIL)))
		_line_lp.append(0.0)
	_line_a = 1.0 - exp(-TAU * Soundscape.SPACE_DARK / _sr)


## The space over the block: four delay lines, each fed back through a mix of all four (a Hadamard matrix - every line hears every
## other, so the tail is dense and never rings) and darkened on the way; the left feeds two lines and the right two, and each ear
## hears its own two back, so even a sound at one point comes back from round about.
func _run_space() -> void:
	var wet := _wet
	if wet <= 0.0:
		return
	var l0: PackedFloat32Array = _lines[0]
	var l1: PackedFloat32Array = _lines[1]
	var l2: PackedFloat32Array = _lines[2]
	var l3: PackedFloat32Array = _lines[3]
	var n0 := l0.size()
	var n1 := l1.size()
	var n2 := l2.size()
	var n3 := l3.size()
	var i0 := _line_at[0]
	var i1 := _line_at[1]
	var i2 := _line_at[2]
	var i3 := _line_at[3]
	var g0 := _line_g[0]
	var g1 := _line_g[1]
	var g2 := _line_g[2]
	var g3 := _line_g[3]
	var d0 := _line_lp[0]
	var d1 := _line_lp[1]
	var d2 := _line_lp[2]
	var d3 := _line_lp[3]
	var a := _line_a
	var obl := _bl
	var obr := _br
	for i in Soundscape.CR:
		# what each line gives back, darkened
		d0 += a * (l0[i0] - d0)
		d1 += a * (l1[i1] - d1)
		d2 += a * (l2[i2] - d2)
		d3 += a * (l3[i3] - d3)
		var x := obl[i]
		var y := obr[i]
		var h0 := d0 + d1
		var h1 := d0 - d1
		var h2 := d2 + d3
		var h3 := d2 - d3
		l0[i0] = (h0 + h2) * 0.5 * g0 + x * 0.5
		l1[i1] = (h1 + h3) * 0.5 * g1 + x * 0.5
		l2[i2] = (h0 - h2) * 0.5 * g2 + y * 0.5
		l3[i3] = (h1 - h3) * 0.5 * g3 + y * 0.5
		obl[i] = x + wet * (d0 + d2)
		obr[i] = y + wet * (d1 + d3)
		i0 = (i0 + 1) % n0
		i1 = (i1 + 1) % n1
		i2 = (i2 + 1) % n2
		i3 = (i3 + 1) % n3
	_line_at[0] = i0
	_line_at[1] = i1
	_line_at[2] = i2
	_line_at[3] = i3
	_line_lp[0] = d0
	_line_lp[1] = d1
	_line_lp[2] = d2
	_line_lp[3] = d3


func _run_voices() -> void:
	var obl := _bl
	var obr := _br
	for v in VOICES:
		var e1 := _ve1[v]
		if e1 < 2e-4:
			continue
		var e2 := _ve2[v]
		var k1 := _vk1[v]
		var k2 := _vk2[v]
		var w := _vw[v]
		var ph := _vph[v]
		var l := _vl[v]
		var r := _vr[v]
		# a phasor turned each sample - no sin() per sample; the glide is stepped per block
		var cw := cos(w)
		var sw := sin(w)
		var x := cos(ph)
		var y := sin(ph)
		for i in Soundscape.CR:
			var a := y * (e1 - e2)
			var nx := x * cw - y * sw
			y = x * sw + y * cw
			x = nx
			e1 *= k1
			e2 *= k2
			obl[i] += a * l
			obr[i] += a * r
		_ve1[v] = e1
		_ve2[v] = e2
		_vw[v] = minf(w * pow(_vg[v], float(Soundscape.CR)), PI * 0.9)
		_vph[v] = fmod(ph + w * float(Soundscape.CR), TAU)


## One band over the block: noise, the filter, the bed eased from the last block's level, the struck envelope, the pulse. The
## filter's output is a mix of its three taps - low-pass, band-pass, and the input for the high-pass - so the loop carries no
## branch on the mode.
func _run(b: Band) -> void:
	var steady := b.steady
	var e1 := b.e1
	var e2 := b.e2
	if steady <= 0.0 and e1 < 1e-6:
		b.e1 = 0.0
		b.e2 = 0.0
		return
	if steady > 0.0 and maxf(maxf(b.gl, b.gr), maxf(b._gl0, b._gr0)) < 1e-7 and e1 < 1e-6:
		return
	var g := tan(PI * clampf(b.fc * b.tone, 20.0, _sr * 0.45) / _sr)
	var k := 1.0 / maxf(0.05, b.q)
	var a1 := 1.0 / (1.0 + g * (g + k))
	var a2 := g * a1
	var a3 := g * a2
	# the taps: input, band, low
	var mx := 0.0
	var m1 := 0.0
	var m2 := 1.0
	match b.mode:
		1:
			m1 = k
			m2 = 0.0
		2:
			mx = 1.0
			m1 = -k
			m2 = -1.0
		3:
			m1 = 1.0
			m2 = 0.0
	var nz := _noise
	var s := b.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var bl := s[4]
	var brn := s[5]
	var k1 := b.k1
	var k2 := b.k2
	var vol := float(_gains.get(b.part, 1.0))
	var gl := b._gl0 * steady * vol
	var gr := b._gr0 * steady * vol
	var dgl := (b.gl - b._gl0) * steady * vol / float(Soundscape.CR)
	var dgr := (b.gr - b._gr0) * steady * vol / float(Soundscape.CR)
	# a struck envelope's ears ease across the block too: moved at a stroke under a ringing tail, they click
	var el := b._gl0 * vol
	var er := b._gr0 * vol
	var del := (b.gl - b._gl0) * vol / float(Soundscape.CR)
	var der := (b.gr - b._gr0) * vol / float(Soundscape.CR)
	var o1 := int(_rand() * 65536.0)
	var o2 := int(_rand() * 65536.0)
	var brown := b.src == 1
	var lk := b.leak
	var lki := b.leak_in
	var obl := _bl
	var obr := _br
	# the pulse over the block, as a gain per sample (a flap, a buzz, a gurgle), or none
	var am := PackedFloat32Array()
	if b.am_rate > 0.0 and b.am_depth > 0.0:
		am.resize(Soundscape.CR)
		var aw := TAU * b.am_rate / _sr
		var ad := b.am_depth
		var aph := b.am_ph
		for i in Soundscape.CR:
			var u := 0.5 + 0.5 * sin(aph)
			u *= u
			am[i] = 1.0 - ad + ad * u * u * 2.0
			aph += aw
		b.am_ph = fmod(aph, TAU)
	var pulsed := not am.is_empty()
	if not b.wide:
		for i in Soundscape.CR:
			var x := nz[(o1 + i) & Soundscape._NM]
			if brown:
				bl = bl * lk + x * lki
				x = bl
			var v3 := x - s2
			var v1 := a1 * s1 + a2 * v3
			var v2 := s2 + a2 * s1 + a3 * v3
			s1 = 2.0 * v1 - s1
			s2 = 2.0 * v2 - s2
			var y := mx * x + m1 * v1 + m2 * v2
			var env := e1 - e2
			e1 *= k1
			e2 *= k2
			if pulsed:
				y *= am[i]
			obl[i] += y * (gl + env * el)
			obr[i] += y * (gr + env * er)
			gl += dgl
			gr += dgr
			el += del
			er += der
	else:
		for i in Soundscape.CR:
			var x := nz[(o1 + i) & Soundscape._NM]
			var xr := nz[(o2 + i) & Soundscape._NM]
			if brown:
				bl = bl * lk + x * lki
				x = bl
				brn = brn * lk + xr * lki
				xr = brn
			var v3 := x - s2
			var v1 := a1 * s1 + a2 * v3
			var v2 := s2 + a2 * s1 + a3 * v3
			s1 = 2.0 * v1 - s1
			s2 = 2.0 * v2 - s2
			var w3 := xr - s4
			var w1 := a1 * s3 + a2 * w3
			var w2 := s4 + a2 * s3 + a3 * w3
			s3 = 2.0 * w1 - s3
			s4 = 2.0 * w2 - s4
			var env := e1 - e2
			e1 *= k1
			e2 *= k2
			var m := am[i] if pulsed else 1.0
			obl[i] += (mx * x + m1 * v1 + m2 * v2) * (gl + env * el) * m
			obr[i] += (mx * xr + m1 * w1 + m2 * w2) * (gr + env * er) * m
			gl += dgl
			gr += dgr
			el += del
			er += der
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = bl
	s[5] = brn
	b.e1 = e1
	b.e2 = e2


# --- the creatures ------------------------------------------------------------------------------------


func _make_creatures(r: Dictionary, cs: Array) -> void:
	# each creature's plan from the window that could still be sounding when the soundscape starts
	for ci in cs.size():
		_cr.append({"c": cs[ci], "ci": ci, "bodies": Soundscape._bodies(cs[ci], _seed, ci),
			"next_k": floori((_t0 - Soundscape.LONGEST_CALL) / Soundscape.CREATURE_WINDOW), "queue": []})


## The creatures' own dice: an xorshift of their own, so a creature added to a place moves no draw of the rest.
func _cr_rand() -> float:
	var x := _crng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	_crng = x
	return float(x) / 4294967296.0


## A call's own dice ([member Call.rng]).
static func _call_rand(v: Call) -> float:
	var x := v.rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	v.rng = x
	return float(x) / 4294967296.0


## The creatures over the block: every window of their plan that has begun planned ([method _calls_in]), and every call that
## begins before the block ends started where it begins - joined part way when it began before the soundscape did - while there is
## room for it.
func _creatures_block(t: float, dt: float) -> void:
	for d in _cr:
		var cd: Dictionary = d
		var c: Dictionary = cd["c"]
		var q: Array = cd["queue"]
		while float(int(cd["next_k"])) * Soundscape.CREATURE_WINDOW < t + dt:
			q.append_array(Soundscape._calls_in(c, int(cd["ci"]), int(cd["next_k"]), _seed))
			cd["next_k"] = int(cd["next_k"]) + 1
			q.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
		while not q.is_empty() and float((q[0] as Dictionary)["t"]) < t + dt:
			var e: Dictionary = q.pop_front()
			if float(e["t"]) + float(e["dur"]) > t and _calls.size() < Soundscape.MAX_CALLS:
				_calls.append(_voice_of(c, (cd["bodies"] as Array)[int(e["body"])], e))
	var left: Array[Call] = []
	for v in _calls:
		if not _run_call(v):
			left.append(v)
	_calls = left


## A call made ready to sound, from its creature [param c], its body and its moment in the plan [param e]: its recipe's source,
## its pitch and formants by the creature's size (formants move less than the pitch: a body's throat is not its voice), its
## breath, and where it is heard - quieter and duller the further off.
func _voice_of(c: Dictionary, body: Dictionary, e: Dictionary) -> Call:
	var v := Call.new()
	var kind := String(e["call"])
	var rs: Dictionary = (_state["creatures"] as Dictionary)["r"]
	var cr: Dictionary = rs["calls"][kind]
	var size := float(c["size"])
	var breath := float(c["breath"])
	var sf := pow(2.0, lerpf(float(rs["octaves"][0]), float(rs["octaves"][1]), size)) * float(body["pitch"]) * float(e["pitch"])
	var root := sqrt(sf)
	var r := RandomNumberGenerator.new()
	r.seed = int(e["salt"])
	v.kind = kind
	v.start = int(round((float(e["t"]) - _t0) * _sr))
	v.dur = float(e["dur"])
	v.parts = e["parts"]
	v.rng = (int(e["salt"]) & 0x7FFFFFFF) | 1
	v.amp = float(cr["amp"]) * float(e["amp"]) * db_to_linear(float(c.get("volume", 0.0)))
	var shape: Dictionary = cr.get("shape", {})
	v.pitch = String(shape.get("pitch", ""))
	v.level = String(shape.get("level", ""))
	v.rattle = String(shape.get("rattle", ""))
	v.formant = String(shape.get("formant", ""))
	v.tonal = bool(cr.get("tonal", false))
	v.voiced = bool(cr.get("voiced", false))
	# its own dice, in the order written: the glide, the warble and how deep, the rattle
	if cr.has("glide"):
		if cr.has("glide_odds"):
			v.glide = r.randf_range(float(cr["glide"][0]), float(cr["glide"][1])) if r.randf() < float(cr["glide_odds"]) \
				else r.randf_range(float(cr["glide_else"][0]), float(cr["glide_else"][1]))
		else:
			v.glide = r.randf_range(float(cr["glide"][0]), float(cr["glide"][1]))
	if cr.has("fm"):
		v.fm = r.randf_range(float(cr["fm"][0]), float(cr["fm"][1])) \
			* lerpf(float(cr["fm_size"][0]), float(cr["fm_size"][1]), size)
		v.fm_depth = r.randf_range(float(cr["fm_depth"][0]), float(cr["fm_depth"][1]))
	if cr.has("rattle_size"):
		v.am = (float(cr["rattle_size"][0]) + float(cr["rattle_size"][1]) * size) \
			* r.randf_range(float(cr["rattle_by"][0]), float(cr["rattle_by"][1]))
	elif cr.has("rattle_hz"):
		v.am = r.randf_range(float(cr["rattle_hz"][0]), float(cr["rattle_hz"][1]))
	v.f0 = v.am * float(cr["f0_rattle"]) if cr.has("f0_rattle") else float(cr["f0"]) * sf
	v.jitter = float(cr.get("jitter", 0.0))
	v.tone = float(cr["tone"][0]) + float(cr["tone"][1]) * breath
	v.air = float(cr["air"][0]) + float(cr["air"][1]) * breath
	if cr.has("f1"):
		v.f1 = float(cr["f1"]) * root
		v.q1 = float(cr["q1"])
		v.f2 = float(cr["f2"]) * root
		v.q2 = float(cr["q2"])
		v.g2 = float(cr["g2"])
	v.attack = float(cr.get("attack", v.attack))
	v.release = float(cr.get("release", v.release))
	var tn := Soundscape.tone_ratio(float(c.get("tone", 0.0)))
	v.f1 *= tn
	v.f2 *= tn
	var near := float(c["near"])
	var ears := _pan(float(body["side"]))
	var g := lerpf(float(rs["near"][0]), float(rs["near"][1]), near)
	v.gl = ears.x * g
	v.gr = ears.y * g
	v.dull = 1.0 - exp(-TAU * minf(lerpf(float(rs["dull"][0]), float(rs["dull"][1]), near), _sr * 0.45) / _sr)
	return v


## The pitch of call [param v] at [param tau] seconds into it (Hz), never near the top of the band, by its shape: `slide` (gliding
## all through), `squeak` (gliding, then dropping a little at the end), `warble` (gliding, warbled), `hump` (rising a little, then
## falling away), `fall` (falling a tenth), else steady.
func _pitch_at(v: Call, tau: float) -> float:
	var u := clampf(tau / maxf(v.dur, 1e-3), 0.0, 1.0)
	var f := v.f0
	match v.pitch:
		"slide":
			f = v.f0 * pow(v.glide, u)
		"squeak":
			f = v.f0 * pow(v.glide, minf(u / 0.7, 1.0)) * (1.0 - 0.08 * smoothstep(0.7, 1.0, u))
		"warble":
			f = v.f0 * pow(v.glide, u) * (1.0 + v.fm_depth * sin(TAU * v.fm * tau))
		"hump":
			# a hump: it rises a little, then falls away
			f = v.f0 * (1.0 + 0.08 * smoothstep(0.0, 0.35, u) - 0.2 * smoothstep(0.35, 1.0, u))
		"fall":
			f = v.f0 * (1.0 - 0.1 * u)
	return clampf(f, 20.0, _sr * 0.42)


## Which part of a purr's or a snore's [member Call.parts] [param tau] falls in, and how far through it:
## `Vector2(index, 0-1)`, or index -1 past the last.
static func _part_at(v: Call, tau: float) -> Vector2:
	var acc := 0.0
	for j in v.parts.size():
		var l := v.parts[j]
		if tau < acc + l:
			return Vector2(float(j), (tau - acc) / maxf(l, 1e-3))
		acc += l
	return Vector2(-1.0, 1.0)


## The level of call [param v] at [param tau] seconds into it, 0-1, by its shape. `breaths` (a purr) breathes: louder breathing
## out than in (5 dB), falling almost away where a breath turns, and faded in and out as a whole - its rattle is a pulse, the one
## a place keeps, and a steady pulse is a machine. `snore` is its breath in, louder and rattling, its breath out, soft, and a
## rest. Else its attack and release, `fading` (a chirp's, through it), `emptying` (a huff's breath running out) or `notes`
## (rising and falling with the warble).
func _level_at(v: Call, tau: float) -> float:
	if tau < 0.0 or tau >= v.dur:
		return 0.0
	var u := tau / maxf(v.dur, 1e-3)
	match v.level:
		"breaths":
			var pa := _part_at(v, tau)
			if pa.x < 0.0:
				return 0.0
			var e := 0.08 + 0.92 * smoothstep(0.0, 0.25, pa.y) * (1.0 - smoothstep(0.7, 1.0, pa.y))
			return e * (1.0 if int(pa.x) % 2 == 0 else 0.55) * smoothstep(0.0, 0.5, tau) \
				* (1.0 - smoothstep(v.dur - 0.6, v.dur, tau))
		"snore":
			var pa := _part_at(v, tau)
			match int(pa.x) % 3 if pa.x >= 0.0 else 2:
				0:
					return pow(sin(PI * pa.y), 0.8)
				1:
					return 0.45 * sin(PI * pa.y)
			return 0.0
	var e := smoothstep(0.0, v.attack, tau) * (1.0 - smoothstep(v.dur - v.release, v.dur, tau))
	match v.level:
		"fading":
			e *= 1.0 - 0.6 * u
		"emptying":
			e *= pow(1.0 - u, 1.6)
		"notes":
			# its notes: the level rises and falls with the warble
			e *= 0.55 + 0.45 * (0.5 + 0.5 * cos(TAU * v.fm * tau))
	return e


## How deep call [param v]'s rattle is at [param tau], by its shape: `breaths` all through, `snore` only breathing in.
static func _rattle_at(v: Call, tau: float) -> float:
	match v.rattle:
		"breaths":
			return 0.85
		"snore":
			var pa := _part_at(v, tau)
			return 0.6 if pa.x >= 0.0 and int(pa.x) % 3 == 0 else 0.05
	return 0.0


## How far call [param v]'s formants stand from their own at [param tau], by its shape: `emptying` falls as the breath empties,
## `breaths` breathing in and `snore` breathing out are a little higher and airier.
static func _formant_at(v: Call, tau: float) -> float:
	match v.formant:
		"emptying":
			return 1.0 - 0.35 * clampf(tau / maxf(v.dur, 1e-3), 0.0, 1.0)
		"breaths":
			return 1.1 if int(_part_at(v, tau).x) % 2 == 1 else 1.0
		"snore":
			return 1.5 if int(_part_at(v, tau).x) % 3 == 1 else 1.0
	return 1.0


## One call over the block, from the sample it starts on (or the block's first) to the block's end or its own: the source, its
## rattle, the two formants (Simper's state-variable band-passes, unit peak, as [method _run]'s), the low-pass of distance, and
## its level eased across the block. True when it is over.
func _run_call(v: Call) -> bool:
	var i0 := maxi(0, v.start - _n)
	if i0 >= Soundscape.CR:
		return false
	var tau0 := float(_n + i0 - v.start) / _sr
	var tau1 := float(_n + Soundscape.CR - v.start) / _sr
	var span := float(Soundscape.CR - i0)
	var l0 := _level_at(v, tau0) * v.amp
	var l1 := _level_at(v, tau1) * v.amp
	var p0 := _pitch_at(v, tau0)
	var p1 := _pitch_at(v, tau1)
	var mid := (tau0 + tau1) * 0.5
	var depth := _rattle_at(v, mid)
	var fm := _formant_at(v, mid)
	var dl := (l1 - l0) / span
	var rr := pow(p1 / p0, 1.0 / span)
	# the formants: a whistle's first follows its pitch
	var fa := clampf(sqrt(p0 * p1) if v.tonal else v.f1 * fm, 30.0, _sr * 0.45)
	var fb := clampf(v.f2 * fm, 30.0, _sr * 0.45)
	var qa := 3.0 if v.tonal else v.q1
	var ga := tan(PI * fa / _sr)
	var ka := 1.0 / qa
	var a1 := 1.0 / (1.0 + ga * (ga + ka))
	var a2 := ga * a1
	var a3 := ga * a2
	var gb := tan(PI * fb / _sr)
	var kb := 1.0 / v.q2
	var b1 := 1.0 / (1.0 + gb * (gb + kb))
	var b2 := gb * b1
	var b3 := gb * b2
	var g2 := v.g2
	var s := v.s
	var s1 := s[0]
	var s2 := s[1]
	var s3 := s[2]
	var s4 := s[3]
	var lp := s[4]
	var dull := v.dull
	var nz := _noise
	var o := int(_call_rand(v) * 65536.0)
	var obl := _bl
	var obr := _br
	var gl := v.gl
	var gr := v.gr
	var lvl := l0
	var f := p0
	var ph := v.ph
	var aph := v.am_ph
	var aw := v.am / _sr
	var tone := v.tone
	var air := v.air
	var voiced := v.voiced
	var per_amp := v.per_amp
	var per_len := v.per_len
	var jitter := v.jitter
	for i in range(i0, Soundscape.CR):
		var w := f / _sr / per_len
		ph += w
		if ph >= 1.0:
			ph -= 1.0
			if jitter > 0.0:
				per_len = 1.0 + jitter * (_call_rand(v) * 2.0 - 1.0)
				per_amp = maxf(0.2, 1.0 + 2.0 * jitter * (_call_rand(v) * 2.0 - 1.0))
		var src := 0.0
		if voiced:
			# a sawtooth, its jump smoothed over a sample either side (polyBLEP)
			src = 2.0 * ph - 1.0
			if ph < w:
				var x := ph / w
				src -= x + x - x * x - 1.0
			elif ph > 1.0 - w:
				var x := (ph - 1.0) / w
				src -= x * x + x + x + 1.0
			src *= per_amp
		else:
			var sn := sin(TAU * ph)
			src = sn + 0.3 * sn * cos(TAU * ph)
		var x := tone * src + air * nz[(o + i) & Soundscape._NM]
		if depth > 0.0:
			aph += aw
			if aph >= 1.0:
				aph -= 1.0
			var pu := 0.5 - 0.5 * cos(TAU * aph)
			x *= 1.0 - depth + depth * pu * pu * 2.67
		var v3 := x - s2
		var v1 := a1 * s1 + a2 * v3
		var v2 := s2 + a2 * s1 + a3 * v3
		s1 = 2.0 * v1 - s1
		s2 = 2.0 * v2 - s2
		var y := ka * v1
		if g2 > 0.0:
			var w3 := x - s4
			var w1 := b1 * s3 + b2 * w3
			var w2 := s4 + b2 * s3 + b3 * w3
			s3 = 2.0 * w1 - s3
			s4 = 2.0 * w2 - s4
			y += g2 * kb * w1
		lp += dull * (y - lp)
		var out := lp * lvl
		obl[i] += out * gl
		obr[i] += out * gr
		lvl += dl
		f *= rr
	s[0] = s1
	s[1] = s2
	s[2] = s3
	s[3] = s4
	s[4] = lp
	v.ph = ph
	v.am_ph = aph
	v.per_amp = per_amp
	v.per_len = per_len
	return tau1 >= v.dur
