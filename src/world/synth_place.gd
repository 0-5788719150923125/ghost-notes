extends RefCounted
class_name SynthPlace

## SynthPlace - the one synthesizer playing a place: what a [Soundscape] hears, sample by sample from noise and a few sines, every
## part of its `sound` a recipe of the set `data/sounds/environment.json` ([Synth], next/formats_as_data.md step 7). A recipe's
## `play` is a row of [constant Synth.PLAYS] whose `when` is `place`; its numbers are the recipe's, its row (`by`, `each`) laid
## over the rest. Its voices are [BlockVoices]' - a [BlockVoices.Band] (filtered noise following a control, struck or steady), a
## [BlockVoices.Eddy] of the wind's body, a bubble (a sine rising as it dies), a [BlockVoices.Call] (a creature's) and the space
## round them - each set by what a part's algorithm here hands it; what is the place's own is its recipes read, its parts'
## algorithms, the dial and the limiter.
##
## Every part draws from one generator (the voices', [method BlockVoices.rand]) in the order the set says (`made`, then `heard`
## each block), so a seed is a place. Its state is its own, so a worker rendering ahead holds it: the Soundscape is let go without
## waiting ([method Workers.release]), the block it was making finishing into a box nobody reads. What it renders is [method
## render_ahead], in whole blocks of [constant Soundscape.CR].
##
## Test: tests/world/soundscape_check.gd, tests/world/soundscape_pulse_unit.gd, tests/world/creatures_check.gd.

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


var _sr := 22050.0
var _t0 := 0.0
var _n := 0                       # samples rendered, whole blocks
var _sound := {}
var _wind := {}
var _set := {}                    # the sound set ([constant SET])
var _state := {}                  # each part's recipe (its row laid over it) and its own state, by part
var _bubbled := false             # a part that sounds by bubbles alone (crickets, drips, creaks, works)
var kit: BlockVoices              # the voices sounding, the space round them, the generator
var _bl: PackedFloat32Array       # this block (the voices')
var _br: PackedFloat32Array
var _gain := 0.0                  # the dial: level, how hard the moving parts hit, brightness
var _gain0 := 0.0
var _contrast := 1.0
var _snap := 1.0
var _bright := 1.0
var _lp := Vector2.ZERO
var _limit := 1.0
var _wet := 0.3                   # how much of the place is its space (SPACE_WET)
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
var _ride := {}                   # the table's ride (Rides.plan), heard when the sound names it
var _seed := 0                    # the place's seed, as made: the creatures' plan is drawn from it
var _cr: Array = []               # the creatures heard: [{c, ci, bodies, next_k, queue}]
# each part's volume, linear (its `volume`, dB): what its bands, eddies, bubbles and calls are scaled by
var _gains := {}
# each part's tone, as a ratio (its `tone`): what its bands', eddies' and bubbles' frequencies are moved by
var _tones := {}
# what is heard for some of the show only ([method Soundscape.span_gain]): layer -> its part, its volume, its bands and eddies
var _spans := {}
var _making := ""                 # the layer whose bands and bubbles are being made now
var _layers := {}                 # each part's layers heard, by part: the keys of their states (the first is the part's own name)
var _order: Array = []            # every layer heard, in the order the set hears its parts
var _earshot: Earshot = null      # what lives there heard from the camera; null: as the field says
## Whether it is handed over as its voices sound, for another to level and to put in a space: no dial, no space, no ceiling.
var bare := false
var _crng := 1                    # the creatures' own dice: a creature added changes nothing else in a place


## The synthesizer for [param sound] ([method Soundscape.sanitize]d) with the wind [param wind] and the ride [param ride], at
## [param sample_rate], its first sample at show time [param t0], drawn from [param seed] ([method Soundscape._init]).
func _init(sound: Dictionary, wind: Dictionary, seed: int, sample_rate: int, t0 := 0.0, ride := {},
		earshot: Earshot = null) -> void:
	_earshot = earshot.own() if earshot != null else null
	_sr = float(maxi(8000, sample_rate))
	_t0 = t0
	_sound = sound
	_wind = wind
	_ride = ride
	_set = Synth.SETS.get(SET, {})
	kit = BlockVoices.new(_sr, Soundscape.CR, (hash([seed, "sound"]) & 0x7FFFFFFF) | 1)
	_bl = kit.left
	_br = kit.right
	_seed = seed
	_crng = (hash([seed, "creatures"]) & 0x7FFFFFFF) | 1
	_breath = Vector3(_rand() * TAU, _rand() * TAU, _rand() * TAU)
	kit.space(Soundscape.SPACE_LINES, Soundscape.SPACE_TAIL, Soundscape.SPACE_DARK)
	_setup()
	set_level(0.5)


## Whether there is anything to hear.
func active() -> bool:
	return not kit.bands.is_empty() or _bubbled or not _cr.is_empty()


## Part [param part]'s state ({} while it is not heard): its recipe `r`, its bands and what it keeps - its first layer's, for a
## part heard in layers ([method layer]).
func state(part: String) -> Dictionary:
	return _state.get(part, {})


## The key of layer [param i] of part [param part] (counted from 0): the first is the part's own name.
static func layer(part: String, i: int) -> String:
	return part if i == 0 else "%s %d" % [part, i + 1]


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


func _rand() -> float:
	return kit.rand()


func _range(a: float, b: float) -> float:
	return a + (b - a) * _rand()


## Log-normal around 1: how hard a drop, a crackle or a slap is.
func _hard(spread: float) -> float:
	var u := maxf(1e-6, _rand())
	return exp(spread * sqrt(-2.0 * log(u)) * cos(TAU * _rand()) - 0.5 * spread * spread)


## A band of the part being made ([method BlockVoices.band]): at its tone and its volume.
func _band(src: int, mode: int, fc: float, q: float, wide: bool) -> BlockVoices.Band:
	return kit.band(src, mode, fc, q, wide, float(_tones.get(_making, 1.0)), float(_gains.get(_making, 1.0)))


## Constant-power ears for a sound at [param from] degrees (90 the reader's right), never hard to one side.
static func _ears(from: float, width := 0.8) -> Vector2:
	return _pan(sin(deg_to_rad(from)) * width)


## The ears for a balance [param p], -1 the left to 1 the right: the far ear never more than [param apart] dB under the near one
## ([constant Soundscape.MOST_APART]; a placed sound's [constant Soundscape.PLACED_APART]), and the power the same wherever it is.
## A sound to one side is heard in both ears, quieter in the far one - the head shadows it by some 6-10 dB, not wholly. The
## voice's own Lean holds the same line (never past 70/30, [VoiceFX]).
static func _pan(p: float, apart := Soundscape.MOST_APART) -> Vector2:
	p = clampf(p, -1.0, 1.0)
	var far := db_to_linear(-apart * absf(p))
	var near := sqrt(2.0 / (1.0 + far * far))
	far *= near
	return Vector2(far, near) if p >= 0.0 else Vector2(near, far)


## The ears for a placed sound (the sea, a fire, a stream) at balance [param p] ([constant Soundscape.PLACED_APART]).
static func placed_ears(p: float) -> Vector2:
	return _pan(p, Soundscape.PLACED_APART)


static func _placed(p: float) -> Vector2:
	return placed_ears(p)


## Where a placed sound's moment is heard (a slap, a crackle, a bubble) round balance [param p]: wandering [param wander] degrees'
## worth as its kind does, and across its spread [param spread] either side (a balance) - one draw.
func _scatter(p: float, wander: float, spread: float) -> Vector2:
	return _placed(clampf(p + _range(-1.0, 1.0) * (sin(deg_to_rad(minf(wander, 90.0))) * 0.5 + spread), -1.0, 1.0))


