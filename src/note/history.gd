extends RefCounted
class_name History

## History - every save of everything a person or an agent writes, kept for good in one git repository of ghost's own
## ([constant DEFAULT], [Git]), and read back: a file's saves ([method saves]), what it said then ([method texts]), what changed
## between two ([method diff]). [HistoryRoll] rolls saves up into what a person is shown; [HistoryBackup] sends them away,
## [HistoryArrivals] takes in what a phone wrote, and [HistoryListed] says beside them what still stands.
##
## EVERY SAVE IS A COMMIT, AND NONE IS EVER REWRITTEN. A save is found by the write itself: each file put in place is told to
## [member Files.landed], and once the hand stops ([constant SETTLE_MS]) those that are sources ([HistorySources]) are kept, the
## files of one note, episode or thing in one commit. What another program changed is found by looking ([method sweep]: as ghost
## starts, when its window is come back to, and while it is open) and kept as from outside; A FILE GONE FROM THE DISK IS NEVER
## TAKEN OUT OF THE HISTORY. Nothing here reads or writes a repository a person keeps.
##
## The first time there is git and no history, what ghost kept before is moved in, checked, then used ([HistoryImport]).
##
## A commit says in its body what the lists need without reading a file: `Kept:` words, settings, both or made; `By:` a hand, an
## agent's turn, Generate, outside, or before (moved in); `At:` its moment in milliseconds.
##
## Nothing is read or packed on the app's thread: files are read and the commits written out on a worker, git is a process waited
## for, one thing at a time. Only a session that may write the author's things keeps anything ([method begin]); a test makes a
## root of its own. Test: tests/note/history_check.gd.

const DEFAULT := "user://history"
const REPO := "saves.git"
## How long after the last write what was written is kept, and the longest it waits while writes go on (ms).
const SETTLE_MS := 600
const MOST_WAIT_MS := 4000
## How often the notes are looked at for another program's changes (ms), and how long a failure waits before the next try.
const LOOK_MS := 30000
const AGAIN_MS := 30000
## Beside the repository: which folder each moved note had before, and what was written too late to be kept as ghost closed.
const MOVED := "moved.json"
const LEFT := "left.json"
## A lock on the repository this old (s) was left by a git that was ended, not one at work.
const LOCK_STALE_S := 120
## An agent's turn goes on this long after it ends: its last change is saved a moment later.
const TURN_TAIL_MS := 3000
## Commits kept since the last packing before the next.
const PACK_EVERY := 400
## The states each note goes on keeping beside it for Ctrl+Z ([NoteHistory]), once the history has the rest.
const UNDO_KEPT := 60

## Where the history is kept, the user's folder it reads and the checkout beside it: a test's own.
static var root := DEFAULT
static var base := ""
static var checkout := ""
## Why nothing is being kept, "" while it is.
static var fault := ""
## Told once something was kept: `() -> void`.
static var kept := Callable()

static var _on := false
static var _open := false
static var _busy := false
static var _waiting := {}        # absolute path -> whether another program wrote it
static var _since := 0
static var _last := 0
static var _lock := Mutex.new()
static var _hash := Git.HASH     # what the repository names its texts by
static var _tip := {}            # place -> the name git has its newest text under
static var _stamps := {}         # a note's or a brief's path -> its time and size as last kept
static var _turns := {}          # home -> {by, seen}: the agent at work there
static var _next_look := 0
static var _next_try := 0
static var _unpacked := 0
static var _sweep_soon := false
static var _refusals := {}
static var _batch := {}          # what is being kept now, as [member _waiting]
static var _moves := {}          # a moved note's folder's name -> the one it had before


## The repository, absolute.
static func repo() -> String:
	return ProjectSettings.globalize_path(root).path_join(REPO)


## Is there a history to read?
static func is_open() -> bool:
	return _open


