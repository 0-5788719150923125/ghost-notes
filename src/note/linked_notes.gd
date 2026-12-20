extends RefCounted
class_name LinkedNotes

## LinkedNotes - a phone's notes and a desktop's kept as one, through the private repository the desktop sends its history to
## ([HistoryBackup]), by [GitHub]'s web interface: a phone runs no git. What comes are the desktop's notes, the copies beside
## each, and its episodes' directions and scripts; what goes is what was written here of those, and the notes made here.
##
## A FILE REMEMBERS WHAT IT WAS WHEN THE TWO LAST AGREED (its `base`: the text, and the name git has it under): one that is not
## its base was changed here, and one whose name there is not was changed there. Changed on both sides it is made one again
## ([NoteMerge]), what cannot be kept as a note of its own. A file is put there over its base alone, so the desktop's is never
## written over unseen.
##
## A desktop's note is a file of the notes folder like any other, listed and opened as they are; only where it came from is kept
## here ([constant STATE]). Which of them still stand, the desktop says ([HistoryListed]): one thrown away there goes here too,
## unless it was changed here. One thrown away HERE only stays away: the desktop keeps its own.
##
## The moments it looks are its owner's ([PhoneShell]): as the app opens or is come back to, as a note is closed, and now and
## then. [member open_path], the note being written in, is let be until it is closed.
##
## Test: tests/note/linked_notes_check.gd.

## Where it all is, a test's own.
static var root := "user://linked"
const STATE := "state.json"
const SIGN_IN := "sign_in"
## The texts as the two last agreed, and the episodes' files, each under its place in the history.
const BASE := "base"
const HERE := "here"
## Files fetched at once, and how often a round is begun again when something moved under it.
const LANES := 6
const TRIES := 4
const AGAIN := "again"

## The note open in the editor, absolute, "" for none.
static var open_path := ""
## Why the last look did not end well, "" where it did; when one last did (unix seconds, 0 for never); what it has left to fetch.
static var fault := ""
static var seen_at := 0.0
static var left := 0
static var busy := false
## Told as any of that changes, `() -> void`.
static var told := Callable()

static var _state := {}
static var _list := {}             # [method _listing], until something else is read
static var _asked := false
static var _allowed := false


# --- where ----------------------------------------------------------------------------------------------------------------------

## The repository linked to, "owner/name", "" for none.
static func linked() -> String:
	return String(_signed().get("repo", ""))


static func _signed() -> Dictionary:
	var got: Variant = Files.held(_at(SIGN_IN), Files.json)
	return got if got is Dictionary else {}


## Linked to [param where] with [param token] from now on, once GitHub has let it in. "" linked, else why not. What was linked to
## another repository before goes first ([method _forget]).
static func link(where: String, token: String) -> String:
	var name := GitHub.named(where)
	if name.is_empty():
		return "give the repository as github.com shows it: you/its-name"
	if token.strip_edges().is_empty():
		return "a token is needed: GitHub makes one for that repository alone"
	var why := await GitHub.new(name, token).refused()
	if not why.is_empty():
		return why
	if not _kept().is_empty() and String(_kept().get("repo", "")).to_lower() != name.to_lower():
		_forget()
	why = Files.write_private(_at(SIGN_IN), JSON.stringify({"repo": name, "token": token.strip_edges()}))
	if why.is_empty():
		_kept()["repo"] = name
		_allowed = true
		fault = ""
		_save()
	return why


## Linked to nothing: the token is gone from here, and every note stays as it is.
static func unlink() -> void:
	Files.remove(_at(SIGN_IN))
	fault = ""
	_allowed = false
	_tell()


# What came from the repository linked before and was not changed here taken away, and where any of it came from forgotten.
static func _forget() -> void:
	for place: String in _files():
		if _unchanged(place):
			Files.remove(_path(place))
	for dir: String in [BASE, HERE]:
		Files.remove_tree(_at(dir))
	Files.remove(_at(STATE))
	_state = {}
	_list = {}