## Layer [param x] of a placed part where it stands, into its state [param st]: its balance (`side`), how far it spreads either
## side (`spread`), its ears, each of its steady bands [param steady] a noise of its own in each ear as wide as it is, and every
## band of it (those and [param struck]) heard by one ear its `lag` later (milliseconds; its bubbles are not).
func _place(st: Dictionary, x: Dictionary, steady: Array, struck: Array = []) -> void:
	var side := sin(deg_to_rad(float(x["from"])))
	var width := float(x.get("width", 0.0))
	st.merge({"from": float(x["from"]), "side": side, "spread": width * Soundscape.SPREAD, "ears": _placed(side)})
	var lag := roundi(float(x.get("lag", 0.0)) * 0.001 * _sr)
	for b: Variant in steady:
		(b as BlockVoices.Band).wide = false
		(b as BlockVoices.Band).twin = width
	for b: Variant in steady + struck:
		(b as BlockVoices.Band).lag = lag


## A band made by spec [param spec]: `[source (0 white, 1 brown), mode (0 low-pass, 1 band, 2 high-pass, 3 band of peak q), hz,
## q, wide]`.
func _band_of(spec: Array) -> BlockVoices.Band:
	return _band(int(spec[0]), int(spec[1]), float(spec[2]), float(spec[3]), bool(spec[4]))