## The history kept from now on, for as long as ghost runs: nothing in a session that may not write the author's things.
static func begin() -> void:
	if _on or OS.has_feature("android") or not (Files.authors_writable() or root != DEFAULT):
		return
	_on = true
	if base.is_empty():
		base = OS.get_user_data_dir()
		checkout = Boot.checkout().trim_suffix("/") if OS.has_feature("editor") else ""
	Files.landed = _landed
	var tree := Engine.get_main_loop() as SceneTree
	tree.process_frame.connect(_tick)
	if tree.root != null and not tree.root.focus_entered.is_connected(look_again):
		tree.root.focus_entered.connect(look_again)


## Nothing kept from now on (a test's end).
static func end() -> void:
	if not _on:
		return
	await settle()
	var tree := Engine.get_main_loop() as SceneTree
	if tree.process_frame.is_connected(_tick):
		tree.process_frame.disconnect(_tick)
	Files.landed = Callable()
	_on = false
	_open = false
	for d: Dictionary in [_waiting, _batch, _tip, _stamps, _turns, _refusals, _moves]:
		d.clear()


## The notes looked at on the next frame, for what another program changed.
static func look_again() -> void:
	_next_look = 0
	HistoryArrivals.look_soon()


## A file put in place, on whatever thread wrote it.
static func _landed(full: String) -> void:
	_note(full, false)


static func _note(full: String, outside: bool) -> void:
	_lock.lock()
	var now := Time.get_ticks_msec()
	if _waiting.is_empty():
		_since = now
	_last = now
	_waiting[full] = outside and bool(_waiting.get(full, true))
	_lock.unlock()


static func _tick() -> void:
	var now := Time.get_ticks_msec()
	_see_turns(now)
	if _busy or now < _next_try:
		return
	if not _open:
		_start()
		return
	if now >= _next_look:
		_next_look = now + LOOK_MS
		_look()
		return
	HistoryBackup.tick(now, _waiting.is_empty())
	HistoryArrivals.tick(now, _waiting.is_empty())
	_lock.lock()
	var due := not _waiting.is_empty() and (now - _last >= SETTLE_MS or now - _since >= MOST_WAIT_MS)
	_lock.unlock()
	if due:
		_keep_waiting()


## Which agents are at work, and where: the saves there meanwhile are theirs.
static func _see_turns(now: int) -> void:
	for c: TalkedOver in TalkedOver.going_on():
		if c.busy() and not c.turns.is_empty():
			var said: Dictionary = c.turns.back()
			_turn_at(c.dir.path_join("chat.json"), "turn %s-%d" % [c.role, int(said.get("at", 0))], now)
	for dir: String in ShowProducer._live:
		if (ShowProducer._live[dir] as ShowProducer).running:
			_turn_at(dir.path_join("plan.json"), "generate", now)


static func _turn_at(file: String, by: String, now: int) -> void:
	var full := ProjectSettings.globalize_path(file)
	var dirs := HistorySources.roots(base, checkout)
	for dir: String in dirs:
		if full.begins_with(dir + "/"):
			_turns[HistorySources.home_of(String(dirs[dir]).path_join(full.trim_prefix(dir + "/")))] = {"by": by, "seen": now}


## The history opened: made with what ghost kept before where there is none yet, then looked over for what changed while ghost was
## closed. Git still on its way is waited for.
static func _start() -> void:
	if not Git.ready():
		Provision.ensure("git")
		fault = Provision.hint("git")
		_next_try = Time.get_ticks_msec() + 2000
		return
	_busy = true
	var kept_old := await Git.rehash(repo())
	if not kept_old.is_empty():
		push_warning("ghost history: it goes on with the hash it has - " + kept_old)
	# (one put aside and not put back is no reason to begin another)
	var why := kept_old if DirAccess.dir_exists_absolute(Git.before_of(repo())) else ""
	if FileAccess.file_exists(repo().path_join("HEAD")):
		why = ""
	elif why.is_empty():
		why = await HistoryImport.run(repo(), _world())
	if why.is_empty():
		_unlock()
		_hash = await Git.hash_of(repo())
		_moves = _read_json(MOVED)
		why = await _read_tip()
	_open = why.is_empty()
	if _open:
		NoteHistory.most = UNDO_KEPT
		var left := PackedStringArray(_read_json(LEFT).get("files", []))
		why = await _keep(left, "hand")
		if why.is_empty() and not left.is_empty():
			Files.remove(_beside(LEFT))
		if why.is_empty():
			why = await _keep(await _changed(true))
		_next_look = Time.get_ticks_msec() + LOOK_MS
	else:
		_next_try = Time.get_ticks_msec() + AGAIN_MS
	_busy = false
	_said(why)


