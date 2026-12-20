extends RefCounted
class_name ScreenPlays

## ScreenPlays - what a screen plays when a script says `play (terminal): WHAT` ([FilmsPart]), found by what it names:
## another NOTE by its title, played live inside the desk ([NestedShow]: its own scenes and song, nothing rendered ahead), or a
## VIDEO by its file's path or its address, decoded as it plays ([FilmFiles], [ScreenFilm]).
##
## A note plays as its own show is made: its song as it stands ([NoteSong]: the file it plays, or its composed mix made again
## first where the song has changed since it was made or it was never made) - or silent, timed by its
## storyboard, where it has no sound (a cartoon) - its words as its Look shows them (the credits where it names
## none), heard through that song's bake ([SpectrumBake], taken by the bake runner once, where it has none, as an export takes
## it), in its format (one that plays scenes: Auto, Full frame, Comic), walking its storyboard where it keeps one. Both are
## begun on their own the first time a script names them ([method record_of]), and what is being taken is kept here, so a note
## opened again finds it ([method pump]).

const Bake := preload("res://src/audio/bake.gd")
## What is being taken: `what` -> `{step, pid, ...}`. Static, so it outlives the card that asked.
static var _jobs := {}
static var _failed := {}
static var _files := 0           # how many files were being read when last looked


## What [param what] names, as a screen plays it: `{what, kind ("note" or "file"), ready, secs, why}` and, ready, what plays it -
## a note's `{note, song, bake, format, storyboard}`, a file's `{video, sound, size, fps}`. Not ready, what it waits for is begun
## (a note's bake, a file's reading), and `why` says what stands in the way.
static func record_of(what: String) -> Dictionary:
	if is_file(what):
		return FilmFiles.record_of(what)
	return _note_record(what)


## Whether [param what] names a video file (a path, or a name with a video's extension) rather than a note's title.
static func is_file(what: String) -> bool:
	return FilmFiles.names_one(what)


## Whether anything is being taken for [param what].
static func busy(what: String) -> bool:
	return _jobs.has(what) or (FilmFiles.busy(what) if is_file(what) else NoteSong.making(NoteSong.note_of(what)))


# --- a note --------------------------------------------------------------------------------------------------------------

static func _note_record(what: String) -> Dictionary:
	var out := {"what": what, "kind": "note", "ready": false, "secs": 0.0, "why": ""}
	var note := NoteSong.note_of(what)
	if note.is_empty():
		out["why"] = "there is no note titled %s" % what
		return out
	out["note"] = note
	var med := format_of(note)
	out["format"] = med
	if not NoteStoryboard.plays_scenes(med):
		out["why"] = "it is shown as %s - a note played on a screen is one shown in scenes (Auto, Full frame, Comic)" \
			% Registry.label(Format.REGISTRY, med)
		return out
	out["title"] = what
	var making := NoteSong.mix_now(note)
	if not making.is_empty():
		out["why"] = making
		return out
	var song := NoteSong.song_of(note)
	if song.is_empty():
		# a note with no sound plays silent, timed by its storyboard
		var board := storyboard_of(note)
		if board.is_empty():
			out["why"] = "its song is not made yet (Generate on its own Pipeline card), and it keeps no storyboard to play silent"
			return out
		out["song"] = ""
		out["storyboard"] = board
		out["reveal"] = reveal_of(note)
		out["secs"] = Storyboard.silent_length(board)
		out["ready"] = true
		return out
	out["song"] = song
	out["bake"] = ProjectSettings.globalize_path(Bake.cache_path(song))
	out["storyboard"] = storyboard_of(note)
	out["reveal"] = reveal_of(note)
	out["secs"] = Exporter.wav_seconds(song) if song.get_extension().to_lower() == "wav" else 0.0
	if not FileAccess.file_exists(String(out["bake"])):
		if _failed.has(what):
			out["why"] = String(_failed[what])
			return out
		if not _jobs.has(what):
			_bake(what, song, String(out["bake"]))
		out["why"] = "its song is being heard (a bake, once)"
		return out
	if float(out["secs"]) <= 0.0:
		out["secs"] = float(FilmFiles.size_of(String(out["bake"]))) / float(Bake.CLI_BANDS * 4 * Bake.CLI_FPS)
	out["ready"] = true
	return out


## The format the note at [param note] is shown in (its Format block's format; Auto where it has none).
static func format_of(note: String) -> String:
	var blocks := NoteStore.blocks_of(note)
	var med: Dictionary = blocks.get("format", {}) if blocks.get("format") is Dictionary else {}
	var f := String(med.get("use", "auto"))
	return f if Format.REGISTRY.has(f) else "auto"


## How the note at [param note] shows its words when it is played on a screen: as its Look card keeps it (its `look:` block's
## `subtitles`), else the credits - rolling over the whole frame, the screen too small for them.
static func reveal_of(note: String) -> String:
	var blocks := NoteStore.blocks_of(note)
	var look: Dictionary = blocks.get("look", {}) if blocks.get("look") is Dictionary else {}
	var r := String(look.get("subtitles", ""))
	return r if Subtitles.REVEALS.has(r) else "credits"


## The storyboard the note at [param note] keeps, in its loaded form ([method Storyboard.from_data]); {} where it keeps none (its
## seed chooses).
static func storyboard_of(note: String) -> Dictionary:
	var r := NoteStoryboard.read(NoteUpload.folder_of(note))
	var data: Dictionary = r.get("data", {})
	if not bool(r.get("ok", false)) or (data.get("sequence", []) as Array).is_empty():
		return {}
	var sb := Storyboard.from_data(data, Storyboard.IN_NOTE)
	return sb if bool(sb.get("ok", false)) else {}


## The song at [param song] heard once into its bake at [param cache], by the bake runner (a process of its own, as an export's).
static func _bake(what: String, song: String, cache: String) -> void:
	var args := Subprocess.own_log("screen_bake") + PackedStringArray(["--headless"])
	args.append_array(Boot.project_args())
	if OS.has_feature("editor"):
		args.append_array(PackedStringArray(["--script", "res://src/audio/bake_runner.gd"]))
	args.append_array(PackedStringArray(["--", "--bake-song", song, "--bake-out", cache]))
	var pid := Subprocess.start(OS.get_executable_path(), args, "screen bake")
	if pid <= 0:
		_failed[what] = "its song could not be heard (the bake would not start)"
		return
	_jobs[what] = {"what": what, "step": "bake", "pid": pid, "cache": cache}
	WarmUp.offer("screens", _reading)


# What the Pipeline card says of it ([WarmUp]).
static func _reading() -> String:
	var now := PackedStringArray(_jobs.keys()) + FilmFiles.reading()
	return "reading %s" % ", ".join(now) if not now.is_empty() else ""


# --- what is being taken ---------------------------------------------------------------------------------------------------

## What ended, landed. Called each frame by whoever lists them.
static func pump() -> void:
	FilmFiles.pump()
	var files := FilmFiles.reading().size()
	if files > _files:
		WarmUp.offer("screens", _reading)
	_files = files
	for w: Variant in _jobs.keys():
		var job: Dictionary = _jobs[w]
		var pid := int(job.get("pid", -1))
		if pid > 0 and Subprocess.alive(pid):
			continue
		match String(job["step"]):
			"bake":
				_jobs.erase(w)
				if not FileAccess.file_exists(String(job["cache"])):
					_failed[w] = "its song could not be heard (the bake left nothing)"
