extends Node
class_name PortfolioKeeper

## PortfolioKeeper - the pictures in the papers of research/ kept as what they show is now: each remembers the note, the episode
## and the moment it is of ([Portfolio], `from`), and is taken again, out of sight ([StillTaker]), once what that show is made of
## has changed - its episode, its note, or any script, shader or row it loaded.
##
## A SERIES IS FOLLOWED: a paper that says so ([method Portfolio.follows]) has a picture taken of each episode of it that has
## none, before any is taken again, at the moment with the most to see ([StillTaker]), and shows them in the order they came out.
## Which are episodes of it: [method episodes_of].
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
## How much there is to see in the first one of an episode, at least ([method Portfolio.graded]).
const LEAST := 0.15
## What an episode's uploads are kept in, a file a site.
const UPLOADS := ["youtube.json", "tiktok.json"]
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
	var due: Array = await Workers.away(func() -> Array:
		follow(papers)
		return due_in(papers, work, _now), "the papers' pictures looked over", [])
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


## The episodes of show [param show] that a paper following it shows, first out to last: `[{seed, title, hook, when, aside}]`. One
## is of the series once it has gone up, dated by when it first did; before that, from when it can be heard, as long as it was
## planned since the last that went up - one left behind while a later one went up is `aside`, and is back as it goes up or is
## planned again.
static func episodes_of(show: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var last := ""
	for e: Dictionary in Episode.history(show):
		var plan: Dictionary = e["plan"]
		var folder := Episode.folder(show, int(e["seed"]))
		var up := went_up(folder)
		if up > last:
			last = up
		if plan.is_empty() or up.is_empty() and not FileAccess.file_exists(folder.path_join(Episode.TAKE)):
			continue
		out.append({"seed": int(e["seed"]), "title": String(plan.get("episode_title", "")), "hook": String(plan.get("hook", "")),
			"when": up if not up.is_empty() else Time.get_datetime_string_from_unix_time(int(e["at"])), "up": not up.is_empty()})
	for e in out:
		e["aside"] = not bool(e["up"]) and String(e["when"]) < last
	out = out.filter(func(e: Dictionary) -> bool: return not String(e["title"]).is_empty())
	return Portfolio.in_order(out)


## When the episode in [param folder] first went up anywhere, as its records say it (UTC): "" for never.
static func went_up(folder: String) -> String:
	var out := ""
	for f: String in UPLOADS:
		var read: Variant = Episode.json_at(folder.path_join(f)) if FileAccess.file_exists(folder.path_join(f)) else null
		var all: Variant = (read as Dictionary).get("uploads") if read is Dictionary else null
		for u: Variant in all if all is Array else []:
			var at := String((u as Dictionary).get("at", "")) if u is Dictionary else ""
			if not at.is_empty() and (out.is_empty() or at < out):
				out = at
	return out


## The pieces of the papers in [param papers] made to say what the series they follow say of them now: what each is called, when
## it came out, and whether it is set aside. A paper with nothing to change is not written. A worker's.
static func follow(papers: String) -> void:
	for paper in _papers_in(papers):
		var pieces := Portfolio.pieces_of(paper)
		var before := var_to_str(pieces)
		for f in Portfolio.follows(paper):
			for e in episodes_of(String(f["show"])):
				var p := _piece_of(pieces, String(f["show"]), int(e["seed"]))
				if p.is_empty():
					continue
				p["title"] = e["title"]
				p["when"] = e["when"]
				if bool(e["aside"]):
					p["aside"] = true
				else:
					p.erase("aside")
		if var_to_str(pieces) != before:
			var why := Portfolio.keep(paper, Portfolio.in_order(pieces))
			if not why.is_empty():
				print("ghost stills: %s: %s" % [paper.get_file(), why])


static func _papers_in(papers: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(papers) if DirAccess.dir_exists_absolute(papers) else PackedStringArray():
		if f.get_extension() == "md":
			out.append(papers.path_join(f))
	return out


# The one of [param pieces] that is of show [param show]'s episode [param seed], {} for none.
static func _piece_of(pieces: Array[Dictionary], show: String, seed: int) -> Dictionary:
	for p in pieces:
		var from: Dictionary = p.get("from", {})
		if not from.is_empty() and String(from.get("show", from["note"])) == show and int(from["seed"]) == seed:
			return p
	return {}


## The pictures of the papers in [param papers] there are to take: first those of episodes of a series it follows that have none,
## then those whose shows are not what they were made from, as [param work] remembers it: `[{paper, piece, note, episode,
## folder}]`, a piece with no `file` one not pictured yet. [param all] for every one that can be taken. A worker's: it reads what
## each was made of.
static func due_in(papers: String, work: String, all := false) -> Array:
	var fresh: Array = []
	var out: Array = []
	var notes := {}
	for n in NoteStore.paths():
		notes[n.get_file().get_basename()] = n
	for paper in _papers_in(papers):
		var pieces := Portfolio.pieces_of(paper)
		var had := pieces.size()
		for f in Portfolio.follows(paper):
			for e in episodes_of(String(f["show"])):
				if not bool(e["aside"]) and _piece_of(pieces, String(f["show"]), int(e["seed"])).is_empty():
					pieces.append({"title": e["title"], "line": e["hook"], "when": e["when"],
						"from": {"note": f["note"], "show": f["show"], "seed": e["seed"], "at": -1.0}})
		for i in pieces.size():
			var p := pieces[i]
			var from: Dictionary = p.get("from", {})
			if not notes.has(String(from.get("note", ""))) or bool(p.get("aside", false)):
				continue
			var note := String(notes[String(from["note"])])
			var episode := Episode.folder(String(from.get("show", from["note"])), int(from["seed"]))
			if not DirAccess.dir_exists_absolute(episode):
				continue
			var folder := work.path_join(paper.get_file().get_basename()).path_join(Portfolio.slug(String(p["title"])))
			if all or _moved(folder, note, episode):
				(out if i < had
					else fresh).append({"paper": paper, "piece": p, "note": note, "episode": episode, "folder": folder})
	return fresh + out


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
	var was := _picture_of(d)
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
	print("ghost stills: %s is taken%s for %s (pid %d)" % [piece["title"], " again" if was != null else "",
		String(d["paper"]).get_file(), pid])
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


# The picture the paper has of [param d], null for none.
static func _picture_of(d: Dictionary) -> Image:
	var file := String((d["piece"] as Dictionary).get("file", ""))
	return Image.load_from_file(Portfolio.folder_of(String(d["paper"])).path_join(file)) if not file.is_empty() else null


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
	var was := _picture_of(d)
	if now == null or now.is_empty():
		return "its picture could not be read"
	if Portfolio.graded(now) < (Portfolio.graded(was) * POORER if was != null else LEAST):
		return "left as it was: the new one has too little in it (%s)" % folder.path_join(STILL)
	var facts := Portfolio.facts_of(String(d["episode"]), int(said.get("placed", 0)))
	if not piece.has("file"):
		var from: Dictionary = (piece["from"] as Dictionary).merged({"at": snappedf(float(said["at"]), 0.01)}, true)
		var line := "%s. %s, seed %d" % [String(piece["line"]).trim_suffix("."), Clock.text(float(from["at"])), int(from["seed"])]
		var not_kept := Portfolio.add(paper, now, String(piece["title"]), line, facts, from, String(piece["when"]))
		return not_kept if not not_kept.is_empty() else "in the paper, %s" % line
	var far := Portfolio.apart(was, now)
	if far < SAME and facts == piece.get("facts", {}):
		return "the same as it was (%.3f apart)" % far
	var why := Portfolio.again(paper, String(piece["title"]), now if far >= SAME else null, facts)
	return why if not why.is_empty() else "another, kept (%.3f apart)" % far if far >= SAME \
		else "its numbers kept, the picture the same"
