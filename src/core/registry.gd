extends RefCounted
class_name Registry

## Registry - reading any of ghost's registries, which are one shape: a Dictionary of rows, one per key, in
## the order they are offered, each row a Dictionary of fields. Every row has a `label` (what a person reads)
## and a `blurb` (a sentence or two: a tooltip, a line of the docs); the rest is its own kind's (a filter's
## `uniform`, a format's `frames`, a component's `needs`).
##
## One row a thing, never parallel tables keyed alike: adding a thing is one row, and a key cannot be in one
## table and missing from the next. docs.py reads the same rows (`const`, or a data file's as `path.json#key`,
## [method rows_at]), so a field added to a row is in the docs without a regex of its own (next/structure.md).

## The label of [param key] in [param registry] - the key itself when there is none.
static func label(registry: Dictionary, key: String) -> String:
	return String(row(registry, key).get("label", key))


## The blurb of [param key] in [param registry], or "".
static func blurb(registry: Dictionary, key: String) -> String:
	return String(row(registry, key).get("blurb", ""))


## Field [param field] of [param key]'s row, or [param fallback] when the row or the field is missing. A setting's row that
## names a type ([Types]) and leaves out how the type draws it (its `min`, `max`, `step`, `suffix`, ...) reads the type's; its
## `default` is always its own (a row with none is unset).
static func field(registry: Dictionary, key: String, field_name: String, fallback: Variant = null) -> Variant:
	var r := row(registry, key)
	if r.has(field_name):
		return r[field_name]
	if r.has("type") and field_name != "default" and field_name in Types.INHERITED and Types.known(String(r["type"])):
		return Types.of(String(r["type"])).get(field_name, fallback)
	return fallback


## [param key]'s row, or an empty one.
static func row(registry: Dictionary, key: String) -> Dictionary:
	var r: Variant = registry.get(key, {})
	return r if r is Dictionary else {}


## The rows a data file keeps under a key, [param ref] naming both (`res://data/filters.json#filters`), read-only as a constant's
## are: {} and an error where it keeps none. Read off the disk on every call, so its owner holds what it is given.
static func rows_at(ref: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ref.get_slice("#", 0)))
	var rows: Variant = (d as Dictionary).get(ref.get_slice("#", 1)) if d is Dictionary else null
	if not (rows is Dictionary):
		push_error("Registry: %s keeps no rows" % ref)
		return {}
	_freeze(rows)
	return rows


static func _freeze(v: Variant) -> void:
	if v is Dictionary:
		for k: Variant in v:
			_freeze((v as Dictionary)[k])
		(v as Dictionary).make_read_only()
	elif v is Array:
		for x: Variant in v:
			_freeze(x)
		(v as Array).make_read_only()
