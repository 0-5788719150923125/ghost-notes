extends RefCounted
class_name EpisodeOwn

## EpisodeOwn - what an episode keeps of its own of its note's settings, in its folder ([constant FILE]): `rows`, the settings its
## format names each episode's ([method Format.episode_own]: the studio's things, which make plays each and where it stands), as
## `"part.field" -> value`; `things`, its entries of each facet the format names so (`things.placed`: how each thing on the desk
## is turned, placed and sized), store-shaped (`{thing: {facet: {property: value}}}`, [Things]); `unlocked`, the things a new
## episode makes anew (a thing is locked unless it is unlocked: kept from episode to episode until a hand unlocks it); `from`, the
## episode it was begun from; and `anew`, its things made anew since.
##
## An episode begun from another starts as that one stands ([method carry]): every setting, every entry, every lock. A carried
## thing that is unlocked is still there to be seen, and locked again before Generate it stays; unlocked, Generate makes another
## for this episode ([method to_replace]), and once one is made ([method made_anew]) it is this episode's own, its entries let go
## with the make it replaces. What makes another is the format's: the studio's and the desk's designer designs another make of
## its role, a table's set dresser sets the table without it (a locked one stands there fixed, [method FixedTable.carried]).
##
## An older episode kept a facet a show reads by name as its rows (the desk's `desk_look.turns`, `places`, `sizes`, [constant
## Things.MAPS]): read, they are taken into its entries ([method _taken]), each thing the part's `things` row leaves off the desk
## dropped.
##
## THIS IS ITS ONE OWNER: whoever reads or changes an episode's own does it here, by folder (the Format card's rows, a Props
## section's locks). An episode begun and left with nothing made is taken away as another is looked at ([method drop], [method
## sweep]).
##
## Test: tests/note/episode_own_unit.gd; an episode's entries at the desk, tests/row/desk_placed_check.gd.

## The file in an episode's folder.
const FILE := "own.json"


## What a session that may not write the author's things keeps instead ([method Files.authors_writable]): folder -> its own.
static var _unwritten := {}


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


## [param own] kept as the episode's in folder [param folder] (made where it is missing); in memory alone in a session that may
## not write the author's things (a render, a test). "" done, else why not.
static func write(folder: String, own: Dictionary) -> String:
	if folder.is_empty():
		return "there is no episode to keep it in"
	if not Files.authors_writable():
		_unwritten[folder] = own.duplicate(true)
		return ""
	return Files.write_json(folder.path_join(FILE), own)


## [param thing] locked ([param on]: the next episode keeps it) or unlocked in the episode kept in [param folder]. "" done, else
## why not.
static func set_lock(folder: String, thing: String, on: bool) -> String:
	return write(folder, with_lock(read(folder), thing, on))


## Whether nothing of the episode in [param folder] is made but what it keeps of its own: the folder missing or empty, or
## holding [constant FILE] alone.
static func unmade(folder: String) -> bool:
	if not DirAccess.dir_exists_absolute(folder):
		return true
	var files := DirAccess.get_files_at(folder)
	return DirAccess.get_directories_at(folder).is_empty() and (files.is_empty() or Array(files) == [FILE])


## The episode in [param folder] taken away where it was begun and left with nothing made ([method unmade]): its own and its
## folder.
static func drop(folder: String) -> void:
	if folder.is_empty() or not unmade(folder):
		return
	_unwritten.erase(folder)
	if not Files.authors_writable() or not DirAccess.dir_exists_absolute(folder):
		return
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