static func _at(rest: String) -> String:
	return ProjectSettings.globalize_path(root).path_join(rest)


static func _kept() -> Dictionary:
	if _state.is_empty():
		_state = DataPath.record(JSON.parse_string(FileAccess.get_file_as_string(_at(STATE)))
			if FileAccess.file_exists(_at(STATE)) else null)
		for part: String in ["files", "folders", "read"]:
			if not (_state.get(part) is Dictionary):
				_state[part] = {}
		if not (_state.get("mine") is Array):
			_state["mine"] = []
	return _state


## Read again from the disk when next asked (a test's other machine).
static func forget_for_test() -> void:
	_state = {}
	_list = {}
	_allowed = false
	fault = ""


static func _save() -> void:
	Files.write_json(_at(STATE), _state)


static func _tell() -> void:
	if told.is_valid():
		told.call()


# Place -> {path, base}.
static func _files() -> Dictionary:
	return _kept()["files"]


# Folder -> {id, files: {place: name}}, as last listed there.
static func _folders() -> Dictionary:
	return _kept()["folders"]


# What says what the rest means, place -> {id, text}.
static func _reads() -> Dictionary:
	return _kept()["read"]


# The notes made here that the desktop has not taken in, by their folder's names.
static func _mine() -> Array:
	return _kept()["mine"]


# The notes some machine has, its folder's name -> the day it was last worked on.
static func _listed() -> Dictionary:
	return _listing()["notes"]


static func _path(place: String) -> String:
	return String(DataPath.record(_files().get(place)).get("path", ""))


# --- what there is --------------------------------------------------------------------------------------------------------------

## The place the file at [param path] is kept under, "" for one that is only here.
static func place_of(path: String) -> String:
	var full := ProjectSettings.globalize_path(path).simplify_path()
	for place: String in _files():
		if _path(place) == full:
			return place
	return ""


## The note at [param from] is at [param to] now, its copies with it.
static func moved(from: String, to: String) -> void:
	var was := ProjectSettings.globalize_path(from).simplify_path()
	var now := ProjectSettings.globalize_path(to).simplify_path()
	for place: String in _files():
		var p := _path(place)
		if p == was:
			_files()[place]["path"] = now
		elif p.begins_with(was.get_basename() + "/"):
			_files()[place]["path"] = now.get_basename() + p.trim_prefix(was.get_basename())
	_save()


