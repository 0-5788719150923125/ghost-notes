extends RefCounted
class_name EpisodeOwn

## EpisodeOwn - what an episode keeps of its own of its note's settings, in its folder ([constant FILE]): `rows`, the settings its
## format names each episode's ([method Format.episode_own]: the studio's things, which make plays each), as `"part.field" ->
## value`; `things`, its entries of each facet the format names so (`things.placed`: how each thing on the desk is turned, placed
## and sized; `things.moved`: where each of the studio's is moved), store-shaped (`{thing: {facet: {property: value}}}`,
## [Things]); `unlocked`, the things a new episode makes anew (a thing is locked unless it is unlocked: kept from episode to
## episode until a hand unlocks it); `from`, the episode it was begun from; and `anew`, its things made anew since.
##
## An episode begun from another starts as that one stands ([method carry]): every setting, every entry, every lock. A carried
## thing that is unlocked is still there to be seen, and locked again before Generate it stays; unlocked, Generate makes another
## for this episode ([method to_replace]), and once one is made ([method made_anew]) it is this episode's own, its entries let go
## with the make it replaces. What makes another is the format's: the studio's and the desk's designer designs another make of
## its role, a table's set dresser sets the table without it (a locked one stands there fixed, [method FixedTable.carried]).
##
## An older episode kept a facet a show reads by name as its rows (the desk's `desk_look.turns`, `places`, `sizes`, the studio's
## `set.places`, [constant Things.MAPS]): read, they are taken into its entries ([method _taken]), each thing the part's `things`
## row leaves off the desk dropped.
##
## THIS IS ITS ONE OWNER: whoever reads or changes an episode's own does it here, by folder (the Format card's rows, a Props
## section's locks). An episode begun and left with nothing made is taken away as another is looked at ([method drop], [method
## sweep]).
##
## Each state written is kept in the episode's folder ([constant HISTORY], [method NoteHistory.record_data]), what Ctrl+Z walks
## ([NoteKept]): a hand's writes closer together than [constant SETTLE_MS] are one state (a slider dragged, a thing pulled across
## the desk), kept once the hand stops ([method settle]) or the next change begins, with what stood before it where the history
## does not hold it; a state put back is kept as it is written. Only where the author's things are written.
##
## Test: tests/note/episode_own_unit.gd; an episode's entries at the desk, tests/legacy/bespoke/desk_placed_check.gd, and in the
## studio, tests/legacy/bespoke/set_moved_check.gd.

## The file in an episode's folder.
const FILE := "own.json"
## The folder beside it where each state of it is kept.
const HISTORY := "own_history"
## A hand's writes closer together than this (ms) are one state kept.
const SETTLE_MS := 1200


## What a session that may not write the author's things keeps instead ([method Files.authors_writable]): folder -> its own.
static var _unwritten := {}
## The state a hand's write left, by folder, kept in the history once the hand stops ([method settle]).
static var _pending := {}
## When a hand last wrote each folder's own (ticks, ms).
static var _last := {}
## Where a test writes all the same: under the folder its seam made its own ([method allow_writes_for_test]).
static var _test_root := ""


## What the episode kept in folder [param folder] keeps of its own, {} where it keeps nothing yet: read once and held until the
## file changes ([method Files.held]), handed back as a copy.
static func read(folder: String) -> Dictionary:
	if folder.is_empty():
		return {}
	if _unwritten.has(folder):
		return (_unwritten[folder] as Dictionary).duplicate(true)
	var got: Variant = Files.held(folder.path_join(FILE), _parsed)
	return (got as Dictionary).duplicate(true) if got is Dictionary else {}


