extends RefCounted
class_name Defaults

## Defaults - what a note's blocks hold where they say nothing, pinned by version (next/small_core.md, "What a note stores",
## point 5). A note names the snapshot it was made with in one line of its `ghost:` block (`defaults: <hash>`, [constant KEY]):
## as the note is read its snapshot's values are laid under what it writes ([method fill]), and as it is written each value
## equal to them is dropped ([method trimmed]), so a note keeps only what differs and plays as it did whatever the code's
## defaults become. [FrontMatter] does both, so every reader sees a block whole.
##
## A snapshot is `data/defaults/<hash>.yaml`, written by `--defaults-snapshot` from the values the code falls back on
## ([NoteDefaults]), only ever added, never edited. Its `blocks` name each field a card always writes and reads back onto the
## same value, by block (`"*"` for every entry of a map, as each voice of a cast); its `facets` hold each facet's properties as
## made. A note is written onto [method current], the one snapshot kept: every development launch adds it once the code's
## defaults change and moves every note onto it ([NoteDefaults]). A snapshot this build lacks is an error that names it, never
## the current defaults: the note is neither read whole nor written ([method missing]).
##
## Test: tests/core/defaults_unit.gd; the snapshot against the code, tests/app/note_defaults_check.gd.

const MiniYaml_ := preload("res://src/core/yaml.gd")

## The line of a note's `ghost:` block naming its snapshot.
const KEY := "defaults"
const FOLDER := "res://data/defaults/"
## The file naming the snapshot a new note takes ([method current]).
const CURRENT_FILE := "res://data/defaults/current.txt"
## Every entry of a map, in a snapshot's block.
const EACH := "*"

static var _held := {}
static var pinned := ""          # a test's own current snapshot


## The snapshot a note is written onto, as the last development launch named it ([constant CURRENT_FILE]).
static func current() -> String:
	return pinned if not pinned.is_empty() else String(Files.held(CURRENT_FILE, _current_in))


static func _current_in(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges()


## The snapshot named [param hash] (`{blocks, facets}`), {} where this build has none. Read once: a snapshot never changes.
static func snapshot(hash: String) -> Dictionary:
	if not _held.has(hash):
		var path := FOLDER.path_join(hash + ".yaml")
		var d := {}
		if not hash.is_empty() and FileAccess.file_exists(path):
			var res := MiniYaml_.parse(FileAccess.get_file_as_string(path))
			if bool(res.ok) and res.data is Dictionary:
				d = res.data
		_held[hash] = d
	return _held[hash]


## Why a note's `ghost:` block [param ghost] cannot be read whole: it names a snapshot this build does not have. "" when it
## names one it has, or none.
static func missing(ghost: Dictionary) -> String:
	var hash := String(ghost.get(KEY, ""))
	if hash.is_empty() or not snapshot(hash).is_empty():
		return ""
	return "the note names defaults %s, which this build does not have (a newer Ghost Notes made it)" % hash


## [param ghost] (a note's `ghost:` block) with its snapshot's values laid under each block it has, in place. A block it does not
## have is never made: a block attaches a card. "" done, else why not ([method missing]).
static func fill(ghost: Dictionary) -> String:
	var why := missing(ghost)
	if not why.is_empty() or not ghost.has(KEY):
		return why
	var blocks: Dictionary = snapshot(String(ghost[KEY])).get("blocks", {})
	for b: Variant in blocks:
		if ghost.get(b) is Dictionary and blocks[b] is Dictionary:
			_fill_into(ghost[b], blocks[b])
	return ""


## [param ghost] filled ([method fill]), a copy; as it is where its snapshot is missing.
static func filled(ghost: Dictionary) -> Dictionary:
	var out := ghost.duplicate(true)
	fill(out)
	return out


## [param ghost] as a note keeps it: each value its snapshot [param hash] holds dropped, a copy. Its own [constant KEY] line is
## [param hash], written first.
static func trimmed(ghost: Dictionary, hash: String) -> Dictionary:
	var out := {KEY: hash}
	var blocks: Dictionary = snapshot(hash).get("blocks", {})
	for b: Variant in ghost:
		if b == KEY:
			continue
		var v: Variant = ghost[b]
		if v is Dictionary and blocks.get(b) is Dictionary:
			v = (v as Dictionary).duplicate(true)
			_trim(v, blocks[b])
		out[b] = v
	return out


## What facet [param facet]'s property [param property] is as made in snapshot [param hash]: null where it holds none.
static func made(hash: String, facet: String, property: String) -> Variant:
	return ((snapshot(hash).get("facets", {}) as Dictionary).get(facet, {}) as Dictionary).get(property)


## The name of snapshot [param data]: the first 16 hex of the SHA-256 of its text ([method text_of]).
static func hash_of(data: Dictionary) -> String:
	return text_of(data).sha256_text().substr(0, 16)


## [param data] as a snapshot's file holds it: every map's keys in order, so one set of values is one text.
static func text_of(data: Dictionary) -> String:
	return MiniYaml_.emit(_sorted(data))


static func _sorted(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		var out := {}
		for k: Variant in keys:
			out[k] = _sorted(v[k])
		return out
	if v is Array:
		return (v as Array).map(func(e: Variant) -> Variant: return _sorted(e))
	return v


static func _fill_into(block: Dictionary, section: Dictionary) -> void:
	for k: Variant in section:
		var d: Variant = section[k]
		if k == EACH:
			for e: Variant in block:
				if block[e] is Dictionary and d is Dictionary:
					_fill_into(block[e], d)
		elif not block.has(k):
			block[k] = _plain(d)
		elif block[k] is Dictionary and d is Dictionary and not (d as Dictionary).is_empty():
			_fill_into(block[k], d)


## Default [param d] as a block holds it: a copy, a map of entries (`"*"`) with none.
static func _plain(d: Variant) -> Variant:
	if d is Dictionary:
		var out := {}
		for k: Variant in d:
			if k != EACH:
				out[k] = _plain(d[k])
		return out
	return (d as Array).duplicate(true) if d is Array else d


static func _trim(block: Dictionary, section: Dictionary) -> void:
	for k: Variant in section:
		var d: Variant = section[k]
		if k == EACH:
			for e: Variant in block:
				if block[e] is Dictionary and d is Dictionary:
					_trim(block[e], d)
		elif block.has(k) and same(block[k], d):
			block.erase(k)
		elif block.get(k) is Dictionary and d is Dictionary and not (d as Dictionary).is_empty():
			_trim(block[k], d)
			if (block[k] as Dictionary).is_empty():
				block.erase(k)


## Whether [param a] and [param b] are one value as a note keeps it: numbers by value (a whole number written as a fraction is
## the same), maps and lists entry by entry.
static func same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b)
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in a:
			if not (b as Dictionary).has(k) or not same(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not same(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b
