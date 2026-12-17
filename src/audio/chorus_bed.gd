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
## (that voice's own level, followed: [VoiceDuck]), and comes back up as it pauses; the bed it is laid on is left as it is.
##
## HEARD AS IT IS SET: where it is handed [member mix_of], each voice's gain is its drawn level and tier as that mix has it
## ([CrowdMix]: the crowd's Level, Spread, Duck and each tier's level), asked as each stretch is rendered, so a dial is heard
## within the stretch rendered ahead.
##
## SOME OF ITS VOICES MOVE ([CrowdMoves], as the mix's Walk by, Come and go and Walk draw them): a moving voice's line is heard as
## both its ears together, put between the ears and made quieter by where the voice is, block by block of [constant BLOCK] frames
## counted from the bed's first frame (so a stretch sliced any way is the same).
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
## Frames a moving voice stays put for (a power of two: its shift).
const BLOCK_SHIFT := 7
const BLOCK := 1 << BLOCK_SHIFT
## How far it goes down under a voice speaking (dB; 0 not at all): [VoiceDuck]'s, or its mix's.
var duck := VoiceDuck.DUCK
## `() -> Dictionary`, how the crowd is heard as it stands ([CrowdMix]: `{level, spread, duck, tiers}`); unset, as drawn.
var mix_of := Callable()
var _middle := 0.0                # the crowd's middle level (dB), what its Spread is round

var _voices: Array = []           # [{left, right: Array[PackedFloat32Array], lengths (s), speaks, gain, spread, seed, longest}]
var _sr := 22050
var _t0 := 0.0                    # show time of this bed's first frame
var _inner: SoundBed = null
var _ahead := AheadFrames.new()   # rendered and not yet handed out, ahead on a worker
var _follow := VoiceDuck.new()    # what the crowd is heard at under the voice


## A bed saying [param voices] at [param sample_rate], its first frame at show time [param t0], laid over [param inner] (null for
## silence). Each voice is `{left, right (its takes' ears at [param sample_rate], the same length each), speaks (how, [method
## Chorus.act_of]), level (dB), tier, spread (0 where its takes are placed already, to 1), seed}`; a voice with no takes is left
## out.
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
			"level": float(c.get("level", 0.0)), "tier": String(c.get("tier", "")),
			"gain": db_to_linear(float(c.get("level", 0.0))), "spread": clampf(float(c.get("spread", 0.0)), 0.0, 1.0),
			"seed": int(c.get("seed", 0)), "longest": longest})
	var levels := PackedFloat32Array()
	for v: Dictionary in _voices:
		levels.append(float(v["level"]))
	_middle = CrowdMix.middle_of(levels)


func active() -> bool:
	return not _voices.is_empty() or (_inner != null and _inner.active())


func set_level(d: float) -> void:
	if _inner != null:
		_inner.set_level(d)


func mix(voice: PackedVector2Array) -> PackedVector2Array:
	# the voice as handed, followed: a packed array is passed by reference, and the bed under it mixes into it
	var said_by := voice.duplicate() if _inner != null and not _voices.is_empty() else voice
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
	if mix_of.is_valid():
		duck = CrowdMix.duck_of(mix_of.call())
	_follow.by = duck
	_follow.ready(_sr)
	for i in n:
		var said := said_by[i]
		var down := _follow.gain(maxf(absf(said.x), absf(said.y)))
		var v := out[i]
		var x := v.x + ol[at + i] * down
		var y := v.y + o_r[at + i] * down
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
	# each voice at its gain as the mix stands, and moving as it says (copies: the takes are shared, never written)
	var mix: Dictionary = mix_of.call() if mix_of.is_valid() else {}
	var heard: Array = []
	for v: Dictionary in _voices:
		var c := v.duplicate()
		if mix_of.is_valid():
			c["gain"] = CrowdMix.gain_of(float(v["level"]), String(v["tier"]), _middle, mix)
		c["moves"] = CrowdMoves.of(int(v["seed"]), float(v["level"]), _middle, mix)
		heard.append(c)
	return {"voices": heard, "from": from, "n": n, "sr": _sr, "t0": _t0}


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
		var moves: Dictionary = c.get("moves", {})
		for s in Chorus.turns(c["speaks"], c["lengths"], int(c["seed"]), start - float(c["longest"]), end):
			var cl: PackedFloat32Array = lefts[s.line]
			var cr: PackedFloat32Array = rights[s.line]
			# the frame of the bed the line begins at: before the first where it was being said as the bed began
			var at := roundi((s.at - t0) * sr)
			if not moves.is_empty():
				_moving(l, r, cl, cr, at, from, n, t0, sr, float(c["gain"]), moves, s)
				continue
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


# A moving voice's line [param cl], [param cr] begun at frame [param at] of the bed, mixed into [param l], [param r] (frames
# [param from] on, [param n] of them) as both ears together, each block of frames at where the voice is then ([method
# CrowdMoves.ears]) and its [param gain].
static func _moving(l: PackedFloat32Array, r: PackedFloat32Array, cl: PackedFloat32Array, cr: PackedFloat32Array, at: int,
		from: int, n: int, t0: float, sr: float, gain: float, moves: Dictionary, s: Chorus.Said) -> void:
	var i0 := maxi(0, at - from)
	var i1 := mini(n, at + cl.size() - from)
	if i1 <= i0:
		return
	var fade_n := maxf(FADE * sr, 1.0)
	var line_s := float(cl.size()) / sr
	var b0 := (from + i0) >> BLOCK_SHIFT
	var b1 := (from + i1 - 1) >> BLOCK_SHIFT
	var el := PackedFloat32Array()
	var er := PackedFloat32Array()
	el.resize(b1 - b0 + 1)
	er.resize(b1 - b0 + 1)
	for b in range(b0, b1 + 1):
		var e := CrowdMoves.ears(moves, t0 + float(b << BLOCK_SHIFT) / sr, s.at, line_s, s.who) * gain * 0.5
		el[b - b0] = e.x
		er[b - b0] = e.y
	for i in range(i0, i1):
		var j := from + i - at
		var f := float(from + i) / fade_n if at < 0 and from + i < fade_n else 1.0
		var m := (cl[j] + cr[j]) * f
		var k := ((from + i) >> BLOCK_SHIFT) - b0
		l[i] += m * el[k]
		r[i] += m * er[k]
