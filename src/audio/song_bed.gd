extends SoundBed
class_name SongBed

## SongBed - a song laid under a voice: a WAV (16-bit or float, [method HeardWave.wav_info]) read where it lies, never held
## whole, resampled to the reading's rate. It begins at show time `start`, from [member into] into the song (its own moment
## there: a quiet opening passed over), plays once or loops (again from there), and is mixed at its own level over the bed it
## is laid on (the place the reading is in, `inner`, which keeps the level and gain the reading sets). Entered part way through
## (a play begun past its start, or a song begun past its own first moment), it fades in over [constant FADE], so it never clicks.
##
## Its level is applied as it is mixed, never rendered in: where it is handed [member level_of], the level is asked again at
## every [method set_level] (the reading's, each frame, on the app's thread) and heard at once, eased over [constant EASE].
##
## Rendered ahead on a worker as a [Soundscape] is ([method prefetch], [AheadFrames]): the worker holds only its own copies and
## writes into a box of its own, and [method mix] renders what it lacks itself. The samples are the same however the caller slices
## its calls.

## Seconds a song entered part way through fades in over.
const FADE := 0.03
## Source frames read from the file at once.
const READ := 32768
## Seconds a change of level eases over, so a dial dragged is heard smoothly.
const EASE := 0.03
## A level this low or lower (dB) is silence: the song off.
const SILENT := -60.0

## `() -> float`, its level in dB as it stands, asked at every [method set_level]: a level changed as it plays. Unset, the level
## it was made with.
var level_of := Callable()
## How far it goes down while the voice it is laid under speaks (dB; 0 not at all, as a song under a reading is): a song heard
## in the crowd stays behind the voices as the crowd does ([VoiceDuck]).
var duck := 0.0
## How far into the song it begins (seconds): at its start the song's own moment there, the opening before it never heard.
var into := 0.0
var _follow: VoiceDuck = null

var _path := ""
var _info := {}                   # the WAV's shape, {} where it cannot be read
var _start := 0.0                 # show time the song begins at
var _loop := false
var _gain := 1.0                  # its level, linear
var _heard := 1.0                 # the level heard now, easing toward it
var _sr := 48000
var _t0 := 0.0                    # show time of this bed's first sample
var _inner: SoundBed = null       # the bed it is laid over, or null
var _ahead := AheadFrames.new()   # rendered and not yet handed out, ahead on a worker


## A bed playing the WAV at [param path] from show time [param start] ([param loop]ed or once), at [param level_db] over its own
## level, at [param sample_rate], its first sample at show time [param t0], laid over [param inner] (null for silence).
func _init(path: String, start: float, loop: bool, level_db: float, sample_rate: int, t0 := 0.0, inner: SoundBed = null) -> void:
	_path = path
	_info = HeardWave.wav_info(path) if not path.is_empty() and FileAccess.file_exists(path) else {}
	if not _info.is_empty() and int(_info["frames"]) <= 0:
		_info = {}
	_start = maxf(start, 0.0)
	_loop = loop
	_gain = gain_of(level_db)
	_heard = _gain
	_sr = maxi(sample_rate, 1)
	_t0 = t0
	_inner = inner


func active() -> bool:
	return not _info.is_empty() or (_inner != null and _inner.active())


## The reading's level is the place's: handed on to the bed it is laid over. The song's own is asked again ([member level_of]).
func set_level(d: float) -> void:
	if _inner != null:
		_inner.set_level(d)
	if level_of.is_valid():
		_gain = gain_of(float(level_of.call()))


func mix(voice: PackedVector2Array) -> PackedVector2Array:
	# the voice as handed, followed where it ducks: a packed array is passed by reference, and the bed under it mixes into it
	var said_by := voice.duplicate() if duck > 0.0 and _inner != null else voice
	var out := voice
	if _inner != null:
		_inner.gain_db = gain_db
		out = _inner.mix(voice)
	if _info.is_empty():
		return out
	var n := out.size()
	_ahead.fill(n, _job, SongBed.made)
	var at := _ahead.at
	var ol := _ahead.left
	var o_r := _ahead.right
	var k := 1.0 - exp(-1.0 / (EASE * float(_sr)))
	var g := _heard
	var want := _gain
	if duck > 0.0 and _follow == null:
		_follow = VoiceDuck.new()
	if _follow != null:
		_follow.by = duck
		_follow.ready(_sr)
	for i in n:
		g += (want - g) * k
		var heard := g
		if _follow != null:
			heard *= _follow.gain(maxf(absf(said_by[i].x), absf(said_by[i].y)))
		var v := out[i]
		var x := v.x + ol[at + i] * heard
		var y := v.y + o_r[at + i] * heard
		# a soft knee above 0.9, as the place's, so the song under a loud word bends rather than clips
		if absf(x) > 0.9:
			x = signf(x) * (0.9 + 0.1 * tanh((absf(x) - 0.9) * 10.0))
		if absf(y) > 0.9:
			y = signf(y) * (0.9 + 0.1 * tanh((absf(y) - 0.9) * 10.0))
		out[i] = Vector2(x, y)
	_heard = g
	_ahead.handed(n)
	return out


