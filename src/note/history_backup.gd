extends RefCounted
class_name HistoryBackup

## HistoryBackup - the history ([History]) sent somewhere else, and read back from there: a private repository on a host (GitHub),
## or a folder a person names, where a bare repository is made ([constant FOLDER_REPO]). One destination, the author's setting
## ([constant SECTION], [constant KEY]); none, and nothing ever leaves the machine.
##
## IT ONLY EVER ADDS: a push is never forced, so whatever is there stays. A destination another machine wrote to is said, and its
## history taken in beside this one's ([method take_in]) - both whole, joined where they meet, this machine's files as they stand.
## What a phone wrote there comes in by itself ([HistoryArrivals]). A HOST'S REPOSITORY ANYBODY CAN READ IS REFUSED ([method
## _open_to_all]): every draft and deleted sentence is in it. The sign-in is the person's own - what their git already uses, or a
## token they give, kept by the machine alone beside the history ([method give_token]) and never in a setting, an address or a
## commit.
##
## WHAT COMES BACK IS WHAT WAS WRITTEN ([method missing], [method bring_back]): the notes, scripts and things the history has and
## this machine does not, never over a file that is there. The pictures and takes made from them are made again by Generate.
##
## Test: tests/note/history_backup_check.gd.

const SECTION := "history"
const KEY := "backup_to"
const FOLDER_REPO := "ghost-notes-history.git"
const TOKEN := "sign_in"
const PARTED := "another machine has sent its history there: take that in first"
## Sent this long after the last save (ms), at the latest this long after the first one waiting, and tried again this long after a
## failure.
const QUIET_MS := 60000
const MOST_WAIT_MS := 600000
const AGAIN_MS := 600000
## What was sent last, and what the destination holds of another machine's, as the repository names them.
const SENT := "refs/backup/sent"
const THEIRS := "refs/backup/theirs"

## Where it goes: the author's setting, or a test's own.
static var to := ""
## Why the last one did not go, "" where it did; when it last went (unix seconds, 0 not since ghost opened); whether another
## machine wrote there.
static var fault := ""
static var sent_at := 0.0
static var parted := false
## Who is told when any of that changes, each `() -> void`, until what it belongs to is gone.
static var hearers: Array[Callable] = []

static var _busy := false
static var _read := false
static var _seen := ""
static var _first := 0
static var _last := 0
static var _next_try := 0
static var _private := {}


static func destination() -> String:
	if not _read:
		_read = true
		to = String(Settings.read(SECTION, KEY, "")) if History.root == History.DEFAULT else to
	return to


## The history goes to [param where] from now on ("" nowhere): an address of a host's repository, or a folder. "" taken, else why
## not.
static func send_to(where: String) -> String:
	var w := address_of(where)
	var why := refused(w)
	if not why.is_empty():
		return why
	if w != destination():
		to = w
		if History.root == History.DEFAULT:
			Settings.write_by_hand(SECTION, KEY, w)
		fault = ""
		sent_at = 0.0
		parted = false
		_next_try = 0
		_last = 0
		_seen = ""
		if History.is_open():
			await Git.run(History.repo(), PackedStringArray(["update-ref", "-d", SENT]))
	_tell()
	return ""


## [param where] as git names it: "owner/name" is GitHub's, a folder absolute.
static func address_of(where: String) -> String:
	var w := where.strip_edges()
	if w.begins_with("user://") or w.begins_with("res://"):
		return ProjectSettings.globalize_path(w)
	if w.begins_with("github.com/"):
		return "https://" + w
	if RegEx.create_from_string("^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$").search(w) != null:
		return "https://github.com/" + w
	return w.trim_suffix("/") if w.length() > 1 else w


## Why nothing can go to [param w] ([method address_of]), "" where it can.
static func refused(w: String) -> String:
	if w.is_empty() or _is_host(w):
		if RegEx.create_from_string("^https?://[^/@]*@").search(w) != null:
			return "leave the name and the token out of the address: the token has a place of its own below"
		return "use an https:// address" if w.begins_with("http://") else ""
	if not w.is_absolute_path():
		return "give a repository's address (https://github.com/you/name) or a folder's whole path"
	return "" if DirAccess.dir_exists_absolute(w) else "there is no folder %s" % w


