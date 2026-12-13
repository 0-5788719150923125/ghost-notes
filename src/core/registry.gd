extends RefCounted
class_name Registry

## Registry - reading any of ghost's registries, which are one shape: a Dictionary of rows, one per key, in
## the order they are offered, each row a Dictionary of fields. Every row has a `label` (what a person reads)
## and a `blurb` (a sentence or two: a tooltip, a line of the docs); the rest is its own kind's (a filter's
## `uniform`, a format's `frames`, a component's `needs`).
##
## One row a thing, never parallel tables keyed alike: adding a thing is one row, and a key cannot be in one
## table and missing from the next. docs.py reads the same rows (`const`, or a data file's as `path.json#key`, read
## through [Data]), so a field added to a row is in the docs without a regex of its own.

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


## Every row of [param registry] as an agent is told it, "key: what it is", one a line; [param named]: its label before its blurb.
static func told(registry: Dictionary, named := false) -> String:
	var out := PackedStringArray()
	for k: String in registry:
		out.append("%s: %s%s" % [k, label(registry, k) + " - " if named else "", blurb(registry, k)])
	return "\n".join(out)


## The key of [param registry] that [param said] names, in any case; [param otherwise] for nothing said, or a name it has not.
static func key_in(registry: Dictionary, said: Variant, otherwise := "") -> String:
	var k := String(said).strip_edges().to_lower() if said is String else ""
	return k if registry.has(k) else otherwise


## The keys of [param registry] that [param said] - one or a list - names, in its order, each once.
static func keys_in(registry: Dictionary, said: Variant) -> Array:
	var out: Array = []
	var list: Array = said if said is Array else [said]
	for v: Variant in list:
		var k := key_in(registry, v)
		if not k.is_empty() and not out.has(k):
			out.append(k)
	return out
