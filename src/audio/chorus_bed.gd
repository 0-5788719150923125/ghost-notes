extends SoundBed
class_name ChorusBed

## ChorusBed - a crowd heard under a voice: each of its voices' lines said now and then on the show's clock as [Chorus] draws
## them (how often, in turns of how many lines, through its activation), for as long as the show runs, over the bed it is laid
## on. A voice is its takes, held decoded (a line is said many times and read once) - each already where it is heard from, its
## seat, its distance and its room in it, both ears - how it speaks, how loud and its seed; each line said is mixed in whole at
## its moment, a voice that is spread ([constant SPREAD]) somewhere between the ears as its `who` draws it. A bed made at any
## moment hears what was already being said there, faded in over [constant FADE].
##
## THE VOICES IT IS HEARD UNDER STAY IN FRONT: the crowd goes down by [member duck] while the voice [method mix] is handed speaks
## (that voice's own level, followed), and comes back up as it pauses; the bed it is laid on is left as it is.
##
## Rendered ahead on a worker as a [SongBed] is ([method prefetch], [AheadFrames]): the worker holds only its own copies, and
## [method mix] renders what it lacks itself. The samples are the same however the caller slices its calls ([method made] is pure,
## frame by frame).
##
## Test: tests/audio/chorus_bed_unit.gd.

## How far to the sides a spread voice's lines are said, a share of the way to one ear.
const SPREAD := 0.7
## Seconds a line already being said as the bed begins fades in over.
const FADE := 0.03
## How far the crowd goes down while the voice it is heard under speaks (dB), and between what levels of that voice (its peaks
## followed, dB) it goes from not speaking to speaking.
const DUCK := 7.0
const SPEAKS_FROM := -50.0
const SPEAKS_AT := -34.0
## How quickly that voice's level is followed up and down, and how quickly the crowd goes down and comes back up (seconds).
const FOLLOW_UP := 0.02
const FOLLOW_DOWN := 0.35
const DUCK_IN := 0.15
const DUCK_OUT := 0.9

## How far it goes down under a voice speaking (dB; 0 not at all).
var duck := DUCK

var _voices: Array = []           # [{left, right: Array[PackedFloat32Array], lengths (s), speaks, gain, spread, seed, longest}]
var _sr := 22050
var _t0 := 0.0                    # show time of this bed's first frame
var _inner: SoundBed = null
var _ahead := AheadFrames.new()   # rendered and not yet handed out, ahead on a worker
var _heard := 0.0                 # the level of the voice it is under, followed
var _down := 1.0                  # what the crowd is heard at, from 1 down to its duck


## A bed saying [param voices] at [param sample_rate], its first frame at show time [param t0], laid over [param inner] (null for
## silence). Each voice is `{left, right (its takes' ears at [param sample_rate], the same length each), speaks (how, [method
## Chorus.act_of]), level (dB), spread (0 where its takes are placed already, to 1), seed}`; a voice with no takes is left out.
func _init(voices: Array, sample_rate: int, t0 := 0.0, inner: SoundBed = null) -> void:
	_sr = maxi(sample_rate, 1)
	_t0 = t0
	_inner = inner
	for c: Dictionary in voices:
		var left: Array = c.get("left", [])
		var right: Array = c.get("right", [])
		if left.is_empty() or left.size() != right.size():
			continue
		var lengths := PackedFloat32Array()
		for clip: PackedFloat32Array in left:
			lengths.append(float(clip.size()) / float(_sr))
		var longest := 0.0
		for x in lengths:
			longest = maxf(longest, x)
		_voices.append({"left": left, "right": right, "lengths": lengths, "speaks": Chorus.act_of(c.get("speaks", {})),
			"gain": db_to_linear(float(c.get("level", 0.0))), "spread": clampf(float(c.get("spread", 0.0)), 0.0, 1.0),
			"seed": int(c.get("seed", 0)), "longest": longest})


func active() -> bool:
	return not _voices.is_empty() or (_inner != null and _inner.active())


func set_level(d: float) -> void:
	if _inner != null:
		_inner.set_level(d)