static func _is_host(w: String) -> bool:
	return w.contains("://") or RegEx.create_from_string("^[\\w.-]+@[\\w.-]+:").search(w) != null


## [param token] kept as the sign-in to the destination's host, by this machine's user alone; "" takes it away.
static func give_token(token: String) -> String:
	var at := History.repo().get_base_dir().path_join(TOKEN)
	_next_try = 0
	if token.strip_edges().is_empty():
		Files.remove(at)
		return ""
	var host := destination().trim_prefix("https://").get_slice("/", 0)
	if not destination().begins_with("https://"):
		return "a token signs in to an https:// address: give that first"
	return Files.write_private(at, "https://x-access-token:%s@%s\n" % [token.strip_edges().uri_encode(), host])


static func has_token() -> bool:
	return FileAccess.file_exists(History.repo().get_base_dir().path_join(TOKEN))


## What a run that goes to the destination says first: the token given, where there is one, else the machine's own sign-in.
static func _signed() -> PackedStringArray:
	if not has_token():
		return PackedStringArray()
	return PackedStringArray(["-c", "credential.helper=", "-c", "credential.helper=store --file='%s'"
		% History.repo().get_base_dir().path_join(TOKEN).replace("'", "'\\''")])


## Can anybody at all read the repository at [param w]? Asked as nobody, over https.
static func _open_to_all(w: String) -> bool:
	if not _private.has(w):
		var ask := w
		var ssh := RegEx.create_from_string("^(?:ssh://)?[\\w.-]+@([\\w.-]+)[:/](.+)$").search(w)
		if ssh != null:
			ask = "https://%s/%s" % [ssh.get_string(1), ssh.get_string(2)]
		var r: Dictionary = await Git.run("", PackedStringArray(["ls-remote", "--quiet", ask]))
		if int(r["code"]) == 0:
			return true
		_private[w] = true
	return false


## Called as the frames go by ([History]): sends what was kept once the hand has stopped ([param idle], nothing waits to be kept).
static func tick(now: int, idle: bool) -> void:
	if _busy or not idle or now < _next_try or destination().is_empty():
		return
	if _seen.is_empty():
		_seen = "ghost opened"
		_first = now
		_last = now
	if _last > 0 and (now - _last >= QUIET_MS or now - _first >= MOST_WAIT_MS):
		_last = 0
		send()


## Something was kept: it goes once the hand has stopped.
static func noted() -> void:
	var now := Time.get_ticks_msec()
	if _last == 0:
		_first = now
	_last = now
	_seen = "kept"


## The history sent where it goes. "" done, else why not ([member fault] too).
static func send() -> String:
	if _busy:
		return "it is being sent"
	if destination().is_empty() or not History.is_open():
		return "there is nowhere to send it" if destination().is_empty() else "there is no history yet"
	_busy = true
	_tell()
	var why := await _send()
	fault = why
	if why.is_empty():
		sent_at = Time.get_unix_time_from_system()
		parted = false
	else:
		_next_try = Time.get_ticks_msec() + AGAIN_MS
		push_warning("ghost backup: not sent - " + why)
		if _last == 0:
			noted()
	_busy = false
	_tell()
	return why


static func _send() -> String:
	var at := await _target(true)
	if not at.begins_with("at:"):
		return at
	at = at.substr(3)
	var repo := History.repo()
	var top: Dictionary = await Git.run(repo, PackedStringArray(["rev-parse", "--verify", "--quiet", "main"]))
	var id := (top["out"] as PackedByteArray).get_string_from_ascii().strip_edges()
	if id.is_empty():
		return ""
	var r: Dictionary = await Git.run(repo, _signed() + PackedStringArray(["push", "--quiet"]) + _by_folder("receive") +
		PackedStringArray([at, id + ":refs/heads/main"]), "", true)
	if int(r["code"]) != 0:
		if String(r["err"]).contains("non-fast-forward") or String(r["err"]).contains("fetch first"):
			parted = true
			return PARTED
		return Git.why(r)
	await Git.run(repo, PackedStringArray(["update-ref", SENT, id]))
	return ""


