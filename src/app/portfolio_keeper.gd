extends Node
class_name PortfolioKeeper

## PortfolioKeeper - the pictures in the papers of research/ kept as what they show is now: each remembers the note, the episode
## and the moment it is of ([Portfolio], `from`), and is taken again, out of sight ([StillTaker]), once what that show is made of
## has changed - its episode, its note, or any script, shader or row it loaded.
##
## ALONG WITH THE DOCS: looked at [constant FIRST_S] seconds into a launch and every [constant EVERY_S] after, one picture at a
## time, giving way to everything else ([Background], [CardShare]), and only with memory for a second Ghost Notes. NEVER WHILE
## SOMEBODY IS AT THE APP: a whole second show is built and drawn for one, on the same processor and card, so none is begun until
## the app has gone untouched for [constant QUIET_S], and one under way is stopped as it is touched ([method _input]). One whose
## episode changed is taken at that look, once nobody has written in it for [constant EVERY_S]; one whose app or note alone did,
## which is most launches while the app is worked on, once [constant APP_S] have passed since it was. One cut short by the app
## closing goes on at the next look from what it had built ([member KeptStages.at_once]).
##
## The picture takes the place of the one there, under its name: what was is in the repository's history. It is kept only where it
## is another to the eye ([constant SAME]) and has as much to see as before ([constant POORER]: a black frame off a tree being
## worked on is no picture), and what the author said of it stands.
##
## Only in development, from the checkout itself or a copy of it, never in a read-only process.
##
##   godot --headless --path . -- --stills-now     every one of them, changed or not, as there is memory for it, then quits
##
## What each was made from is in dist/portfolio/ (this checkout's, never in git). Test: tests/app/portfolio_keeper_unit.gd.

## What the taker is started with, before the folder it works in, and the files there: what is asked, the picture, what is said of
## it.
const FLAG := "--still"
const JOB := "job.json"
const STILL := "still.png"
const SAID := "said.json"
const FIRST_S := 60.0
const EVERY_S := 600.0
const APP_S := 21600
const QUIET_S := 600.0
## The longest one is waited for (the taker gives up before that by itself).
const GIVEN_MS := 1500000
const WORK := "dist/portfolio"
## How far apart two pictures are, 0 to 1, before they are two to the eye.
const SAME := 0.02
## How much of what there was to see has still to be there.
const POORER := 0.6
const TALL := 1920
## Files of an episode's folder that show nothing.
const UNSEEN := ["audit.json", "audit_of.json", "steps.json", "youtube_tags.json"]

var _now := false
var _timer: Timer
var _touched := Time.get_ticks_msec()          # when a hand was last at the app (its launch is one)


static func skip_reason() -> String:
	if not OS.has_feature("editor"):
		return "not a development build"
	if Settings.is_read_only():
		return "a read-only process"
	if DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--stills-now"):
		return "headless"
	return ""


func _ready() -> void:
	_now = OS.get_cmdline_user_args().has("--stills-now")
	var why := skip_reason()
	if not why.is_empty():
		if _now:
			print("ghost stills: none taken: %s" % why)
			get_tree().quit(1)
		return
	if _now:
		await _look()
		get_tree().quit(0)
		return
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(func() -> void:
		await _look()
		_timer.start(EVERY_S))
	add_child(_timer)
	_timer.start(FIRST_S)


func _input(_event: InputEvent) -> void:
	_touched = Time.get_ticks_msec()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_touched = Time.get_ticks_msec()


## Whether nobody has been at the app for long enough, last touched at [param touched] of [param now] (ms).
static func quiet(touched: int, now: int) -> bool:
	return now - touched >= int(QUIET_S * 1000.0)


# Every picture whose show has moved taken again, one after another.
func _look() -> void:
	if not _now and not quiet(_touched, Time.get_ticks_msec()):
		return
	var papers := Boot.checkout().path_join(Portfolio.PAPERS.trim_prefix("res://"))
	var work := Boot.checkout().path_join(WORK)
	var due: Array = await Workers.away(func() -> Array: return due_in(papers, work, _now), "the papers' pictures looked over", [])
	for d: Dictionary in due:
		if not is_inside_tree() or Subprocess.closing():
			return
		if not await _has_room() or not _now and not quiet(_touched, Time.get_ticks_msec()):
			return
		await _take(d)