## A pair of numbers written `[a, b]` as the engine keeps it (single precision, as a constant `Vector2` is).
static func _pair(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## A number drawn between the two written as [param v] (`[lo, hi]`).
func _drawn(v: Variant) -> float:
	return _range(float(v[0]), float(v[1]))


## Part [param part]'s recipe, its row (`by` the field of the layer [param x], or of the plan `of` names) laid over it; {} for
## none, said.
func _recipe(part: String, x: Variant) -> Dictionary:
	var r: Dictionary = Synth.sound(SET, part)
	if r.is_empty() or not r.has("by"):
		return r
	var of := String(r.get("of", ""))
	var src: Dictionary = (x if x is Dictionary else {}) if of == "" else _plan(of)
	var pick := String(src.get(String(r["by"]), r.get("plain", "")))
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
	for part: Variant in Soundscape.LAYERS:
		var each := Soundscape.layers_of(_sound, part) if part in Soundscape.LAYERED \
			else ([_sound[part]] if _sound.get(part) is Dictionary else [])
		for i in each.size():
			_gains[layer(part, i)] = db_to_linear(float((each[i] as Dictionary).get("volume", 0.0)))
			_tones[layer(part, i)] = Soundscape.tone_ratio(float((each[i] as Dictionary).get("tone", 0.0)))
	for part: Variant in _set.get("made", []):
		var v: Variant = _sound.get(part)
		if not (v is Dictionary or v is Array):
			continue
		var needs := String((_set["sounds"][part] as Dictionary).get("needs", ""))
		if needs != "" and _plan(needs).is_empty():
			continue
		# a layered part is each of its layers, made in turn; the rest one
		var each: Array = Soundscape.layers_of(_sound, part) if part in Soundscape.LAYERED else [v]
		var keys: Array = []
		for i in each.size():
			var x: Variant = each[i]
			var r := _recipe(part, x)
			if r.is_empty():
				continue
			var key := layer(part, i)
			_making = key
			var st := {"r": r}
			var bands_had := kit.bands.size()
			var eddies_had := kit.eddies.size()
			match String(r["play"]):
				"rush":
					_make_rush(st, r, x)
				"breakers", "slaps":
					_make_water(st, r, x)
				"patter", "plinks":
					_make_rain(st, r, x)
				"fire":
					_make_fire(st, r, x)
				"babble":
					_make_stream(st, r, x)
				"throng":
					_make_throng(st, r, x)
				"drips":
					_make_drips(st, r, x)
				"creaks":
					_make_creaks(st, x)
				"works":
					_make_works(st, r, x)
				"cracks":
					_make_glass(st, r, x)
				"keyed":
					_make_keyed(st, x)
				"ride":
					_make_ride(st, r, x)
				"chirps", "chorus":
					_make_insects(st, r, x)
				"calls":
					_make_creatures(r, x)
				"toll":
					_make_bell(st, x)
				"drone":
					_make_drone(st, x)
				_:
					push_error("SynthPlace: the part '%s' is played by '%s', which plays no place" % [part, String(r["play"])])
					continue
			if x is Dictionary and ((x as Dictionary).has("starts") or (x as Dictionary).has("lasts")):
				_spans[key] = {"x": x, "gain": float(_gains.get(key, 1.0)),
					"rung": kit.bands.slice(bands_had) + kit.eddies.slice(eddies_had)}
			_state[key] = st
			keys.append(key)
		if not keys.is_empty():
			_layers[part] = keys
	for part: Variant in _set.get("heard", []):
		_order.append_array(_layers.get(part, []))


# --- a block ------------------------------------------------------------------------------------------


func _block() -> void:
	var t := _t0 + float(_n) / _sr
	var dt := float(Soundscape.CR) / _sr
	kit.begin()
	_air(t, dt)
	for key: String in _spans:
		_follow_span(key, t)
	for key: Variant in _order:
		var st: Dictionary = _state[key]
		_making = key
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
			"throng":
				_throng(st, r, dt)
			"drips":
				_drips(st, r, t, dt)
			"creaks":
				_creaks(st, r, t, dt)
			"works":
				_works(st, r, t, dt)
			"cracks":
				_cracks(st, t, dt)
			"keyed":
				_keyed(st, r, t, String(key))
			"chirps":
				_chirps(st, r, t)
			"chorus":
				_chorus(st, r, t)
			"ride":
				_ride_block(st, r, t, dt)
			"calls":
				_creatures_block(t, dt)
			"toll":
				_toll(st, r, t, dt)
	kit.run_bands()
	kit.run_eddies()
	kit.run_bubbles()
	if not bare:
		kit.run_space(_wet)
	# a drone is heard dry, after the space: a room's tail would smear one ear's tone into the other and lose its beat
	for key: Variant in _order:
		if String((_state[key]["r"] as Dictionary)["play"]) == "drone":
			_drone(_state[key], _state[key]["r"], t, String(key))
	if bare:
		_n += Soundscape.CR
		return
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
	# On a worker, a breath now and then: GDScript calls in a tight worker loop can starve the main thread (Format.breathe).
	if (_n / Soundscape.CR) % 16 == 0 and OS.get_thread_caller_id() != OS.get_main_thread_id():
		OS.delay_usec(0)


## Layer [param key] as loud as it is heard at [param t]: its volume by its span, on all it sounds through.
func _follow_span(key: String, t: float) -> void:
	var s: Dictionary = _spans[key]
	var g := float(s["gain"]) * Soundscape.span_gain(s["x"], t)
	_gains[key] = g
	for b: Variant in s["rung"]:
		if b is BlockVoices.Band:
			(b as BlockVoices.Band).vol = g
		else:
			(b as BlockVoices.Eddy).vol = g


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
	var lull := Soundscape.lull(float(w.get("lulls", Soundscape.LULLS)))
	st.merge({"level": float(w["level"]), "at": w.get("from"), "steep": lull.x, "floor": lull.y,
		"ref": maxf(float(r["least_ref"]), (float(_wind["breeze"]) + mean) / Winds.FULL), "low": _band_of(r["low"])})
	var shares: Array = r["eddies"]
	for i in shares.size():
		kit.eddy(float(shares[i]), float(r["eddy_drift"][i]), _rand() * 2.0 - 1.0, float(_tones.get(_making, 1.0)),
			float(_gains.get(_making, 1.0)))
	st["eddies"] = kit.eddies.slice(kit.eddies.size() - shares.size())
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
			for m: Variant in r["modes"]:
				var f := f0 * float(m[0])
				modes.append([_band(0, 3, f, float(m[1]), false), f, float(m[2])])
			st["modes"] = modes
		"moan":
			var tones: Array = []
			for tn: Variant in r["tones"]:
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
			for b: Variant in flaps + snaps:
				(b as BlockVoices.Band).steady = 0.0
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
	# (how far it dies away between its gusts: its lulls steepen what a speed makes of loudness and sink the floor under it)
	var c := _contrast * float(st["steep"])
	var floor := _floor * float(st["floor"])
	var ref := float(st["ref"])
	var rel := w / ref
	var top := float(r["fastest"])
	var size := sqrt(minf(ref, top))
	var low: BlockVoices.Band = st["low"]
	# Where it is heard: at the opening it gets in by, or louder on the side it blows from
	var at: Variant = st.get("at")
	var lean := float(r["lean"])
	var ears := _ears(float(at), float(r["width"])) if at != null else _pan(lean * _side)
	var rg := lvl * float(r["rush"]) * size * _ebb(rel, float(r["rush_ebb"]) * c, floor)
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
	for ed: BlockVoices.Eddy in eddies:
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
	var lg := lvl * float(r["rumble"]) * size * _ebb(rel, float(r["rumble_ebb"]) * c, floor * float(r["rumble_floor"]))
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
	var leaves: BlockVoices.Band = st["leaves"]
	var fl: Vector2 = st["fl"]
	var k := float(r["flutter"])
	fl.x += (_rand() * _rand() * 2.2 - fl.x) * k
	fl.y += (_rand() * _rand() * 2.2 - fl.y) * k
	st["fl"] = fl
	var lw := minf(_lag, 1.4)
	var lrel := _lag / float(st["ref"])
	leaves.fc = float(r["hz"][0]) + float(r["hz"][1]) * lw
	var depth := clampf(0.8 - 0.35 * lrel, 0.2, 0.8)
	var base := lvl * float(r["leaves"]) * size * _ebb(lrel, float(r["leaves_ebb"]) * _contrast * float(st["steep"]),
		_floor * float(st["floor"]))
	# leaves are all round: they lean with the wind, but less
	var le := _pan(float(r["leaves_lean"]) * _side) if st.get("at") == null else ears
	leaves.gl = base * (1.0 - depth + depth * fl.x) * le.x
	leaves.gr = base * (1.0 - depth + depth * fl.y) * le.y


## Rigging: a few thin tones that sing and rise in the gusts.
func _singing(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2) -> void:
	var sweep: Array = r["sweep"]
	var top := float(r["fastest"])
	for tone: Variant in st["tones"]:
		var b: BlockVoices.Band = tone[0]
		b.fc = float(tone[1]) * (float(sweep[0]) + float(sweep[1]) * minf(_speed, top)) * (1.0 + 0.01 * _turb)
		var tg := lvl * float(r["sings"]) * size * pow(smoothstep(float(r["gust"][0]), float(r["gust"][1]), rel),
			float(r["steep"]) * _contrast)
		var e := _pan(float(tone[2]) + 0.3 * _side) if st.get("at") == null else ears
		b.gl = tg * e.x
		b.gr = tg * e.y


## Eaves: a muffled rush that moans in a gust, and a whistle through a gap in a harder one - each a tone rising with the air.
func _moan(st: Dictionary, r: Dictionary, lvl: float, size: float, rel: float, ears: Vector2) -> void:
	var top := float(r["fastest"])
	for tone: Variant in st["tones"]:
		var b: BlockVoices.Band = tone[0]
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
			var flap: BlockVoices.Band = (st["flaps"] as Array)[k % 2]
			flap.fc = _drawn(fr["pitch"])
			flap.gl = ears.x
			flap.gr = ears.y
			flap.hit(2.0 * fg * hit, _drawn(fr["decay"]), _drawn(fr["attack"]), _sr)
		if hit > float(sr["over"]) and sg * hit > 1e-5:
			var snap: BlockVoices.Band = (st["snaps"] as Array)[k % 2]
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
	for mode: Variant in st["modes"]:
		var b: BlockVoices.Band = mode[0]
		b.fc = float(mode[1]) * (1.0 + float(r["rise"]) * minf(_speed, top) + 0.01 * _turb)
		var tg := lvl * float(mode[2]) * float(r["level"]) * size * pow(smoothstep(float(r["gust"][0]), float(r["gust"][1]), rel),
			float(r["steep"]) * _contrast)
		b.gl = tg * ears.x
		b.gr = tg * ears.y


# --- the water --------------------------------------------------------------------------------------


func _make_water(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	st.merge({"size": float(x["size"]), "far": float(x["distance"]), "travel": float(x.get("travel", 0.0)),
		"next": _drawn(r["first"]), "waves": [], "ph": Vector2(_rand() * TAU, _rand() * TAU), "plinks": []})
	var bands: Dictionary = r["bands"]
	if String(r["play"]) == "breakers":
		st["body"] = _band_of(bands["body"])
		st["roar"] = _band_of(bands["roar"])
		st["fizz"] = _band_of(bands["fizz"])
		_place(st, x, [st["body"], st["roar"], st["fizz"]])
		st["heard_at"] = Vector2(float(st["side"]), float(st["side"]))
		return
	st["swell"] = _band_of(bands["swell"])
	st["wash"] = _band_of(bands["wash"])
	st["slaps"] = [_band_of(bands["slap"]), _band_of(bands["slap"])]
	# broad and unpulsed: the water running back off the hull, not a sound of its own
	st["sloshes"] = [_band_of(bands["slosh"]), _band_of(bands["slosh"])]
	for b: Variant in (st["slaps"] as Array) + (st["sloshes"] as Array):
		(b as BlockVoices.Band).steady = 0.0
	var spray := _band_of(bands["spray"])
	spray.steady = 0.0
	st["spray"] = spray
	_place(st, x, [st["swell"], st["wash"]], (st["slaps"] as Array) + (st["sloshes"] as Array) + [spray])
	st["k"] = 0


## Waves breaking on a shore: each gathers, breaks, and washes away; the next often arrives before the last is gone. Each breaks
## somewhere along the shore's spread and runs along it as it breaks and washes (its `travel`), and the water is heard where the
## waves sounding are, each by how loud it is: the body and roar where its swell is, the fizz where it breaks.
func _breakers(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var size := float(st["size"])
	var side := float(st["side"])
	var spread := float(st["spread"])
	var far := float(st["far"])
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), far)
	var dull := lerpf(float(r["dull"][0]), float(r["dull"][1]), far)
	var c := _contrast
	var waves: Array = st["waves"]
	if t >= float(st["next"]):
		var amp := _drawn(r["big"]) * (float(r["scale"][0]) + float(r["scale"][1]) * size)
		if _rand() < float(r["rare"]):
			amp = minf(float(r["rare_most"]), amp * float(r["rare_by"]))
		var d := {"t0": t, "build": _drawn(r["build"]), "brk": _drawn(r["brk"]), "wash": _drawn(r["wash"])
			* (float(r["wash_size"][0]) + float(r["wash_size"][1]) * size), "amp": amp, "p0": side, "p1": side}
		# where along the shore it breaks - toward one end - and how far it runs toward the other
		if spread > 0.0:
			var end := 1.0 if _rand() < 0.5 else -1.0
			var p0 := side + end * spread * _range(0.2, 1.0)
			d["p0"] = p0
			d["p1"] = clampf(p0 - end * float(st["travel"]) * 2.0 * spread * _range(0.6, 1.0), side - spread, side + spread)
		waves.append(d)
		st["next"] = t + lerpf(float(r["every"][0]), float(r["every"][1]), size) * _drawn(r["every_by"])
	var body := 0.0
	var bright := 0.0
	var fizz := 0.0
	var at_body := 0.0               # where the waves are heard, each by how loud it is: its swell, and where it breaks
	var at_fizz := 0.0
	var keep: Array = []
	for d: Dictionary in waves:
		var tau := t - float(d["t0"])
		var a := float(d["amp"])
		var build := float(d["build"])
		var brk := float(d["brk"])
		var wash := float(d["wash"])
		var bw := 0.0
		var fw := 0.0
		if tau < build:
			var u := tau / build
			bw = a * 0.45 * u * u
			bright += a * 0.15 * u
		elif tau < build + brk:
			var v := (tau - build) / brk
			bw = a * (0.45 + 0.55 * v)
			bright += a * (0.15 + 0.85 * v)
			fw = a * 0.7 * v
		else:
			var x := tau - build - brk
			bw = a * exp(-x / (wash * 0.3))
			bright += a * exp(-x / (wash * 0.22))
			fw = a * 0.7 * exp(-x / wash)
			if x > wash * 4.0:
				continue
		var p := lerpf(float(d["p0"]), float(d["p1"]), smoothstep(0.0, 1.0, (tau - build) / (brk + 0.5 * wash)))
		body += bw
		fizz += fw
		at_body += bw * p
		at_fizz += fw * p
		keep.append(d)
	st["waves"] = keep
	# A breaker holds: the water heard follows the waves up at once and lets go slowly, so a wash falls back to half or so before
	# the next set rather than to the bed
	var raw := body
	var held := float(st.get("held", body))
	held += (body - held) * (1.0 - exp(-dt / (float(r["hold"][0]) if body > held else float(r["hold"][1]))))
	st["held"] = held
	body = held
	var bed := float(r["bed"][0]) + float(r["bed"][1]) * size
	var ph: Vector2 = st["ph"]
	bed *= 1.0 + 0.2 * sin(0.21 * t + ph.x) + 0.12 * sin(0.53 * t + ph.y) + 0.1 * sin(0.083 * t + ph.x * 1.7)
	# the bed is the whole shore, heard where the sea is; the waves over it where they are. Followed as the levels are held, so a
	# wave's place lets go as its sound does
	var heard_at: Vector2 = st["heard_at"]
	var to := Vector2((at_body + bed * side) / (raw + bed), at_fizz / fizz if fizz > 1e-4 else heard_at.y)
	heard_at.x += (to.x - heard_at.x) * (1.0 - exp(-dt / float(r["hold"][0])))
	heard_at.y += (to.y - heard_at.y) * (1.0 - exp(-dt / float(r["hold"][0])))
	st["heard_at"] = heard_at
	var e := _placed(heard_at.x)
	var ef := _placed(heard_at.y)
	var bb: BlockVoices.Band = st["body"]
	var rr: BlockVoices.Band = st["roar"]
	var fz: BlockVoices.Band = st["fizz"]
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
	fz.gl = fg * ef.x
	fz.gr = fg * ef.y
	# the wash's bubbles, a few for every fizz, where it fizzes
	var rate := float(r["bubbles"]) * fizz * near
	if _rand() < rate * dt:
		_bubble(_drawn(r["bubble_hz"]) * dull, _drawn(r["bubble_decay"]), _drawn(r["bubble_rise"]),
			float(r["bubble"]) * near * _hard(float(r["bubble_hard"])),
			_scatter(heard_at.y, float(r["bubble_wander"]), spread * 0.5))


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
	var sw: BlockVoices.Band = st["swell"]
	var wash: BlockVoices.Band = st["wash"]
	sw.fc = float(r["swell_hz"])
	var sg := float(r["swell"]) * near * (0.4 + 0.6 * rough) * 0.6 * _ebb(swell / 0.6, c, _floor * 1.4)
	# the swell is all round, leaning a little to the side the water is on, as its wash does
	sw.gl = sg * (0.7 + 0.3 * e.x)
	sw.gr = sg * (0.7 + 0.3 * e.y)
	wash.fc = float(r["wash_hz"]) * dull
	var wg := float(r["wash"]) * near * (0.3 + 0.7 * rough) * 0.5 * _ebb(swell / 0.6, 1.5 * c, _floor * 1.4)
	wash.gl = wg * (0.7 + 0.3 * e.x)
	wash.gr = wg * (0.7 + 0.3 * e.y)
	if t >= float(st["next"]):
		var amp := _drawn(r["slap_amp"]) * (0.45 + 0.55 * rough)
		var k := int(st["k"])
		st["k"] = k + 1
		var slap: BlockVoices.Band = (st["slaps"] as Array)[k % 2]
		var slosh: BlockVoices.Band = (st["sloshes"] as Array)[k % 2]
		var side := _scatter(float(st["side"]), float(r["slap_wander"]), float(st["spread"]))
		slap.fc = _drawn(r["slap_hz"]) * float(r["slap_by"]) * dull
		slap.gl = side.x
		slap.gr = side.y
		slap.strike(amp * _snap * float(r["slap"]) * near, _drawn(r["slap_decay"]), float(r["slap_attack"]), _sr)
		# The wash after it, under it: the slap's real peak is about twice `amp * near` (see [method BlockVoices.Band.strike]),
		# and this comes to about half of that once its wider band is counted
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
			var spray: BlockVoices.Band = st["spray"]
			spray.gl = 1.0
			spray.gr = 1.0
			spray.strike(float(r["spray_level"]) * near * amp, float(r["spray_decay"]), float(r["spray_attack"]), _sr)
		var gap := _drawn(r["gap"]) / (0.7 + 0.6 * size) / (1.0 + 0.5 * _gust)
		st["next"] = t + gap
	var due: Array = []
	for p: Variant in st["plinks"]:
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
	var hiss: BlockVoices.Band = st["hiss"]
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
		var b: BlockVoices.Band = drops[k % drops.size()]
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
	st.merge({"size": float(f["size"]), "far": float(f["distance"]), "roar": _band_of(bands["roar"]),
		"hiss": _band_of(bands["hiss"]), "flame": 0.0, "flick": 0.0, "next": _drawn(r["first"]), "k": 0, "crackles": [],
			"follow": 0})
	for i in int(r["crackles"]):
		var b := _band_of(bands["crackle"])
		b.steady = 0.0
		(st["crackles"] as Array).append(b)
	_place(st, f, [st["roar"], st["hiss"]], st["crackles"])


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
	var roar: BlockVoices.Band = st["roar"]
	var rh: Array = r["roar_hz"]
	roar.fc = (float(rh[0]) + float(rh[1]) * size) * (1.0 + float(rh[2]) * _gust)
	var rg := float(r["roar"]) * near * size * fan * (float(r["roar_flame"][0]) + float(r["roar_flame"][1]) * flame)
	roar.gl = rg * e.x
	roar.gr = rg * e.y
	var hiss: BlockVoices.Band = st["hiss"]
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
		var b: BlockVoices.Band = crackles[k % crackles.size()]
		var pop := _rand() < float(r["pop_odds"])
		b.fc = (_drawn(r["pop_hz"]) if pop else exp(_range(log(float(r["crack_hz"][0])), log(float(r["crack_hz"][1]))))) * dull
		b.q = float(r["pop_q"]) if pop else float(r["crack_q"])
		var side := _scatter(float(st["side"]), float(r["wander"]), float(st["spread"]))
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


# --- the drone --------------------------------------------------------------------------------------


func _make_drone(st: Dictionary, x: Dictionary) -> void:
	st.merge({"size": float(x["size"]), "pitch": float(x["pitch"]), "beat": float(x["beat"]), "swell": float(x["swell"]),
		"ebb": float(x["ebb"]), "at": _rand() * TAU, "drift": _rand() * TAU, "amp": -1.0,
		"circle": float(x.get("circle", 0.0)), "orbit": float(x.get("orbit", 0.0)), "steps": float(x.get("steps", 0.0)),
		"turn": _rand() * TAU, "pace": _rand() * TAU, "ratio": 1.0, "to": 1.0, "next": 0.0, "ears": Vector2.ONE,
		"rng": (hash([_seed, "drone", _making]) & 0x7FFFFFFF) | 1,
		"ph": PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])})
	_bubbled = true