## The destination as git is given it, "at:" and its address, its repository there where it is a folder ([param made], made if it
## is not yet); or why it cannot be used.
static func _target(made: bool) -> String:
	var w := destination()
	var no := refused(w)
	if not no.is_empty():
		return no
	if _is_host(w):
		return "anybody can read that repository, and every draft and deleted sentence would be in it: make it private first" \
			if await _open_to_all(w) else "at:" + w
	if FileAccess.file_exists(w.path_join("HEAD")) and DirAccess.dir_exists_absolute(w.path_join("objects")):
		return "at:" + w
	var inside := w.path_join(FOLDER_REPO)
	var why := await Git.rehash(inside)
	if not why.is_empty():
		return "the backup there could not be converted: " + why
	if made:
		why = await Git.make(inside)
		if not why.is_empty():
			return why
	return "at:" + inside if FileAccess.file_exists(inside.path_join("HEAD")) else "there is no backup in that folder"


## (a folder's repository is served by ghost's own git, which is one program)
static func _by_folder(way: String) -> PackedStringArray:
	if _is_host(destination()):
		return PackedStringArray()
	return PackedStringArray(["--receive-pack=git receive-pack"] if way == "receive" else ["--upload-pack=git upload-pack"])


## How many saves have not been sent.
static func waiting() -> int:
	if not History.is_open():
		return 0
	var had: Dictionary = await Git.run(History.repo(), PackedStringArray(["rev-parse", "--verify", "--quiet", SENT]))
	var r: Dictionary = await Git.run(History.repo(), PackedStringArray(["rev-list", "--count",
		SENT + "..main" if int(had["code"]) == 0 else "main"]))
	return int((r["out"] as PackedByteArray).get_string_from_ascii())


## Nothing is sent until [method let_go]: whoever holds it reads the destination. False where it is at work already.
static func hold() -> bool:
	if _busy or not History.is_open():
		return false
	_busy = true
	_tell()
	return true


static func let_go() -> void:
	_busy = false
	_tell()


## The two histories are one again: what was refused for it is sent.
static func met() -> void:
	fault = ""
	parted = false
	_next_try = 0
	noted()


## What the destination holds that this history does not, taken in: every save of both from here on, this machine's files as they
## stand and what only the other has beside them. Nothing on the disk changes ([method bring_back] does that). "" done, else why
## not.
static func take_in() -> String:
	if _busy or not History.is_open():
		return "it is being sent" if _busy else "there is no history yet"
	_busy = true
	_tell()
	var why := String(await History.alone(_take_in))
	_busy = false
	fault = why
	if why.is_empty():
		parted = false
		_next_try = 0
		noted()
	_tell()
	return why


static func _take_in() -> String:
	var why := await fetch()
	return why if not why.is_empty() or await holds_theirs() else await join({})


## What the destination holds read into this repository, under [constant THEIRS]; nothing here changes. "" done, else why not.
static func fetch() -> String:
	var at := await _target(false)
	if not at.begins_with("at:"):
		return at
	var repo := History.repo()
	var r: Dictionary = await Git.run(repo, _signed() + PackedStringArray(["fetch", "--quiet", "--no-tags"])
		+ _by_folder("upload") +
		PackedStringArray([at.substr(3), "+refs/heads/main:" + THEIRS]), "", true)
	if int(r["code"]) != 0:
		return "there is no history in it yet" if String(r["err"]).contains("couldn't find remote ref") else Git.why(r)
	return ""