func mix(voice: PackedVector2Array) -> PackedVector2Array:
	var out := voice
	if _inner != null:
		_inner.gain_db = gain_db
		out = _inner.mix(voice)
	if _voices.is_empty():
		return out
	var n := out.size()
	_ahead.fill(n, _job, ChorusBed.made)
	var at := _ahead.at
	var ol := _ahead.left
	var o_r := _ahead.right
	var sr := float(_sr)
	var up := 1.0 - exp(-1.0 / (FOLLOW_UP * sr))
	var down := 1.0 - exp(-1.0 / (FOLLOW_DOWN * sr))
	var dip := 1.0 - exp(-1.0 / (DUCK_IN * sr))
	var rise := 1.0 - exp(-1.0 / (DUCK_OUT * sr))
	var least := db_to_linear(-maxf(duck, 0.0))
	var from := db_to_linear(SPEAKS_FROM)
	var to := db_to_linear(SPEAKS_AT)
	for i in n:
		var said := voice[i]
		var a := maxf(absf(said.x), absf(said.y))
		_heard += (a - _heard) * (up if a > _heard else down)
		var want := 1.0 - (1.0 - least) * smoothstep(from, to, _heard)
		_down += (want - _down) * (dip if want < _down else rise)
		var v := out[i]
		var x := v.x + ol[at + i] * _down
		var y := v.y + o_r[at + i] * _down
		# a soft knee above 0.9, as the place's, so a line under a loud word bends rather than clips
		if absf(x) > 0.9:
			x = signf(x) * (0.9 + 0.1 * tanh((absf(x) - 0.9) * 10.0))
		if absf(y) > 0.9:
			y = signf(y) * (0.9 + 0.1 * tanh((absf(y) - 0.9) * 10.0))
		out[i] = Vector2(x, y)
	_ahead.handed(n)
	return out


## The chorus alone, [param n] frames of it (for a probe, and a test).
func render(n: int) -> PackedVector2Array:
	var keep := _inner
	_inner = null
	var silent := PackedVector2Array()
	silent.resize(n)
	var out := mix(silent)
	_inner = keep
	return out


func prefetch(seconds := 1.5) -> void:
	if _inner != null:
		_inner.prefetch(seconds)
	if _voices.is_empty():
		return
	_ahead.start(int(seconds * _sr), _job, ChorusBed.made)


func ahead() -> int:
	var own := 1 << 30
	if not _voices.is_empty():
		_ahead.collect(false)
		own = _ahead.held()
	return mini(own, _inner.ahead()) if _inner != null else own


func finish() -> void:
	if _inner != null:
		_inner.finish()
	_ahead.collect(true)


## Let go while the worker runs: never waited for here ([Workers]) - it holds only its own copies and its box.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_ahead.release()


## What a render of [param n] frames from frame [param from] is made from: copies only, for a worker (the takes are values, shared
## unchanged).
func _job(from: int, n: int) -> Dictionary:
	return {"voices": _voices.duplicate(), "from": from, "n": n, "sr": _sr, "t0": _t0}


## [param job]'s frames ([method _job]): `[left, right]`, frame k of the bed at show time `t0 + (from + k) / sr` - every line of
## every voice being said there, at its voice's level (a spread voice's somewhere between the ears).
static func made(job: Dictionary) -> Array:
	var n := int(job["n"])
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	l.resize(n)
	r.resize(n)
	var sr := float(job["sr"])
	var from := int(job["from"])
	var t0 := float(job["t0"])
	var fade_n := maxf(FADE * sr, 1.0)
	var start := t0 + float(from) / sr
	var end := t0 + float(from + n) / sr
	for c: Dictionary in job["voices"]:
		var lefts: Array = c["left"]
		var rights: Array = c["right"]
		var spread := float(c["spread"])
		for s in Chorus.turns(c["speaks"], c["lengths"], int(c["seed"]), start - float(c["longest"]), end):
			var cl: PackedFloat32Array = lefts[s.line]
			var cr: PackedFloat32Array = rights[s.line]
			# the frame of the bed the line begins at: before the first where it was being said as the bed began
			var at := roundi((s.at - t0) * sr)
			var gl := float(c["gain"])
			var gr := gl
			if spread > 0.0:
				var pan := (float(s.who % 1001) / 1000.0 * 2.0 - 1.0) * spread
				gl *= cos((pan + 1.0) * PI * 0.25) * sqrt(2.0)
				gr *= sin((pan + 1.0) * PI * 0.25) * sqrt(2.0)
			var i0 := maxi(0, at - from)
			var i1 := mini(n, at + cl.size() - from)
			for i in range(i0, i1):
				var j := from + i - at
				var f := float(from + i) / fade_n if at < 0 and from + i < fade_n else 1.0
				l[i] += cl[j] * gl * f
				r[i] += cr[j] * gr * f
	return [l, r]
