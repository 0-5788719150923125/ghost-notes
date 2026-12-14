extends Node

## Not a test. The table show end to end in a real boot: the Cards panel opens a show, the real
## voice reads an episode already made, and the table follows the voice's real word timings -
## then, optionally, the panel renders the export take and its sidecar is checked.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/reading/cards_voice_probe.gd 600 \
##       --spec ../rift/tarot/truthful-tarot.md --seed 1 --out /tmp/tv/f --play 80 --export 1
##
## Read-only like every probe: nothing is written to the show's document or the author's
## settings. Prints what the voice planned, where the table placed each action against the real
## timings, and photographs the table at `--times` (show seconds).

const W := 1280
const H := 720

var _ed: ReadingPanel
var _show: EpisodesCard        # the panel's episode
var _stage: SubViewport
var _format: Format
var _subs: Subtitles
var _out := "user://cards_voice"
var _times: Array = [3.0, 30.0]
var _play := 60.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var spec := ""
	var seed := 1
	var export := false
	for i in args.size():
		if i + 1 >= args.size():
			break
		match args[i]:
			"--spec": spec = args[i + 1]
			"--seed": seed = int(args[i + 1])
			"--out": _out = args[i + 1]
			"--play": _play = float(args[i + 1])
			"--export": export = args[i + 1] == "1"
			"--times":
				_times = []
				for s in String(args[i + 1]).split(","):
					_times.append(float(s))
	if not spec.is_empty() and not FileAccess.file_exists(spec):
		print("cards_voice_probe: FAILED - no show document at %s" % spec)
		get_tree().quit(2)
		return
	_ed = ReadingPanel.new()
	_ed.workspace = "table"
	_ed.begin_stream = _begin
	_ed.end_stream = func() -> void: pass
	add_child(_ed)
	_show = _ed._block_cards["table"]
	_ok(Director.resolved_format() == "table", "the Cards mode pins its format (%s)" % Director.resolved_format())
	if not spec.is_empty():
		_ed._doc._on_picked(ProjectSettings.globalize_path(spec) if spec.begins_with("res://") else spec)
	_show._knobs["seed"] = seed
	_show._open_episode()
	print("cards_voice_probe: show '%s' (%s), episode #%d complete=%s" % [_show.show_title(),
		_show._show_key(), seed, str(_show._episode.complete())])
	var t0 := Time.get_ticks_msec()
	while _ed._cast.voice_meta.is_empty() and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	if _ed._cast.voice_meta.is_empty():
		print("cards_voice_probe: FAILED - the voice host never listed its voices")
		get_tree().quit(2)
		return
	var cast := _ed._cast.cast_dict()
	print("cards_voice_probe: voices up after %.1fs; cast %s" % [float(Time.get_ticks_msec() - t0) / 1000.0, str(cast)])
	_ok(_ed._has_reading(), "the episode has a reading")
	_ed._stream.play()
	var holds := 0
	for c: Variant in _ed._stream.chunks:
		holds += ((c as Dictionary).get("holds", []) as Array).size()
	print("cards_voice_probe: planned %d chunks, %d rests" % [_ed._stream.chunks.size(), holds])
	var acts: Array = MarkedScript.of("table").parse(_show._episode.script())["actions"]
	_ok(holds == acts.size(), "every action has its rest in the voice (%d rests, %d actions)" % [holds, acts.size()])
	var shots := _times.duplicate()
	shots.sort()
	var start := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - start) / 1000.0 < _play + 30.0:
		await get_tree().process_frame
		if _subs == null:
			continue
		var now := _subs.now()
		if not shots.is_empty() and now >= float(shots[0]):
			var want := float(shots.pop_front())
			var img := _stage.get_texture().get_image()
			var path := "%s_t%05.1f.png" % [_out, want]
			img.save_png(path)
			print("cards_voice_probe: t=%.1f -> %s" % [now, path])
		if now >= _play:
			break
	if _format != null:
		var tm := _format.part_by("episode_set") as EpisodeSetPart
		print("cards_voice_probe: the table followed %d of %d voice words; %d action(s) placed" % [
			tm._follow.known_last() + 1, (tm._plan.parse.get("spoken", PackedStringArray()) as PackedStringArray).size(),
			tm._sched.size()])
		for e: Variant in tm._sched:
			print("   %-8s card %d  at %.2fs  speed %.2f" % [String((e["a"] as Dictionary)["kind"]),
				int((e["a"] as Dictionary)["card"]), float(e["t0"]), float(e["s"])])
		_ok(tm._sched.size() >= 2, "the shuffle and the first draw were placed against the real voice")
	if export:
		_ed._stream.stop()
		var t1 := Time.get_ticks_msec()
		var take: String = await _ed.export_take()
		print("cards_voice_probe: export take %s in %.0fs" % [take, float(Time.get_ticks_msec() - t1) / 1000.0])
		_ok(not take.is_empty() and FileAccess.file_exists(take), "the export rendered a take")
		var side := FileAccess.get_file_as_string(take.get_basename() + ".json")
		var j := JSON.new()
		if j.parse(side) == OK and j.data is Dictionary:
			var book: Dictionary = (j.data as Dictionary).get("book", {})
			var table: Dictionary = book.get("table", {})
			_ok(not table.is_empty() and (table.get("cards", []) as Array).size() == int(_show._episode.says("cards_n")),
				"the sidecar carries the episode for the render's table")
			_ok(MarkedScript.of("table").is_marked(String(book.get("source", ""))), "the sidecar carries the reading's script")
			var words: Array = (j.data as Dictionary).get("words", [])
			print("cards_voice_probe: sidecar - %d words, %.1fs to the last" % [words.size(),
				float((words.back() as Dictionary)["t1"]) if not words.is_empty() else 0.0])
		else:
			_ok(false, "the sidecar is readable JSON")
	print("cards_voice_probe: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	Director.detach()
	Spectrum.stop()
	get_tree().quit(1 if _fails > 0 else 0)


var _fails := 0

func _ok(cond: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


## main's _begin_generative_stream, as a probe can host it: the stage, the pinned format, and the
## subtitle overlay the format follows.
func _begin(fp: int, sr: int, words: Array) -> AudioStreamGeneratorPlayback:
	Director.detach()
	Spectrum.stop()
	var pb: AudioStreamGeneratorPlayback = Spectrum.begin_stream(fp, sr)
	if _stage == null:
		_stage = SubViewport.new()
		_stage.size = Vector2i(W, H)
		_stage.own_world_3d = true
		_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_stage)
		_format = Format.make(Director.resolved_format())
		_format.mount(_stage)
	Director.attach(_stage, _format)
	if _subs != null:
		_subs.queue_free()
	_subs = preload("res://src/show/subtitles.gd").new()
	_subs.words = words
	_subs.document = _ed.book_document()
	add_child(_subs)
	_format.bind_captions(_subs)
	_ed.subtitles = _subs
	print("cards_voice_probe: the stream opened (%d Hz), format '%s'" % [sr, _format.key])
	return pb