## The episodes of the note at [param note] that the desktop has: `[{title, script, direction}]`, in its order - `script` and
## `direction` the places of those that are here, "" for none.
static func episodes_of(note: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if place_of(note).is_empty():
		return out
	var shows: Variant = _listing().get("episodes")
	var keys := PackedStringArray()
	for block: Variant in NoteStore.blocks_of(note).values():
		var own := String(DataPath.record(block).get("show", ""))
		if not own.is_empty() and not keys.has(own):
			keys.append(own)
	if keys.is_empty():
		keys.append(Manuscript.slug(NoteStore.title_of(note)))
	for show in keys:
		for e: Variant in DataPath.record(shows).get(show, []):
			var dir := "%s/%s/%d/" % [Episode.ROOT.get_file(), show, int(e[0])]
			var script := dir + "script.md" if FileAccess.file_exists(_path(dir + "script.md")) else ""
			var direction := dir + "direction.md" if FileAccess.file_exists(_path(dir + "direction.md")) else ""
			var title := String(e[1])
			if title.is_empty() and not direction.is_empty():
				title = Direction.opening(text_at(direction))
			if not script.is_empty() or not direction.is_empty():
				out.append({"title": title if not title.is_empty() else "Episode %d" % int(e[0]), "script": script,
					"direction": direction, "planned": not String(e[1]).is_empty()})
	return out


## What the file kept under [param place] says now.
static func text_at(place: String) -> String:
	var p := _path(place)
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


## The file kept under [param place] made to say [param text]. "" done, else why not.
static func write(place: String, text: String) -> String:
	var p := _path(place)
	return Files.write_text(p, text) if not p.is_empty() else "it is not here any more"


# What the machines that keep this history have now ([method HistoryListed.joined]).
static func _listing() -> Dictionary:
	if not _list.is_empty():
		return _list
	var texts: Array = []
	for place: String in _reads():
		if place.begins_with(HistoryListed.DIR + "/"):
			texts.append(_reads()[place]["text"])
	_list = HistoryListed.joined(texts)
	return _list


# --- a look ---------------------------------------------------------------------------------------------------------------------

## Both sides made the same, as far as they can be now. "" done (or not linked), else why not. One look at a time: asked for
## during one, another follows it.
static func look() -> String:
	if linked().is_empty():
		return ""
	if busy:
		_asked = true
		return ""
	busy = true
	_tell()
	var why := AGAIN
	for i in TRIES:
		_asked = false
		why = await _round()
		if why != AGAIN and not _asked:
			break
	busy = false
	left = 0
	fault = "" if why == AGAIN else why
	if why.is_empty():
		seen_at = Time.get_unix_time_from_system()
	_save()
	_tell()
	return fault


static func _round() -> String:
	var hub := GitHub.new(linked(), String(_signed().get("token", "")))
	if not _allowed:
		var no := await hub.refused()
		if not no.is_empty():
			return no
		_allowed = true
	var head := await hub.head()
	if head.has("error"):
		return String(head["error"])
	if String(head["id"]) != String(_kept().get("head", "")):
		var why := await _see(hub, String(head["id"]))
		if not why.is_empty():
			return why
		_kept()["head"] = head["id"]
	var took := await _take(hub)
	return took if not took.is_empty() else await _send(hub)


# What is there at commit [param head]: the folders a phone reads, each listed again only where it changed, and the two things
# that say what the rest means.
static func _see(hub: GitHub, head: String) -> String:
	var top := await hub.folder(head) if not head.is_empty() else {"files": {}, "folders": {}}
	if top.has("error"):
		return String(top["error"])
	var into: Dictionary = top["folders"]
	var loose: Dictionary = top["files"]
	var folders := {}
	for name: String in ["notes", Episode.ROOT.get_file(), HistoryListed.DIR]:
		if not into.has(name):
			continue
		var id := String(into[name])
		var was := DataPath.record(_folders().get(name))
		if String(was.get("id", "")) != id:
			var got := await hub.folder(id, true)
			if got.has("error"):
				return String(got["error"])
			var files := {}
			for rest: String in got["files"]:
				if _is_read("%s/%s" % [name, rest]):
					files["%s/%s" % [name, rest]] = got["files"][rest]
			was = {"id": id, "files": files}
		folders[name] = was
	var about := DataPath.record(folders.get(HistoryListed.DIR)).get("files", {}) as Dictionary
	about = about.duplicate()
	if loose.has(History.MOVED):
		about[History.MOVED] = loose[History.MOVED]
	var read := {}
	for place: String in about:
		var was := DataPath.record(_reads().get(place))
		if String(was.get("id", "")) != String(about[place]):
			var got := await hub.text(String(about[place]))
			if got.has("error"):
				return String(got["error"])
			was = {"id": about[place], "text": got["text"]}
		read[place] = was
	_kept().set("folders", folders)
	_kept().set("read", read)
	_list = {}
	return ""


# Whether a phone reads what is kept under [param place].
static func _is_read(place: String) -> bool:
	var parts := place.split("/")
	match parts[0]:
		"notes":
			return parts.size() > 2 and place.get_extension().to_lower() in NoteStore.EXTS \
				and (parts.size() == 3 or parts[2] == HistorySources.BESIDE)
		HistoryListed.DIR:
			return true
	return parts.size() == 4 and parts[3] in ["script.md", "direction.md"]


# Every file there that is to be here: place -> its name there. A note under a name it had before is not, nor one no machine has.
static func _wanted() -> Dictionary:
	var listing := _listing()
	var any := not (listing["notes"] as Dictionary).is_empty()
	var before := _names_before().values()
	var mine: Array = _mine()
	var out := {}
	for name: String in _folders():
		for place: String in _folders()[name]["files"]:
			var parts := place.split("/")
			var stands := false
			if parts[0] == "notes":
				stands = (listing["notes"] as Dictionary).has(parts[1]) if any else not before.has(parts[1])
				stands = stands or mine.has(parts[1])
			elif parts[0] != HistoryListed.DIR:
				stands = (DataPath.record(listing["episodes"]).get(parts[1], []) as Array).any(
					func(e: Array) -> bool: return str(int(e[0])) == parts[2])
			if stands:
				out[place] = _folders()[name]["files"][place]
	return out


# A moved note's folder's name -> the one it had before ([member History._moves]).
static func _names_before() -> Dictionary:
	return DataPath.record(JSON.parse_string(String(DataPath.record(_reads().get(History.MOVED)).get("text", "{}"))))


# A note whose folder there has another name now goes on under it: one made here is the desktop's own once it took it in.
static func _follow(there: Dictionary) -> void:
	var now_of := {}
	var before := _names_before()
	for now: String in before:
		now_of[String(before[now])] = now
	for place: String in _files().keys():
		var key := place.get_slice("/", 1)
		if not place.begins_with("notes/") or not now_of.has(key):
			continue
		var seen := [key]
		while now_of.has(key) and not seen.has(now_of[key]):
			key = now_of[key]
			seen.append(key)
		var rest := place.trim_prefix("notes/%s/" % place.get_slice("/", 1))
		var to := "notes/%s/%s" % [key, rest]
		if not there.has(to) and not rest.contains("/"):
			for other: String in there:
				if other.begins_with("notes/%s/" % key) and other.count("/") == 2:
					to = other
		if to == place or _files().has(to) or not there.has(to):
			continue
		_files()[to] = _files()[place]
		_files().erase(place)
		Files.move(_at(BASE).path_join(place), _at(BASE).path_join(to))
		_mine().erase(place.get_slice("/", 1))


static func _take(hub: GitHub) -> String:
	var all := {}
	for name: String in _folders():
		all.merge(_folders()[name]["files"])
	_follow(all)
	var there := _wanted()
	if not _listed().is_empty():
		_let_go(there)
	# (the notes first: a copy stands beside its note)
	var notes := PackedStringArray()
	var rest := PackedStringArray()
	for place: String in there:
		var had := DataPath.record(_files().get(place))
		if String(had.get("base", "")) == String(there[place]) or _is_open(place) or _thrown_away(place):
			continue
		if place.begins_with("notes/") and place.count("/") == 2:
			notes.append(place)
		else:
			rest.append(place)
	left = notes.size() + rest.size()
	for some: PackedStringArray in [notes, rest]:
		var why := await _fetch(hub, some, there)
		_save()
		if not why.is_empty():
			return why
	return ""


# Files [param places] fetched, a few at a time, each put in place as it comes.
static func _fetch(hub: GitHub, places: PackedStringArray, there: Dictionary) -> String:
	var todo := Array(places)
	var out := {"running": 0, "why": ""}
	var lane := func() -> void:
		out["running"] += 1
		while not todo.is_empty() and String(out["why"]).is_empty():
			var place := String(todo.pop_front())
			var got := await hub.text(String(there[place]))
			if got.has("error"):
				out["why"] = got["error"]
			elif not _is_open(place):
				out["why"] = _land(place, String(there[place]), String(got["text"]))
			left -= 1
			_tell()
		out["running"] -= 1
	for i in mini(LANES, places.size()):
		lane.call()
	while int(out["running"]) > 0:
		await (Engine.get_main_loop() as SceneTree).process_frame
	return String(out["why"])


# [param text], what is kept there under [param place] and named [param id], put here: as it is where nothing was changed here,
# else made one with what was.
static func _land(place: String, id: String, text: String) -> String:
	var had := DataPath.record(_files().get(place))
	var path := String(had.get("path", ""))
	if path.is_empty():
		path = _path_for(place, text)
		if path.is_empty():
			return ""
	var say := text
	var spare := ""
	if FileAccess.file_exists(path) and not had.is_empty():
		var now := FileAccess.get_file_as_string(path)
		var base := FileAccess.get_file_as_string(_at(BASE).path_join(place))
		# (both as [method NoteMerge] has them: what stands there is what goes on, and what was said here is handed back)
		var one: Dictionary
		if not place.begins_with("notes/") and place.ends_with("script.md"):
			one = NoteMerge.script(base, text, now, place.get_slice("/", 0))
		elif place.count("/") == 2:
			one = NoteMerge.note(base, text, now)
		else:
			one = NoteMerge.whole(base, text, now)
		say = String(one["text"])
		spare = String(one["left"])
	if not spare.is_empty() and NoteStore.create(NoteMerge.LEFT % _called(place, path), spare + "\n").is_empty():
		return "what was changed here could not be kept"
	var why := ""
	if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path) != say:
		why = Files.write_text(path, say)
	if why.is_empty():
		why = _agreed(place, path, id, text)
	if why.is_empty() and place.begins_with("notes/") and place.count("/") == 2:
		var day := int(_listed().get(place.get_slice("/", 1), 0))
		if day > 0:
			NoteStore.rewritten(path, day * HistoryListed.DAY)
	return why


