extends RefCounted
class_name Library

## Library - what a person keeps to use on every note (next/library.md): one root, `user://library/`, a shelf (a folder) per
## kind - `things/` (props, [ThingLibrary]), `pictures/` (a prop's picture by the hash of what it is, [PropStudio]), `voices/`
## ([VoiceLibrary]), `deliveries/`, `environment/`, `sounds/`, `ornaments/`, and the kinds a note names by version: `uploads/`
## and `styles/`. Moved aside under test ([member root]), so a test never writes the author's library; what is removed goes to
## the system trash, as a note does ([method trash]).
##
## A KIND is one of these, made once where its library is (`Library.new(shelf, read)`): an entry a file, `<slug>.json` - or a
## folder, `<slug>/`, where it keeps more than one file ([member inside]) - listed and held ([method entries]), found by its
## name or one it was known by ([method find]), written ([method write]), renamed ([method rename]) and taken to the trash
## ([method remove]) one way for every kind, with what it keeps beside its file ([member beside]: a sound's `.wav`).
## [member version] moves whenever this process writes the shelf.
##
## A KIND NAMED BY VERSION ([method refer], [method referred]): each entry a folder of [KeptVersions], and a note writes the
## entry's name and the hash of its version, `{kept, v}`, never the value - the library holds it, and a version never changes
## once kept, so the reference replays exactly. A value is kept once it has held still a moment ([member hold_ms]): a box
## being typed in keeps none of the words on the way.

const ROOT := "user://library"
## The most names an entry keeps of those it was known by ([member former]), the last, unless its kind says otherwise.
const FORMER_MOST := 8
## How long a value asked to be named by version holds still before it is kept ([method refer]), milliseconds.
const HOLD_MS := 1000

## Where the library lives.
static var root := ROOT
## Where a removed entry goes: the system trash when unset; a test hands its own (`(path) -> String`, "" done, else why not:
## [method Files.remove_tree]).
static var discard: Callable = Callable()
## [constant HOLD_MS], or a test's own (0: kept at once).
static var hold_ms := HOLD_MS
static var _asked := {}           # dir|name -> [hash, first asked at]

## The kind's shelf: its folder under the root.
var key: String
## An entry as its file reads: `(path: String) -> Dictionary` - the folder's path where [member inside] is set - {} where it
## holds none.
var read: Callable
## The file an entry's folder keeps it in, "" where an entry is a file of its own.
var inside := ""
## The endings of the files kept beside an entry's `.json` (a sound's `.wav`): moved and taken away with it.
var beside := PackedStringArray()
## The field an entry keeps the names it was known by under, so whatever chose it by one still finds it; "" for none.
var former := ""
## The most of them it keeps, the last; 0 for every one.
var former_most := FORMER_MOST
## Moves whenever this process writes the shelf: whatever shows it reads it again.
var version := 0

var _held: Array = []
var _held_for := ""
var _indexed: Array = []
var _by_name: Array = [{}, {}]
var _lock := Mutex.new()


func _init(shelf_key: String, read_entry: Callable, beside_ends := PackedStringArray(), folder_file := "") -> void:
	key = shelf_key
	read = read_entry
	beside = beside_ends
	inside = folder_file


## A kind named by version ([method refer]) on shelf [param shelf_key]: an entry a folder of [KeptVersions], its name in its file.
static func versioned(shelf_key: String) -> Library:
	return Library.new(shelf_key, func(at: String) -> Dictionary:
		var e := KeptVersions.entry(at)
		return {"name": String(e.get("name", at.get_file()))} if not e.is_empty() else {}, PackedStringArray(), KeptVersions.FILE)


## This kind with the names an entry was known by kept under [param field] ([member former]), the last [param most] of them
## (0: every one).
func known_by(field: String, most := FORMER_MOST) -> Library:
	former = field
	former_most = most
	return self


## Whether this process may write the library: one moved aside ([member root], a test's own) always; the author's only from a
## session that may write the author's things - the Settings autoload where it runs, and never from a process without it.
static func writable() -> bool:
	return root != ROOT or Files.authors_writable()


## The folder of shelf [param name], absolute.
static func shelf(name: String) -> String:
	return ProjectSettings.globalize_path(root.path_join(name))