static func _beside(file: String) -> String:
	return repo().get_base_dir().path_join(file)


static func _read_json(file: String) -> Dictionary:
	var at := _beside(file)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	return data if data is Dictionary else {}


## What a ghost ended in the middle of its work left behind, taken away: git's locks, which nothing would be kept past, and the
## files handed to git, a first import's a hundred megabytes.
static func _unlock() -> void:
	var left := PackedStringArray()
	for lock: String in ["refs/heads/main.lock", "packed-refs.lock", "HEAD.lock", "config.lock"]:
		left.append(repo().path_join(lock))
	for file in DirAccess.get_files_at(repo().get_base_dir()):
		if file.get_extension() == "in":
			left.append(_beside(file))
	for at in left:
		if FileAccess.file_exists(at) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(at) > LOCK_STALE_S:
			Files.remove(at)


## Ghost is closing: what was written and is not yet kept is noted, to be kept as a hand's when it opens again.
static func leave() -> void:
	if not _on or not (_open or _busy):
		return
	_lock.lock()
	var left := _batch.duplicate()
	left.merge(_waiting)
	_lock.unlock()
	var ours := left.keys().filter(func(f: String) -> bool: return not bool(left[f]))
	if not ours.is_empty():
		Files.write_json(_beside(LEFT), {"files": ours})


## The note at [param from] is at [param to] now, and what is made for it under its new name: one history goes on over both.
static func moved(from: String, to: String) -> void:
	if not _on:
		return
	var names := HistorySources.names_of(PackedStringArray([from.simplify_path(), to.simplify_path()]))
	if names.size() == 2:
		follow(String(names[from.simplify_path()]), String(names[to.simplify_path()]))
		_note(to.simplify_path(), false)
		# (its folder's own files are found under the new name)
		_sweep_soon = true


## The name the folder named [param key] has now, its own where it was never moved.
static func name_now(key: String) -> String:
	var seen := [key]
	while true:
		var next: Variant = _moves.find_key(seen.back())
		if next == null or seen.has(next):
			return seen.back()
		seen.append(next)
	return key


## What the history keeps [param bytes] under.
static func name_of(bytes: PackedByteArray) -> String:
	return Git.name_of(bytes, _hash)


## The folder named [param now] goes on from the one named [param was].
static func follow(was: String, now: String) -> void:
	if was == now:
		return
	# (moved back, the way there is forgotten: a name follows no other round to itself)
	if _moves.get(was, "") == now:
		_moves.erase(was)
	_moves[now] = was
	Files.write_json(_beside(MOVED), _moves)


## What the workers are handed, read once here on the app's thread: the folders there are and the notes.
static func _world() -> Dictionary:
	var notes := HistorySources.names_of(NoteStore.paths())
	return {"dirs": HistorySources.roots(base, checkout), "notes": notes, "base": base, "moves": _moves.duplicate(),
		"days": HistoryListed.days_of(notes)}


static func _read_tip() -> String:
	_tip.clear()
	var r: Dictionary = await Git.run(repo(), PackedStringArray(["ls-tree", "-r", "-z", "main"]))
	if int(r["code"]) != 0:
		# (a history with nothing in it yet has no branch to read)
		var any: Dictionary = await Git.run(repo(), PackedStringArray(["rev-parse", "--verify", "--quiet", "main"]))
		return "" if int(any["code"]) == 1 and String(any["err"]).is_empty() else Git.why(r)
	_tip = tree_of(r["out"])
	return ""


