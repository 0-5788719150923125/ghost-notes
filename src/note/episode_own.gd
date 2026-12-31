extends RefCounted
class_name EpisodeOwn

## EpisodeOwn - what an episode keeps of its own of its note's settings, in its folder ([constant FILE]): `rows`, the settings
## its format names each episode's ([method Format.episode_own]: the studio's things, which make plays each), as `"part.field" ->
## value`; `things`, its entries of each facet the format names so (`things.placed`: how each thing on the desk is turned, placed
## and sized; `things.moved`: where each of the studio's or a table's is moved), store-shaped (`{thing: {facet: {property:
## value}}}`, [Things]); `locked` and `unlocked`, what a hand locked (kept from episode to episode) and unlocked (made anew) - a
## thing in neither stands as its kind's default says ([method locked]: a prop unlocked in every format; an environment's
## elements, references and sound classes locked); `off`, the things carried from the episode before that a hand took off this one
## before it was set; `added`, the props a hand put on before its table is set, each a library entry `{name, thing, materials}`
## ([CarriedProps.carried]); `from`, the episode it was begun from; and `anew`, its things made anew since.
##
## An episode begun from another starts as that one stands ([method carry]): every setting, every entry, every lock. A carried
## thing that is unlocked is still there to be seen, and locked again before Generate it stays; unlocked, Generate makes another
## for this episode ([method to_replace]), and once one is made ([method made_anew]) it is this episode's own, its entries let go
## with the make it replaces. What makes another is the format's: the studio's and the desk's designer designs another make of
## its role, a table's set dresser sets the table without it (a locked one stands there fixed, [method CarriedProps.carried]).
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
## Test: tests/note/episode_own_unit.gd; an episode's entries at the desk, tests/world/desk_placed_check.gd, and in the
## studio, tests/world/set_moved_check.gd.

## The file in an episode's folder.
const FILE := "own.json"
## What this session last wrote to each episode's file, as it reads back ([method from_outside]).
static var _written := {}
## The settings that say something of what one episode alone has, which a new one is not begun with (how its distributions are
## tuned, row by row, its routines run, its shots, and the looks and camera profiles put on it alone: [DistributionsCard],
## [RoutinesCard], [FacetList]).
const STAYS: Array[String] = ["distributions.rows", "routines.rows", "environment.heard", "environment.air", "look.local",
	"profile.local", "camera.shots"]
## The setting that says the episode has no crowd of its own: false where a hand took it off ([method crowdless]). One begun from
## it has none either, until it is put back.
const CROWD_ROW := "distributions.crowd"
## What `from` says of an episode begun from the note's own settings, no episode before it shown.
const FROM_NOTE := "note"
## The folder beside it where each state of it is kept.
const HISTORY := "own_history"
## A hand's writes closer together than this (ms) are one state kept.
const SETTLE_MS := 1200


## What a session that may not write the author's things keeps instead ([method Files.authors_writable]): folder -> its own, held
## over the file as it was then ([member _over]). THE FILE WINS ONCE ANOTHER PROGRAM WRITES IT ([method _in_memory]): the stage
## plays what the window's cards keep.
static var _unwritten := {}
static var _over := {}            # folder -> the file's stamp ([method _stamp]) as its own was kept in memory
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
	if _in_memory(folder):
		return (_unwritten[folder] as Dictionary).duplicate(true)
	var got: Variant = Files.held(folder.path_join(FILE), _parsed)
	return (got as Dictionary).duplicate(true) if got is Dictionary else {}


## What [param folder]'s episode keeps of its own as [method read] answers it, but SHARED: for a question that only reads it (a
## lock, a row), never changed; the helpers here that take one copy it before they change anything.
static func held(folder: String) -> Dictionary:
	if folder.is_empty():
		return {}
	if _in_memory(folder):
		return _unwritten[folder]
	var got: Variant = Files.held(folder.path_join(FILE), _parsed)
	return got if got is Dictionary else {}


## Whether a hand took the crowd off the episode in [param folder] ([constant CROWD_ROW]): none is written, said or heard.
static func crowdless(folder: String) -> bool:
	var rows: Variant = held(folder).get("rows")
	return rows is Dictionary and (rows as Dictionary).get(CROWD_ROW) == false


## The crowd of the episode in [param folder] taken off it ([param off]) or put back: "" kept, else why not.
static func set_crowdless(folder: String, off: bool) -> String:
	var own := read(folder)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if off:
		rows[CROWD_ROW] = false
	else:
		rows.erase(CROWD_ROW)
	own["rows"] = rows
	return write(folder, own)


# Whether what `folder`'s episode keeps is this session's, in memory: let go of once the file is another than it was kept over.
static func _in_memory(folder: String) -> bool:
	if not _unwritten.has(folder):
		return false
	if _over.get(folder) == _stamp(folder):
		return true
	_unwritten.erase(folder)
	_over.erase(folder)
	return false