## Whether this history has every save last fetched.
static func holds_theirs() -> bool:
	return int((await Git.run(History.repo(), PackedStringArray(["merge-base", "--is-ancestor", THEIRS, "main"])))["code"]) == 0


## The history last fetched and this one made one, in a save of both: this machine's files as they stand, what only the other has
## beside them, and [param taken] (a place here -> the name of its text there), which this machine has taken over its own.
static func join(taken: Dictionary) -> String:
	var repo := History.repo()
	var tree: Dictionary = await Git.run(repo, PackedStringArray(["ls-tree", "-r", "-z", THEIRS]))
	var theirs := History.tree_of(tree["out"])
	var moves := History._read_json(History.MOVED)
	if theirs.has(History.MOVED):
		var got: Dictionary = await History.texts(PackedStringArray([theirs[History.MOVED]]))
		var data: Variant = JSON.parse_string(String(got.values()[0])) if not got.is_empty() else null
		if data is Dictionary:
			moves.merge(data as Dictionary)
			Files.write_json(repo.get_base_dir().path_join(History.MOVED), moves)
	var now := Time.get_unix_time_from_system()
	var said := "another machine's history taken in\n\nKept: made\nBy: outside\nAt: %d\n" % int(now * 1000.0)
	var stream := PackedStringArray(["commit " + HistoryStream.BRANCH, "committer Ghost Notes <%s> %d +0000"
		% [Git.ADDRESS, int(now)],
		"data %d" % said.to_utf8_buffer().size(), said + "from %s^0" % HistoryStream.BRANCH, "merge %s^0" % THEIRS])
	for place: String in taken:
		stream.append("M 100644 %s %s" % [taken[place], HistoryStream.quoted(place)])
	for place: String in theirs:
		if History.newest(place).is_empty() and not taken.has(place):
			stream.append("M 100644 %s %s" % [theirs[place], HistoryStream.quoted(place)])
	var file := repo.get_base_dir().path_join("join-%d.in" % OS.get_process_id())
	var why := Files.write_text(file, "\n".join(stream) + "\n\ndone\n")
	if why.is_empty():
		var made: Dictionary = await Git.run(repo, PackedStringArray(["fast-import", "--quiet"]), file)
		why = "" if int(made["code"]) == 0 else Git.why(made)
	Files.remove(file)
	return why


# --- brought back ---------------------------------------------------------------------------------------------------------------

## What the history has and this machine does not: `[{id, name, said, files: {place: path}}]` - each note, then each show's
## episodes, then each folder of things - no file that is there among them. `note` the note's file where there is one to write or,
## `there`, one that still stands and is only not listed.
static func missing() -> Array:
	if not History.is_open():
		return []
	var tip := History._tip.duplicate()
	var dirs := HistorySources.roots(History.base, History.checkout)
	var here := HistorySources.names_of(NoteStore.paths()).values()
	var before := History._moves.values()
	var abouts := {}
	for place: String in tip:
		if place.begins_with("notes/") and place.get_file() == HistorySources.ABOUT and place.count("/") == 2:
			abouts[place.get_slice("/", 1)] = tip[place]
	var texts: Dictionary = await History.texts(PackedStringArray(abouts.values()))
	return await Workers.away(func() -> Array: return _missing_of(tip, dirs, here, before, abouts, texts), "what is missing", [])