static func _parsed(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _taken(d) if d is Dictionary else null


## [param own] with each map an older episode kept as a part's rows ([constant Things.MAPS] under `parts/`) taken into its
## entries ([method Things.take_maps]) and gone from its rows; a thing the part's `things` row, where it holds one, leaves out
## dropped.
static func _taken(own: Dictionary) -> Dictionary:
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	var store: Things = null
	for block: String in Things.MAPS:
		var part := block.trim_prefix("parts/")
		if part == block or part.contains("/"):
			continue
		var maps := {}
		for k: String in Things.MAPS[block]:
			if rows.has(part + "." + k):
				maps[k] = rows[part + "." + k]
				rows.erase(part + "." + k)
		var on: Variant = rows.get(part + ".things")
		for k: Variant in maps:
			for t: Variant in (maps[k] as Dictionary).keys() if maps[k] is Dictionary and on is Array else []:
				if not (on as Array).has(t):
					(maps[k] as Dictionary).erase(t)
		if not maps.is_empty():
			if store == null:
				store = Things.new()
				store.apply(things_of(own))
			store.take_maps(block, maps)
	return own if store == null else with_things(own, store.capture())


## [param own] kept as the episode's in folder [param folder] (made where it is missing), and its state in the history - at once
## for the first it keeps and for a state [param put_back] ([NoteKept]), else once the hand stops; in memory alone in a session
## that may not write the author's things (a render, a test). "" done, else why not.
static func write(folder: String, own: Dictionary, put_back := false) -> String:
	if folder.is_empty():
		return "there is no episode to keep it in"
	if not _writes(folder):
		_unwritten[folder] = own.duplicate(true)
		return ""
	_unwritten.erase(folder)
	var now := Time.get_ticks_msec()
	if put_back or not _last.has(folder) or now - int(_last[folder]) >= SETTLE_MS:
		_keep_what_stood(folder)
	var err := Files.write_json(folder.path_join(FILE), own)
	if not err.is_empty():
		return err
	var dir := folder.path_join(HISTORY)
	if put_back or not FileAccess.file_exists(dir.path_join(NoteHistory.INDEX)):
		_pending.erase(folder)
		_last.erase(folder)
		return NoteHistory.record_data(dir, own)
	_pending[folder] = own.duplicate(true)
	_last[folder] = now
	return ""


## The state a hand's writes left in the episode in [param folder] kept in its history now, where it is not yet: before a state is
## put back, and as the episode is left. The next write begins a state of its own.
static func settle(folder: String) -> void:
	if _pending.has(folder):
		NoteHistory.record_data(folder.path_join(HISTORY), _pending[folder])
	_pending.erase(folder)
	_last.erase(folder)


## Before a change begins: the state the last one left kept, else what the file holds where the history does not (the first
## state of an episode kept before its history was, or one written by no hand of this session's).
static func _keep_what_stood(folder: String) -> void:
	if _pending.has(folder):
		settle(folder)
		return
	var path := folder.path_join(FILE)
	var stood: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if stood is Dictionary:
		NoteHistory.record_data(folder.path_join(HISTORY), stood)


## Whether the episode in [param folder] may be written by this session: the author's things may be, or a test made it its own
## ([method allow_writes_for_test]).
static func writable(folder: String) -> bool:
	return _writes(folder)


static func _writes(folder: String) -> bool:
	return Files.authors_writable() or (not _test_root.is_empty()
		and (ProjectSettings.globalize_path(folder).simplify_path() + "/").begins_with(_test_root + "/"))


## A test's process may not write the author's things: this one writes under [param root] all the same, a folder the test made
## its own (`TableEpisode.root`), history and all ("" stops). Nothing but a test may call this.
static func allow_writes_for_test(root: String) -> void:
	_test_root = ProjectSettings.globalize_path(root).simplify_path() if not root.is_empty() else ""


## [param thing] locked ([param on]: the next episode keeps it) or unlocked in the episode kept in [param folder]. "" done, else
## why not.
static func set_lock(folder: String, thing: String, on: bool) -> String:
	return write(folder, with_lock(read(folder), thing, on))


## Whether nothing of the episode in [param folder] is made but what it keeps of its own: the folder missing or empty, or
## holding [constant FILE] alone, with its history.
static func unmade(folder: String) -> bool:
	if not DirAccess.dir_exists_absolute(folder):
		return true
	var files := DirAccess.get_files_at(folder)
	var dirs := Array(DirAccess.get_directories_at(folder))
	return (dirs.is_empty() or dirs == [HISTORY]) and (files.is_empty() or Array(files) == [FILE])


## The episode in [param folder] taken away where it was begun and left with nothing made ([method unmade]): its own and its
## folder.
static func drop(folder: String) -> void:
	if folder.is_empty() or not unmade(folder):
		return
	_unwritten.erase(folder)
	_pending.erase(folder)
	_last.erase(folder)
	if not _writes(folder) or not DirAccess.dir_exists_absolute(folder):
		return
	Files.remove_tree(folder.path_join(HISTORY))
	Files.remove(folder.path_join(FILE))
	Files.remove(folder)


## Every episode beside [param folder] (in the same show) begun and left with nothing made, taken away ([method drop]).
static func sweep(folder: String) -> void:
	var root := folder.get_base_dir()
	if folder.is_empty() or not DirAccess.dir_exists_absolute(root):
		return
	for d in DirAccess.get_directories_at(root):
		if root.path_join(d) != folder and FileAccess.file_exists(root.path_join(d).path_join(FILE)):
			drop(root.path_join(d))


## A new episode's own, begun from [param before] (the episode kept as [param name]'s): its settings and entries as they stand
## and its locks.
static func carry(before: Dictionary, name: String) -> Dictionary:
	return with_things({"rows": (before.get("rows", {}) as Dictionary).duplicate(true),
		"unlocked": (before.get("unlocked", []) as Array).duplicate(), "from": name, "anew": []}, things_of(before))


## [param own]'s entries of the facets its format names each episode's: `{thing: {facet: {property: value}}}`, {} for none.
static func things_of(own: Dictionary) -> Dictionary:
	return (own["things"] as Dictionary).duplicate(true) if own.get("things") is Dictionary else {}


## [param own] with [param entries] as its entries ([method things_of]; none: no `things` kept).
static func with_things(own: Dictionary, entries: Dictionary) -> Dictionary:
	var out := own.duplicate(true)
	if entries.is_empty():
		out.erase("things")
	else:
		out["things"] = entries.duplicate(true)
	return out


## Whether a new episode keeps [param thing] as [param own] has it.
static func locked(own: Dictionary, thing: String) -> bool:
	return not (own.get("unlocked", []) as Array).has(thing)


## [param own] with [param thing] locked ([param on]) or unlocked.
static func with_lock(own: Dictionary, thing: String, on: bool) -> Dictionary:
	var out := own.duplicate(true)
	var unlocked: Array = out.get("unlocked", [])
	unlocked.erase(thing)
	if not on:
		unlocked.append(thing)
	out["unlocked"] = unlocked
	return out


## Whether Generate makes another [param thing] for the episode: carried from the one before, unlocked, and not made anew since.
static func to_replace(own: Dictionary, thing: String) -> bool:
	return not String(own.get("from", "")).is_empty() and not locked(own, thing) \
		and not (own.get("anew", []) as Array).has(thing)


## [param own] with [param thing] made anew for the episode: nothing of the one before is to be replaced for it, and its entries
## go with the make it replaces.
static func made_anew(own: Dictionary, thing: String) -> Dictionary:
	var entries := things_of(own)
	entries.erase(thing)
	var out := with_things(own, entries)
	var anew: Array = out.get("anew", [])
	if not anew.has(thing):
		anew.append(thing)
	out["anew"] = anew
	return out