## The file or folder at [param path] (absolute) taken off its shelf: to the system trash, or the test's [member discard]. An
## error, OK for done.
static func trash(path: String) -> int:
	if not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path):
		return ERR_FILE_NOT_FOUND
	var why := String(discard.call(path)) if discard.is_valid() else Files.trash(path)
	return OK if why.is_empty() else FAILED


# --- a kind ----------------------------------------------------------------------------------------------------------------

## The kind's folder, absolute.
func dir() -> String:
	return Library.shelf(key)


## Where the entry named [param name] is kept: its file, or its folder.
func path_of(name: String) -> String:
	return dir().path_join(Manuscript.slug(name) + ("" if not inside.is_empty() else ".json"))


## Every entry kept, sorted by name: each as [member read] reads it, with `file` (or `folder`) where it is kept. Held: listed
## once, the same Array until the shelf changes. SHARED: an asker that would change one duplicates it first.
func entries() -> Array:
	if inside.is_empty():
		return Files.entries_held(dir(), read)
	var stamp := "%s|%d" % [dir(), version]
	_lock.lock()
	if _held_for != stamp:
		_held = _folders()
		_held_for = stamp
	var out := _held
	_lock.unlock()
	return out


## Every entry's folder read, sorted by name: a folder kind reads its shelf again only when this process writes it.
func _folders() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir()):
		return out
	for sub in DirAccess.get_directories_at(dir()):
		var e: Dictionary = read.call(dir().path_join(sub))
		if not e.is_empty():
			e["folder"] = dir().path_join(sub)
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("name", "")).naturalnocasecmp_to(String(b.get("name", ""))) < 0)
	return out


## Every entry's name, sorted.
func names() -> Array:
	return entries().map(func(e: Dictionary) -> String: return String(e.get("name", "")))


## The entry kept as [param name] (in any case), or once called it ([member former]) where [param or_former]: a copy, the
## caller's own; {} for none.
func find(name: String, or_former := true) -> Dictionary:
	if name.strip_edges().is_empty():
		return {}
	var all := entries()
	var by := _index(all)
	var s := Manuscript.slug(name)
	var i := int((by[0] as Dictionary).get(s, (by[1] as Dictionary).get(s, -1) if or_former else -1))
	return (all[i] as Dictionary).duplicate(true) if i >= 0 else {}


## Listing [param all] indexed by name: `[{slug: index}, {former slug: index}]`, worked out once a listing.
func _index(all: Array) -> Array:
	_lock.lock()
	if not is_same(all, _indexed):
		var names := {}
		var was := {}
		for i in all.size():
			var e: Dictionary = all[i]
			names[Manuscript.slug(String(e.get("name", "")))] = i
			for w: Variant in (e.get(former, []) as Array if not former.is_empty() and e.get(former) is Array else []):
				was[Manuscript.slug(String(w))] = i
		_indexed = all
		_by_name = [names, was]
	var out := _by_name
	_lock.unlock()
	return out


## Where entry [param e] (one [method entries] or [method find] gave) is kept: its file or its folder.
func where(e: Dictionary) -> String:
	return String(e.get("file", e.get("folder", "")))


## [param data] written as the entry named [param name] - over the one kept under that name (never one once called it), wherever
## its file is. "" done, else why not.
func write(name: String, data: Dictionary) -> String:
	if not Library.writable():
		return "this session cannot write the library"
	var had := where(find(name, false))
	var at := had if not had.is_empty() else path_of(name)
	var err := _json(at.path_join(inside) if not inside.is_empty() else at, data)
	changed()
	return err


## The entry kept as [param name] (never one once called it) taken off the shelf with what is kept beside it, to the trash
## ([method trash]). "" done, else why not.
func remove(name: String) -> String:
	var e := find(name, false)
	if e.is_empty():
		return "%s is not in the library" % name
	if not Library.writable():
		return "this session cannot write the library"
	var at := where(e)
	var err := "" if trash(at) == OK else "could not take %s off the shelf" % name
	for end in beside:
		if FileAccess.file_exists(at.get_basename() + end):
			trash(at.get_basename() + end)
	changed()
	return err


