extends RefCounted
class_name PlacedSound

## PlacedSound - a sound heard from where a voice would be: one more speaker in a crowd, its seat, presence, room, echo and lean,
## and its Near moving it nearer and farther now and then as a crowd's voices move line by line ([method VoiceFX.near_plan], a
## move each [constant PIECE] seconds) - the Voice card's chain ([VoiceFX], [method Delivery.apply_fx]) run over it, both ears.
## Read and written a [constant CHUNK] of frames at a time, so a long sound is never held whole; heard at [constant RATE]
## (low-passed first where it is finer: a voice at a distance needs no more, and the chain costs half) and kept as a 16-bit WAV of
## both ears (what [SongBed] reads, resampling it), its room's tail rung out.
##
## [method placed] runs on a worker; [method begin] starts one there and returns, [method making] and [method failed] say how it
## goes - nobody waits for it, so whoever asked may be gone by its end. Never in a read-only process. One place is kept for a
## sound ([method path_for]): placed again, the one before is let go.
##
## Test: tests/voice/placed_sound_unit.gd.

## Seconds between its moves nearer and farther, frames read at a time, and how long its room rings on after its end (seconds).
const PIECE := 8.0
const CHUNK := 16384
const TAIL := 1.6
## The rate it is heard and kept at, and where a finer sound is cut above first (a share of it).
const RATE := 24000
const CUT := 0.45
## Where a sound heard in a crowd stands, where its settings say nothing: a little nearer than most of the crowd.
const PLACE := {"seat": 40.0, "near": 0.35, "lean": 0.3, "presence": 0.75, "room": 0.25, "echo": 0.05}

## The most of a sound placed past where it is begun (s): more than any show plays, and a long recording's whole hour of work
## (its chain is GDScript, a sizable share of a second per second) is never spent on what is never heard.
const LONGEST := 600.0
## Beside a sound being placed: the number of the process placing it.
const CLAIM := ".placing"

# what is being placed, each kept path to true; and why each that failed did, kept path to words
static var _making := {}
static var _failed := {}
# how far along each placing is (kept path to 0-1), written by its worker
static var _share := {}
static var _share_lock := Mutex.new()


## Where a sound kept at [param from] heard from place [param s] is kept: beside it, named by the place.
static func path_for(from: String, s: Dictionary) -> String:
	var place := settings_of(s)
	var said := PackedStringArray()
	for k: String in PLACE:
		said.append("%s=%.3f" % [k, float(place[k])])
	said.append("rate=%d" % RATE)
	said.append("from=%.1f,most=%d" % [maxf(float(s.get("start", 0.0)), 0.0), int(LONGEST)])
	return "%s.placed-%s.wav" % [from.get_basename(), ",".join(said).sha256_text().substr(0, 10)]


## [method placed] begun on a worker, unless it is under way, kept or failed already, or this process is read-only.
static func begin(from: String, s: Dictionary, to: String) -> void:
	if _making.has(to) or _failed.has(to) or FileAccess.file_exists(to) or not Settings.keeps_made():
		return
	# (one process places a sound: another that wants it - the window and the stage both open the note - waits for the file)
	if _claimed_elsewhere(to):
		return
	Files.write_text(to + CLAIM, str(OS.get_process_id()))
	_making[to] = true
	var why: String = await Workers.away(placed.bind(from, s.duplicate(), to), "a sound placed", "it could not be placed")
	_making.erase(to)
	Files.remove(to + CLAIM)
	if not why.is_empty():
		_failed[to] = why
		push_warning("ghost: PlacedSound - %s: %s" % [to.get_file(), why])
		return
	# one place kept for a sound: those it was heard from before let go
	var dir := to.get_base_dir()
	var stem := to.get_file().get_slice(".placed-", 0) + ".placed-"
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(stem) and f.ends_with(".wav") and f != to.get_file() and not _making.has(dir.path_join(f)):
			Files.remove(dir.path_join(f))


