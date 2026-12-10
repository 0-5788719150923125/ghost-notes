extends RefCounted
class_name BlockVoices

## BlockVoices - the voices a synthesized place is rung with, made a block of samples at a time (beside [SynthVoices]' sines and
## bursts, made sample by sample; Farnell, "Designing Sound", 2010): a [BlockVoices.Band] (white or brown noise through a
## state-variable filter, a steady bed, a struck envelope and a pulse over it), a [BlockVoices.Eddy] (pink noise through a 24 dB
## low-pass), a bubble (a sine rising as it dies), a [BlockVoices.Call] (a creature's: a tone, a voice or breath through two
## formants, its shapes by name), and the space round them (a feedback delay network). Each is set by what it is handed - its
## numbers, its ears, its volume and its tone - and knows nothing of what it sounds for.
##
## A renderer makes one with its rate, its block's length and its seed, makes its voices ([method band], [method eddy], [method
## bubble], a call put in [member calls]) and its space ([method space]), and each block calls [method begin], then the runs in
## its own order ([method run_calls], [method run_bands], [method run_eddies], [method run_bubbles], [method run_space]), reading
## [member left] and [member right]. The generator is the renderer's too ([method rand]), drawn in the order it is asked, so a
## seed is a sound; a call has its own dice. Its state is its own, so a worker renders with it.

## The noise every band, eddy and call reads: a table of this mask's size plus one, drawn once from its seed.
const NM := 65535
const NOISE_SEED := 0x5ca9e
## Brown noise, white integrated - with a leak, so its corner is about 80 Hz at 22050 Hz (a lower corner puts most of its power
## near subsonic, and a rumble made of it churns).
const BROWN := 0.977
const BROWN_IN := 0.2
## The most bubbles sounding at once: a new one takes the quietest.
const BUBBLES := 32
## A band's lag line: its length less one (samples, a power of two less one) - the most one ear may hear a band after the other.
const LAG_MASK := 4095

## One filtered noise: a source (white, or brown - white integrated), a state-variable filter (Simper's, stable under modulation),
## a level for each ear eased across the block, how much each ear hears a noise of its own (its `twin`: a wide source), how much
## later one ear hears it than the other (its `lag`: the ear that hears first is the side it seems to come from), an envelope
## struck by events (a difference of two exponentials - an attack and a decay) and an optional pulse (a flap, a buzz).
class Band:
	var vol := 1.0         # its volume, linear: what its levels are scaled by
	var src := 0           # 0 white, 1 brown
	var leak := BROWN      # brown's leak and its input ([constant BROWN])
	var leak_in := BROWN_IN
	var mode := 1          # 0 low-pass, 1 band-pass (unit peak), 2 high-pass, 3 band-pass (peak = q)
	var fc := 1000.0
	var tone := 1.0        # what its filter's center is moved by, a ratio
	var q := 0.7
	var wide := false      # its own noise and filter for each ear
	var twin := 0.0        # how much each ear hears its own noise, 0-1: 0 one noise in both, 1 each its own (as `wide`)
	var lag := 0           # how many samples later one ear hears it: above 0 the right, below 0 the left (at most LAG_MASK)
	var lag_line := PackedFloat32Array()   # what the later ear has yet to hear, and where it is written
	var lag_at := 0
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
	var vol := 1.0         # its volume, linear
	var share := 1.0       # its cutoff, beside the one it drifts round
	var tau := 2.0         # how slowly it drifts (seconds)
	var drift := 0.0       # its course, smoothed noise of unit size
	var place := 0.0       # where it wanders, -1 to 1
	var fc := 600.0
	var tone := 1.0        # what its cutoff is moved by, a ratio
	var gl := 0.0
	var gr := 0.0
	var gl0 := 0.0
	var gr0 := 0.0
	var s := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])   # two svf stages, three pink poles


## One call sounding ([method BlockVoices.run_call]): its source - a tone (a sine with a little of its octave: chirps, trills,
## squeaks), a voice (a sawtooth with its edges smoothed so a high one does not alias: coos, croaks) or breath (noise: huffs,
## purrs, snores) - through two formants, its pitch and its level each a closed form of the call's own time (its recipe's
## `shape`), and its ears. Its own dice ([member rng]), so a call sounds the same whatever else is sounding.
class Call:
	var kind := ""
	var pitch := ""          # its shapes, by name ([method BlockVoices.pitch_at] and the rest): "" the plain one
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

	## A number in [0, 1) from its own dice (an xorshift).
	func rand() -> float:
		var x := rng
		x ^= (x << 13) & 0xFFFFFFFF
		x ^= x >> 17
		x ^= (x << 5) & 0xFFFFFFFF
		rng = x
		return float(x) / 4294967296.0