## What `ls-tree -r -z` said, [param bytes]: place -> the name its text is under.
static func tree_of(bytes: PackedByteArray) -> Dictionary:
	var out := {}
	var at := 0
	while at < bytes.size():
		var to := bytes.find(0, at)
		var line := bytes.slice(at, to if to >= 0 else bytes.size()).get_string_from_utf8()
		at = to + 1 if to >= 0 else bytes.size()
		var tab := line.find("\t")
		if tab > 0:
			out[line.substr(tab + 1)] = line.left(tab).get_slice(" ", 2)
	return out


## A note's or a brief's time and size: what tells a change by another program, its words unread.
static func _stamp(path: String) -> String:
	return "%d %d" % [FileAccess.get_modified_time(path), Files.size_of(path)]


## The notes and their briefs looked at: what changed since it was last kept, and was not written here, waits to be kept.
static func _look() -> void:
	_busy = true
	var all := _sweep_soon
	_sweep_soon = false
	var files: PackedStringArray = await _changed(all)
	_busy = false
	for f in files:
		_note(f, true)


## The sources on the disk whose stamp is not the one last kept: every one ([param all]), or the notes and their briefs.
static func _changed(all: bool) -> PackedStringArray:
	var world := _world()
	var known := _stamps.duplicate()
	var got: Variant = await Workers.away(func() -> Array:
		var found := HistorySources.found(world["dirs"], world["notes"]) if all else HistorySources.of_notes(world["notes"])
		var out := PackedStringArray()
		for f: String in found:
			if String(known.get(f, "")) != _stamp(f):
				out.append(f)
		return [out], "the history's look at the disk", [PackedStringArray()])
	return (got as Array)[0]


static func _keep_waiting() -> void:
	_lock.lock()
	var batch := _waiting
	_batch = batch
	_waiting = {}
	_lock.unlock()
	_busy = true
	var ours := PackedStringArray()
	var outside := PackedStringArray()
	for f: String in batch:
		if bool(batch[f]):
			outside.append(f)
		else:
			ours.append(f)
	var why := await _keep(ours, "hand")
	if why.is_empty():
		why = await _keep(outside)
	if not why.is_empty():
		for f: String in batch:
			_note(f, bool(batch[f]))
		_next_try = Time.get_ticks_msec() + AGAIN_MS
	elif _unpacked >= PACK_EVERY:
		_unpacked = 0
		await _pack()
	_lock.lock()
	_batch = {}
	_lock.unlock()
	_busy = false
	_said(why)


static func _said(why: String) -> void:
	if why == fault:
		return
	fault = why
	if not why.is_empty():
		push_warning("ghost history: nothing is being kept - " + why)


## [param files] kept as they stand, where they are sources and say something new: by [param by], or the agent at work on each.
## "" done, else why not.
static func _keep(files: PackedStringArray, by := "outside") -> String:
	if files.is_empty():
		return ""
	var world := _world()
	var tip := _tip.duplicate()
	var now := Time.get_unix_time_from_system()
	var read: Variant = await Workers.away(func() -> Dictionary: return _read(files, world, tip, now, by == "outside"),
		"the history's read", {})
	var states: Array = (read as Dictionary).get("states", [])
	for place: String in (read as Dictionary).get("refused", {}):
		if not _refusals.has(place):
			_refusals[place] = true
			push_warning("ghost history: %s is not kept - %s" % [place, String(read["refused"][place])])
	if states.is_empty():
		_stamps.merge((read as Dictionary).get("stamps", {}), true)
		return ""
	var was := PackedStringArray()
	for s: Dictionary in states:
		if tip.has(s["place"]):
			was.append(String(tip[s["place"]]))
	var before: Dictionary = await texts(was)
	var turns := _turns.duplicate(true)
	var ticks := Time.get_ticks_msec()
	var grown := not tip.is_empty()
	var stream := repo().get_base_dir().path_join("keep-%d.in" % OS.get_process_id())
	var n: Variant = await Workers.away(func() -> int:
		var commits := _commits(states, before, tip, turns, ticks, by)
		return commits.size() if HistoryStream.write(stream, commits, grown).is_empty() else -1, "the history's commits", -1)
	if int(n) < 0:
		return "what changed could not be written out"
	var r: Dictionary = await Git.run(repo(), PackedStringArray(["fast-import", "--quiet"]), stream)
	Files.remove(stream)
	if int(r["code"]) != 0:
		# (another window of ghost may have kept something since: what stands is read again before the next try)
		await _read_tip()
		return Git.why(r)
	for s: Dictionary in states:
		_tip[s["place"]] = s["name"]
	_stamps.merge((read as Dictionary).get("stamps", {}), true)
	_unpacked += int(n)
	HistoryBackup.noted()
	if kept.is_valid():
		kept.call()
	return ""


