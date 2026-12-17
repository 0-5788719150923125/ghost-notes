extends "res://tests/unit_case.gd"

## Test for a song laid under a voice ([SongBed]). It holds:
##
## - before its start it is silent, from it the file's own samples (resampled to the reading's rate), and past its end silent
##   again - the control, looped, plays the file again from its start;
## - its level scales it (-6 dB about half); a level changed as it plays is heard at once, eased in over a few hundredths of a
##   second - the control, with nothing to ask, the level it was made with stays;
## - entered part way through, it fades in from nothing, then plays the file's own samples;
## - started 0.4 s into itself (`into`), it begins that far into the file and ends as much sooner, and looped plays again from
##   there - the control, started at its first moment, plays the file from its start;
## - the samples are the same however a caller slices its calls, a worker rendering ahead or not;
## - it says how much of it is rendered ahead ([method SoundBed.ahead]): none before a worker has made any - the control - then
##   what was made, less what a mix has taken;
## - it is mixed over the bed it is laid on, and hands that bed the reading's level and gain;
## - one set to duck (a song heard in the crowd) goes down by its duck while the voice it is laid under speaks, as a crowd does
##   ([VoiceDuck]) - the control, one not set to duck, plays as loud under the voice as under silence.
##
## Run: a unit of tests/audio/audio_units_check.gd (`-- --only=song_bed_unit`)

const Bed := preload("res://src/audio/song_bed.gd")

const SR := 48000
const RATE := 44100
const LENGTH := 1.0
const START := 2.0

var _fails: Array = []
var _scratch := ""


## A bed that lays a constant under what it is handed, and keeps the level it was told.
class Flat extends SoundBed:
	var told := -1.0

	func active() -> bool:
		return true

	func set_level(d: float) -> void:
		told = d

	func mix(voice: PackedVector2Array) -> PackedVector2Array:
		var out := voice.duplicate()
		for i in out.size():
			out[i] += Vector2(0.1, 0.1)
		return out