## The sample rate and the block's length (samples).
var rate := 22050.0
var cr := 64
## The generator's state (an xorshift): a seed sets it.
var rng := 1
## This block, each ear's.
var left := PackedFloat32Array()
var right := PackedFloat32Array()
## The bands, eddies and calls sounding (a call over is let go by [method run_calls]).
var bands: Array[Band] = []
var eddies: Array[Eddy] = []
var calls: Array[Call] = []
# the bubbles: phase step, its glide, envelope (e1 - e2) and its decay and attack, phase, ears
var _vw := PackedFloat64Array()
var _vg := PackedFloat64Array()
var _ve1 := PackedFloat64Array()
var _ve2 := PackedFloat64Array()
var _vk1 := PackedFloat64Array()
var _vk2 := PackedFloat64Array()
var _vph := PackedFloat64Array()
var _vl := PackedFloat64Array()
var _vr := PackedFloat64Array()
# the space: its lines, where each is, each one's feedback and darkening, and the darkening's coefficient
var _lines: Array[PackedFloat32Array] = []
var _line_at := PackedInt32Array()
var _line_g := PackedFloat32Array()
var _line_lp := PackedFloat32Array()
var _line_a := 0.5
# a lagged band's block, before its later ear is delayed into the block
var _lag_l := PackedFloat32Array()
var _lag_r := PackedFloat32Array()
static var _noise := PackedFloat32Array()
static var _noise_lock := Mutex.new()


## The voices at [param rate_hz], [param block] samples a block, their generator seeded at [param seed] (odd, never 0).
func _init(rate_hz: float, block: int, seed: int) -> void:
	rate = rate_hz
	cr = block
	rng = seed
	left.resize(cr)
	right.resize(cr)
	_lag_l.resize(cr)
	_lag_r.resize(cr)
	# one by one: a packed array put in an Array literal is a copy, and resizing it there resizes nothing
	_vw.resize(BUBBLES)
	_vg.resize(BUBBLES)
	_ve1.resize(BUBBLES)
	_ve2.resize(BUBBLES)
	_vk1.resize(BUBBLES)
	_vk2.resize(BUBBLES)
	_vph.resize(BUBBLES)
	_vl.resize(BUBBLES)
	_vr.resize(BUBBLES)
	_table()


## A number in [0, 1) from the generator.
func rand() -> float:
	var x := rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	rng = x
	return float(x) / 4294967296.0


## A band of noise: source [param src] (0 white, 1 brown) through a filter of mode [param mode] (0 low-pass, 1 band-pass of unit
## peak, 2 high-pass, 3 band-pass of peak [param q]) at [param fc] Hz moved by [param tone], its own noise and filter for each ear
## if [param wide], scaled by [param vol]. Silent until its levels or a strike are set.
func band(src: int, mode: int, fc: float, q: float, wide: bool, tone := 1.0, vol := 1.0) -> Band:
	var b := Band.new()
	b.src = src
	b.mode = mode
	b.fc = fc
	b.q = q
	b.wide = wide
	b.tone = tone
	b.vol = vol
	bands.append(b)
	return b


## An eddy: its cutoff [param share] of the one it drifts round, drifting over [param tau] seconds, at [param place] (-1 to 1),
## moved by [param tone] and scaled by [param vol].
func eddy(share: float, tau: float, place: float, tone := 1.0, vol := 1.0) -> Eddy:
	var e := Eddy.new()
	e.vol = vol
	e.share = share
	e.tone = tone
	e.tau = tau
	e.place = place
	eddies.append(e)
	return e


## A block begun: silence in [member left] and [member right], and each band's levels eased from where the last block left them.
func begin() -> void:
	left.fill(0.0)
	right.fill(0.0)
	for b in bands:
		b._gl0 = b.gl
		b._gr0 = b.gr


## Every band over the block ([method run_band]).
func run_bands() -> void:
	for b in bands:
		run_band(b)


## Every eddy over the block ([method run_eddy]).
func run_eddies() -> void:
	for e in eddies:
		run_eddy(e)


