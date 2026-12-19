extends Node

## stage_apart_probe - a note opened in the real app with its show in the stage process ([StageFront]), or with `--one` in the one
## process: when its picture came, how long the front's frames were while it was put up, and played, and the window's picture at
## each. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/stage_apart_probe.gd 150 --note=<file.md> [--one] [--up=60] [--play=10]
##       [--seek=T] [--wait=6] [--out=<folder>]

const ROOT := "user://stage_apart_probe"
const App := preload("res://tests/app_reach.gd")

var _longest := 0
var _longs := PackedStringArray()
var _frames := 0
var _last := 0
var _t0 := 0
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_frames += 1
		_longest = maxi(_longest, now - _last)
		if now - _last > 60000:
			_longs.append("%.1fs:%d" % [float(now - _t0) * 1e-6, (now - _last) / 1000])
	_last = now


func _arg(name: String, none := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return none


func _run() -> void:
	_out = _arg("out", "res://dist/stage_apart")
	DirAccess.make_dir_recursive_absolute(_out)
	StageFront.for_test = not OS.get_cmdline_user_args().has("--one")
	NotesList.waits_in_tests = true
	PropsCard.spreads_in_tests = true
	ReadingPanel.spreads_in_tests = true
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	get_window().size = Vector2i(1920, 1080)
	var raw := FileAccess.get_file_as_string(_arg("note"))
	var path := ROOT + "/notes/" + _arg("note").get_file()
	DirAccess.make_dir_recursive_absolute(ROOT + "/notes")
	Files.write_text(path, raw)
	var main := App.made()
	add_child(main)
	await _wait(float(_arg("wait", "6")))
	_say("the list")
	App.open(main, path)
	var up := float(_arg("up", "60"))
	var from := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - from) * 0.001 < up:
		await get_tree().process_frame
		if Spectrum.scrub_length() > 0.0 and not Spectrum.being_built() and _shown(main):
			break
	print("stage_apart_probe: up after %.1f s - length %.1f, held %s, shown %s" % [float(Time.get_ticks_msec() - from) * 0.001,
		Spectrum.scrub_length(), Spectrum.held_for(), _shown(main)])
	var front: StageFront = main.get("_front")
	if front != null:
		print("stage_apart_probe: the stage says ", front.state)
	_say("opening")
	await _wait(1.0)
	_shoot("up")
	Spectrum.transport_play()
	await get_tree().process_frame
	print("stage_apart_probe: playing said one frame after the press: %s" % Spectrum.transport_playing())
	var at := Spectrum.scrub_position()
	_say("the press")
	await _wait(float(_arg("play", "10")))
	print("stage_apart_probe: from %.2f to %.2f" % [at, Spectrum.scrub_position()])
	_say("playing")
	_shoot("playing")
	if not _arg("seek").is_empty():
		Spectrum.seek(float(_arg("seek")))
		await _wait(4.0)
		print("stage_apart_probe: sought to %s: at %.2f" % [_arg("seek"), Spectrum.scrub_position()])
		_shoot("sought")
		_say("the seek")
	Spectrum.transport_pause()
	await _wait(0.5)
	var seen := await ShowAsked.ask(ShowAsked.SEEN, {"key": Director.resolved_format(), "at": 5.0})
	print("stage_apart_probe: the show seen: handed %d, eyes %s" % [(seen.get("handed", {}) as Dictionary).size(),
		str(seen.get("eyes", [])).left(300)])
	var ep := (App.reading(main).call(&"episode_shown") as String) if App.reading(main) != null else ""
	var plan := await ShowAsked.ask(ShowAsked.PLAN, {"dir": ep})
	print("stage_apart_probe: episode %s, from above %d, its eye %s"
		% [ep.get_file(), (plan.get("plan", {}) as Dictionary).size(),
		plan.get("eye", false)])
	var show := ProjectSettings.globalize_path("res://dist/stage_apart_show.%s.cfg" % ("two" if StageFront.for_test else "one"))
	Director.write_show_settings(show)
	var ex: Node = App.chrome(main).exporter
	var words: Array = []
	for hook: String in ["take_ready", "name_provider", "blocked_provider"]:
		var c: Callable = ex.get(hook)
		words.append(c.call() if c.is_valid() else null)
	var plan_now: Dictionary = (ex.get("show_provider") as Callable).call() if (ex.get("show_provider") as Callable).is_valid() \
		else {}
	print("EXPORT ", words, " song ", Spectrum.audio_path().get_file(), " ", Spectrum.song_length(), " ", Exporter.show_args(
		"SONG", "", "SHOW", Exporter.board_arg(plan_now, "res://dist/stage_apart_board.yaml")), " show ",
			FileAccess.get_md5(show))
	print("stage_apart_probe: playing after pause: %s" % Spectrum.transport_playing())
	get_tree().quit(0)


func _shown(main: Node) -> bool:
	for k: StringName in [&"_front", &"_stage_view"]:
		var v: Variant = main.get(k)
		if v != null and (v as Control).visible:
			return true
	return false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shoot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(_out.path_join(name + ".png")))


func _say(what: String) -> void:
	print("stage_apart_probe: %s: %d frames, the longest %d ms; over 60 ms: %s" % [what, _frames, _longest / 1000,
		" ".join(_longs.slice(0, 30))])
	_longest = 0
	_longs.clear()
	_frames = 0
	_last = 0
	_t0 = Time.get_ticks_usec()