## A drone, straight into the block: in each ear a sine at its root, the left half its beat under and the right half over (the
## two beat inside the head), its octave and fifth faint over it, driven softly round; its loudness swells and ebbs on two slow
## waves that never line up, eased across the block.
func _drone(st: Dictionary, r: Dictionary, t: float, key: String) -> void:
	var swell := float(st["swell"])
	var at := float(st["at"])
	var s := 0.7 * (0.5 + 0.5 * sin(TAU * t / swell + at)) + 0.3 * (0.5 + 0.5 * sin(TAU * t / (swell * 2.618) + at * 1.7))
	s = smoothstep(0.0, 1.0, s)
	var amp := float(r["peak"]) * float(st["size"]) * float(_gains.get(key, 1.0)) * (1.0 - float(st["ebb"]) * (1.0 - s))
	var amp0 := float(st["amp"])
	if amp0 < 0.0:
		amp0 = amp
	st["amp"] = amp
	_drone_step(st, t)
	var ears0: Vector2 = st["ears"]
	var ears := _drone_orbit(st, t)
	var dull := 1.0 - 0.5 * float(st["behind"])
	var f := float(st["pitch"]) * float(st["ratio"]) * float(_tones.get(key, 1.0)) \
		* (1.0 + float(r["wander"]) * sin(TAU * t / (swell * 1.9) + float(st["drift"])))
	var half := float(st["beat"]) * 0.5
	var ph: PackedFloat64Array = st["ph"]
	var steps := PackedFloat64Array([f - half, f + half, 2.0 * (f - half), 2.0 * (f + half), 1.5 * (f - half), 1.5 * (f + half)])
	for k in 6:
		steps[k] = TAU * steps[k] / _sr
	var oct := float(r["octave"]) * dull
	var fifth := float(r["fifth"]) * dull
	var de := (ears - ears0) / float(Soundscape.CR)
	var drive := float(r["drive"])
	var norm := 1.0 / tanh(drive)
	var da := (amp - amp0) / float(Soundscape.CR)
	var p0 := ph[0]
	var p1 := ph[1]
	var p2 := ph[2]
	var p3 := ph[3]
	var p4 := ph[4]
	var p5 := ph[5]
	for i in Soundscape.CR:
		var a := (amp0 + da * float(i)) * norm
		var e := ears0 + de * float(i)
		_bl[i] += a * e.x * tanh(drive * (sin(p0) + oct * sin(p2) + fifth * sin(p4)))
		_br[i] += a * e.y * tanh(drive * (sin(p1) + oct * sin(p3) + fifth * sin(p5)))
		p0 += steps[0]
		p1 += steps[1]
		p2 += steps[2]
		p3 += steps[3]
		p4 += steps[4]
		p5 += steps[5]
	st["ph"] = PackedFloat64Array([fmod(p0, TAU), fmod(p1, TAU), fmod(p2, TAU), fmod(p3, TAU), fmod(p4, TAU), fmod(p5, TAU)])