# The two agree on [param text], named [param id] there, for the file at [param path].
static func _agreed(place: String, path: String, id: String, text: String) -> String:
	var why := Files.write_text(_at(BASE).path_join(place), text)
	if why.is_empty():
		_files()[place] = {"path": path, "base": id}
	return why


# What the thing kept under [param place] is called, for a note of words that could not be put back in it.
static func _called(place: String, path: String) -> String:
	if place.begins_with("notes/"):
		return NoteStore.title_of(path)
	for e: Variant in DataPath.record(_listing()["episodes"]).get(place.get_slice("/", 1), []):
		if str(int(e[0])) == place.get_slice("/", 2) and not String(e[1]).is_empty():
			return String(e[1])
	return place.get_slice("/", 1)


# Where what is kept under [param place] goes here, absolute, "" where its note is not here. A note with the very words of one
# here already is that one.
static func _path_for(place: String, text: String) -> String:
	if not place.begins_with("notes/"):
		return _at(HERE).path_join(place)
	var key := place.get_slice("/", 1)
	if place.count("/") == 2:
		var plain := NoteStore.folder().path_join(place.get_file())
		if FileAccess.file_exists(plain) and place_of(plain).is_empty() and FileAccess.get_file_as_string(plain) == text:
			return plain
		return NoteStore.unique(plain)
	for other: String in _files():
		if other.begins_with("notes/%s/" % key) and other.count("/") == 2:
			return NoteCopies.folder_of(_path(other)).path_join(place.trim_prefix("notes/%s/%s/" % [key, HistorySources.BESIDE]))
	return ""