## Every call over the block that starts at sample [param n] ([method run_call]), and each one over let go.
func run_calls(n: int) -> void:
	var still: Array[Call] = []
	for v in calls:
		if not run_call(v, n):
			still.append(v)
	calls = still


## A sine that rises as it dies: [param f] Hz, decaying over [param decay] seconds while its pitch climbs by [param rise] (a
## fraction) over that time - a bubble closing (Minnaert). A chirp is one that does not rise.
func bubble(f: float, decay: float, rise: float, amp: float, ears: Vector2, attack := 0.0004) -> void:
	if f >= rate * 0.45 or amp <= 0.0:
		return
	# The quietest voice is taken, never one still sounding: cut short mid-ring, a bubble clicks
	var i := 0
	var least := INF
	for v in BUBBLES:
		if _ve1[v] < least:
			least = _ve1[v]
			i = v
	_vw[i] = TAU * f / rate
	_vg[i] = pow(1.0 + rise, 1.0 / maxf(1.0, decay * rate))
	_vk1[i] = exp(-1.0 / maxf(1.0, decay * rate))
	_vk2[i] = exp(-1.0 / maxf(1.0, attack * rate))
	_ve1[i] = amp
	_ve2[i] = amp
	_vph[i] = 0.0
	_vl[i] = ears.x
	_vr[i] = ears.y


## One band over the block: noise, the filter, the bed eased from the last block's level, the struck envelope, the pulse. The
## filter's output is a mix of its three taps - low-pass, band-pass, and the input for the high-pass - so the loop carries no
## branch on the mode.
func run_band(b: Band) -> void:
	var steady := b.steady
	var e1 := b.e1
	var e2 := b.e2
	if steady <= 0.0 and e1 < 1e-6:
		b.e1 = 0.0
		b.e2 = 0.0
		return
	if steady > 0.0 and maxf(maxf(b.gl, b.gr), maxf(b._gl0, b._gr0)) < 1e-7 and e1 < 1e-6:
		return
	var g := tan(PI * clampf(b.fc * b.tone, 20.0, rate * 0.45) / rate)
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
	var vol := b.vol
	var gl := b._gl0 * steady * vol
	var gr := b._gr0 * steady * vol
	var dgl := (b.gl - b._gl0) * steady * vol / float(cr)
	var dgr := (b.gr - b._gr0) * steady * vol / float(cr)
	# a struck envelope's ears ease across the block too: moved at a stroke under a ringing tail, they click
	var el := b._gl0 * vol
	var er := b._gr0 * vol
	var del := (b.gl - b._gl0) * vol / float(cr)
	var der := (b.gr - b._gr0) * vol / float(cr)
	var o1 := int(rand() * 65536.0)
	var o2 := int(rand() * 65536.0)
	var brown := b.src == 1
	var lk := b.leak
	var lki := b.leak_in
	# a lagged band is made aside, then mixed in with its later ear delayed ([method _mix_lagged])
	var lagged := b.lag != 0
	if lagged:
		_lag_l.fill(0.0)
		_lag_r.fill(0.0)
	var obl := _lag_l if lagged else left
	var obr := _lag_r if lagged else right
	# the pulse over the block, as a gain per sample (a flap, a buzz, a gurgle), or none
	var am := PackedFloat32Array()
	if b.am_rate > 0.0 and b.am_depth > 0.0:
		am.resize(cr)
		var aw := TAU * b.am_rate / rate
		var ad := b.am_depth
		var aph := b.am_ph
		for i in cr:
			var u := 0.5 + 0.5 * sin(aph)
			u *= u
			am[i] = 1.0 - ad + ad * u * u * 2.0
			aph += aw
		b.am_ph = fmod(aph, TAU)
	var pulsed := not am.is_empty()
	# each ear its own noise, mixed back toward the other's by how far short of a twin it is: the power the same in each ear, and
	# the ears' correlation 1 - twin (sin(2 theta)), so a twin of 0.6 measures 60% apart
	var tw := 1.0 if b.wide else clampf(b.twin, 0.0, 1.0)
	var theta := 0.5 * asin(1.0 - tw)
	var own := cos(theta)
	var other := sin(theta)
	if tw <= 0.0:
		for i in cr:
			var x := nz[(o1 + i) & NM]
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
		for i in cr:
			var x := nz[(o1 + i) & NM]
			var xr := nz[(o2 + i) & NM]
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
			var yl := mx * x + m1 * v1 + m2 * v2
			var yr := mx * xr + m1 * w1 + m2 * w2
			obl[i] += (own * yl + other * yr) * (gl + env * el) * m
			obr[i] += (own * yr + other * yl) * (gr + env * er) * m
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
	if lagged:
		_mix_lagged(b)


