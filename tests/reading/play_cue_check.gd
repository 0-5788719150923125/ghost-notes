extends "res://tests/probe_case.gd"

## play_cue_check - a reading waits cued at its top, so Play only lets it go ([method ReadingStream.cue], [method
## ReadingPanel._cue_tick]).
##
##   tests/run_boot_probe.sh tests/reading/play_cue_check.gd 90
##
## On a kept take of its own under user:// (a reading begun with no voice host asked for anything), a panel built by hand:
##   - a cue has its take read on a worker, and begins nothing until it is (control: it is not read yet); Play pressed meanwhile
##     plays, and the cue then begins nothing;
##   - a cue begins the reading paused at its top: not playing, and nothing for Stop to end; control: Play, unheld, plays;
##   - Play on a cue lets it go, nothing begun again; Stop then ends it;
##   - the panel cues once the voice is ready and nothing has been touched for the settle, once for each edit and each Stop;
##     control: an edit within the settle, no cue;
##   - Stop on a cue of the words as they stand ends nothing; a cue of words since changed is put up again once the edit
##     settles, and Play on one reads the words again.

const ROOT := "user://play_cue_check"
const BODY := "One two three. Four five six."
const SR := 22050

var _ed: ReadingPanel
var _begun := 0
var _ended := 0


class KeptFeed extends EpisodeFeed:
	var path := ""

	func take() -> String:
		return path


class KeptPublish extends ReadingPublish:
	var kept: KeptFeed

	func feed() -> EpisodeFeed:
		return kept


class FixedWalk extends TextWalk:
	var text := ""

	func body(_pulled: String) -> String:
		return text


## Waits out the take a cue has read on a worker.
func _take_read() -> void:
	for frame in 600:
		if not _ed._stream._reading_take:
			return
		await get_tree().process_frame


