extends Node

## open_frames_probe - what holds the app up as a note's show is opened, in the real app: a copy of a table show's note and its
## episode opened on main in roots of their own (nothing of the author's written), watched until its set stands and `--after`
## seconds more. Says how long each step of it holds the app's thread (main made, put up, the note opened) and every frame of
## `--long` ms or more with the pipelines the engine made in it, `(surface, draw, specialization)`: a long frame that makes many
## is the engine's, one that makes none a script's ([ShadersAhead]). What the app makes on workers is made on them here too. For
## looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/open_frames_probe.gd 300 --note=<file.md> --episode=<folder>
##       [--wait=10] [--long=150] [--after=8] [--play] [--twice]
##   python3 scripts/profile.py --long 150 --by total -- <the same>
##
## `--wait` is how long the notes list is up before the note is opened (s): what is loaded ahead behind the list has that long.
## `--play` presses Play as the set stands. `--twice` leaves the note and opens it again in the same run: what is left then is the
## note's own, the rest is paid once a launch.

const ROOT := "user://open_frames_probe"
## The looks its shows were drawn with, kept from run to run as the app keeps its own ([LooksSeen]).
const LOOKS := "user://open_frames_probe_looks.json"
const App := preload("res://tests/app_reach.gd")

var _note := ""
var _episode := ""
var _long := 150
var _after := 8.0
var _wait := 10.0
var _play := false
var _main: App.Main = null
var _t0 := 0
var _last := 0
var _was := Vector3i.ZERO


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var twice := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--note="):
			_note = a.trim_prefix("--note=")
		elif a.begins_with("--episode="):
			_episode = a.trim_prefix("--episode=").trim_suffix("/")
		elif a.begins_with("--long="):
			_long = int(a.trim_prefix("--long="))
		elif a.begins_with("--after="):
			_after = float(a.trim_prefix("--after="))
		elif a.begins_with("--wait="):
			_wait = float(a.trim_prefix("--wait="))
		elif a == "--play":
			_play = true
		elif a == "--twice":
			twice = true
	if not FileAccess.file_exists(_note):
		print("open_frames_probe: no note at '%s' (--note=<file.md>)" % _note)
		get_tree().quit(1)
		return
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	Episode.root = ROOT + "/table"
	LooksSeen.path = LOOKS
	SetPart.away_in_tests = true
	EpisodeSetPart.away_in_tests = true
	SpinePart.away_in_tests = true
	NotesList.waits_in_tests = true
	if not _episode.is_empty():
		_copy_dir(_episode, ProjectSettings.globalize_path(Episode.root).path_join(
			_episode.get_base_dir().get_file()).path_join(_episode.get_file()))
	get_tree().root.size = Vector2i(1280, 720)
	var raw := FileAccess.get_file_as_string(_note)
	var title := FrontMatter.field_of(raw, "title")
	var note := NoteStore.create(title if not title.is_empty() else _note.get_file().get_basename(),
		String(FrontMatter.split(raw)["body"]), NoteStore.blocks_of(_note))
	_t0 = Time.get_ticks_usec()
	_last = _t0
	_main = App.made()
	_step("main made")
	add_child(_main)
	_step("main put up")
	await _watched(_wait)
	await _open(note)
	if twice:
		_main.leave_mode()
		_step("the note left")
		await _watched(2.0)
		await _open(note)
	get_tree().quit(0)


## The note opened and watched until its set stands, then [member _after] seconds.
func _open(note: String) -> void:
	_last = Time.get_ticks_usec()
	App.open(_main, note)
	_step("the note opened")
	var since := Time.get_ticks_usec()
	while not _stands() and Time.get_ticks_usec() - since < 150 * 1000000:
		await get_tree().process_frame
		_said()
	print("open_frames_probe: %7.1f s  %s" % [(Time.get_ticks_usec() - _t0) / 1e6,
		"the set stands" if _stands() else "NO SET STOOD (format %s)" % Director.resolved_format()])
	if _play:
		Spectrum.transport_play()
	await _watched(_after)


func _stands() -> bool:
	var f: Format = Director._format
	var part := f.part(SetPart) as SetPart if f != null and is_instance_valid(f) else null
	return part != null and not part.stood.is_empty() and (part.stood["root"] as Node).is_inside_tree()


func _step(what: String) -> void:
	var now := Time.get_ticks_usec()
	print("open_frames_probe: %7.1f s  %s: %d ms" % [(now - _t0) / 1e6, what, (now - _last) / 1000])
	_last = now


func _watched(secs: float) -> void:
	var since := Time.get_ticks_usec()
	while Time.get_ticks_usec() - since < int(secs * 1e6):
		await get_tree().process_frame
		_said()


## A frame just ended, said if it was long.
func _said() -> void:
	var now := Time.get_ticks_usec()
	var made := Vector3i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))
	if (now - _last) / 1000 >= _long:
		print("open_frames_probe: %7.1f s    a frame of %d ms, pipelines %s"
			% [(now - _t0) / 1e6, (now - _last) / 1000, made - _was])
	_was = made
	_last = now


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))