## The drone's place round the head now: where its orbit has turned to (its pace wandering on two slow waves, never even), as
## the two ears' gains (equal power, 1 each in the middle), and how far behind it is (0-1: it dulls there, kept in `behind`).
func _drone_orbit(st: Dictionary, t: float) -> Vector2:
	st["behind"] = 0.0
	var circle := float(st["circle"])
	var orbit := float(st["orbit"])
	if circle <= 0.0 or orbit <= 0.0:
		st["ears"] = Vector2.ONE
		return Vector2.ONE
	var pace := float(st["pace"])
	var speed := 1.0 + 0.45 * sin(TAU * t / (circle * 3.7) + pace) + 0.25 * sin(TAU * t / (circle * 1.3) + pace * 2.3)
	var turn := float(st["turn"]) + TAU * float(Soundscape.CR) / _sr / circle * speed
	st["turn"] = fmod(turn, TAU)
	var side := sin(turn) * orbit
	st["behind"] = maxf(0.0, -cos(turn)) * orbit
	var ears := Vector2(cos((side + 1.0) * PI * 0.25), sin((side + 1.0) * PI * 0.25)) * sqrt(2.0)
	st["ears"] = ears
	return ears


## The drone's note: held a while, then a glide, eased in and out over a drawn time, to another of [constant
## Soundscape.DRONE_STEPS] (never the one it is on), then held again - each hold and glide its own length. Its own dice, so a
## step changes nothing else in the place.
func _drone_step(st: Dictionary, t: float) -> void:
	var steps := float(st["steps"])
	if steps > 0.0 and t >= float(st["next"]):
		var rng := RandomNumberGenerator.new()
		rng.seed = int(st["rng"])
		if float(st["next"]) > 0.0:
			var from := float(st["to"])
			var total := 0.0
			for o: Array in Soundscape.DRONE_STEPS:
				total += 0.0 if is_equal_approx(float(o[0]), from) else float(o[1])
			var pick := rng.randf() * total
			for o: Array in Soundscape.DRONE_STEPS:
				if is_equal_approx(float(o[0]), from):
					continue
				pick -= float(o[1])
				if pick <= 0.0:
					st["to"] = float(o[0])
					break
			st["from"] = float(st["ratio"])
			st["glide_at"] = t
			st["glide"] = rng.randf_range(Soundscape.DRONE_GLIDE.x, Soundscape.DRONE_GLIDE.y)
		var wait := lerpf(Soundscape.DRONE_WAIT.x, Soundscape.DRONE_WAIT.y, steps)
		st["next"] = t + float(st.get("glide", 0.0)) + wait * (0.4 + 1.2 * rng.randf())
		st["rng"] = rng.randi() | 1
	if st.has("glide_at"):
		var k := smoothstep(0.0, 1.0, (t - float(st["glide_at"])) / float(st["glide"]))
		var from := float(st["from"])
		st["ratio"] = from * pow(float(st["to"]) / from, k)


# --- the stream -------------------------------------------------------------------------------------


func _make_stream(st: Dictionary, r: Dictionary, s: Dictionary) -> void:
	var bands: Dictionary = r["bands"]
	st.merge({"size": float(s["size"]), "far": float(s["distance"]), "burble": _band_of(bands["burble"]),
		"low": _band_of(bands["low"]), "next": 0.0, "mod": 0.0})
	_place(st, s, [st["burble"], st["low"]])


## Running water: a burble wandering in pitch and level, a low wash, and the babble - bubbles, many a second, each its own size.
func _stream(st: Dictionary, r: Dictionary, dt: float) -> void:
	var size := float(st["size"])
	var e: Vector2 = st["ears"]
	var near := lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"]))
	var mod := float(st["mod"]) + (_rand() * 2.0 - 1.0 - float(st["mod"])) * float(r["mod"])
	st["mod"] = mod
	var bb: BlockVoices.Band = st["burble"]
	var bh: Array = r["burble_hz"]
	bb.fc = float(bh[0]) + float(bh[1]) * size + float(bh[2]) * mod
	var bg := float(r["burble"]) * near * (float(r["burble_size"][0]) + float(r["burble_size"][1]) * size) \
		* (float(r["burble_mod"][0]) + float(r["burble_mod"][1]) * mod)
	var be: Array = r["burble_ears"]
	bb.gl = bg * (float(be[0]) + float(be[1]) * e.x)
	bb.gr = bg * (float(be[0]) + float(be[1]) * e.y)
	var low: BlockVoices.Band = st["low"]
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
			_scatter(float(st["side"]), float(r["wander"]), float(st["spread"])))


# --- what drips and what gives ---------------------------------------------------------------------