# Whether another process that is still running is placing the sound for `to` (its claim beside it); a claim left by one that
# has ended is taken over.
static func _claimed_elsewhere(to: String) -> bool:
	if not FileAccess.file_exists(to + CLAIM):
		return false
	var pid := FileAccess.get_file_as_string(to + CLAIM).strip_edges().to_int()
	return pid > 0 and pid != OS.get_process_id() and OS.is_process_running(pid)


## Whether the sound for [param to] is being placed now.
static func making(to: String) -> bool:
	return _making.has(to) or _claimed_elsewhere(to)


## How much of the sound for [param to] is placed so far (0-1), 0 where none is being placed.
static func share(to: String) -> float:
	_share_lock.lock()
	var s := float(_share.get(to, 0.0))
	_share_lock.unlock()
	return s


## Why the sound for [param to] could not be placed, "" where it was not tried or it was.
static func failed(to: String) -> String:
	return String(_failed.get(to, ""))


## [param s] (a place: [constant PLACE]'s keys) as the voice chain reads a voice's settings.
static func settings_of(s: Dictionary) -> Dictionary:
	var out := {"resonance": 0.0, "ambience": 0.0}
	for k: String in PLACE:
		var v: Variant = s.get(k)
		out[k] = float(v) if v is float or v is int else float(PLACE[k])
	return out