## The memory a still is to find free (GB), and on the graphics card.
const ROOM := 8.0
const CARD := 4.0


# Whether there is memory for one now; asked for by hand, there being some is waited for.
func _has_room() -> bool:
	var until := Time.get_ticks_msec() + (GIVEN_MS if _now else 0)
	var said := false
	while true:
		var card: float = await Workers.away(CardShare.room, "the card's free memory", 99.0)
		if Background.room() >= ROOM and card >= CARD:
			return true
		if Time.get_ticks_msec() >= until:
			break
		if not said:
			print("ghost stills: waiting for memory: %.1f GB free, and %.1f on the graphics card" % [Background.room(), card])
			said = true
		await get_tree().create_timer(5.0).timeout
	return false


## The pictures of the papers in [param papers] whose shows are not what they were made from, as [param work] remembers it:
## `[{paper, piece, note, episode, folder}]`. [param all] for every one that can be taken. A worker's: it reads what each was made
## of.
static func due_in(papers: String, work: String, all := false) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(papers):
		return out
	var notes := {}
	for n in NoteStore.paths():
		notes[n.get_file().get_basename()] = n
	for f in DirAccess.get_files_at(papers):
		if f.get_extension() != "md":
			continue
		var paper := papers.path_join(f)
		for p in Portfolio.pieces_of(paper):
			var from: Dictionary = p.get("from", {})
			if not notes.has(String(from.get("note", ""))):
				continue
			var note := String(notes[String(from["note"])])
			var episode := Episode.folder(String(from.get("show", from["note"])), int(from["seed"]))
			if not DirAccess.dir_exists_absolute(episode):
				continue
			var folder := work.path_join(f.get_basename()).path_join(Portfolio.slug(String(p["title"])))
			if all or _moved(folder, note, episode):
				out.append({"paper": paper, "piece": p, "note": note, "episode": episode, "folder": folder})
	return out


static func _moved(folder: String, note: String, episode: String) -> bool:
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("made_of.json"))) \
		if FileAccess.file_exists(folder.path_join("made_of.json")) else null
	if not read is Dictionary:
		return true
	var kept: Dictionary = read
	var own := _own_files(episode)
	if Showcase.digest(own) != String(kept.get("episode", "")):
		for f in own:
			if Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(f)) < EVERY_S:
				return false
		return true
	return Time.get_unix_time_from_system() - float(kept["when"]) > APP_S \
		and Showcase.digest(made_of(PackedStringArray(kept["files"]), note, episode)) != String(kept["digest"])


## Every file a picture of the episode in [param episode] of [param note] is made from, [param loaded] those of the app.
static func made_of(loaded: PackedStringArray, note: String, episode: String) -> PackedStringArray:
	var out := loaded.duplicate()
	out.append(note)
	out.append_array(_own_files(episode))
	return out


