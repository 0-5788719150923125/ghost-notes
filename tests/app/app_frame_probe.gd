extends Node

## app_frame_probe - what the app's thread spends its frames on with a note open: a copy of the note opened on main the way a
## click opens it, in roots of its own (nothing of the author's written), left open `--idle` seconds, then each frame's length
## said - the mean, the longest, and those of a 60 Hz frame (16.7 ms) or more with when. For looking; nothing is held.
##
##   tests/run_boot_probe.sh tests/app/app_frame_probe.gd 300 --note=<file.md> [--settle=8] [--idle=20]
##   python3 scripts/profile.py --from 40 -- tests/run_boot_probe.sh tests/app/app_frame_probe.gd 300 --note=<file.md>
##
## `--settle` seconds pass first (the panel built, its cards' first reads): the frames measured are the open note's own. Under
## scripts/profile.py, `--from` past the boot and the settle profiles the same frames, function by function.

## `--rows` asks every section of the Props card for its rows ten times over first, as its looks do, and says what each took of
## the processor: under the profiler, what a look is made of (`--rows=<script>`, one section's alone, over and over for the idle,
## and nothing else).

const ROOT := "user://app_frame_probe"
const WorkClock := preload("res://tests/work_clock.gd")
const App := preload("res://tests/app_reach.gd")

var _note := ""
var _settle := 8.0
var _idle := 20.0
var _rows := ""


func _ready() -> void:
	_run.call_deferred()


func _ask_rows(main: Node) -> void:
	for card: PropsCard in main.find_children("*", "PropsCard", true, false):
		for sec: PropSection in card.sections():
			var who := (sec.get_script() as Script).resource_path.get_file().get_basename()
			if _rows != "*" and who != _rows:
				continue
			var took := PackedStringArray()
			var until := Time.get_ticks_msec() + int(_idle * 1000.0)
			while took.size() < 10 or _rows != "*" and Time.get_ticks_msec() < until:
				var t := WorkClock.usec()
				card._look(sec)
				took.append("%.1f" % (float(WorkClock.usec() - t) / 1000.0))
				# (the profiler counts by whole frames)
				if _rows != "*":
					await get_tree().process_frame
			print("app_frame_probe: rows of %s: %s ms" % [who, ", ".join(took.slice(0, 12))])


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--note="):
			_note = a.trim_prefix("--note=")
		elif a.begins_with("--settle="):
			_settle = float(a.trim_prefix("--settle="))
		elif a.begins_with("--idle="):
			_idle = float(a.trim_prefix("--idle="))
		elif a.begins_with("--rows"):
			_rows = a.trim_prefix("--rows").trim_prefix("=") if a.contains("=") else "*"
	if not FileAccess.file_exists(_note):
		print("app_frame_probe: no note at '%s' (--note=<file.md>)" % _note)
		get_tree().quit(1)
		return
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	get_tree().root.size = Vector2i(1920, 1080)
	var raw := FileAccess.get_file_as_string(_note)
	var title := FrontMatter.field_of(raw, "title")
	var note := NoteStore.create(title if not title.is_empty() else _note.get_file().get_basename(),
		String(FrontMatter.split(raw)["body"]), NoteStore.blocks_of(_note))
	var main := App.made()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	App.open(main, note)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(_settle * 1000.0):
		await get_tree().process_frame
	print("app_frame_probe: opened %s; format %s; measuring %.0f s" % [note.get_file(), Director.resolved_format(), _idle])
	if not _rows.is_empty():
		await _ask_rows(main)
		if _rows != "*":
			await get_tree().process_frame
			get_tree().quit(0)
			return
	var start := Time.get_ticks_usec()
	var last := start
	var frames := 0
	var longest := 0
	var longs := PackedStringArray()
	while Time.get_ticks_usec() - start < int(_idle * 1e6):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var us := now - last
		frames += 1
		longest = maxi(longest, us)
		if us >= 16700:
			longs.append("%.1fs:%.0fms" % [float(now - start) / 1e6, us / 1000.0])
		last = now
	print("app_frame_probe: %d frames in %.0f s, mean %.1f ms, the longest %.1f ms; %d of 16.7 ms or more: %s" % [frames, _idle,
		float(last - start) / 1000.0 / maxf(frames, 1), longest / 1000.0, longs.size(), " ".join(longs.slice(0, 40))])
	get_tree().quit(0)