## The song alone, [param n] samples of it (for a probe, and a test).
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
	if _info.is_empty():
		return
	_ahead.start(int(seconds * _sr), _job, SongBed.made)


func ahead() -> int:
	var own := 1 << 30
	if not _info.is_empty():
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


## A level [param db] as the gain the song is mixed at: none at [constant SILENT] and below.
static func gain_of(db: float) -> float:
	return 0.0 if db <= SILENT else db_to_linear(db)


## What a render of [param n] frames from frame [param from] is made from: copies only, for a worker.
func _job(from: int, n: int) -> Dictionary:
	return {"path": _path, "info": _info.duplicate(), "from": from, "n": n, "sr": _sr, "t0": _t0, "start": _start,
		"loop": _loop, "into": maxf(into, 0.0)}


## [param job]'s frames ([method _job]): `[left, right]`, frame k of the bed at show time `t0 + (from + k) / sr` - the song's
## moment there ([member into] on from its start), before its start and past its end (unlooped) silence, read off the disk and
## drawn between its frames, at the song's own level (its level is the mix's).
static func made(job: Dictionary) -> Array:
	var n := int(job["n"])
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	l.resize(n)
	r.resize(n)
	var info: Dictionary = job["info"]
	var rate := float(info["rate"])
	var frames := int(info["frames"])
	var ch := int(info["channels"])
	var wide := int(info["bits"]) / 8
	var frame := ch * wide
	var is_float := bool(info["float"])
	var sr := float(job["sr"])
	var from := int(job["from"])
	var t0 := float(job["t0"])
	var start := float(job["start"])
	var loop := bool(job["loop"])
	var into := float(job.get("into", 0.0))
	var length := float(frames) / rate
	# where the bed begins in the song: past its start, a fade in from there, so a play begun part way never clicks
	var entered := t0 - start
	var fade_n := FADE * sr
	var f := FileAccess.open(String(job["path"]), FileAccess.READ)
	if f == null:
		return [l, r]
	var b0 := -1                    # the first source frame held, and what is held of each channel
	var bl := PackedFloat32Array()
	var br := PackedFloat32Array()
	for k in n:
		var since := (t0 + float(from + k) / sr) - start
		if since < 0.0:
			continue
		var s := into + since
		if loop and length > into:
			s = into + fmod(since, length - into)
		elif s >= length:
			continue
		var x := s * rate
		var j := int(x)
		if b0 < 0 or j < b0 or j + 1 >= b0 + bl.size():
			b0 = j
			var count := mini(READ, frames - j)
			if count <= 0:
				continue
			f.seek(int(info["offset"]) + j * frame)
			var buf := f.get_buffer(count * frame)
			count = buf.size() / frame
			bl.resize(count)
			br.resize(count)
			for q in count:
				var o := q * frame
				var a := buf.decode_float(o) if is_float else float(buf.decode_s16(o)) / 32768.0
				var c := a
				if ch > 1:
					c = buf.decode_float(o + 4) if is_float else float(buf.decode_s16(o + 2)) / 32768.0
				bl[q] = a
				br[q] = c
		var u := j - b0
		var w := x - float(j)
		var u1 := mini(u + 1, bl.size() - 1)
		var g := 1.0
		if entered > 0.0 and float(from + k) < fade_n:
			g *= float(from + k) / fade_n
		if into > 0.0 and since < FADE:
			g *= since / FADE
		l[k] = lerpf(bl[u], bl[u1], w) * g
		r[k] = lerpf(br[u], br[u1], w) * g
	return [l, r]