## On a worker: each of [param files] read, where it is a source that says something the history's newest does not.
static func _read(files: PackedStringArray, world: Dictionary, tip: Dictionary, now: float, outside: bool) -> Dictionary:
	var states: Array = []
	var stamps := {}
	var refused := {}
	var notes: Dictionary = world["notes"]
	for f in files:
		var place := HistorySources.place_of(f, world["dirs"], notes)
		if place.is_empty() or not FileAccess.file_exists(f):
			continue
		var stamp := _stamp(f)
		var bytes := HistorySources.kept_as(FileAccess.get_file_as_bytes(f))
		var why := HistorySources.refused(bytes)
		if not why.is_empty():
			refused[place] = why
			continue
		stamps[f] = stamp
		var at := minf(now, float(FileAccess.get_modified_time(f))) if outside else now
		_add(states, tip, place, bytes, at)
		if notes.has(f):
			_add(states, tip, "notes/%s/%s" % [notes[f], HistorySources.ABOUT], about_of(f, String(world["base"])), at)
	if not (world["moves"] as Dictionary).is_empty():
		_add(states, tip, MOVED, (JSON.stringify(world["moves"], "\t") + "\n").to_utf8_buffer(), now)
	if not stamps.is_empty():
		_add(states, tip, HistoryListed.place(),
			HistoryListed.of_world(world["days"], String(world["base"]).path_join(Episode.ROOT.get_file())), now)
	return {"states": states, "stamps": stamps, "refused": refused}


static func _add(states: Array, tip: Dictionary, place: String, bytes: PackedByteArray, at: float) -> void:
	var name := Git.name_of(bytes, _hash)
	if String(tip.get(place, "")) != name:
		states.append({"place": place, "bytes": bytes, "name": name, "at": at})


## What says where the note at [param path] stood, for a machine that has only its history: its path, from home where it is under
## it, and whether it was in ghost's own folder.
static func about_of(path: String, user: String) -> PackedByteArray:
	var home := OS.get_environment("USERPROFILE" if OS.get_name() == "Windows" else "HOME").replace("\\", "/")
	var at := "~" + path.trim_prefix(home) if not home.is_empty() and path.begins_with(home + "/") else path
	return (JSON.stringify({"at": at, "own": path.begins_with(user + "/")}, "\t") + "\n").to_utf8_buffer()


## On a worker: [param states] as commits, one for each note, episode or thing they are of.
static func _commits(states: Array, before: Dictionary, tip: Dictionary, turns: Dictionary, ticks: int, by: String) -> Array:
	var homes := {}
	for s: Dictionary in states:
		var home := HistorySources.home_of(s["place"])
		if not homes.has(home):
			homes[home] = []
		(homes[home] as Array).append(s)
	var out: Array = []
	for home: String in homes:
		var who := by
		var t: Dictionary = turns.get(home, {})
		if by == "hand" and not t.is_empty() and ticks - int(t["seen"]) <= TURN_TAIL_MS:
			who = String(t["by"])
		out.append(commit_of(homes[home], before, tip, who))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	return out


