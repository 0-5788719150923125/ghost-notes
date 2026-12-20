extends RefCounted
class_name HistoryArrivals

## HistoryArrivals - what a phone wrote ([LinkedNotes]) taken into this machine's own files, by itself: looked for where the
## history is backed up to ([HistoryBackup]) as ghost opens, as its window is come back to and every few minutes.
##
## IT TAKES WORDS, as this machine's own windows would write them: a note, a copy beside it, the direction of an episode not
## planned yet, and an episode's script by the way its window saves ([method ShowProducer.take_back]), passage by passage. What
## both sides changed stays as it is here, and the phone's words are kept as a note beside it ([NoteMerge]); so are words that no
## longer fit what they were of. A note made on the phone is made here.
##
## WHAT ANOTHER DESKTOP SENT IS NOT TAKEN BY ITSELF: settings and everything made have no one way to be joined, so that waits for
## a person in the Backup window ([method HistoryBackup.take_in]).
##
## The files are written before the two histories are joined: ended between the two, the next look finds them the same.
##
## Test: tests/note/linked_notes_check.gd.

## How long after ghost opens, and then how often, it looks (ms); and the least between two looks as the window is come back to.
const FIRST_MS := 15000
const EVERY_MS := 300000
const LEAST_MS := 45000

static var _next := 0
static var _last := -LEAST_MS


## Called as the frames go by ([History]).
static func tick(now: int, idle: bool) -> void:
	if not idle or HistoryBackup.destination().is_empty() or History.root != History.DEFAULT:
		return
	if _next == 0:
		_next = now + FIRST_MS
	if now >= _next:
		_next = now + EVERY_MS
		_last = now
		look()


## The window is come back to: looked again now, unless it was a moment ago.
static func look_soon() -> void:
	if _next > 0:
		_next = mini(_next, maxi(Time.get_ticks_msec(), _last + LEAST_MS))


## What is there and not here taken in, and the two sent back as one. "" done, or nothing there; else why not.
static func look() -> String:
	if not HistoryBackup.hold():
		return "the history is busy"
	var why := await HistoryBackup.fetch()
	# (the network is waited for while saves go on; only the joining has the history to itself)
	if why.is_empty() and not await HistoryBackup.holds_theirs():
		why = String(await History.alone(_join))
		if why.is_empty():
			HistoryBackup.met()
	HistoryBackup.let_go()
	return why


static func _join() -> String:
	var r: Dictionary = await Git.run(History.repo(), PackedStringArray(["merge-base", "main", HistoryBackup.THEIRS]))
	var base := (r["out"] as PackedByteArray).get_string_from_ascii().strip_edges()
	if base.is_empty():
		return HistoryBackup.PARTED
	var was := await _tree(base)
	var theirs := await _tree(HistoryBackup.THEIRS)
	var changed := PackedStringArray()
	for place: String in theirs:
		if String(was.get(place, "")) != String(theirs[place]):
			if not is_words(place):
				return HistoryBackup.PARTED
			changed.append(place)
	var names := PackedStringArray()
	for place in changed:
		names.append_array(PackedStringArray([String(was.get(place, "")), String(theirs[place])]))
	var texts: Dictionary = await History.texts(names)
	var taken := {}
	var fresh := {}
	for place in changed:
		if not was.has(place):
			fresh["notes/" + place.get_slice("/", 1)] = true
			continue
		var to := _now_at(place)
		var path := _path_of(to)
		if path.is_empty() or not texts.has(theirs[place]):
			continue
		var waits := _take(to, path, String(texts.get(was[place], "")), String(texts[theirs[place]]))
		if not waits.is_empty():
			return waits
		if FileAccess.file_exists(path) and _name(path) == String(theirs[place]):
			taken[to] = theirs[place]
	var why := await HistoryBackup.join(taken)
	if why.is_empty() and not fresh.is_empty():
		await History.read_again()
		why = await HistoryBackup.bring_back((await HistoryBackup.missing()).filter(
			func(g: Dictionary) -> bool: return fresh.has(g["id"])))
	return why


## Whether the file kept under [param place] is one a phone writes: a note, a copy beside one, or an episode's words.
static func is_words(place: String) -> bool:
	var parts := place.split("/")
	if parts[0] == "notes" and parts.size() > 2:
		return place.get_extension().to_lower() in NoteStore.EXTS
	return parts[0] == Episode.ROOT.get_file() and parts.size() == 4 and parts[3] in ["script.md", "direction.md"]