# The note a file kept under [param place] is of, or stands beside: its path here, "" for none.
static func _note_of(place: String) -> String:
	if not place.begins_with("notes/"):
		return ""
	for other: String in _files():
		if other.count("/") == 2 and other.begins_with("notes/%s/" % place.get_slice("/", 1)):
			return _path(other)
	return ""


static func _is_open(place: String) -> bool:
	return not open_path.is_empty() and _path(place) == ProjectSettings.globalize_path(open_path).simplify_path()


# Whether the note kept under [param place] was here and is not: thrown away by hand.
static func _thrown_away(place: String) -> bool:
	var note := _note_of(place)
	return not note.is_empty() and not FileAccess.file_exists(note)


static func _unchanged(place: String) -> bool:
	var p := _path(place)
	return FileAccess.file_exists(p) and _name_of(FileAccess.get_file_as_bytes(p), String(_files()[place]["base"])) \
		== String(_files()[place]["base"])


# What git names [param bytes] where it named another [param like].
static func _name_of(bytes: PackedByteArray, like: String) -> String:
	return Git.name_of(HistorySources.kept_as(bytes), Git.OLD_HASH if like.length() == 40 else Git.HASH)


# What no machine has any more goes from here, unless it was changed here: then it is a note of this phone's own.
static func _let_go(there: Dictionary) -> void:
	for place: String in _files().keys():
		if there.has(place) or _is_open(place) or _mine().has(place.get_slice("/", 1)):
			continue
		if _unchanged(place):
			Files.remove(_path(place))
		_files().erase(place)
		Files.remove(_at(BASE).path_join(place))