func _init() -> void:
	_scratch = OS.get_user_data_dir().path_join("song_bed_unit")
	DirAccess.make_dir_recursive_absolute(_scratch)
	var wav := _scratch.path_join("song.wav")
	_write_wav(wav)
	var whole := int(4.5 * SR)
	# once: silent, the song, silent
	var once := Bed.new(wav, START, false, 0.0, SR).render(whole)
	var before := _most(once, 0, int(START * SR) - 1)
	var during := _off(once, 0.0, START + 0.05, START + LENGTH - 0.05)
	var after := _most(once, int((START + LENGTH) * SR) + 2, whole)
	_ok(before == 0.0, "before its start it is silent (%.4f)" % before)
	_ok(during < 0.01, "from its start it plays the file's own samples, resampled (off by %.4f)" % during)
	_ok(after == 0.0, "played once, it is silent past its end (%.4f)" % after)
	# looped: the file again from its start
	var looped := Bed.new(wav, START, true, 0.0, SR).render(whole)
	var again := _off(looped, 0.0, START + LENGTH + 0.05, START + 2.0 * LENGTH - 0.05, LENGTH)
	_ok(_most(looped, int((START + LENGTH) * SR) + 2, whole) > 0.2 and again < 0.01,
		"the control, looped: past its end it plays the file again from its start (off by %.4f)" % again)
	# started into itself: from there in the file, sooner done; looped, again from there
	var into_bed: SongBed = Bed.new(wav, START, false, 0.0, SR)
	into_bed.into = 0.4
	var in_it := into_bed.render(whole)
	var off_in := _off(in_it, 0.0, START + 0.05, START + LENGTH - 0.4 - 0.05, -0.4)
	var off_whole := _off(once, 0.0, START + 0.05, START + LENGTH - 0.4 - 0.05, -0.4)
	var sooner := _most(in_it, int((START + LENGTH - 0.4) * SR) + 2, whole)
	_ok(off_in < 0.01 and off_whole > 0.1 and sooner == 0.0,
		"started 0.4 s into itself, it plays the file from 0.4 s in (off by %.4f; the control, from its first moment, off by %.4f) and is done 0.4 s sooner"
		% [off_in, off_whole])
	var round_bed: SongBed = Bed.new(wav, START, true, 0.0, SR)
	round_bed.into = 0.4
	var round := round_bed.render(whole)
	var again_shifted := _off(round, 0.0, START + 0.6 + 0.05, START + 1.2 - 0.05, -0.4 + 0.6)
	_ok(again_shifted < 0.01, "looped, it plays again from there (off by %.4f)" % again_shifted)
	# its level
	var half := Bed.new(wav, START, false, -6.0, SR).render(whole)
	var ratio := _most(half, 0, whole) / maxf(_most(once, 0, whole), 1e-6)
	_ok(absf(ratio - 0.501) < 0.01, "its level scales it: -6 dB is about half (%.3f)" % ratio)
	# a level changed as it plays
	var told := [0.0]
	var turned: SongBed = Bed.new(wav, 0.0, true, 0.0, SR)
	turned.level_of = func() -> float: return float(told[0])
	var step := int(0.1 * SR)
	var loud := _most(turned.render(step), 0, step)
	told[0] = -12.0
	turned.set_level(0.5)
	var easing := turned.render(3 * step)
	var quiet := _most(easing, 2 * step, 3 * step)
	var jump := 0.0
	for i in range(1, 200):
		jump = maxf(jump, absf(easing[i].x - easing[i - 1].x))
	var fixed: SongBed = Bed.new(wav, 0.0, true, 0.0, SR)
	fixed.render(step)
	fixed.set_level(0.5)
	var same := _most(fixed.render(step), step / 2, step)
	_ok(absf(quiet / loud - 0.251) < 0.01 and jump < 0.08 and absf(same / loud - 1.0) < 0.01,
		"a level changed as it plays is heard at once, eased (%.3f, steps %.3f); the control, nothing to ask, keeps its own (%.3f)"
		% [quiet / loud, jump, same / loud])
	# entered part way through
	var t0 := START + 0.4
	var mid := Bed.new(wav, START, false, 0.0, SR, t0).render(int(0.3 * SR))
	var first := absf(mid[0].x)
	var settled := _off(mid, t0, t0 + 0.05, t0 + 0.25)
	_ok(first == 0.0 and settled < 0.01,
		"entered part way through, it fades in from nothing (%.4f), then plays the file (off by %.4f)" % [first, settled])
	# sliced however the caller likes, with a worker ahead
	var sliced := PackedVector2Array()
	var bed: SongBed = Bed.new(wav, START, true, 0.0, SR, 1.5)
	var sizes := [1, 4097, 300, 48000, 17, 9000]
	var k := 0
	while sliced.size() < 2 * SR:
		bed.prefetch(0.5)
		var silent := PackedVector2Array()
		silent.resize(int(sizes[k % sizes.size()]))
		sliced.append_array(bed.mix(silent))
		k += 1
	bed.finish()
	var straight := Bed.new(wav, START, true, 0.0, SR, 1.5).render(sliced.size())
	var diff := 0.0
	for i in sliced.size():
		diff = maxf(diff, (sliced[i] - straight[i]).abs().x + (sliced[i] - straight[i]).abs().y)
	_ok(diff == 0.0, "the samples are the same however the calls are sliced, a worker rendering ahead (%.6f)" % diff)
	# what a worker has made ahead is what a mix takes with nothing left to render
	var led: SongBed = Bed.new(wav, START, true, 0.0, SR)
	_ok(led.ahead() == 0, "control: a bed nothing has rendered has nothing ahead (%d)" % led.ahead())
	led.prefetch(0.5)
	led.finish()
	var made_ahead := led.ahead()
	var some := PackedVector2Array()
	some.resize(1000)
	led.mix(some)
	_ok(made_ahead >= int(0.5 * SR) and led.ahead() == made_ahead - 1000 and SoundBed.new().ahead() > SR * 3600,
		"rendered ahead, it says how much a mix takes without rendering (%d, %d after a thousand); a bed with nothing to render, any"
			% [made_ahead, led.ahead()])
	# over the bed it is laid on
	var flat := Flat.new()
	var over: SongBed = Bed.new(wav, START, false, 0.0, SR, 0.0, flat)
	over.set_level(0.7)
	over.gain_db = -3.0
	var silent := PackedVector2Array()
	silent.resize(int(2.5 * SR))
	var laid := over.mix(silent)
	var base := laid[100].x
	var song := laid[int((START + 0.25) * SR)].x - 0.1
	var want := 0.5 * sin(TAU * 441.0 * 0.25)
	_ok(absf(base - 0.1) < 1e-6 and absf(song - want) < 0.01 and flat.told == 0.7 and flat.gain_db == -3.0,
		"it is mixed over the bed it is laid on (%.3f, %.3f) and hands it the reading's level and gain" % [base, song])
	var spoken := PackedVector2Array()
	spoken.resize(int(2.5 * SR))
	for i in spoken.size():
		spoken[i] = Vector2.ONE * 0.3 * sin(TAU * 200.0 * float(i) / SR)
	var at := int((START + 0.4) * SR)
	var heard := func(ducks: float, voice: PackedVector2Array) -> float:
		var b := SongBed.new(wav, START, false, 0.0, SR)
		b.duck = ducks
		var o := b.mix(voice.duplicate())
		return absf(o[at].x - voice[at].x) / maxf(absf(_left(0.4)), 0.0001)
	var down := float(heard.call(VoiceDuck.DUCK, spoken))
	_ok(absf(down - db_to_linear(-VoiceDuck.DUCK)) < 0.03 and float(heard.call(VoiceDuck.DUCK, silent)) > 0.99,
		"set to duck, it goes down by its duck while the voice speaks (%.3f), and plays whole under silence" % down)
	_ok(float(heard.call(0.0, spoken)) > 0.99, "control: not set to duck, it plays as loud under the voice")
	Files.remove_tree(_scratch)
	if _fails.is_empty():
		print("song_bed_unit: ALL OK")
		quit(0)
	else:
		for e: Variant in _fails:
			print("song_bed_unit: FAIL  " + e)
		quit(1)