## The WAV at [param from] heard from place [param s] ([method settings_of]), kept at [param to]: "" kept, else why not.
static func placed(from: String, s: Dictionary, to: String) -> String:
	var info := HeardWave.wav_info(from)
	if info.is_empty() or int(info.get("frames", 0)) <= 0:
		return "there is no sound to place at %s" % from
	var sr := int(info["rate"])
	var frames := int(info["frames"])
	# (only as much as a show can hear: a long recording is placed from its start up to [constant LONGEST] seconds past it)
	frames = mini(frames, int((maxf(float(s.get("start", 0.0)), 0.0) + LONGEST) * sr))
	var channels := maxi(int(info["channels"]), 1)
	var is_float := bool(info["float"])
	var width := 4 if is_float else 2
	var place := settings_of(s)
	var fx := VoiceFX.new()
	fx.sample_rate = RATE
	fx.setup(RATE)
	Delivery.apply_fx(fx, place)
	fx.presence = clampf(float(place["presence"]), 0.02, 1.0)
	var piece := maxi(int(PIECE * RATE), 1)
	var ks := PackedFloat32Array()
	var who := PackedStringArray()
	for i in ceili(float(frames) * RATE / float(sr) / float(piece)) + 1:
		ks.append(float(place["near"]))
		who.append("placed")
	var plan := VoiceFX.near_plan(ks, who, hash(["placed", from.get_file(), frames]))
	var cuts: Array[PackedFloat32Array] = []
	if sr > RATE * 1.05:
		for q: float in [0.5412, 1.3066]:
			cuts.append(_low(CUT * RATE, sr, q))
	var held: Array[PackedFloat32Array] = []
	for c in cuts:
		held.append(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	var src := FileAccess.open(from, FileAccess.READ)
	var part := Files.part_of(to)
	var out := Files.stream(part)
	if src == null or out == null:
		return "the sound could not be read or kept"
	var head := PackedByteArray()
	head.resize(44)
	out.store_buffer(head)
	src.seek(int(info["offset"]))
	var step := float(sr) / float(RATE)
	var pos := 0.0                      # where the next sample heard falls, in the sound's own samples
	var prev := 0.0                     # the sound's sample before this chunk
	var done := 0
	var written := 0
	var next_move := 0
	while done < frames:
		if Workers.quitting:
			out.close()
			src.close()
			Files.remove(part)
			_share_lock.lock()
			_share.erase(to)
			_share_lock.unlock()
			return "the app quit before it was placed"
		var n := mini(CHUNK, frames - done)
		var raw := src.get_buffer(n * channels * width)
		var mono := PackedFloat32Array()
		mono.resize(n)
		for i in n:
			var sum := 0.0
			for c in channels:
				var at := (i * channels + c) * width
				sum += raw.decode_float(at) if is_float else float(raw.decode_s16(at)) / 32768.0
			mono[i] = sum / float(channels)
		for c in cuts.size():
			_filter(mono, cuts[c], held[c])
		var heard := PackedFloat32Array()
		while pos < float(done + n - 1):
			var at := pos - float(done)
			var k := floori(at)
			heard.append(lerpf(prev if k < 0 else mono[k], mono[k + 1], at - float(k)))
			pos += step
		prev = mono[n - 1]
		done += n
		_share_lock.lock()
		_share[to] = float(done) / float(frames)
		_share_lock.unlock()
		var k := 0
		while k < heard.size():
			if written >= next_move:
				var move: Dictionary = plan[mini(written / piece, plan.size() - 1)]
				fx.near_to(float(move.get("c", 0.0)), float(move.get("hush", 0.0)))
				next_move += piece
			var upto := mini(heard.size(), k + next_move - written)
			written += _put(out, fx.process_stereo(heard.slice(k, upto)))
			k = upto
	var tail := PackedFloat32Array()
	tail.resize(int(TAIL * RATE))
	written += _put(out, fx.process_stereo(tail))
	_head(out, written)
	out.close()
	src.close()
	_share_lock.lock()
	_share.erase(to)
	_share_lock.unlock()
	if FileAccess.file_exists(to):
		Files.remove(to)
	return Files.move(part, to)


# A low pass at [param hz] for a sound at [param sr] with [param q]: `[b0, b1, b2, a1, a2]`, a0 one.
static func _low(hz: float, sr: int, q: float) -> PackedFloat32Array:
	var w := TAU * hz / float(sr)
	var alpha := sin(w) / (2.0 * q)
	var a0 := 1.0 + alpha
	var b := (1.0 - cos(w)) * 0.5
	return PackedFloat32Array([b / a0, 2.0 * b / a0, b / a0, -2.0 * cos(w) / a0, (1.0 - alpha) / a0])


# [param x] filtered in place by [param f], its state ([param z]: the two samples in and out before) carried from the last.
static func _filter(x: PackedFloat32Array, f: PackedFloat32Array, z: PackedFloat32Array) -> void:
	var x1 := z[0]
	var x2 := z[1]
	var y1 := z[2]
	var y2 := z[3]
	for i in x.size():
		var v := x[i]
		var y := f[0] * v + f[1] * x1 + f[2] * x2 - f[3] * y1 - f[4] * y2
		x2 = x1
		x1 = v
		y2 = y1
		y1 = y
		x[i] = y
	z[0] = x1
	z[1] = x2
	z[2] = y1
	z[3] = y2


# [param frames] (both ears) written to [param out] as 16-bit frames: how many.
static func _put(out: FileAccess, frames: PackedVector2Array) -> int:
	var bytes := PackedByteArray()
	bytes.resize(frames.size() * 4)
	for i in frames.size():
		bytes.encode_s16(i * 4, int(clampf(frames[i].x, -1.0, 1.0) * 32767.0))
		bytes.encode_s16(i * 4 + 2, int(clampf(frames[i].y, -1.0, 1.0) * 32767.0))
	out.store_buffer(bytes)
	return frames.size()


# The WAV head of [param frames] 16-bit frames of both ears at [constant RATE], written at the start of [param out].
static func _head(out: FileAccess, frames: int) -> void:
	var data := frames * 4
	out.seek(0)
	out.store_buffer("RIFF".to_ascii_buffer())
	out.store_32(36 + data)
	out.store_buffer("WAVEfmt ".to_ascii_buffer())
	out.store_32(16)
	out.store_16(1)
	out.store_16(2)
	out.store_32(RATE)
	out.store_32(RATE * 4)
	out.store_16(4)
	out.store_16(16)
	out.store_buffer("data".to_ascii_buffer())
	out.store_32(data)