## Band [param b]'s block (made aside) mixed into [member left] and [member right], its later ear through its lag line.
func _mix_lagged(b: Band) -> void:
	if b.lag_line.size() != LAG_MASK + 1:
		b.lag_line.resize(LAG_MASK + 1)
	var line := b.lag_line
	var w := b.lag_at
	var d := clampi(absi(b.lag), 1, LAG_MASK)
	var late := _lag_r if b.lag > 0 else _lag_l
	var early := _lag_l if b.lag > 0 else _lag_r
	var to_late := right if b.lag > 0 else left
	var to_early := left if b.lag > 0 else right
	for i in cr:
		line[w] = late[i]
		to_late[i] += line[(w - d) & LAG_MASK]
		to_early[i] += early[i]
		w = (w + 1) & LAG_MASK
	b.lag_line = line
	b.lag_at = w


## One eddy over the block: pink noise (two of Kellet's poles), a high-pass at ~60 Hz, two low-pass stages, its ears eased. Pink
## noise is heaviest at the very bottom and a low-pass keeps all of that, so the darkest eddy is high-passed (without it, it is
## near-subsonic and churns).
func run_eddy(e: Eddy) -> void:
	if maxf(maxf(e.gl, e.gr), maxf(e.gl0, e.gr0)) < 1e-7:
		e.gl0 = e.gl
		e.gr0 = e.gr
		return
	var g := tan(PI * clampf(e.fc * e.tone, 20.0, rate * 0.45) / rate)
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
	var vol := e.vol
	var gl := e.gl0 * vol
	var gr := e.gr0 * vol
	var dgl := (e.gl - e.gl0) * vol / float(cr)
	var dgr := (e.gr - e.gr0) * vol / float(cr)
	var nz := _noise
	var o := int(rand() * 65536.0)
	var obl := left
	var obr := right
	var hk := 1.0 - exp(-TAU * 60.0 / rate)
	for i in cr:
		var x := nz[(o + i) & NM]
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


## Every bubble sounding over the block.
func run_bubbles() -> void:
	var obl := left
	var obr := right
	for v in BUBBLES:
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
		for i in cr:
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
		_vw[v] = minf(w * pow(_vg[v], float(cr)), PI * 0.9)
		_vph[v] = fmod(ph + w * float(cr), TAU)


## The space made: a delay line for each length in [param lines] (samples at 22050 Hz, scaled to the rate), its tail
## [param tail] seconds to fall 60 dB, darkened above [param dark] Hz.
func space(lines: Array, tail: float, dark: float) -> void:
	var scale := rate / 22050.0
	for n: Variant in lines:
		var line := PackedFloat32Array()
		line.resize(maxi(16, int(float(n) * scale)))
		_lines.append(line)
		_line_at.append(0)
		_line_g.append(pow(10.0, -3.0 * float(line.size()) / (rate * tail)))
		_line_lp.append(0.0)
	_line_a = 1.0 - exp(-TAU * dark / rate)


## The space over the block, [param wet] of it heard: four delay lines, each fed back through a mix of all four (a Hadamard matrix
## - every line hears every other, so the tail is dense and never rings) and darkened on the way; the left feeds two lines and the
## right two, and each ear hears its own two back, so even a sound at one point comes back from round about.
func run_space(wet: float) -> void:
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
	var obl := left
	var obr := right
	for i in cr:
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


## The pitch of call [param v] at [param tau] seconds into it (Hz), never near the top of the band, by its shape: `slide` (gliding
## all through), `squeak` (gliding, then dropping a little at the end), `warble` (gliding, warbled), `hump` (rising a little, then
## falling away), `fall` (falling a tenth), else steady.
func pitch_at(v: Call, tau: float) -> float:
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
	return clampf(f, 20.0, rate * 0.42)