## One commit of [param files] (states of one home), said from what each was ([param before], name -> text; [param tip], place ->
## name).
static func commit_of(files: Array, before: Dictionary, tip: Dictionary, by: String) -> Dictionary:
	var said := PackedStringArray()
	var words := false
	var settings := false
	var at := 0.0
	for f: Dictionary in files:
		at = maxf(at, float(f["at"]))
		var place := String(f["place"])
		if place.get_file() == HistorySources.ABOUT:
			continue
		var now := (f["bytes"] as PackedByteArray).get_string_from_utf8()
		var was := String(before.get(String(tip.get(place, "")), ""))
		var one := HistoryRoll.said_of(place, was, now, tip.has(place))
		words = words or bool(one["words"])
		settings = settings or bool(one["settings"])
		if not String(one["said"]).is_empty():
			said.append(String(one["said"]))
	var line := "; ".join(said.slice(0, 3)) + (" and %d more" % (said.size() - 3) if said.size() > 3 else "")
	return {"at": at, "by": by, "said": line if not line.is_empty() else "what is kept about it",
		"kept": "both" if words and settings else ("words" if words else ("settings" if settings else "made")), "files": files}


## The saves packed together, on ghost's own time: nothing is dropped ([method Git.make]).
static func _pack() -> void:
	await Git.run(repo(), PackedStringArray(["gc", "--quiet", "--no-prune"]))


## Everything written so far kept, and git done.
static func settle() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while _on:
		_lock.lock()
		var left := not _waiting.is_empty()
		_lock.unlock()
		if not _busy and (not left or not fault.is_empty()):
			return
		if left and _open and not _busy:
			_keep_waiting()
		await tree.process_frame


## [param work] (a coroutine, `() -> Variant`) done while nothing is being kept, and what it changed in the history read again:
## its answer.
static func alone(work: Callable) -> Variant:
	await settle()
	var tree := Engine.get_main_loop() as SceneTree
	while _busy:
		await tree.process_frame
	_busy = true
	var got: Variant = await work.call()
	await read_again()
	_busy = false
	if kept.is_valid():
		kept.call()
	return got


## What the branch holds read again, after something else wrote to it.
static func read_again() -> void:
	await _read_tip()
	_moves = _read_json(MOVED)


## Every source on the disk looked at, and what is new kept. "" done, else why not.
static func sweep() -> String:
	await settle()
	if not _open:
		return "there is no history yet"
	_busy = true
	var why := await _keep(await _changed(true))
	_busy = false
	_said(why)
	return why


## Where the folder [param dir] of the user's is kept in the history, "" for none.
static func place_in(dir: String) -> String:
	var full := ProjectSettings.globalize_path(dir).simplify_path()
	var dirs := HistorySources.roots(base if not base.is_empty() else OS.get_user_data_dir(), checkout)
	for d: String in dirs:
		if full.begins_with(d + "/"):
			return String(dirs[d]).path_join(full.trim_prefix(d + "/"))
	return ""


## The name the history's newest text of [param place] is under, "" for none.
static func newest(place: String) -> String:
	return String(_tip.get(place, ""))


# --- read back ----------------------------------------------------------------------------------------------------------------

## The note's file kept in folder [param dir] of the history ("notes/<name>"), by its name there; "" for none.
static func file_in(dir: String) -> String:
	for place: String in _tip:
		if place.begins_with(dir + "/"):
			var rest := place.trim_prefix(dir + "/")
			if not rest.contains("/") and rest != HistorySources.ABOUT:
				return rest
	return ""


## Where each of [param places] was kept under the names its note had before: the folder then -> the folder now.
static func _folders_before(places: PackedStringArray) -> Dictionary:
	var out := {}
	for p in places:
		var head := p.get_slice("/", 0)
		if not head in ["notes", "readings"]:
			continue
		var key := p.get_slice("/", 1)
		var k := key
		while _moves.has(k) and not out.has("%s/%s" % [head, _moves[k]]):
			k = String(_moves[k])
			out["%s/%s" % [head, k]] = "%s/%s" % [head, key]
	return out


