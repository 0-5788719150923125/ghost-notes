extends Node
class_name PortfolioKeeper

## PortfolioKeeper - the pictures in the papers of research/ kept as what they show is now: each remembers the note, the episode
## and the moment it is of ([Portfolio], `from`), and is taken again, out of sight ([StillTaker]), once what that show is made of
## has changed - its episode, its note, or any script, shader or row it loaded.
##
## A SERIES IS FOLLOWED: a paper that says so ([method Portfolio.follows]) has a picture taken of each episode of it that has
## none, before any is taken again, at the moment with the most to see, and shows them by how lately they were worked on, the most
## active first. Which are episodes of it: [method episodes_of].
##
## TAKEN AS IT IS WATCHED: an episode with no picture, or one that changed since its own, is looked at every [constant LOOK_S]
## seconds while it plays in the app, whatever cards its note has, and the look with the most to see ([method Portfolio.graded])
## is its picture once it ends, or is left after [constant ENOUGH] looks. Nothing more is drawn for it. ONE WHOSE LINE ITS AUTHOR
## WROTE is taken at its own moment alone, for what the line says is of that; one still under its episode's hook may move.
##
## AND OUT OF SIGHT, along with the docs: looked at [constant FIRST_S] seconds into a launch and every [constant EVERY_S] after,
## one picture at a time, giving way to everything else ([Background], [CardShare]), and only with memory for a second Ghost
## Notes. NEVER WHILE SOMEBODY IS AT THE APP: a whole second show is built and drawn for one, on the same processor and card, so
## none is begun until the app has gone untouched for [constant QUIET_S], and one under way is stopped as it is touched ([method
## _input]). One whose episode changed is taken at that look, once nobody has written in it for [constant EVERY_S]; one whose app
## or note alone did, which is most launches while the app is worked on, once [constant APP_S] have passed since it was. One cut
## short by the app closing goes on at the next look from what it had built ([member KeptStages.at_once]).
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
## How often what plays is looked at (seconds), how many looks are enough of a show left before its end, and how tall what is seen
## has to be to be kept (pixels).
const LOOK_S := 3.0
const ENOUGH := 20
const SEEN_TALL := 900
## Files of an episode's folder that show nothing.
const UNSEEN := ["audit.json", "audit_of.json", "steps.json", "youtube_tags.json", "youtube_description.json",
	"youtube_wide.json",
	"youtube.json", "tiktok.json", "upload.md"]

var _now := false
var _timer: Timer
var _touched := Time.get_ticks_msec()          # when a hand was last at the app (its launch is one)
var _wanted: Array = []        # what is due that a show played can give ([method due_in])
var _look_in := LOOK_S
var _seen: Looks = null        # of the episode playing, while it is one of those


## What was seen of one episode as it played: the look with the most to see, of how many.
class Looks:
	var of: Dictionary         # which ([method PortfolioKeeper.due_in])
	var best: Image = null
	var grade := 0.0
	var at := 0.0
	var placed := 0
	var many := 0
	var only := -1.0           # the one moment it may be of, under 0 for any


	func _init(due: Dictionary) -> void:
		of = due
		var piece: Dictionary = due["piece"]
		only = float((piece["from"] as Dictionary)["at"]) if piece.has("file") and not bool(due["free"]) else -1.0


	## Picture [param image], [param seconds] in, taken for the best where there is more to see in it.
	func look(image: Image, seconds: float, stand: int) -> void:
		if only >= 0.0 and absf(seconds - only) > LOOK_S * 0.5:
			return
		many += 1
		var g := Portfolio.graded(image)
		if g > grade:
			grade = g
			best = image
			at = seconds
			placed = stand


	## Whether that is enough to keep: it was seen to its end, or long enough.
	func enough(over: bool) -> bool:
		return best != null and (over or many >= ENOUGH or only >= 0.0)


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


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_S
		_watch()