# The file of `folder`'s episode as it stands: when it was written and how long it is, "" with none.
static func _stamp(folder: String) -> String:
	var path := folder.path_join(FILE)
	return "%d|%d" % [FileAccess.get_modified_time(path), FileAccess.get_size(path)] if FileAccess.file_exists(path) else ""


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
		_over[folder] = _stamp(folder)
		return ""
	_unwritten.erase(folder)
	var now := Time.get_ticks_msec()
	if put_back or not _last.has(folder) or now - int(_last[folder]) >= SETTLE_MS:
		_keep_what_stood(folder)
	var err := Files.write_json(folder.path_join(FILE), own)
	if not err.is_empty():
		return err
	_written[folder] = JSON.parse_string(JSON.stringify(own))
	var dir := folder.path_join(HISTORY)
	if put_back or not FileAccess.file_exists(dir.path_join(NoteHistory.INDEX)):
		_pending.erase(folder)
		_last.erase(folder)
		return NoteHistory.record_data(dir, own)
	_pending[folder] = own.duplicate(true)
	_last[folder] = now
	return ""


## Whether the episode's own file in [param folder] holds other than this session last wrote there: changed by another program (an
## agent, a hand in an editor), for whoever follows the file ([FileWatch]) to take up, where the session's own writes are not.
static func from_outside(folder: String) -> bool:
	var path := folder.path_join(FILE)
	var now: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return not _written.has(folder) or now != _written[folder]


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
## its own (`Episode.root`), history and all ("" stops). Nothing but a test may call this.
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


## What an episode begun from [param from] (its `from`) was begun from, as a line says it: "episode #130507", "the note", "" for
## none.
static func from_said(from: String) -> String:
	return "" if from.is_empty() else "the note" if from == FROM_NOTE else "episode #" + from


## A new episode's own, begun from [param before] (the episode kept as [param name]'s): its settings and entries as they stand
## - but those that stay with it ([constant STAYS]) - and its locks.
static func carry(before: Dictionary, name: String) -> Dictionary:
	return with_things({"rows": rows_for_another(before),
		"locked": (before.get("locked", []) as Array).duplicate(), "unlocked": (before.get("unlocked", []) as Array).duplicate(),
		"from": name, "anew": []}, things_of(before))


## The settings another episode may take of [param before]: all but those that stay with it ([constant STAYS]).
static func rows_for_another(before: Dictionary) -> Dictionary:
	var rows: Dictionary = (before.get("rows", {}) as Dictionary).duplicate(true)
	for k in STAYS:
		rows.erase(k)
	return rows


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


## Whether a new episode keeps [param thing] as [param own] has it: as a hand locked or unlocked it, else [param by_default] (a
## table's props pass false: nothing is carried that no hand locked).
static func locked(own: Dictionary, thing: String, by_default := true) -> bool:
	if (own.get("locked", []) as Array).has(thing):
		return true
	return by_default and not (own.get("unlocked", []) as Array).has(thing)


## [param own] with [param thing] locked ([param on]) or unlocked by a hand.
static func with_lock(own: Dictionary, thing: String, on: bool) -> Dictionary:
	var out := own.duplicate(true)
	var locks: Array = out.get("locked", [])
	var unlocked: Array = out.get("unlocked", [])
	locks.erase(thing)
	unlocked.erase(thing)
	(locks if on else unlocked).append(thing)
	out["locked"] = locks
	out["unlocked"] = unlocked
	return out


## [param own] with [param thing], carried from the episode before, taken off this one by a hand: unlocked, and listed no more.
static func with_off(own: Dictionary, thing: String) -> Dictionary:
	var out := with_lock(own, thing, false)
	var off: Array = out.get("off", [])
	if not off.has(thing):
		off.append(thing)
	out["off"] = off
	return out


## [param own] with library entry [param entry] (`{name, thing, materials}`) put on its table before the table is set.
static func with_added(own: Dictionary, entry: Dictionary) -> Dictionary:
	var out := own.duplicate(true)
	var added: Array = out.get("added", [])
	added.append({"name": String(entry.get("name", "")), "thing": entry.get("thing", {}),
		"materials": entry.get("materials", {})})
	out["added"] = added
	return out


## [param own] with the entry put on as [param name] ([method with_added]) taken off again.
static func without_added(own: Dictionary, name: String) -> Dictionary:
	var out := own.duplicate(true)
	out["added"] = (out.get("added", []) as Array).filter(func(e: Variant) -> bool:
		return not (e is Dictionary and String((e as Dictionary).get("name", "")) == name))
	return out


## Whether Generate makes another [param thing] for the episode: carried from the one before, unlocked ([param by_default] as
## [method locked] has it), and not made anew since.
static func to_replace(own: Dictionary, thing: String, by_default := true) -> bool:
	return not String(own.get("from", "")).is_empty() and not locked(own, thing, by_default) \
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