## The saves of the files kept at [param places] (a folder for all in it), those under a moved note's earlier names with them,
## newest first: `[{id, by, at, said, kept, files: [{place,
## was, now}]}]`, `was` and `now` names git has a text under, "" for none. [param most] at most, 0 for all.
static func saves(places: PackedStringArray, most := 0) -> Array:
	if not _open:
		return []
	var before := _folders_before(places)
	var files := {}
	for dir: String in before:
		files[before[dir]] = file_in(String(before[dir]))
	var args := PackedStringArray(["log", "--format=%x1e%H%x1f%at%x1f%B%x1f", "--raw", "--no-abbrev", "--no-renames",
		"--full-history",
		"--diff-merges=off"])
	if most > 0:
		args.append("-n%d" % most)
	args.append_array(PackedStringArray(["main", "--"]))
	for p in places + PackedStringArray(before.keys()):
		args.append(":(literal)" + p)
	var r: Dictionary = await Git.run(repo(), args)
	if int(r["code"]) != 0:
		return []
	var bytes: PackedByteArray = r["out"]
	return await Workers.away(func() -> Array:
		var got := HistoryRoll.saves_in(bytes.get_string_from_utf8())
		return HistoryRoll.joined(got, places, before, files) if not before.is_empty() else got, "the history's list", [])


## The versions before [param now] of the text kept at [param place] (a note's folder, "notes/<name>": the note itself), newest
## first: `[{text, at, by}]` ([method HistoryRoll.versions]). [param read], on a worker, gives the part of it that counts, and
## [param kept] the saves that can have changed it: the words', or a note's `settings`.
static func versions(place: String, now: String, read := Callable(), kept := "words") -> Array:
	await settle()
	var states: Array = []
	var names := PackedStringArray()
	var note := place.count("/") == 1
	for s: Dictionary in await saves(PackedStringArray([place])):
		for f: Dictionary in s["files"]:
			var at := String(f["place"])
			# (a file first kept is all it holds, whatever the save is called)
			if not String(s["kept"]) in [kept, "both"] and not String(f["was"]).is_empty():
				continue
			if String(f["now"]).is_empty() or note and (at.count("/") != 2 or at.get_file() == HistorySources.ABOUT):
				continue
			states.append({"at": s["at"], "by": s["by"], "name": f["now"]})
			names.append(String(f["now"]))
	var said: Dictionary = await texts(names)
	return await Workers.away(func() -> Array:
		var parts := {}
		for n: String in said:
			parts[n] = String(read.call(said[n])) if read.is_valid() else String(said[n])
		var held := states.filter(func(s: Dictionary) -> bool: return parts.has(s["name"]))
		for s: Dictionary in held:
			s["text"] = parts[s["name"]]
		return HistoryRoll.versions(held, now), "a text's versions", [])


## The text under each name of [param names]: name -> text.
static func texts(names: PackedStringArray) -> Dictionary:
	var ask := PackedStringArray()
	for n in names:
		if not n.is_empty() and not ask.has(n):
			ask.append(n)
	if ask.is_empty():
		return {}
	var list := repo().get_base_dir().path_join("read-%d-%d.in" % [OS.get_process_id(), Time.get_ticks_usec()])
	if not Files.write_text(list, "\n".join(ask) + "\n").is_empty():
		return {}
	var r: Dictionary = await Git.run(repo(), PackedStringArray(["cat-file", "--batch"]), list)
	Files.remove(list)
	var bytes: PackedByteArray = r["out"]
	return await Workers.away(func() -> Dictionary: return HistoryStream.read_batch(bytes), "the history's texts", {})


## What changed from the text under [param was] to the one under [param now] ("" for none), word by word: its hunks
## ([method HistoryRoll.hunks_in]), each with [param around] lines round it.
static func diff(was: String, now: String, around := 2) -> Array:
	if was == now:
		return []
	if was.is_empty() or now.is_empty():
		var one := was if now.is_empty() else now
		var got: Dictionary = await texts(PackedStringArray([one]))
		return HistoryRoll.whole(String(got.get(one, "")), now.is_empty())
	var r: Dictionary = await Git.run(repo(), PackedStringArray(["diff", "--no-color", "--no-ext-diff", "--word-diff=porcelain",
		"-U%d" % around, was, now]))
	var bytes: PackedByteArray = r["out"]
	return await Workers.away(func() -> Array: return HistoryRoll.hunks_in(bytes.get_string_from_utf8()), "a diff", [])