# What was changed here, and the notes made here, put there one by one.
static func _send(hub: GitHub) -> String:
	var files := _files().duplicate(true)
	var own := PackedStringArray()
	for p in DirAccess.get_files_at(NoteStore.folder()):
		var full := NoteStore.folder().path_join(p)
		if p.get_extension().to_lower() in NoteStore.EXTS and place_of(full).is_empty():
			own.append(full)
	var changed: Array = await Workers.away(func() -> Array:
		var out: Array = []
		for place: String in files:
			var path := String(files[place]["path"])
			var base := String(files[place]["base"])
			if FileAccess.file_exists(path):
				var bytes := HistorySources.kept_as(FileAccess.get_file_as_bytes(path))
				if _name_of(bytes, base) != base:
					out.append({"place": place, "path": path, "was": base, "bytes": bytes})
		for path in own:
			var bytes := HistorySources.kept_as(FileAccess.get_file_as_bytes(path))
			if not String(FrontMatter.split(bytes.get_string_from_utf8())["body"]).strip_edges().is_empty():
				out.append({"place": "", "path": path, "was": "", "bytes": bytes})
		return out, "what a phone changed", [])
	for c: Dictionary in changed:
		var bytes: PackedByteArray = c["bytes"]
		if not HistorySources.refused(bytes).is_empty():
			continue
		var place := String(c["place"])
		if place.is_empty():
			var key := String(HistorySources.names_of(PackedStringArray([c["path"]]))[c["path"]])
			place = "notes/%s/%s" % [key, String(c["path"]).get_file()]
			if not _mine().has(key):
				_mine().append(key)
		elif _there(place) != String(c["was"]):
			# (open here and changed there: made one once it is closed)
			continue
		var said := HistoryStream.message(_said_of(place, String(c["path"]), bytes, String(c["was"])), "words", "hand",
			Time.get_unix_time_from_system())
		var got := await hub.put(place, bytes, String(c["was"]), said)
		if got.has("moved"):
			_kept()["head"] = ""
			return AGAIN
		if got.has("error"):
			return String(got["error"])
		var why := _agreed(place, String(c["path"]), String(got["id"]), bytes.get_string_from_utf8())
		if not why.is_empty():
			return why
		_put_there(place, String(got["id"]))
		# (nothing else was put there meanwhile: what is known of the rest still holds)
		_kept()["head"] = got["commit"] if String(got["onto"]) == String(_kept().get("head", "")) else ""
		_save()
	return ""


static func _said_of(place: String, path: String, bytes: PackedByteArray, was: String) -> String:
	if place.begins_with("notes/"):
		return HistoryRoll.said_of(place, FileAccess.get_file_as_string(_at(BASE).path_join(place)) if not was.is_empty() else "",
			bytes.get_string_from_utf8(), not was.is_empty())["said"]
	return "%s: its %s" % [_called(place, path), place.get_file().get_basename()]


# The name the file kept under [param place] has there, as last listed.
static func _there(place: String) -> String:
	return String(DataPath.record(DataPath.record(_folders().get(place.get_slice("/", 0))).get("files")).get(place, ""))


static func _put_there(place: String, id: String) -> void:
	var name := place.get_slice("/", 0)
	if not _folders().has(name):
		_folders()[name] = {"id": "", "files": {}}
	_folders()[name]["files"][place] = id
	# (its folder has another name there now: listed again when something else changes)
	_folders()[name]["id"] = ""