static func _missing_of(tip: Dictionary, dirs: Dictionary, here: Array, before: Array, abouts: Dictionary,
	texts: Dictionary) -> Array:
	var root_of := {}
	for dir: String in dirs:
		root_of[dirs[dir]] = dir
	var groups := {}
	for place: String in tip:
		var parts := place.split("/")
		if parts.size() < 2:
			continue
		var id := parts[0]
		var path := ""
		if parts[0] in ["notes", "readings"]:
			if parts.size() < 3 or here.has(parts[1]) or before.has(parts[1]) or parts[-1] == HistorySources.ABOUT:
				continue
			id = "notes/" + parts[1]
		else:
			path = String(root_of[parts[0]]).path_join(place.trim_prefix(parts[0] + "/")) if root_of.has(parts[0]) else ""
			if path.is_empty() or FileAccess.file_exists(path):
				continue
			id = "/".join(parts.slice(0, 2)) if parts[0] == "table" else parts[0]
		if not groups.has(id):
			groups[id] = {"id": id, "name": id.get_slice("/", 1) if id.contains("/") else id.capitalize(), "files": {}}
		groups[id]["files"][place] = path
		if parts[0] == "notes" and parts.size() == 3:
			var words := String(texts.get(abouts.get(parts[1], ""), ""))
			var about: Variant = JSON.parse_string(words) if not words.is_empty() else null
			var at := String((about as Dictionary).get("at", "")) if about is Dictionary else ""
			groups[id]["name"] = place.get_file().get_basename()
			groups[id]["note"] = place
			groups[id]["at"] = at
			var full := OS.get_environment("HOME").path_join(at.trim_prefix("~/")) if at.begins_with("~/") else at
			if not full.is_empty() and FileAccess.file_exists(full):
				groups[id]["there"] = full
	var out: Array = []
	for id: String in groups:
		var g: Dictionary = groups[id]
		# (what is made for a note that has none kept is nothing to open)
		if id.begins_with("notes/") and not g.has("note"):
			continue
		var n := (g["files"] as Dictionary).size()
		var at := String(g.get("at", ""))
		if g.has("note"):
			g["said"] = "a note" + (", still at " if g.has("there") else ", last at ") + at if not at.is_empty() else "a note"
		else:
			g["said"] = "%s, %d file%s" \
				% ["a show's episodes" if id.begins_with("table/") else "things", n, "" if n == 1 else "s"]
		out.append(g)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["name"]).naturalnocasecmp_to(String(b["name"])) < 0 if a.has("note") == b.has("note") else a.has("note"))
	return out


## [param groups] ([method missing]) written where they go: a note into the notes folder, with what was made for it under its name
## there, one that still stands only listed again; the rest where it was. No file that is there is written over. "" done, else
## why not.
static func bring_back(groups: Array) -> String:
	var names := PackedStringArray()
	for g: Dictionary in groups:
		for place: String in g["files"]:
			names.append(History.newest(place))
	var texts: Dictionary = await History.texts(names)
	var writes := {}                     # absolute path -> text
	for g: Dictionary in groups:
		var key := ""
		var note := ""
		if g.has("there"):
			NoteStore.add(String(g["there"]))
			continue
		if g.has("note"):
			note = _free(NoteStore.folder().path_join(String(g["note"]).get_file()), writes)
			key = String(HistorySources.names_of(PackedStringArray([note]))[note])
		for place: String in g["files"]:
			var sha := History.newest(place)
			if not texts.has(sha):
				return "%s could not be read from the history" % place
			var path := String(g["files"][place])
			if place == String(g.get("note", "")):
				path = note
			elif place.begins_with("notes/"):
				path = note.get_basename().path_join(place.get_slice("/beside/", 1))
			elif place.begins_with("readings/"):
				path = History.base.path_join("readings").path_join(key).path_join(place.trim_prefix("readings/%s/"
					% place.get_slice("/", 1)))
			writes[path] = String(texts[sha])
		if g.has("note"):
			History.follow(String(g["note"]).get_slice("/", 1), key)
	var why: Variant = await Workers.away(func() -> String:
		for path: String in writes:
			if FileAccess.file_exists(path):
				continue
			var wrote := Files.write_text(path, String(writes[path]))
			if not wrote.is_empty():
				return wrote
		return "", "what comes back", "it stopped")
	return String(why)


static func _free(path: String, writes: Dictionary) -> String:
	var p := NoteStore.unique(path)
	var n := 2
	while writes.has(p) or FileAccess.file_exists(p):
		p = "%s %d.%s" % [path.get_basename(), n, path.get_extension()]
		n += 1
	return p


static func _tell() -> void:
	hearers = hearers.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in hearers.duplicate():
		c.call()
