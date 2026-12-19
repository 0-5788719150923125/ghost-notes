extends "res://tests/probe_case.gd"

## under_take_check - what is laid under a take kept is mixed as the take plays ([UnderTake]), never in it:
##
##   tests/run_boot_probe.sh tests/reading/under_take_check.gd 90
##
##   - what a take is said from ([method ReadingPanel.take_sig]) is the same whatever is under the voices and at whatever Level;
##     control: an intro held longer is another;
##   - a song laid into an export's take is heard from its Shift by at its Level, going out with the outro; controls: silence
##     before it, 12 dB less at 12 dB less;
##   - a level moved while the take plays is in what is heard next, the song not begun again (controls: the same level, the same
##     sound); sought, it is heard where the take is, and a place set another way is taken up where the take is;
##   - played beside a show's clock it is heard, kept a little ahead of it, and held as the show is paused;
##   - a reading begun part way hears what is under it at the whole show's time; control: from the top, at the show's start.

const ROOT := "user://under_take_check"
const SR := 22050
const SECONDS := 6.0

var _ed: ReadingPanel
var _level := -12.0
var _shift := 2.0


class OneSong extends ReadingBed:
	var of_whom: Callable

	func of(_export := false) -> ReadingBed.Place:
		return of_whom.call()


func _rms(a: PackedVector2Array, from: float, to: float) -> float:
	var sum := 0.0
	for i in range(int(from * SR), int(to * SR)):
		sum += a[i].x * a[i].x
	return sqrt(sum / ((to - from) * SR))


func _place(song: String) -> ReadingBed.Place:
	var start := _shift
	return ReadingBed.Place.new("song %.2f" % start, func(rate: int, t0: float) -> SoundBed:
		var bed := SongBed.new(song, start, false, _level, rate, t0)
		bed.level_of = func() -> float: return _level
		return bed)


func _ready() -> void:
	var root := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root)
	_ed = ReadingPanel.new()
	_ed._build_panel()
	var silent := PackedVector2Array()
	silent.resize(int(SECONDS * SR))
	var tone := silent.duplicate()
	for i in tone.size():
		tone[i] = Vector2.ONE * 0.5 * sin(TAU * 220.0 * float(i) / SR)
	var song := root.path_join("song.wav")
	var take := root.path_join("take.wav")
	Splice.write_wav(song, tone, 1, SR)
	Splice.write_wav(take, silent, 1, SR)
	Files.write_text(root.path_join("take.json"), JSON.stringify({"words": [], "bookend": {"in": 0.0, "out": 1.0}, "fade": []}))
	var bed := OneSong.new()
	bed.of_whom = _place.bind(song)

	var sig := _ed.take_sig("One two.")
	_ed.bed = bed
	var under_it := _ed.take_sig("One two.")
	_ed._cast._cast["level"] = -6.0
	var leveled := _ed.take_sig("One two.")
	_ed._cast._cast["level"] = 0.0
	var held := Director.intro_hold
	Director.intro_hold = held + 1.0
	var longer := _ed.take_sig("One two.")
	Director.intro_hold = held
	_ok(sig == under_it and sig == leveled, "what is under the voices and their Level are no part of a take")
	_ok(longer != sig, "the control: an intro held longer is another take")

	var heard := PackedFloat32Array()
	for db: float in [-12.0, -24.0]:
		_level = db
		var path := root.path_join("out.wav")
		Files.copy(take, path)
		Files.copy(take.get_basename() + ".json", path.get_basename() + ".json")
		_ok(UnderTake.lay(path, bed.of().bed(SR, 0.0), 1.0).is_empty(), "the song is laid into the export's take")
		var f := FileAccess.open(path, FileAccess.READ)
		var got := UnderTake.read(f, UnderTake.Frames.new(HeardWave.wav_info(path)), 0, int(SECONDS * SR))
		f.close()
		heard.append(_rms(got, 2.5, 4.5))
		if db == -12.0:
			_ok(_rms(got, 0.0, 1.95) < 0.0001 and heard[0] > 0.05, "silent to its Shift by, heard from there (%.3f)" % heard[0])
			_ok(_rms(got, 5.9, 5.99) < heard[0] * 0.1, "it goes out with the outro")
	_ok(absf(linear_to_db(heard[0] / heard[1]) - 12.0) < 0.3, "12 dB less is 12 dB less (%.2f)"
		% linear_to_db(heard[0] / heard[1]))

	# as it plays
	_level = -12.0
	var u := UnderTake.new(_ed)
	u.of(take)
	u._from(2.5)
	u._t = 2.5
	var loud := await _pull(u, 0.5)
	var same := await _pull(u, 0.3)
	var was := u._bed
	_level = 0.0
	u._bed.set_level(0.0)
	var louder := await _pull(u, 0.5)
	_ok(absf(_rms(loud, 0.2, 0.45) / _rms(same, 0.05, 0.25) - 1.0) < 0.05, "the control: the same level, the same sound")
	_ok(absf(linear_to_db(_rms(louder, 0.3, 0.45) / _rms(same, 0.05, 0.25)) - 12.0) < 0.5 and u._bed == was,
		"a level moved is heard in what plays next, the song going on")
	u._from(0.5)
	u._t = 0.5
	_ok(_rms(await _pull(u, 0.4), 0.0, 0.35) < 0.0001, "sought before its Shift by, it is silent")
	_shift = 0.0
	u._looked = UnderTake.LOOK
	u.tick(0.9, false, 0.0, 0.01, _ed)
	_ok(u._key == bed.of().key and u._bed != was, "a song shifted while the take plays is shifted at once")
	_ok(_rms(await _pull(u, 0.4), 0.1, 0.35) > 0.05, "...and heard")
	u.stop()

	# heard, beside a show's clock
	u.of(take)
	var from := Time.get_ticks_usec()
	var t := 0.0
	var peak := -200.0
	var bed_then: SoundBed = null
	while t < 2.5:
		t = 1.0 + float(Time.get_ticks_usec() - from) / 1e6
		u.tick(t, false, 0.0, 0.016, self)
		peak = maxf(peak, Mixer.peak(&"made").x)
		if t > 1.5 and bed_then == null:
			bed_then = u._bed
		await get_tree().process_frame
	var ahead := float(u._next) / SR - t
	_ok(peak > -20.0 and u._bed == bed_then, "played beside the clock, it is heard (%.1f dB) and goes on as one" % peak)
	_ok(ahead > 0.0 and ahead < UnderTake.LEAD + 0.1, "...kept a little ahead of it (%.2f s)" % ahead)
	u.tick(t, true, 0.0, 0.016, self)
	_ok(u._player.player.stream_paused, "paused, it is held at once")
	u.stop()

	var s := _ed._stream
	_ok(is_equal_approx(s._show_time(0), Spectrum.stream_origin()),
		"the control: from the top, what is under it starts with the show")
	s.chunks = [{}, {}]
	s._start_chunk = 1
	s._start_t = 30.0
	_ok(is_equal_approx(s._show_time(SR) - Spectrum.stream_origin(), 30.0 + float(SR) / float(_ed._sr)),
		"begun part way, what is under it is heard from there")
	s.chunks = []
	s._start_chunk = 0

	_ed.free()
	Files.remove_tree(root)
	print("under_take_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


# The next [param seconds] of what is under the take, waited for as its workers make it.
func _pull(u: UnderTake, seconds: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var want := int(seconds * SR)
	while out.size() < want:
		u._bed.prefetch()
		u._t = float(u._next) / SR
		out.append_array(u._made(want - out.size()))
		await get_tree().process_frame
	return out