## Hundreds of one thing at once ([constant Soundscape.THRONGS]): so many of them told apart as an ear can ([method voices_of]),
## each at a depth between its nearest and its farthest, a side, a pitch and a swell of its own.
func _make_throng(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	var many := float(x["many"])
	var n := voices_of(r, many)
	var bands: Array = []
	var voices: Array = []
	var thin := int(r["thin"])
	for k in n:
		var moans := thin > 0 and k % thin == thin - 1
		var deep := (float(k) + _rand()) / float(n)
		var high := _rand()
		var b := _band(int(r["src"]), int(r["mode"]), 400.0, float(r["moan_q"]) if moans else float(r["q"]), false)
		bands.append(b)
		voices.append({"b": b, "deep": deep, "hz": exp(lerpf(log(float(r["hz"][0])), log(float(r["hz"][1])), high)),
			"side": _range(-1.0, 1.0), "moans": moans, "swell": _drawn(r["swell"]), "to": _rand(), "at": _rand(),
				"slow": _rand()})
	st.merge({"voices": voices, "size": float(x["size"]), "far": float(x["distance"]), "share": many / float(n),
		"loud": pow(many / 8.0, float(r["more"])) / sqrt(float(n))})
	_place(st, x, bands)


## How many of [param many] are told apart, as recipe [param r] says.
static func voices_of(r: Dictionary, many: float) -> int:
	return clampi(roundi(float(r["voices"][0]) + float(r["voices"][1]) * log(maxf(many, 1.0)) / log(2.0)), 2,
		mini(int(r["most"]), maxi(int(many), 2)))


func _throng(st: Dictionary, r: Dictionary, dt: float) -> void:
	var size := float(st["size"])
	var far := float(st["far"])
	# (many standing for one swell apart from each other, so the more each stands for the less it is heard to)
	var deep := float(r["deep"]) / (1.0 + float(r["steady"]) * log(maxf(float(st["share"]), 1.0)))
	var loud := float(r["level"]) * float(r["gain"]) * float(st["loud"]) * (0.25 + 0.75 * size) * (1.0 + 0.35 * _gust)
	for v: Dictionary in st["voices"]:
		# a swell of its own: toward a level it draws, eased twice, another drawn each time it is nearly there
		var u := 1.0 - exp(-dt * 4.0 / float(v["swell"]))
		v["slow"] = float(v["slow"]) + (float(v["to"]) - float(v["slow"])) * u
		v["at"] = float(v["at"]) + (float(v["slow"]) - float(v["at"])) * u
		if absf(float(v["to"]) - float(v["slow"])) < 0.06:
			v["to"] = _rand()
		var off := clampf(far * 0.7 + float(v["deep"]) * 0.6, 0.0, 1.0)
		var swells := 1.0 - deep + deep * 1.7 * float(v["at"])
		var g := loud * lerpf(float(r["near"][0]), float(r["near"][1]), off) * swells
		if bool(v["moans"]):
			g *= float(r["moan"]) * (0.2 + 1.6 * float(v["at"]) * float(v["at"]))
		var b: BlockVoices.Band = v["b"]
		b.fc = float(v["hz"]) * lerpf(float(r["dull"][0]), float(r["dull"][1]), off) * (0.8 + 0.45 * float(v["at"]) + 0.2 * _gust)
		var ears := _placed(clampf(float(st["side"]) * (1.0 - float(st["spread"])) + float(v["side"]) * float(st["spread"])
			/ Soundscape.SPREAD,
			-1.0, 1.0))
		b.gl = g * ears.x
		b.gr = g * ears.y


func _make_drips(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	_bubbled = true
	var size := float(x["size"])
	var slow := lerpf(float(r["every"][1]), float(r["every"][0]), float(x["often"]))
	var spots: Array = []
	for k in maxi(1, roundi(lerpf(float(r["spots"][0]), float(r["spots"][1]), size))):
		var every := slow * _range(0.6, 1.7)
		spots.append({"every": every, "next": _t0 + _rand() * every,
			"hz": exp(_range(log(float(r["hz"][0])), log(float(r["hz"][1]))))
			* lerpf(1.25, 0.8, size), "loud": _range(0.45, 1.0), "ears": _scatter(float(st["side"]), float(r["wander"]),
			float(st["spread"]))})
	st.merge({"spots": spots, "far": float(x["distance"])})


## Water dripping: each place at its own beat, a drop now and then late or early, each the tick it lands with and the bubble it
## shuts under it, rising as it closes.
func _drips(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var near := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"]))
	for spot: Dictionary in st["spots"]:
		if t + dt <= float(spot["next"]):
			continue
		spot["next"] = t + float(spot["every"]) * _range(0.82, 1.2)
		if r.has("run"):
			# (several close together, then none for a while)
			var more := int(spot.get("more", 0))
			more = more - 1 if more > 0 else roundi(_drawn(r["run"]))
			spot["more"] = more
			if more > 0:
				spot["next"] = t + _drawn(r["gap"])
		var g := near * float(spot["loud"]) * _hard(0.4)
		var hz := float(spot["hz"]) * _range(0.94, 1.07)
		var ears: Vector2 = spot["ears"]
		_bubble(hz * float(r["tick_hz"]), float(r["tick_ring"]), 0.0, g * float(r["tick"]), ears, 0.0001)
		_bubble(hz, _drawn(r["ring"]), _drawn(r["rise"]), g, ears, 0.002)
		_bubble(hz * float(r["under_hz"]), _drawn(r["ring"]) * 1.6, 0.0, g * float(r["under"]), ears, 0.004)


func _make_creaks(st: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	_bubbled = true
	st.merge({"size": float(x["size"]), "often": float(x["often"]), "far": float(x["distance"]), "next": _t0 + _range(0.5, 5.0),
		"upto": -1.0})


## Something giving under a weight: it sticks and slips, each slip ringing the body it is in, and the slips come slower as it
## comes to rest. A large thing groans low and long, a small one squeaks.
func _creaks(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var size := float(st["size"])
	if t >= float(st["next"]):
		var long := lerpf(float(r["long"][0]), float(r["long"][1]), size) * _range(0.5, 1.6)
		st["begun"] = t
		st["upto"] = t + long
		st["slip"] = 0.0
		st["fast"] = _drawn(r["slips"]) * lerpf(1.6, 0.7, size)
		st["slows"] = _drawn(r["slows"])
		st["loud"] = _range(0.35, 1.0)
		st["body"] = pow(2.0, lerpf(float(r["octaves"][0]), float(r["octaves"][1]), size) + _range(-0.25, 0.25))
		st["at"] = _scatter(float(st["side"]), float(r["wander"]), float(st["spread"]))
		st["next"] = t + long + lerpf(float(r["every"][1]), float(r["every"][0]), float(st["often"])) * _range(0.35, 1.8)
	if t >= float(st["upto"]):
		return
	var u := (t - float(st["begun"])) / (float(st["upto"]) - float(st["begun"]))
	var slip := float(st["slip"]) + dt * float(st["fast"]) * lerpf(1.0, float(st["slows"]), u) * _range(0.7, 1.3)
	if slip >= 1.0:
		slip = fmod(slip, 1.0)
		var g := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"])) * float(st["loud"]) \
			* pow(sin(PI * clampf(u * 0.94 + 0.05, 0.0, 1.0)), 0.7) * _hard(0.35)
		var bend := lerpf(1.06, 0.94, u)
		for m: Array in r["modes"]:
			_bubble(float(m[0]) * float(st["body"]) * bend, float(m[2]), 0.0, g * float(m[1]), st["at"], 0.0006)
	st["slip"] = slip


func _make_keyed(st: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	_bubbled = true
	var says := MorseCode.keyed(String(x["says"]))
	var one := MorseCode.dot(float(x["speed"]))
	st.merge({"says": says, "dot": one, "every": says.length * one + float(x["rest"]) + MorseCode.WORD * one,
		"pitch": float(x["pitch"]), "size": float(x["size"]), "far": float(x["distance"])})


## A message in Morse, over and over: where it has got to is the show's time and nothing kept, so it goes on unbroken wherever it
## is begun from or heard from.
func _keyed(st: Dictionary, r: Dictionary, t: float, key: String) -> void:
	var tone := MorseCode.tone(st["says"], float(st["dot"]), float(st["pitch"]) * float(_tones.get(key, 1.0)),
		fposmod(t, float(st["every"])), Soundscape.CR, _sr)
	if tone.is_empty():
		return
	var g := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"])) * float(st["size"]) \
		* float(_gains.get(key, 1.0))
	var ears: Vector2 = (st["ears"] as Vector2) * g
	for i in Soundscape.CR:
		_bl[i] += tone[i] * ears.x
		_br[i] += tone[i] * ears.y


func _make_works(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	_bubbled = true
	var kinds: Array = r["kinds"]
	var weights := PackedFloat32Array()
	var sum := 0.0
	for k: Dictionary in kinds:
		sum += float(k["weight"])
		weights.append(sum)
	var parts: Array = r["parts"]
	var beat := float(x["beat"])
	var voices: Array = []
	for i in maxi(1, roundi(lerpf(float(r["voices"][0]), float(r["voices"][1]), float(x["size"])))):
		var which := mini(weights.bsearch(_rand() * sum), kinds.size() - 1)
		var every := beat * float(parts[mini(int(_rand() * parts.size()), parts.size() - 1)])
		voices.append({"kind": kinds[which], "every": every, "at": floorf(_rand() * float(r["steps"])) / float(r["steps"]) * beat,
			"tune": pow(2.0, _range(-0.35, 0.35)), "loud": _range(0.35, 1.0), "upto": -1.0,
			"ears": _scatter(float(st["side"]), float(r["wander"]), float(st["spread"]))})
	st.merge({"voices": voices, "far": float(x["distance"])})


## Machines keeping time: each struck when its own part of the show's beat comes round, so what is seen to the same beat is heard
## with it. One that lets go steam goes on breathing a moment after.
func _works(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var near := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), float(st["far"]))
	if r.has("rounds"):
		# (played so long, swelling and dying away, then rested)
		var on := float(r["rounds"][0])
		var at := fposmod(t, on + float(r["rounds"][1]))
		near *= smoothstep(0.0, on * 0.35, at) * (1.0 - smoothstep(on * 0.75, on, at))
	for v: Dictionary in st["voices"]:
		var kind: Dictionary = v["kind"]
		var ears: Vector2 = v["ears"]
		var g := near * float(v["loud"])
		if floorf((t + dt - float(v["at"])) / float(v["every"])) > floorf((t - float(v["at"])) / float(v["every"])):
			var hard := _hard(0.2)
			for m: Array in kind["modes"]:
				_bubble(float(m[0]) * float(v["tune"]), float(m[2]), 0.0, g * float(m[1]) * hard, ears, 0.0004 + _rand()
					* float(r["loose"]))
			v["upto"] = t + float(kind["puff"])
		if t < float(v["upto"]):
			var left := (float(v["upto"]) - t) / float(kind["puff"])
			for i in 3:
				_bubble(_range(2200.0, 7600.0), 0.0016, 0.0, g * 0.16 * left, ears, _rand() * 0.002)


# The moments a pane breaks by, all drawn before it is heard: one snap, and the splintering that is a part of it.
func _make_glass(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	_bubbled = true
	var at := float(x["at"])
	var near := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), float(x["distance"])) \
		* lerpf(0.5, 1.0, float(x["size"]))
	var struck: Array = []
	for m: Array in r["snap"]:
		struck.append({"t": at, "hz": float(m[0]) * _range(0.94, 1.07), "loud": near * float(m[1]), "ring": float(m[2])})
	for k in int(_drawn(r["ticks"])):
		var after := pow(_rand(), 2.2)
		struck.append({"t": at + after * float(r["runs"]), "hz": _drawn(r["tick_hz"]),
			"loud": near * 0.35 * (1.0 - after * 0.7) * _range(0.3, 1.0), "ring": _drawn(r["tick_ring"])})
	struck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	for s: Dictionary in struck:
		s["ears"] = _scatter(float(st["side"]), float(r["wander"]), float(st["spread"]))
	st.merge({"struck": struck, "next": 0})


## What of a pane breaking falls in the block from [param t].
func _cracks(st: Dictionary, t: float, dt: float) -> void:
	var struck: Array = st["struck"]
	while int(st["next"]) < struck.size() and float(struck[int(st["next"])]["t"]) < t + dt:
		var s: Dictionary = struck[int(st["next"])]
		st["next"] = int(st["next"]) + 1
		if float(s["t"]) >= t:
			_bubble(float(s["hz"]), float(s["ring"]), 0.0, float(s["loud"]), s["ears"], 0.0001)


# --- the ride ---------------------------------------------------------------------------------------


func _make_ride(st: Dictionary, r: Dictionary, x: Dictionary) -> void:
	st.merge({"level": float(x["level"]), "row": Rides.ON[String(_ride["on"])],
		"rumble": _band(1, 0, float(r["rumble"]), 0.7, false), "k": 0, "rattle": []})
	for k: Variant in ["knock", "knock_ring", "clack", "bump", "bump_ring"]:
		st[k] = _pair(r[k])
	if float(r["roll"]) > 0.0:
		st["roll"] = _band(0, 1, float(r["roll"]), 0.6, true)
	# struck, in turn, so a tail still rings when the next knock lands
	for part: Variant in ["thumps", "ticks"]:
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
	var rumble: BlockVoices.Band = st["rumble"]
	var rg := float(r["low"]) * lv * (0.3 + 0.7 * shake)
	rumble.gl = rg
	rumble.gr = rg
	if st.has("roll"):
		var roll: BlockVoices.Band = st["roll"]
		var og := float(r["rolls"]) * lv * speed * (0.5 + 0.5 * shake)
		roll.gl = og
		roll.gr = og
	var thumps: Array = st["thumps"]
	var ticks: Array = st["ticks"]
	for j: Variant in Rides.jolts(_ride, t, t + dt):
		var kind := int(j[2])
		var s := (j[1] as Vector3).length()
		var k := int(st["k"])
		st["k"] = k + 1
		var thump: BlockVoices.Band = thumps[k % thumps.size()]
		var tick: BlockVoices.Band = ticks[k % ticks.size()]
		var side := _pan(_range(-0.25, 0.25))
		for b: Variant in [thump, tick]:
			(b as BlockVoices.Band).gl = side.x
			(b as BlockVoices.Band).gr = side.y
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
				var thud: BlockVoices.Band = st["thud"]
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
	for rt: Variant in st["rattle"]:
		if float(rt[0]) >= t + dt:
			left.append(rt)
			continue
		var k := int(st["k"])
		st["k"] = k + 1
		var tick: BlockVoices.Band = ticks[k % ticks.size()]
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
	# how much of the time each is quiet: how often a cricket rests between its songs, how long a chorus does between its swells
	# (none told: as its kind's recipe has it)
	var rests := float(i.get("rests", r["rest_odds"]))
	st["rests"] = rests
	st["name"] = _making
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
			"hold": _drawn(r["hold"]) / pace, "fall": float(r["fall"]) / pace, "rest": _drawn(r["rest"]) / pace * rests
				/ float(r["rest_odds"])})
	st["cicadas"] = bands


## Crickets: each sings a while, then rests; a chirp is a few short tone pulses, chirp after chirp.
func _chirps(st: Dictionary, r: Dictionary, t: float) -> void:
	var strength := float(st["strength"])
	var body := -1
	for d: Dictionary in st["crickets"]:
		body += 1
		# each sings a while, then rests
		if t >= float(d["sing"]):
			d["sing"] = t + _drawn(r["sings"])
			d["rest_until"] = t + (_drawn(r["rest"]) if _rand() < float(st["rests"]) else 0.0)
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
		var ears: Vector2 = d["ears"]
		if _earshot != null and not q.is_empty():
			ears = _earshot.heard(t, "insects", String(st["name"]), body).ears
		for at: Variant in q:
			if t >= float(at):
				_bubble(float(d.get("f_now", d["f"])), float(r["decay"]), 0.0, float(r["level"]) * strength * float(d["amp"]),
					ears,
					float(r["attack"]))
			else:
				left.append(at)
		d["queue"] = left


## Cicadas: two groups swelling and fading in turn, each a chorus of broad pulsing bands.
func _chorus(st: Dictionary, r: Dictionary, t: float) -> void:
	var strength := float(st["strength"])
	var body := -1
	for d: Dictionary in st["cicadas"]:
		body += 1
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
			d["rest"] = _drawn(r["rest"]) * float(st["rests"]) / float(r["rest_odds"])
		var voices: Array = d["voices"]
		var gg := float(r["level"]) * strength * g / sqrt(float(voices.size()))
		var from := Vector2.ONE
		if _earshot != null and g > 0.0:
			from = _earshot.heard(t, "insects", String(st["name"]), body).ears
		for v: Variant in voices:
			var e: Vector2 = (v as Dictionary)["ears"] if _earshot == null else from
			var b: BlockVoices.Band = (v as Dictionary)["band"]
			b.gl = gg * e.x
			b.gr = gg * e.y


# --- what a part rings with --------------------------------------------------------------------------


## A bubble of the part being made ([method BlockVoices.bubble]), at its tone and its volume: a sine at [param f] Hz that rises as
## it dies, decaying over [param decay] seconds while its pitch climbs by [param rise] (a fraction) over that time. A chirp is one
## that does not rise.
func _bubble(f: float, decay: float, rise: float, amp: float, ears: Vector2, attack := 0.0004) -> void:
	kit.bubble(f * float(_tones.get(_making, 1.0)), decay, rise, amp * float(_gains.get(_making, 1.0)), ears, attack)


# --- the bells ----------------------------------------------------------------------------------------


func _make_bell(st: Dictionary, x: Dictionary) -> void:
	_place(st, x, [])
	# (what was struck before the place is first heard may be humming still)
	st.merge({"x": x, "upto": _t0 - BELL_HUMS, "due": PackedVector2Array(), "ringing": [], "salt": bell_salt(_seed, _making)})


## What the strokes of the bell of layer [param key] are drawn with in a place numbered [param seed].
static func bell_salt(seed: int, key: String) -> int:
	return hash([seed, key])


## How long a stroke may hum on (s), and how far ahead its ringings are drawn.
const BELL_HUMS := 30.0
const BELL_AHEAD := 60.0


## A bell over the block: each stroke that has begun read from the one stroke it has ([StruckBell], made as the first is due), a
## harder one louder, in the ears of where it hangs.
func _toll(st: Dictionary, r: Dictionary, t: float, dt: float) -> void:
	var x: Dictionary = st["x"]
	var ringing: Array = st["ringing"]
	if t + dt > float(st["upto"]):
		var due: PackedVector2Array = st["due"]
		due.append_array(Soundscape.strokes_of(x, int(st["salt"]), float(st["upto"]), t + dt + BELL_AHEAD))
		st["due"] = due
		st["upto"] = t + dt + BELL_AHEAD
	var due: PackedVector2Array = st["due"]
	var begun := 0
	while begun < due.size() and due[begun].x < t + dt:
		ringing.append([(due[begun].x - _t0) * _sr, lerpf(float(r["hard"][0]), float(r["hard"][1]), due[begun].y)])
		begun += 1
	if begun > 0:
		st["due"] = due.slice(begun)
	if ringing.is_empty():
		return
	var far := float(x["distance"])
	if not st.has("stroke"):
		st["stroke"] = StruckBell.rung(float(x["size"]), float(x["clang"]),
			lerpf(float(r["dull"][0]), float(r["dull"][1]), sqrt(far)),
			float(_tones.get(_making, 1.0)), r)
	var stroke: PackedFloat32Array = st["stroke"]
	var e: Vector2 = st["ears"]
	var g := float(r["level"]) * lerpf(float(r["near"][0]), float(r["near"][1]), far) * float(_gains.get(_making, 1.0))
	var step := StruckBell.RATE / _sr
	var most := stroke.size() - 2
	for k in range(ringing.size() - 1, -1, -1):
		var at := (float(_n) - float(ringing[k][0])) * step
		if at >= float(most):
			ringing.remove_at(k)
			continue
		var gl := g * float(ringing[k][1]) * e.x
		var gr := g * float(ringing[k][1]) * e.y
		for i in Soundscape.CR:
			if at >= 0.0:
				var j := int(at)
				if j >= most:
					break
				var v := lerpf(stroke[j], stroke[j + 1], at - float(j))
				_bl[i] += v * gl
				_br[i] += v * gr
			at += step


# --- the creatures ------------------------------------------------------------------------------------


func _make_creatures(r: Dictionary, cs: Array) -> void:
	# each creature's plan from the window that could still be sounding when the soundscape starts
	for ci in cs.size():
		_cr.append({"c": cs[ci], "ci": ci, "bodies": Soundscape._bodies(cs[ci], _seed, ci),
			"next_k": floori((_t0 - Soundscape.LONGEST_CALL) / Soundscape.CREATURE_WINDOW), "queue": []})


## The creatures over the block: every window of their plan that has begun planned ([method _calls_in]), and every call that
## begins before the block ends started where it begins - joined part way when it began before the soundscape did - while there is
## room for it.
func _creatures_block(t: float, dt: float) -> void:
	for cd: Dictionary in _cr:
		var c: Dictionary = cd["c"]
		var q: Array = cd["queue"]
		while float(int(cd["next_k"])) * Soundscape.CREATURE_WINDOW < t + dt:
			q.append_array(Soundscape._calls_in(c, int(cd["ci"]), int(cd["next_k"]), _seed))
			cd["next_k"] = int(cd["next_k"]) + 1
			q.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
		while not q.is_empty() and float((q[0] as Dictionary)["t"]) < t + dt:
			var e: Dictionary = q.pop_front()
			if Soundscape.span_gain(c, float(e["t"])) < 0.5:
				continue
			var from: Earshot.Heard = null
			if _earshot != null:
				from = _earshot.heard(float(e["t"]), "large" if float(c["size"]) >= Earshot.LARGE else "small",
					"creature %d" % int(cd["ci"]), int(e["body"]))
				if from.near <= 0.0:
					continue
			if float(e["t"]) + float(e["dur"]) > t and kit.calls.size() < Soundscape.MAX_CALLS:
				kit.calls.append(_voice_of(c, (cd["bodies"] as Array)[int(e["body"])], e, from))
	kit.run_calls(_n)


## A call made ready to sound, from its creature [param c], its body and its moment in the plan [param e]: its recipe's source,
## its pitch and formants by the creature's size (formants move less than the pitch: a body's throat is not its voice), its
## breath, and where it is heard - quieter and duller the further off; from the camera, where [param from] says what is heard
## there.
func _voice_of(c: Dictionary, body: Dictionary, e: Dictionary, from: Earshot.Heard = null) -> BlockVoices.Call:
	var v := BlockVoices.Call.new()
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
	var near := float(c["near"]) if from == null else lerpf(float(c["near"]), 1.0, 0.5) * from.near
	var ears := _pan(float(body["side"])) if from == null else from.ears
	var g := lerpf(float(rs["near"][0]), float(rs["near"][1]), near if from == null else lerpf(float(c["near"]), 1.0, 0.5))
	v.gl = ears.x * g
	v.gr = ears.y * g
	v.dull = 1.0 - exp(-TAU * minf(lerpf(float(rs["dull"][0]), float(rs["dull"][1]), near), _sr * 0.45) / _sr)
	return v


