extends Node

## popup_app_probe - a pop-up book note as the app plays it: opened on main the way a click opens it, played, stopped and played
## again as the transport's buttons do, every long frame of the app's thread said with the show's clock, whether it is paused and
## what holds its time. In roots of its own: the note is a copy of `--note` (with the design kept beside it, `popup.json`); its
## pictures are read from the library, never written. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/format/popup_app_probe.gd 300 --note=<note.md> [--design=<popup.json>]
##       [--play=S] [--again=S] [--with=<note.md>] [--seek=S]
##
## `--seek` then scrubs the playing reading to that show time and watches it as long as `--again`. `--with` copies another note
## beside it, with its folder (a song the pop-up's Sound lays under the reading). `--play` is how long the first play runs (wall
## seconds), `--again` the play after the stop. A frame of the app's thread over [constant LONG_MS] is printed as it ends; each
## second the show's clock, its pause and its waits.

const ROOT := "user://popup_app_probe"
## A frame this long or longer (ms) is said.
const LONG_MS := 150
## Past this much of the machine's memory (MB) the probe stops itself: a runaway is said, never left to take the machine.
const MOST_MB := 6000

var _note := ""
var _design := ""
var _play := 12.0
var _again := 20.0
var _with := ""
var _seek := -1.0
var _last_us := 0


func _ready() -> void:
	_run.call_deferred()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0 and now - _last_us >= LONG_MS * 1000:
		print("popup_app_probe: LONG FRAME %d ms at show %.2f s (paused %s, waiting %s)"
			% [(now - _last_us) / 1000, Spectrum.current.time, Spectrum.paused, Spectrum.waiting()])
	_last_us = now


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--note="):
			_note = s.trim_prefix("--note=")
		elif s.begins_with("--design="):
			_design = s.trim_prefix("--design=")
		elif s.begins_with("--play="):
			_play = float(s.trim_prefix("--play="))
		elif s.begins_with("--again="):
			_again = float(s.trim_prefix("--again="))
		elif s.begins_with("--with="):
			_with = s.trim_prefix("--with=")
		elif s.begins_with("--seek="):
			_seek = float(s.trim_prefix("--seek="))
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	get_tree().root.size = Vector2i(1280, 720)
	var text := FileAccess.get_file_as_string(_note)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NoteStore.root))
	var note := ProjectSettings.globalize_path(NoteStore.root).path_join(_note.get_file())
	var f := FileAccess.open(note, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	if not _design.is_empty():
		var dir := NoteUpload.folder_of(note)
		DirAccess.make_dir_recursive_absolute(dir)
		var d := FileAccess.open(dir.path_join("popup.json"), FileAccess.WRITE)
		d.store_string(FileAccess.get_file_as_string(_design))
		d.close()
	if not _with.is_empty():
		var other := ProjectSettings.globalize_path(NoteStore.root).path_join(_with.get_file())
		var w := FileAccess.open(other, FileAccess.WRITE)
		w.store_string(FileAccess.get_file_as_string(_with))
		w.close()
		_copy_dir(NoteUpload.folder_of(_with).replace(ProjectSettings.globalize_path(NoteUpload.root),
			ProjectSettings.globalize_path("user://readings")), NoteUpload.folder_of(other))
	var main_node: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main_node)
	for i in 30:
		await get_tree().process_frame
	main_node._list._open(note)
	for i in 60:
		await get_tree().process_frame
	var panel: Node = main_node.get("_generative")
	var secs: Array = (panel.get("prop_sections") as Array) if panel != null else []
	print("popup_app_probe: opened; format %s; the Props card's sections %s" % [Director.resolved_format(),
		str(secs.map(func(x: Object) -> String: return (x.get_script() as Script).resource_path.get_file()))])
	for sec in secs:
		print("popup_app_probe:   %s lists %s" % [(sec.get_script() as Script).resource_path.get_file(),
			str((sec.call("rows") as Array).map(func(r: Dictionary) -> String: return String(r["key"])))])
	await _played("first play", _play)
	print("popup_app_probe: stop")
	Spectrum.transport_stop()
	for i in 30:
		await get_tree().process_frame
	await _played("play again", _again)
	if _seek >= 0.0:
		print("popup_app_probe: seek to %.1f s" % _seek)
		Spectrum.seek(_seek)
		await _watched("after the seek", _again)
	Spectrum.transport_stop()
	for i in 10:
		await get_tree().process_frame
	get_tree().quit(0)


## Play pressed, then [param secs] wall seconds watched: the clock, its pause and its waits each second.
func _played(what: String, secs: float) -> void:
	print("popup_app_probe: %s" % what)
	Spectrum.transport_play()
	await _watched(what, secs)


## [param secs] wall seconds watched: the clock, its pause, its waits and the memory each second.
func _watched(what: String, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	var said := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame
		var s := (Time.get_ticks_msec() - t0) / 1000
		if s > said:
			said = s
			var mem := _rss_mb()
			print("popup_app_probe:   %s +%d s: show %.2f s, playing %s, paused %s, waiting %s, memory %d MB (Godot's own %d MB)"
				% [what, s, Spectrum.current.time, Spectrum.transport_playing(), Spectrum.paused, Spectrum.waiting(), mem,
					OS.get_static_memory_usage() / 1048576])
			if mem > MOST_MB:
				print("popup_app_probe: STOPPED - the process holds %d MB" % mem)
				get_tree().quit(1)
				return
	# the window as it stands at the end of the play, and how bright the stage is
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var file := ProjectSettings.globalize_path(ROOT).path_join("%s.png" % what.replace(" ", "_"))
		img.save_png(file)
		var sum := 0.0
		for i in 400:
			sum += img.get_pixel(int(img.get_width() * (0.35 + 0.6 * float(i % 20) / 20.0)),
				int(img.get_height() * (0.05 + 0.85 * float(i / 20) / 20.0))).get_luminance()
		print("popup_app_probe: %s ends at show %.2f s, the stage's mean light %.3f -> %s" % [what, Spectrum.current.time,
			sum / 400.0, file])



## The folder [param from] copied whole to [param to].
func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))


## The process's resident memory (MB), read from the kernel.
func _rss_mb() -> int:
	for line in FileAccess.get_file_as_string("/proc/self/status").split("\n"):
		if line.begins_with("VmRSS:"):
			return int(line.split(":")[1].strip_edges().split(" ")[0]) / 1024
	return 0
