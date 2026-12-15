extends Node

## play_start_probe - how long Play takes to start a note's show: a copy of the note opened on main the way a click opens it, in
## roots of its own (nothing of the author's written), the voice host waited for, then Play pressed as the transport presses it
## and the show watched until its clock has run `--run` seconds; then stopped and played again. Every app-thread frame of `--long`
## ms or more is said with the time since Play, and the first moment the show's clock moves. Before each Play it waits `--wait`
## seconds, as a person does (the reading is cued in them: [method ReadingStream.cue]); then a word is written at the end of the
## first paragraph and Play pressed once more. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/show/play_start_probe.gd 300 --note=<file.md> [--run=3]
##       [--wait=2] [--long=100] [--settle=6] [--shots=0,5,9.5] [--once] [--folder] [--episode=<dir>] [--away] [--leave=S]
##
## `--shots` also saves the window the frame the show is put up. `--folder` copies what the note's steps made (its folder under
## `user://readings`: a pop-up's design, its pictures' picks) beside the copy; `--episode` opens on a copy of that one episode;
## `--away` builds an episode's set on a worker, as the app does; `--leave`
## presses New episode that many seconds in, watches `--wait` more and ends. `--shots` saves the window before the first Play
## and as the show's clock passes each time given; `--once` ends after the first play.

const ROOT := "user://play_start_probe"
const App := preload("res://tests/app_reach.gd")

var _note := ""
var _run := 4.0
var _long := 100
var _settle := 6.0
var _wait := 2.0
var _shots := PackedFloat32Array()
var _once := false
var _folder := false
var _episode := ""
var _leave := -1.0
var _shot_up := false
var _made := Vector4i.ZERO
var _main: App.Main = null


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	for a: String in args:
		if a.begins_with("--note="):
			_note = a.trim_prefix("--note=")
		elif a.begins_with("--run="):
			_run = float(a.trim_prefix("--run="))
		elif a.begins_with("--long="):
			_long = int(a.trim_prefix("--long="))
		elif a.begins_with("--settle="):
			_settle = float(a.trim_prefix("--settle="))
		elif a.begins_with("--wait="):
			_wait = float(a.trim_prefix("--wait="))
		elif a.begins_with("--shots="):
			for t: String in a.trim_prefix("--shots=").split(",", false):
				_shots.append(float(t))
		elif a == "--once":
			_once = true
		elif a == "--folder":
			_folder = true
		elif a.begins_with("--leave="):
			_leave = float(a.trim_prefix("--leave="))
		elif a == "--away":
			EpisodeSetPart.away_in_tests = true
		elif a.begins_with("--episode="):
			_episode = a.trim_prefix("--episode=").trim_suffix("/")
	if not FileAccess.file_exists(_note):
		print("play_start_probe: no note at '%s' (--note=<file.md>)" % _note)
		get_tree().quit(1)
		return
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	if not _episode.is_empty():
		Episode.root = ROOT + "/table"
		_copy_dir(_episode, Episode.root.path_join(_episode.get_base_dir().get_file()).path_join(_episode.get_file()))
	get_tree().root.size = Vector2i(1280, 720)
	var raw := FileAccess.get_file_as_string(_note)
	var title := FrontMatter.field_of(raw, "title")
	var note := NoteStore.create(title if not title.is_empty() else _note.get_file().get_basename(),
		String(FrontMatter.split(raw)["body"]), NoteStore.blocks_of(_note))
	if _folder:
		# what the note's steps made, copied beside the copy: read, never written
		_copy_dir(Files.note_folder(NoteUpload.ROOT, _note), NoteUpload.folder_of(note))
	_main = App.made()
	add_child(_main)
	for i in 30:
		await get_tree().process_frame
	var t_open := Time.get_ticks_msec()
	App.open(_main, note)
	await _frames_for(_settle)
	# the voice host up, as it is in an app that has been open a while
	var rp := App.reading(_main)
	var t_host := Time.get_ticks_msec()
	while rp != null and is_instance_valid(rp) and (rp._host == null or not rp._host.is_up()
			or rp._cast.voice_pick.selected < 0) and Time.get_ticks_msec() - t_host < 90000:
		await get_tree().process_frame
	print("play_start_probe: opened %s (format %s) %d ms ago; the voice host up after %d ms more" % [note.get_file(),
		Director.resolved_format(), Time.get_ticks_msec() - t_open, Time.get_ticks_msec() - t_host])
	if _leave >= 0.0:
		await _watch_for("before New episode", _leave)
		var card := _main.find_children("*", "EpisodesCard", true, false)
		print("play_start_probe: New episode pressed, a set being built: %s" % (Director.shown_format() != null
			and Director.shown_format().building()))
		(card[0] as EpisodesCard)._new_episode()
		await _watch_for("after New episode", _wait)
		get_tree().quit(0)
		return
	await _watch_for("before the first play", _wait)
	if not _shots.is_empty():
		await _shoot("before Play")
	await _press("first play")
	Spectrum.transport_stop()
	if _once:
		await _frames_for(1.0)
		get_tree().quit(0)
		return
	await _watch_for("stopped", _wait)
	await _press("play again")
	Spectrum.transport_stop()
	# a word written at the end of the first paragraph, as typing writes it
	var box := rp.source_box() if rp != null and is_instance_valid(rp) else null
	if box != null:
		var line := 0
		while line < box.get_line_count() - 1 and box.get_line(line).strip_edges().length() < 40:
			line += 1
		box.set_caret_line(line)
		box.set_caret_column(box.get_line(line).length())
		box.insert_text_at_caret(" Indeed.")
		print("play_start_probe: a word written at the end of line %d" % (line + 1))
		await _watch_for("edited", _wait)
		await _press("play after an edit")
		Spectrum.transport_stop()
	for i in 10:
		await get_tree().process_frame
	get_tree().quit(0)