# One look at what plays, where it is an episode with a picture to be taken.
func _watch() -> void:
	var state: Dictionary = Director.away.state if Director.away != null else {}
	var episode := String(state.get("episode", ""))
	var at := float(state.get("position", 0.0))
	var over := float(state.get("length", 0.0)) > 0.0 and at > float(state["length"]) - LOOK_S * 1.5
	if _seen != null and (String(_seen.of["episode"]) != episode or over):
		var seen := _seen
		_seen = null
		if seen.enough(over):
			_wanted.erase(seen.of)
			print("ghost stills: %s, as it was watched: %s" % [(seen.of["piece"] as Dictionary)["title"],
				String(await Workers.away(kept_of.bind(seen), "a picture put in its paper", ""))])
		return
	if over or not bool(state.get("playing", false)) or _wanted.is_empty():
		return
	if _seen == null:
		for d: Dictionary in _wanted:
			if String(d["episode"]) == episode:
				_seen = Looks.new(d)
	var image: Image = Director.away.picture if _seen != null else null
	if image == null or image.get_height() < SEEN_TALL:
		return
	# (graded on a worker, one look at a time: they are seconds apart)
	Workers.away(_seen.look.bind(image.duplicate() as Image, at, int(state.get("placed", 0))), "a picture graded")


## The best of [param seen] put in its paper, as one the taker left is ([method keep]). A worker's.
static func kept_of(seen: Looks) -> String:
	var folder := String(seen.of["folder"])
	DirAccess.make_dir_recursive_absolute(folder)
	var why := Files.save_image(seen.best, folder.path_join(STILL))
	if not why.is_empty():
		return why
	Files.write_json(folder.path_join(SAID), {"at": seen.at, "placed": seen.placed, "files": Array(Showcase.loaded_files())})
	return keep(seen.of)


# What is due looked over; then, while nobody is at the app, every picture whose show has moved taken again, one after another.
func _look() -> void:
	var papers := Boot.checkout().path_join(Portfolio.PAPERS.trim_prefix("res://"))
	var work := Boot.checkout().path_join(WORK)
	var due: Array = await Workers.away(func() -> Array:
		follow(papers)
		return due_in(papers, work, _now), "the papers' pictures looked over", [])
	_wanted = due.filter(func(d: Dictionary) -> bool: return bool(d["own"]))
	if not _now and not quiet(_touched, Time.get_ticks_msec()):
		return
	for d: Dictionary in due:
		if not is_inside_tree() or Subprocess.closing():
			return
		if not await _has_room() or _exporting() or not _now and not quiet(_touched, Time.get_ticks_msec()):
			return
		await _take(d)


# Whether an export is being made here: nothing is drawn beside one.
func _exporting() -> bool:
	var shell := Shell.of(self)
	return shell != null and shell.exporter != null and bool(shell.exporter.call(&"making"))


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