func _ready() -> void:
	var root := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root)
	# built by hand, out of the tree: its _ready would start the voice host; one marked up stands in for it
	_ed = ReadingPanel.new()
	_ed._build_panel()
	if _ed._doc != null:
		_ed._doc._sync = false
	_ed.take_dir = ROOT
	var walk := FixedWalk.new()
	walk.text = BODY
	_ed.walk = walk
	_ed._text.text = BODY
	var feed := KeptFeed.new()
	var pub := KeptPublish.new()
	pub.kept = feed
	_ed.publish = pub
	_ed._cast._names = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate()]
	_ed._cast._stash = {}
	_ed._cast._order = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast.slot = 0
	_ed._cast.voice_pick.add_item("a voice")
	_ed._cast.voice_pick.select(0)
	var host := VoiceHost.new()
	host._state = "up"
	_ed._host = host
	_ed._can_play = true
	_ed.begin_take = func(p: String) -> bool:
		_begun += 1
		Spectrum.stop()
		Spectrum.lead_in = 0.0
		Spectrum.tail = 0.0
		Spectrum.begin(p)
		return Spectrum.has_audio() and Spectrum.audio_path() == p
	_ed.end_stream = func() -> void:
		_ended += 1
		Spectrum.stop()
	Spectrum.conduct(_ed, _ed.transport_hooks())
	var hooks := _ed.transport_hooks()
	var playing := hooks["playing"] as Callable
	var can_stop := hooks["can_stop"] as Callable

	var wav := root.path_join("take.wav")
	var frames := PackedVector2Array()
	frames.resize(3 * SR)
	for i in frames.size():
		var v := 0.3 * sin(TAU * 220.0 * float(i) / SR)
		frames[i] = Vector2(v, v)
	Splice.write_wav(wav, frames, 1, SR)
	var side := FileAccess.open(wav.get_basename() + ".json", FileAccess.WRITE)
	side.store_string(JSON.stringify({"words": [], "phones": [], "bookend": {"in": 0.0, "out": 0.0}, "sig": _ed.take_sig(BODY)}))
	side.close()
	feed.path = wav
	_ok(_ed.kept_take(BODY) == wav, "the take is the reading's")

	# the cue, and its control
	# (every worker held meanwhile, or a quick machine has the take read before it is looked at)
	var hold := Semaphore.new()
	var held := OS.get_processor_count()
	for _k in held:
		Workers.release(WorkerThreadPool.add_task(hold.wait, false, "held"))
	_ed._stream.cue()
	_ok(_begun == 0 and not Spectrum.is_ahead(wav), "the control: cued, its take is not read at once, and nothing is begun")
	hold.post(held)
	await _take_read()
	_ok(_begun == 1 and _ed._stream.cued and Spectrum.paused and not bool(playing.call()) and not bool(can_stop.call()),
		"a cue begins the reading paused at its top: not playing, nothing for Stop to end (begun %d, cued %s, paused %s)"
			% [_begun, _ed._stream.cued, Spectrum.paused])
	Spectrum.transport_play()
	_ok(_begun == 1 and not Spectrum.paused and not _ed._stream.cued and bool(playing.call()),
		"Play on a cue lets it go, nothing begun again (begun %d, paused %s)" % [_begun, Spectrum.paused])
	Spectrum.transport_stop()
	_ok(_ended == 1 and not _ed._stream.has_reading() and _ed._stream.stops == 1, "Stop ends it (ended %d)" % _ended)
	_ed._stream.play()
	_ok(not Spectrum.paused and not _ed._stream.cued, "the control: Play, unheld, plays (paused %s)" % Spectrum.paused)
	_ed._stream.stop()
	_begun = 0
	_ed._stream.cue()
	_ed._stream.play()
	await _take_read()
	_ok(_begun == 1 and not Spectrum.paused and not _ed._stream.cued,
		"Play while a cue's take is read plays, and the cue begins nothing after it (begun %d, paused %s)"
			% [_begun, Spectrum.paused])
	_ed._stream.stop()
	_ended = 0

	# the panel cues
	_ed._last_edit_ms = Time.get_ticks_msec()
	_begun = 0
	_ed._cue_tick()
	_ok(_begun == 0 and not _ed._stream.has_reading(), "the control: an edit within the settle, no cue")
	_ed._last_edit_ms = Time.get_ticks_msec() - ReadingPanel.CUE_SETTLE_MS - 1
	_ed._cue_tick()
	_ed._cue_tick()
	await _take_read()
	_ok(_begun == 1 and _ed._stream.cued, "the edit settled, the panel cues once (begun %d)" % _begun)
	Spectrum.transport_stop()
	_ok(_ended == 0 and _ed._stream.cued, "Stop on a cue of the words as they stand ends nothing (ended %d)" % _ended)
	Spectrum.transport_play()
	Spectrum.transport_stop()
	_ed._cue_tick()
	await _take_read()
	_ok(_begun == 2 and _ed._stream.cued and _ended == 1, "after a Stop the panel cues again (begun %d)" % _begun)

	# a cue of words since changed
	_ed._stream.stale = true
	_ok(bool(can_stop.call()), "a cue of words since changed can be stopped")
	_ed._last_edit_ms = Time.get_ticks_msec() - ReadingPanel.CUE_SETTLE_MS - 1
	_ed._cue_tick()
	await _take_read()
	_ok(_ended == 2 and _begun == 3 and _ed._stream.cued and not _ed._stream.stale and Spectrum.paused,
		"...and is put up again once the edit settles (ended %d, begun %d)" % [_ended, _begun])
	_ed._stream.stale = true
	Spectrum.transport_play()
	_ok(_ended == 3 and _begun == 4 and not Spectrum.paused and not _ed._stream.cued,
		"Play on one reads the words again, and plays (ended %d, begun %d)" % [_ended, _begun])

	Spectrum.stop()
	Spectrum.release_conductor(_ed)
	_ed.free()
	host.free()
	Files.remove_tree(root)
	if _fails == 0:
		print("play_cue_check: ALL OK")
		get_tree().quit(0)
		return
	print("play_cue_check: %d FAILED" % _fails)
	get_tree().quit(1)
