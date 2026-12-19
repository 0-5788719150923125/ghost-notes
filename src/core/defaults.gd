extends RefCounted
class_name Defaults

## Defaults - what a note's blocks hold where they say nothing: one file, `data/defaults.yaml`. As a note is read its values are
## laid under what it writes ([method fill]), and as it is written each value equal to them is dropped ([method trimmed]), so a
## note keeps only what differs and follows the defaults as they change. [FrontMatter] does both, so every reader sees a block
## whole.
##
## Its `blocks` name each field a card always writes and reads back onto the same value, by block (`"*"` for every entry of a
## map, as each voice of a cast); its `facets` hold each facet's properties as made. The values are the code's: a development
## launch writes the file again where they differ ([NoteDefaults]), so a default is changed where its card or facet declares it.
##
## Test: tests/core/defaults_unit.gd; the file against the code, tests/app/note_defaults_check.gd.

const MiniYaml_ := preload("res://src/core/yaml.gd")

const PATH := "res://data/defaults.yaml"
## Every entry of a map, in a block.
const EACH := "*"

static var pinned := {}          # a test's own defaults


## The defaults, `{blocks, facets}`: {} where the file is missing or cannot be read.
static func held() -> Dictionary:
	return pinned if not pinned.is_empty() else (Files.held(PATH, _read) as Dictionary)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var res := MiniYaml_.parse(FileAccess.get_file_as_string(path))
	return res.data if bool(res.ok) and res.data is Dictionary else {}


## [param ghost] (a note's `ghost:` block) with the defaults laid under each block it has, in place. A block it does not have is
## never made: a block attaches a card.
static func fill(ghost: Dictionary) -> void:
	var blocks: Dictionary = held().get("blocks", {})
	for b: Variant in blocks:
		if ghost.get(b) is Dictionary and blocks[b] is Dictionary:
			_fill_into(ghost[b], blocks[b])


## [param ghost] filled ([method fill]), a copy.
static func filled(ghost: Dictionary) -> Dictionary:
	var out := ghost.duplicate(true)
	fill(out)
	return out


## [param ghost] as a note keeps it: each value the defaults hold dropped, a copy.
static func trimmed(ghost: Dictionary) -> Dictionary:
	var out := {}
	var blocks: Dictionary = held().get("blocks", {})
	for b: Variant in ghost:
		var v: Variant = ghost[b]
		if v is Dictionary and blocks.get(b) is Dictionary:
			v = (v as Dictionary).duplicate(true)
			_trim(v, blocks[b])
		out[b] = v
	return out


## [param data] as the file holds it: every map's keys in order, so one set of values is one text.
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