# What an episode's folder holds that shows.
static func _own_files(episode: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(episode):
		if f.get_extension() in ["json", "md"] and not f in UNSEEN:
			out.append(episode.path_join(f))
	return out


# One of them taken again, and put in its paper where it is another.
func _take(d: Dictionary) -> void:
	var folder := String(d["folder"])
	var piece: Dictionary = d["piece"]
	var from: Dictionary = piece["from"]
	DirAccess.make_dir_recursive_absolute(folder)
	for f: String in [STILL, SAID]:
		if FileAccess.file_exists(folder.path_join(f)):
			Files.remove(folder.path_join(f))
	if not FileAccess.file_exists(Boot.checkout().path_join(WORK).path_join(".gdignore")):
		Files.write_text(Boot.checkout().path_join(WORK).path_join(".gdignore"), "")
	var was := Image.load_from_file(Portfolio.folder_of(String(d["paper"])).path_join(String(piece["file"])))
	var wide := roundi(TALL * (float(was.get_width()) / was.get_height() if was != null and not was.is_empty() else 0.5625))
	Files.write_json(folder.path_join(JOB), {"note": d["note"], "seed": int(from["seed"]), "at": float(from["at"]),
		"size": [wide, TALL]})
	var exe := OS.get_executable_path()
	var args := PackedStringArray(["--path", Boot.project_dir(), "--resolution", "64x64", "--audio-driver", "Dummy", "--log-file",
		folder.path_join("still.log"), "--", FLAG, folder])
	var on := Exporter.virtual_display(exe, args, Vector2i(64, 64))
	if on.is_empty():
		print("ghost stills: the papers' pictures are taken again only on a display of their own - %s" % Deps.hint("xvfb"))
		return
	var run := Background.within(Background.lower(on))
	OS.set_environment(CardShare.ROLE, "waiting")
	var pid := Subprocess.start(run[0], run.slice(1), "still")
	OS.set_environment(CardShare.ROLE, CardShare.role)
	if pid <= 0:
		return
	print("ghost stills: %s is taken again for %s (pid %d)" % [piece["title"], String(d["paper"]).get_file(), pid])
	var until := Time.get_ticks_msec() + GIVEN_MS
	while Subprocess.alive(pid):
		await get_tree().create_timer(1.0).timeout
		if Subprocess.closing():
			return
		if not _now and not quiet(_touched, Time.get_ticks_msec()):
			Subprocess.stop(pid)
			print("ghost stills: %s waits: somebody is at the app" % piece["title"])
			return
		# (one that came up with nothing that could end it: a script of the tree half written)
		if Time.get_ticks_msec() > until:
			Subprocess.stop(pid)
	print("ghost stills: %s: %s" % [piece["title"], String(await Workers.away(keep.bind(d), "a picture put in its paper", ""))])


## What the taker left for [param d] ([method due_in]) put in its paper, and what it was made from remembered. What came of it, in
## words. A worker's.
static func keep(d: Dictionary) -> String:
	var folder := String(d["folder"])
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(SAID))) \
		if FileAccess.file_exists(folder.path_join(SAID)) else null
	var said: Dictionary = read if read is Dictionary \
		else {"why": "it ended before it took one: %s" % folder.path_join("still.log")}
	var files := PackedStringArray(said.get("files", []))
	if said.has("why"):
		# (tried again once its episode moves, or in [constant APP_S])
		var had: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("made_of.json"))) \
			if FileAccess.file_exists(folder.path_join("made_of.json")) else null
		files = PackedStringArray((had as Dictionary)["files"]) if had is Dictionary else files
	var of := made_of(files, String(d["note"]), String(d["episode"]))
	Files.write_json(folder.path_join("made_of.json"), {"when": int(Time.get_unix_time_from_system()), "files": Array(files),
		"episode": Showcase.digest(_own_files(String(d["episode"]))),
		"digest": "" if said.has("why") else Showcase.digest(of)})
	if said.has("why"):
		return String(said["why"])
	var now := Image.load_from_file(folder.path_join(STILL))
	var piece: Dictionary = d["piece"]
	var paper := String(d["paper"])
	var was := Image.load_from_file(Portfolio.folder_of(paper).path_join(String(piece["file"])))
	if now == null or now.is_empty():
		return "its picture could not be read"
	if Portfolio.graded(now) < Portfolio.graded(was) * POORER:
		return "left as it was: the new one has too little in it (%s)" % folder.path_join(STILL)
	var facts := Portfolio.facts_of(String(d["episode"]), int(said.get("placed", 0)))
	var far := Portfolio.apart(was, now)
	if far < SAME and facts == piece.get("facts", {}):
		return "the same as it was (%.3f apart)" % far
	var why := Portfolio.again(paper, String(piece["title"]), now if far >= SAME else null, facts)
	return why if not why.is_empty() else "another, kept (%.3f apart)" % far if far >= SAME \
		else "its numbers kept, the picture the same"