## The entry kept as [param name] called [param to], written as [param data] (the entry as it is to be kept, its name in it):
## its file or folder, and what is kept beside it, moved to the new name; the name it had kept among those it was known by
## ([member former]). "" done, else why not: a name another entry has is not taken.
func rename(name: String, to: String, data: Dictionary) -> String:
	var e := find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	if to.strip_edges().is_empty():
		return "it needs a name"
	var was := String(e.get("name", name))
	var moved := Manuscript.slug(to) != Manuscript.slug(was)
	if moved and not find(to).is_empty() and where(find(to)) != where(e):
		return "another is called %s" % to
	if not Library.writable():
		return "this session cannot write the library"
	var out := data.duplicate(true)
	if not former.is_empty() and moved:
		var aka: Array = (out.get(former, []) as Array).filter(func(a: Variant) -> bool:
			return Manuscript.slug(String(a)) != Manuscript.slug(to))
		if not aka.any(func(a: Variant) -> bool: return Manuscript.slug(String(a)) == Manuscript.slug(was)):
			aka.append(was)
		out[former] = aka.slice(maxi(0, aka.size() - former_most)) if former_most > 0 else aka
	var at := where(e)
	var dest := path_of(to) if moved else at
	if moved and not inside.is_empty():
		var why := Files.move(at, dest)
		if not why.is_empty():
			return why
	var err := _json(dest.path_join(inside) if not inside.is_empty() else dest, out)
	if err.is_empty() and moved and inside.is_empty():
		for end in beside:
			if FileAccess.file_exists(at.get_basename() + end):
				Files.move(at.get_basename() + end, dest.get_basename() + end)
		Files.remove(at)
	changed()
	return err


## [param data] written to [param path] as JSON, every number as it is.
static func _json(path: String, data: Dictionary) -> String:
	return Files.write_text(path, JSON.stringify(data, "\t", true, true))


## The shelf written by this process: [member version] moves, and a folder kind reads it again.
func changed() -> void:
	_lock.lock()
	version += 1
	_lock.unlock()


# --- named by version ------------------------------------------------------------------------------------------------------

## What a note writes for [param value] kept as a version of the entry [param name] of this kind ([param kept] its keeper,
## [KeptVersions]): `{kept, v}` - and the version is kept where it is none yet, once it has held still ([member hold_ms]). {}
## while it has not, where it is no value of the kind or where the library cannot be written: the note then keeps its copy.
func refer(name: String, value: Dictionary, kept: KeptVersions) -> Dictionary:
	var n := name.strip_edges()
	var safe: Dictionary = kept.clean.call(value)
	if n.is_empty() or safe.is_empty():
		return {}
	var at := path_of(n)
	var h := KeptVersions.hash_of(safe)
	if not kept.by_hash(at, h).is_empty():
		return {"kept": n, "v": h}
	if not Library.writable():
		return {}
	var now := Time.get_ticks_msec()
	var asked: Array = _asked.get(at, [])
	if asked.size() != 2 or String(asked[0]) != h:
		asked = [h, now]
		_asked[at] = asked
	if now - int(asked[1]) < hold_ms or kept.add(at, safe, "", "") < 0:
		return {}
	if String(KeptVersions.entry(at).get("name", "")) != n:
		KeptVersions.put(at, {"name": n})
	changed()
	return {"kept": n, "v": h}


## The value reference [param ref] (`{kept, v}`, [method refer]) names: what is kept of that version, {} where the library has
## no such version (with [param why] told which).
func referred(ref: Dictionary, kept: KeptVersions, why: Array = []) -> Dictionary:
	var n := String(ref.get("kept", "")).strip_edges()
	var h := String(ref.get("v", ""))
	var got := kept.by_hash(path_of(n), h) if not n.is_empty() and not h.is_empty() else {}
	if got.is_empty():
		why.append("%s (version %s) is not in this library" % [n if not n.is_empty() else "nothing named", h])
	return got


## Whether [param v] is a reference [method refer] made.
static func is_ref(v: Variant) -> bool:
	return v is Dictionary and (v as Dictionary).get("kept") is String and (v as Dictionary).get("v") is String