## Which part of a purr's or a snore's [member Call.parts] [param tau] falls in, and how far through it:
## `Vector2(index, 0-1)`, or index -1 past the last.
static func part_at(v: Call, tau: float) -> Vector2:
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
func level_at(v: Call, tau: float) -> float:
	if tau < 0.0 or tau >= v.dur:
		return 0.0
	var u := tau / maxf(v.dur, 1e-3)
	match v.level:
		"breaths":
			var pa := part_at(v, tau)
			if pa.x < 0.0:
				return 0.0
			var e := 0.08 + 0.92 * smoothstep(0.0, 0.25, pa.y) * (1.0 - smoothstep(0.7, 1.0, pa.y))
			return e * (1.0 if int(pa.x) % 2 == 0 else 0.55) * smoothstep(0.0, 0.5, tau) \
				* (1.0 - smoothstep(v.dur - 0.6, v.dur, tau))
		"snore":
			var pa := part_at(v, tau)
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
static func rattle_at(v: Call, tau: float) -> float:
	match v.rattle:
		"breaths":
			return 0.85
		"snore":
			var pa := part_at(v, tau)
			return 0.6 if pa.x >= 0.0 and int(pa.x) % 3 == 0 else 0.05
	return 0.0


## How far call [param v]'s formants stand from their own at [param tau], by its shape: `emptying` falls as the breath empties,
## `breaths` breathing in and `snore` breathing out are a little higher and airier.
static func formant_at(v: Call, tau: float) -> float:
	match v.formant:
		"emptying":
			return 1.0 - 0.35 * clampf(tau / maxf(v.dur, 1e-3), 0.0, 1.0)
		"breaths":
			return 1.1 if int(part_at(v, tau).x) % 2 == 1 else 1.0
		"snore":
			return 1.5 if int(part_at(v, tau).x) % 3 == 1 else 1.0
	return 1.0


## One call over the block, from the sample it starts on (or the block's first) to the block's end or its own: the source, its
## rattle, the two formants (Simper's state-variable band-passes, unit peak, as [method run_band]'s), the low-pass of distance,
## and its level eased across the block. True when it is over.
func run_call(v: Call, n: int) -> bool:
	var i0 := maxi(0, v.start - n)
	if i0 >= cr:
		return false
	var tau0 := float(n + i0 - v.start) / rate
	var tau1 := float(n + cr - v.start) / rate
	var span := float(cr - i0)
	var l0 := level_at(v, tau0) * v.amp
	var l1 := level_at(v, tau1) * v.amp
	var p0 := pitch_at(v, tau0)
	var p1 := pitch_at(v, tau1)
	var mid := (tau0 + tau1) * 0.5
	var depth := rattle_at(v, mid)
	var fm := formant_at(v, mid)
	var dl := (l1 - l0) / span
	var rr := pow(p1 / p0, 1.0 / span)
	# the formants: a whistle's first follows its pitch
	var fa := clampf(sqrt(p0 * p1) if v.tonal else v.f1 * fm, 30.0, rate * 0.45)
	var fb := clampf(v.f2 * fm, 30.0, rate * 0.45)
	var qa := 3.0 if v.tonal else v.q1
	var ga := tan(PI * fa / rate)
	var ka := 1.0 / qa
	var a1 := 1.0 / (1.0 + ga * (ga + ka))
	var a2 := ga * a1
	var a3 := ga * a2
	var gb := tan(PI * fb / rate)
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
	var o := int(v.rand() * 65536.0)
	var obl := left
	var obr := right
	var gl := v.gl
	var gr := v.gr
	var lvl := l0
	var f := p0
	var ph := v.ph
	var aph := v.am_ph
	var aw := v.am / rate
	var tone := v.tone
	var air := v.air
	var voiced := v.voiced
	var per_amp := v.per_amp
	var per_len := v.per_len
	var jitter := v.jitter
	for i in range(i0, cr):
		var w := f / rate / per_len
		ph += w
		if ph >= 1.0:
			ph -= 1.0
			if jitter > 0.0:
				per_len = 1.0 + jitter * (v.rand() * 2.0 - 1.0)
				per_amp = maxf(0.2, 1.0 + 2.0 * jitter * (v.rand() * 2.0 - 1.0))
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
		var x := tone * src + air * nz[(o + i) & NM]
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


# the noise table, made once for every renderer (a lock: renderers run on workers)
static func _table() -> PackedFloat32Array:
	_noise_lock.lock()
	if _noise.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = NOISE_SEED
		var t := PackedFloat32Array()
		t.resize(NM + 1)
		for i in t.size():
			t[i] = r.randf_range(-1.0, 1.0) * 1.7320508     # unit variance
		_noise = t
	_noise_lock.unlock()
	return _noise