## The file's left channel at song time [param s]: what the fixture holds.
static func _left(s: float) -> float:
	return 0.5 * sin(TAU * 441.0 * s)


## The most [param out] (a bed from show time [param t0]) is off the file between show times [param a] and [param b], the
## song's moment there [param skip] seconds past its start less.
func _off(out: PackedVector2Array, t0: float, a: float, b: float, skip := 0.0) -> float:
	var most := 0.0
	for i in range(int((a - t0) * SR), int((b - t0) * SR)):
		var s := float(i) / float(SR) + t0 - START - skip
		most = maxf(most, absf(out[i].x - _left(s)))
		most = maxf(most, absf(out[i].y - 0.5 * _left(s)))
	return most


func _most(out: PackedVector2Array, a: int, b: int) -> float:
	var most := 0.0
	for i in range(a, mini(b, out.size())):
		most = maxf(most, maxf(absf(out[i].x), absf(out[i].y)))
	return most


## The fixture: a second of a 441 Hz tone, 16-bit stereo at [constant RATE], its right channel half its left.
func _write_wav(path: String) -> void:
	var frames := int(LENGTH * RATE)
	var data := PackedByteArray()
	data.resize(frames * 4)
	for i in frames:
		var v := _left(float(i) / float(RATE))
		data.encode_s16(i * 4, int(v * 32767.0))
		data.encode_s16(i * 4 + 2, int(0.5 * v * 32767.0))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(2)
	f.store_32(RATE)
	f.store_32(RATE * 4)
	f.store_16(4)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data.size())
	f.store_buffer(data)
	f.close()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)
	print(("  ok    " if cond else "  FAIL  ") + what)