## [param secs] wall seconds of frames, what the stage and the reading are said as they change, and frames of [member _long] ms or
## more: what a person waiting before Play would sit through.
func _watch_for(what: String, secs: float) -> void:
	var rp := App.reading(_main)
	var t0 := Time.get_ticks_usec()
	var last := t0
	var state := ""
	print("play_start_probe: %s, %.0f s" % [what, secs])
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		if (now - last) / 1000 >= _long:
			print("play_start_probe:   %7.0f ms  a frame of %d ms" % [(now - t0) / 1000.0, (now - last) / 1000])
		last = now
		var shown := _main._stage_view != null and is_instance_valid(_main._stage_view) and _main._stage_view.visible
		var st := "attached %s, advanced %s, stage shown %s, cued %s, stream open %s, paused %s" % [Director.is_attached(),
			Director.has_advanced(), shown,
			rp != null and is_instance_valid(rp) and rp._stream.cued,
			rp != null and is_instance_valid(rp) and rp._stream._stream_open, Spectrum.paused]
		if st != state:
			state = st
			print("play_start_probe:   %7.0f ms  %s" % [(now - t0) / 1000.0, st])
			if not _shots.is_empty() and Director.is_attached() and not _shot_up:
				_shot_up = true
				await _shoot("as the show is put up")


func _frames_for(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame


## Play pressed, then watched until the show's clock has run [member _run] s past the moment the show is put up (the Director
## attached) and the voice heard (the reading's stream open), or 120 s go by.
func _press(what: String) -> void:
	var rp := App.reading(_main)
	var t0 := Time.get_ticks_usec()
	print("play_start_probe: %s - Play pressed" % what)
	Spectrum.transport_play()
	var last := Time.get_ticks_usec()
	var up := -1.0
	var heard := -1.0
	var at0 := 0.0
	var state := ""
	var shot := 0
	while Time.get_ticks_usec() - t0 < 120 * 1000000:
		await get_tree().process_frame
		if what == "first play" and shot < _shots.size() and heard >= 0.0 and Spectrum.current.time >= _shots[shot]:
			await _shoot("show %.1f s" % Spectrum.current.time)
			shot += 1
		var now := Time.get_ticks_usec()
		var since := (now - t0) / 1000.0
		var ms := (now - last) / 1000
		var made := _pipelines()
		if ms >= _long:
			print("play_start_probe:   %7.0f ms  a frame of %d ms (show %.2f s), pipelines compiled in it: %s" % [since, ms,
				Spectrum.current.time, made - _made])
		_made = made
		last = now
		var st := "attached %s, stream open %s, waiting %s, paused %s, playing %s" % [Director.is_attached(),
			rp != null and is_instance_valid(rp) and rp._stream._stream_open, Spectrum.waiting(), Spectrum.paused,
			Spectrum.transport_playing()]
		if st != state:
			state = st
			print("play_start_probe:   %7.0f ms  %s" % [since, st])
		if up < 0.0 and Director.is_attached():
			up = since
		if heard < 0.0 and up >= 0.0 and Spectrum.transport_playing() and not Spectrum.paused:
			heard = since
			at0 = Spectrum.current.time
		if heard >= 0.0 and Spectrum.current.time > at0 + _run:
			break
	print("play_start_probe: %s - the show up %.0f ms after Play, playing %.0f ms after; %.1f s of show by %.1f s" % [what,
		up, heard, Spectrum.current.time - at0, (Time.get_ticks_usec() - t0) / 1e6])


## The window as it is drawn now, saved under the probe's root as [param what] (`--shots`), with how bright its frame is.
func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("play_start_probe: no pixels to save (run it with GHOST_PROBE_GPU=1)")
		return
	var file := ProjectSettings.globalize_path(ROOT).path_join("%s.png" % what.replace(" ", "_"))
	img.save_png(file)
	var sum := 0.0
	for i in 400:
		sum += img.get_pixel(int(img.get_width() * (0.3 + 0.6 * float(i % 20) / 20.0)),
			int(img.get_height() * (0.1 + 0.8 * float(i / 20) / 20.0))).get_luminance()
	print("play_start_probe: %s, the frame's mean light %.3f -> %s" % [what, sum / 400.0, file])


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))


## How many pipelines the renderer has compiled so far, by kind (`draw`, `surface`, `specialization`, `lights`, `compute`): a
## frame that compiled many waited on the driver.
func _pipelines() -> Vector4i:
	return Vector4i(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS)))