static func _tree(of: String) -> Dictionary:
	var r: Dictionary = await Git.run(History.repo(), PackedStringArray(["ls-tree", "-r", "-z", of]))
	return History.tree_of(r["out"])


static func _name(path: String) -> String:
	return History.name_of(HistorySources.kept_as(FileAccess.get_file_as_bytes(path)))


# [param place] under the name its note's folder has now: a phone may have written it before it heard of the new one.
static func _now_at(place: String) -> String:
	if not place.begins_with("notes/"):
		return place
	var key := place.get_slice("/", 1)
	var now := History.name_now(key)
	var rest := place.trim_prefix("notes/%s/" % key)
	if now != key and not rest.contains("/"):
		rest = History.file_in("notes/" + now)
	return "notes/%s/%s" % [now, rest]


# The file kept under [param place] on this machine, "" where what it is of is not here any more.
static func _path_of(place: String) -> String:
	if not place.begins_with("notes/"):
		var at := History.base.path_join(place)
		return at if FileAccess.file_exists(at) else ""
	var names := HistorySources.names_of(NoteStore.paths())
	for note: String in names:
		if names[note] == place.get_slice("/", 1):
			var rest := place.trim_prefix("notes/%s/" % names[note])
			var at := NoteCopies.folder_of(note).path_join(rest.trim_prefix(HistorySources.BESIDE + "/")) if rest.contains("/") \
				else note
			return at if FileAccess.file_exists(at) else ""
	return ""


# [param theirs], what the phone made of [param base], taken into the file at [param path]. "" done, else why it must wait.
static func _take(place: String, path: String, base: String, theirs: String) -> String:
	var now := FileAccess.get_file_as_string(path)
	if now == theirs:
		return ""
	if not place.begins_with("notes/"):
		return _take_step(path, base, theirs)
	var one := NoteMerge.note(base, now, theirs) if place.count("/") == 2 else NoteMerge.whole(base, now, theirs)
	if String(one["text"]) != now:
		var why := Files.write_text(path, String(one["text"]))
		if not why.is_empty():
			return why
	return _spare(NoteStore.title_of(path), String(one["left"]))


# An episode's words taken as a hand's of this machine: what stood is a version back, and nothing made from them is made again.
static func _take_step(path: String, base: String, theirs: String) -> String:
	var ep := Episode.at_dir(path.get_base_dir())
	ep.meant = _format_of(ep.show)
	var maker := ShowProducer.of(ep)
	if maker.running or maker.busy():
		return "an episode is being made: its words from the phone wait for it"
	var step := path.get_file().get_basename()
	var now := ep.read_text(step)
	var key := Episode.ROOT.get_file()
	var one := NoteMerge.script(base, now, theirs, key) if step == "script" else NoteMerge.whole(base, now, theirs)
	var left := String(one["left"])
	if step == "direction" and ep.has(ep.pipeline.listed):
		# (planned already: it is what the episode was made from)
		one["text"] = now
		left = theirs.strip_edges()
	if String(one["text"]) != now:
		var why := maker.take_back(step, String(one["text"]), now)
		if not why.is_empty():
			push_warning("ghost history: the phone's words for %s are kept as a note - %s"
				% [path.get_base_dir().get_file(), why])
			left = NoteMerge.changed(base, theirs, key) if step == "script" else theirs.strip_edges()
	var plan: Variant = ep.read_json(ep.pipeline.listed)
	var title := str((plan as Dictionary).get("episode_title", "")) if plan is Dictionary else ""
	return _spare(title if not title.is_empty() else ep.show, left)


# The format the note of show [param show] shows it in, "" where none says: what a script may carry is its format's.
static func _format_of(show: String) -> String:
	for note in NoteStore.paths():
		var blocks := NoteStore.blocks_of(note)
		var own := String(DataPath.record(blocks.get(Episode.ROOT.get_file())).get("show", ""))
		if show == (own if not own.is_empty() else Manuscript.slug(NoteStore.title_of(note))):
			return String(DataPath.record(blocks.get("format")).get("use", ""))
	return ""


static func _spare(title: String, words: String) -> String:
	if words.is_empty() or not NoteStore.create(NoteMerge.LEFT % title, words + "\n").is_empty():
		return ""
	return "the phone's words for %s could not be kept" % title