## The episodes of show [param show] that a paper following it shows, the longest at rest first: `[{seed, title, hook, when}]`.
## One is of the series once it is made and can be heard, or has gone up; one only begun is not. It is dated by when it was last
## worked on: the newest of what its folder holds that shows and of when it first went up.
static func episodes_of(show: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in Episode.history(show):
		var plan: Dictionary = e["plan"]
		var folder := Episode.folder(show, int(e["seed"]))
		var up := went_up(folder)
		if plan.is_empty() or up.is_empty() and not FileAccess.file_exists(folder.path_join(Episode.TAKE)):
			continue
		out.append({"seed": int(e["seed"]), "title": String(plan.get("episode_title", "")), "hook": String(plan.get("hook", "")),
			"when": maxs(up, worked_on(folder))})
	out = out.filter(func(e: Dictionary) -> bool: return not String(e["title"]).is_empty())
	return Portfolio.in_order(out)


static func maxs(a: String, b: String) -> String:
	return a if a > b else b


## When what the episode in [param folder] is made of last changed (UTC): what is kept of its uploads is asked for again and
## again, and says nothing of that.
static func worked_on(folder: String) -> String:
	var last := 0
	for f in _own_files(folder):
		last = maxi(last, FileAccess.get_modified_time(f))
	return Time.get_datetime_string_from_unix_time(last) if last > 0 else ""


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


## The pieces of the papers in [param papers] made to say what the series they follow say of them now: what each is called, and
## when it was last worked on. A paper is written only where that changes a name or the order they stand in. A worker's.
static func follow(papers: String) -> void:
	for paper in _papers_in(papers):
		var pieces := Portfolio.pieces_of(paper)
		var before := _named(pieces)
		for f in Portfolio.follows(paper):
			for e in episodes_of(String(f["show"])):
				var p := _piece_of(pieces, String(f["show"]), int(e["seed"]))
				if p.is_empty():
					continue
				p["title"] = e["title"]
				p["when"] = e["when"]
				# (a line that is its episode's hook is that hook still)
				if _under_hook(p):
					var from: Dictionary = p["from"]
					p["line"] = _hook(String(e["hook"])) + String(p["line"]).trim_prefix(_hook(String(from["hook"])))
					from["hook"] = e["hook"]
		if _named(Portfolio.in_order(pieces)) != before:
			var why := Portfolio.keep(paper, Portfolio.in_order(pieces))
			if not why.is_empty():
				print("ghost stills: %s: %s" % [paper.get_file(), why])


static func _named(pieces: Array[Dictionary]) -> Array:
	return pieces.map(func(p: Dictionary) -> String: return "%s\n%s" % [p["title"], p["line"]])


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
## folder, own}]`, a piece with no `file` one not pictured yet, `own` where its episode is what changed,
## `free` where it may be of another moment. [param all] for every one that can be taken. A worker's: it reads what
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
				if _piece_of(pieces, String(f["show"]), int(e["seed"])).is_empty():
					pieces.append({"title": e["title"], "line": e["hook"], "when": e["when"],
						"from": {"note": f["note"], "show": f["show"], "seed": e["seed"], "at": -1.0, "hook": e["hook"]}})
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
			var moved := _moved(folder, note, episode)
			if all or moved != Moved.NOT:
				(out if i < had
					else fresh).append({"paper": paper, "piece": p, "note": note, "episode": episode, "folder": folder,
					"own": i >= had or moved == Moved.EPISODE, "free": _under_hook(p)})
	return fresh + out


# Whether what is said of piece [param p] is its episode's hook, as it was put there, and no more.
static func _under_hook(p: Dictionary) -> bool:
	var hook := String((p.get("from", {}) as Dictionary).get("hook", ""))
	return not hook.is_empty() and String(p["line"]).begins_with(_hook(hook))


static func _hook(said: String) -> String:
	return said.trim_suffix(".") + "."


## What of a picture's show is not what it was made from: nothing, the app or the note alone, or the episode.
enum Moved { NOT, APP, EPISODE }


static func _moved(folder: String, note: String, episode: String) -> Moved:
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("made_of.json"))) \
		if FileAccess.file_exists(folder.path_join("made_of.json")) else null
	if not read is Dictionary:
		return Moved.EPISODE
	var kept: Dictionary = read
	var own := _own_files(episode)
	if Showcase.digest(own) != String(kept.get("episode", "")):
		for f in own:
			if Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(f)) < EVERY_S:
				return Moved.NOT
		return Moved.EPISODE
	return Moved.APP if Time.get_unix_time_from_system() - float(kept["when"]) > APP_S \
		and Showcase.digest(made_of(PackedStringArray(kept["files"]), note, episode)) != String(kept["digest"]) else Moved.NOT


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
		var line := "%s %s, seed %d" % [_hook(String(piece["line"])), Clock.text(float(from["at"])), int(from["seed"])]
		var not_kept := Portfolio.add(paper, now, String(piece["title"]), line, facts, from, String(piece["when"]))
		return not_kept if not not_kept.is_empty() else "in the paper, %s" % line
	var far := Portfolio.apart(was, now)
	if far < SAME and facts == piece.get("facts", {}):
		return "the same as it was (%.3f apart)" % far
	var why := Portfolio.again(paper, String(piece["title"]), now if far >= SAME else null, facts, float(said["at"]) if far
		>= SAME else -1.0)
	return why if not why.is_empty() else "another, kept (%.3f apart)" % far if far >= SAME \
		else "its numbers kept, the picture the same"
