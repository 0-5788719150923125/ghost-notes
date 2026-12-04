extends SoundBed
class_name SongBed

## SongBed - a song laid under a voice: a WAV (16-bit or float, [method HeardWave.wav_info]) read where it lies, never held
## whole, resampled to the reading's rate. It begins at show time `start`, plays once or loops, and is mixed at its own
## level over the bed it is laid on (the place the reading is in, `inner`, which keeps the level and gain the reading sets).
## Entered part way through (a play begun past its start), it fades in over [constant FADE], so it never clicks.
##
## Its level is applied as it is mixed, never rendered in: where it is handed [member level_of], the level is asked again at
## every [method set_level] (the reading's, each frame, on the app's thread) and heard at once, eased over [constant EASE].
##
## Rendered ahead on a worker as a [Soundscape] is ([method prefetch]): the worker holds only its own copies and writes into a
## box of its own, and [method mix] renders what it lacks itself. The samples are the same however the caller slices its calls.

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

var _path := ""
var _info := {}                   # the WAV's shape, {} where it cannot be read
var _start := 0.0                 # show time the song begins at
var _loop := false
var _gain := 1.0                  # its level, linear
var _heard := 1.0                 # the level heard now, easing toward it
var _sr := 48000
var _t0 := 0.0                    # show time of this bed's first sample
var _inner: SoundBed = null       # the bed it is laid over, or null
var _done := 0                    # frames rendered so far, from the first
var _ol := PackedFloat32Array()   # rendered and not yet handed out
var _or := PackedFloat32Array()
var _oat := 0
var _task := -1
var _made := {}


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
	var out := voice
	if _inner != null:
		_inner.gain_db = gain_db
		out = _inner.mix(voice)
	if _info.is_empty():
		return out
	var n := out.size()
	_fill(n)
	var at := _oat
	var k := 1.0 - exp(-1.0 / (EASE * float(_sr)))
	var g := _heard
	var want := _gain
	for i in n:
		g += (want - g) * k
		var v := out[i]
		var x := v.x + _ol[at + i] * g
		var y := v.y + _or[at + i] * g
		# a soft knee above 0.9, as the place's, so the song under a loud word bends rather than clips
		if absf(x) > 0.9:
			x = signf(x) * (0.9 + 0.1 * tanh((absf(x) - 0.9) * 10.0))
		if absf(y) > 0.9:
			y = signf(y) * (0.9 + 0.1 * tanh((absf(y) - 0.9) * 10.0))
		out[i] = Vector2(x, y)
	_heard = g
	_oat += n
	if _oat >= 8192:
		_ol = _ol.slice(_oat)
		_or = _or.slice(_oat)
		_oat = 0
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
	_collect(false)
	var n := int(seconds * _sr)
	if _task < 0 and _ol.size() - _oat < n:
		var job := _job(_done, n)
		var box := {}
		_made = box
		_task = WorkerThreadPool.add_task(func() -> void: box["out"] = SongBed.made(job), false, "song bed")


func ahead() -> int:
	var own := 1 << 30
	if not _info.is_empty():
		_collect(false)
		own = _ol.size() - _oat
	return mini(own, _inner.ahead()) if _inner != null else own


func finish() -> void:
	if _inner != null:
		_inner.finish()
	_collect(true)


## Let go while the worker runs: never waited for here ([Workers]) - it holds only its own copies and its box.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)


## A level [param db] as the gain the song is mixed at: none at [constant SILENT] and below.
static func gain_of(db: float) -> float:
	return 0.0 if db <= SILENT else db_to_linear(db)


## What a render of [param n] frames from frame [param from] is made from: copies only, for a worker.
func _job(from: int, n: int) -> Dictionary:
	return {"path": _path, "info": _info.duplicate(), "from": from, "n": n, "sr": _sr, "t0": _t0, "start": _start,
		"loop": _loop}


func _collect(wait: bool) -> void:
	if _task < 0 or (not wait and not WorkerThreadPool.is_task_completed(_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var got: Array = _made.get("out", [PackedFloat32Array(), PackedFloat32Array()])
	_made = {}
	_ol.append_array(got[0])
	_or.append_array(got[1])
	_done += (got[0] as PackedFloat32Array).size()


func _fill(n: int) -> void:
	if _ol.size() - _oat < n:
		_collect(true)
	var short := n - (_ol.size() - _oat)
	if short > 0:
		var got := made(_job(_done, short))
		_ol.append_array(got[0])
		_or.append_array(got[1])
		_done += short


## [param job]'s frames ([method _job]): `[left, right]`, frame k of the bed at show time `t0 + (from + k) / sr` - the song's
## moment there, before its start and past its end (unlooped) silence, read off the disk and drawn between its frames, at the
## song's own level (its level is the mix's).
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
		var s := (t0 + float(from + k) / sr) - start
		if s < 0.0:
			continue
		if loop:
			s = fmod(s, length)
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
		l[k] = lerpf(bl[u], bl[u1], w) * g
		r[k] = lerpf(br[u], br[u1], w) * g
	return [l, r]
