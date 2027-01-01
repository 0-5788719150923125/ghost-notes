extends Node

## Not a test. An episode's versions in another language ([Versions]) said as the app says them: a copy of the note opened on
## main, with a View card and the lines at `--lines`, over a copy of the episode, in roots of their own (nothing of the author's
## written).
##
##   tests/run_boot_probe.sh tests/app/version_take_probe.gd 900 --note=<file.md> --episode=<its folder> --lines=<lines_es.json, lines_fr.json>
##       --out=<dir> [--kinds=es_mixed,es_whole]
##
## In --out: each version's take, its sidecar and its subtitles, and the written take laid beside them. Said: which lines are
## recorded, which have none, how long each take is, and how late each line begins.

const ROOT := "user://version_take_probe"
const App := preload("res://tests/app_reach.gd")

var _told := {"note": "", "episode": "", "lines": "", "out": "", "kinds": "es_mixed,es_whole"}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var at := a.find("=")
		if a.begins_with("--") and at > 0 and _told.has(a.substr(2, at - 2)):
			_told[a.substr(2, at - 2)] = a.substr(at + 1)
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	Episode.root = ROOT + "/table"
	var from := String(_told["episode"])
	var raw := FileAccess.get_file_as_string(String(_told["note"]))
	var blocks := NoteStore.blocks_of(String(_told["note"]))
	blocks["view"] = {"languages": Versions.LANGUAGES.keys()}
	var dir := ProjectSettings.globalize_path(Episode.root).path_join(String((blocks["table"] as Dictionary)["show"])).path_join(from.get_file())
	DirAccess.make_dir_recursive_absolute(dir)
	# (its place is left out: nothing said turns on it, and it is minutes to stand with no graphics card)
	for f in DirAccess.get_files_at(from):
		if not f in ["distributions.json", "creatures.json"]:
			Files.copy(from.path_join(f), dir.path_join(f))
	for f in String(_told["lines"]).split(","):
		Files.copy(f, dir.path_join(f.get_file()))
	var note := NoteStore.create(FrontMatter.field_of(raw, "title"), String(FrontMatter.split(raw)["body"]), blocks)
	var main := App.made()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	App.open(main, note)
	var reading: ReadingPanel = null
	while reading == null or reading.versions == null or reading.view_card() == null:
		await get_tree().process_frame
		reading = App.reading(main)
	# (what a take is signed as turns on what the voices say of themselves)
	while not reading.can_export_take() or reading._cast.voice_meta.is_empty():
		await get_tree().process_frame
	while reading.versions.lines().is_empty():
		await get_tree().create_timer(0.5).timeout
		reading.versions.freshen()
	for l in reading.versions.lines():
		print("  %s %s\n      %s" % ["*" if l.recorded else " ", l.line, l.said])
	var written := reading.versions.written.state()
	print("version_take_probe: %s; the written take %s"
		% [reading.versions.line(), "stands" if bool(written["matches"]) else "IS NOT THESE WORDS'"])
	var out := String(_told["out"])
	DirAccess.make_dir_recursive_absolute(out)
	for kind: String in String(_told["kinds"]).split(","):
		var began := Time.get_ticks_msec()
		var of := reading.version_wanted(String(written["sig"]), dir, kind)
		var path: String = await reading.render_version(of)
		if path.is_empty():
			print("version_take_probe: %s was not made" % kind)
			continue
		var to := Versions.take_of(out, kind)
		Files.copy(path, to)
		Files.copy(path.get_basename() + ".json", to.get_basename() + ".json")
		var side: Dictionary = Files.json(path.get_basename() + ".json")
		Files.write_text(to.get_basename() + ".srt", Versions.srt(Versions.shown(side["said"], of.lines)))
		var a := HeardWave.wav_info(dir.path_join(Episode.TAKE))
		var b := HeardWave.wav_info(path)
		print("version_take_probe: %s made in %.0f s; %.3f s long, the written take %.3f s; unsampled %s, unconverted \"%s\""
			% [kind,
			float(Time.get_ticks_msec() - began) / 1000.0, float(b["frames"]) / float(b["rate"]), float(a["frames"])
				/ float(a["rate"]),
			reading.unsampled, reading.unconverted])
	get_tree().quit(0)
