extends RefCounted
class_name SynthVoices

## SynthVoices - the voices a synthesized sound is rung with (the one synthesizer's, made sample by sample; Farnell, "Designing
## Sound", 2010): sines dying away, each gliding in pitch if asked, and bursts of noise through a resonance (a state variable
## filter's band), each to the two ears at its own gains, and the noise they and their renderer draw from one seeded generator.
## A place's voices, made a block at a time, are [BlockVoices]'.
##
## A renderer makes one with its caps, its seed and its pan law, begins sounds with [method sine] and [method burst] (past
## a cap one is not begun), and each sample calls [method mix] - every voice sounding, moved on a sample, the dead let go -
## reading [member left] and [member right]. The generator is the renderer's too ([method rand], [method noise]), in the
## order it draws, so a seed is a sound.

## The sample rate, the most sines and bursts sounding at once, and the pan law: a place (Vector3) to the two ears' gains.
var rate := 22050
var voices := 40
var bursts := 12
var pan: Callable
## The noise generator's state (a linear congruential generator): a seed sets it.
var rng := 1
## The last sample [method mix] made, each ear's.
var left := 0.0
var right := 0.0
## How many sines and bursts are sounding.
var nv := 0
var nb := 0
# the sines: phase step and its glide a sample, amplitude and its decay a sample, phase, the two ears
var _vw := PackedFloat32Array()
var _vg := PackedFloat32Array()
var _va := PackedFloat32Array()
var _vk := PackedFloat32Array()
var _vph := PackedFloat32Array()
var _vl := PackedFloat32Array()
var _vr := PackedFloat32Array()
# the bursts: amplitude and its decay, the filter's coefficient and damping, its two states, the ears
var _ba := PackedFloat32Array()
var _bk := PackedFloat32Array()
var _bf := PackedFloat32Array()
var _bq := PackedFloat32Array()
var _blo := PackedFloat32Array()
var _bbd := PackedFloat32Array()
var _bl := PackedFloat32Array()
var _br := PackedFloat32Array()


func _init(rate_hz: int, voices_most: int, bursts_most: int, first_seed: int, pan_law: Callable) -> void:
	rate = rate_hz
	voices = voices_most
	bursts = bursts_most
	rng = first_seed
	pan = pan_law
	# one by one: a packed array put in an Array literal is a copy, and resizing it there resizes nothing
	_vw.resize(voices)
	_vg.resize(voices)
	_va.resize(voices)
	_vk.resize(voices)
	_vph.resize(voices)
	_vl.resize(voices)
	_vr.resize(voices)
	_ba.resize(bursts)
	_bk.resize(bursts)
	_bf.resize(bursts)
	_bq.resize(bursts)
	_blo.resize(bursts)
	_bbd.resize(bursts)
	_bl.resize(bursts)
	_br.resize(bursts)


## Nothing sounding (the generator goes on where it is).
func reset() -> void:
	nv = 0
	nb = 0


## The two ears' gains for something at [param at], by the renderer's pan law.
func ears(at: Vector3) -> Vector2:
	return pan.call(at)


## The two ears' gains for something [param x] to one side (meters): to that side at equal power, all the way at
## [param reach], never further than [param most] of the way.
static func equal_power(x: float, reach: float, most: float) -> Vector2:
	var p := clampf(x / reach, -1.0, 1.0) * most
	var a := (p + 1.0) * PI * 0.25
	return Vector2(cos(a), sin(a))


## A sine at [param f] Hz dying away over [param decay] seconds from [param amp], gliding by [param glide] a sample.
func sine(f: float, decay: float, amp: float, to_ears: Vector2, glide := 1.0) -> void:
	if nv >= voices:
		return
	_vw[nv] = TAU * f / float(rate)
	_vg[nv] = glide
	_va[nv] = amp
	_vk[nv] = exp(-1.0 / (maxf(decay, 1e-3) * float(rate)))
	_vph[nv] = 0.0
	_vl[nv] = to_ears.x
	_vr[nv] = to_ears.y
	nv += 1


## A burst of noise through a resonance at [param fc] Hz (damping [param q]) dying away over [param decay] seconds.
func burst(fc: float, q: float, decay: float, amp: float, to_ears: Vector2) -> void:
	if nb >= bursts:
		return
	_ba[nb] = amp
	_bk[nb] = exp(-1.0 / (maxf(decay, 1e-3) * float(rate)))
	_bf[nb] = 2.0 * sin(PI * minf(fc, float(rate) / 6.5) / float(rate))
	_bq[nb] = q
	_blo[nb] = 0.0
	_bbd[nb] = 0.0
	_bl[nb] = to_ears.x
	_br[nb] = to_ears.y
	nb += 1


## One sample of every sine and then every burst, into [member left] and [member right] - each moved on a sample, and one
## that has died away let go (the last in its place).
func mix() -> void:
	var l := 0.0
	var r := 0.0
	var v := 0
	while v < nv:
		var s := _va[v] * sin(_vph[v])
		l += s * _vl[v]
		r += s * _vr[v]
		_vph[v] += _vw[v]
		_vw[v] *= _vg[v]
		_va[v] *= _vk[v]
		if _va[v] < 1e-5:
			nv -= 1
			_drop_voice(v, nv)
			continue
		v += 1
	var b := 0
	while b < nb:
		var x := noise() * _ba[b]
		_blo[b] += _bf[b] * _bbd[b]
		_bbd[b] += _bf[b] * (x - _blo[b] - _bq[b] * _bbd[b])
		l += _bbd[b] * _bl[b]
		r += _bbd[b] * _br[b]
		_ba[b] *= _bk[b]
		if _ba[b] < 1e-5:
			nb -= 1
			_drop_burst(b, nb)
			continue
		b += 1
	left = l
	right = r


## A number in [0, 1] from the generator.
func rand() -> float:
	rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
	return float(rng) / float(0x7FFFFFFF)


## A number in [-1, 1] from the generator.
func noise() -> float:
	return rand() * 2.0 - 1.0


func _drop_voice(v: int, last: int) -> void:
	_vw[v] = _vw[last]
	_vg[v] = _vg[last]
	_va[v] = _va[last]
	_vk[v] = _vk[last]
	_vph[v] = _vph[last]
	_vl[v] = _vl[last]
	_vr[v] = _vr[last]


func _drop_burst(b: int, last: int) -> void:
	_ba[b] = _ba[last]
	_bk[b] = _bk[last]
	_bf[b] = _bf[last]
	_bq[b] = _bq[last]
	_blo[b] = _blo[last]
	_bbd[b] = _bbd[last]
	_bl[b] = _bl[last]
	_br[b] = _br[last]
