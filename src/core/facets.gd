extends RefCounted
class_name Facets

## Facets - what a thing carries beside what it is (next/small_core.md, "Property and facet"): a light, a sound of its own. Each
## is a file in `data/facets/` (`<key>.json`: `{label, blurb, properties}`), each property a typed row ([Types]) with its own
## label, blurb and bounds, and `when` where only a thing that says it has it carries it (a flame's flicker). A PROPERTY'S DEFAULT
## IS THE THING AS IT IS MADE: a value equal to it is no value ([method as_made]), unless the property names `unset`: then it is
## made at its `unset` and its `default` is only where a form starts it (a filter off at 0, its dial landing on its default once
## moved). What a thing has set is kept by [Things]; this says what it may be, and how a form shows it ([method fields]: each
## field `facet.property`). A facet's `spread` names the maps a block of it once kept nested ([method migrated]).
##
## Read once, on first use, on the app's thread.
##
## Test: tests/note/things_unit.gd.

const DIR := "res://data/facets"

static var _all := {}
static var _loaded := false


## Every facet, by key: `{label, blurb, properties}`.
static func all() -> Dictionary:
	if not _loaded:
		_loaded = true
		for f: String in DirAccess.get_files_at(DIR):
			if not f.ends_with(".json"):
				continue
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(f)))
			if j is Dictionary and (j as Dictionary).get("properties") is Dictionary:
				_all[f.get_basename()] = j
			else:
				push_error("Facets: %s is no facet (a `properties` map)" % f)
	return _all


## The properties of facet [param facet], by key: {} for a facet there is none of.
static func properties(facet: String) -> Dictionary:
	return (all().get(facet, {}) as Dictionary).get("properties", {})


## The fields a form shows of facet [param facet] on a thing that has [param has] (`{burns: true}`): each property whose `when`
## the thing has, keyed `facet.property`.
static func fields(facet: String, has := {}) -> Dictionary:
	var out := {}
	var props := properties(facet)
	for k: String in props:
		var row: Dictionary = (props[k] as Dictionary).duplicate()
		var when := String(row.get("when", ""))
		if when.is_empty() or bool(has.get(when, false)):
			row.erase("when")
			out["%s.%s" % [facet, k]] = row
	return out


## Why [param value] cannot be property [param property] of facet [param facet], "" where it can (null always can: it unsets).
static func wrong(facet: String, property: String, value: Variant) -> String:
	if not all().has(facet):
		return "%s is no facet" % facet
	var row: Dictionary = properties(facet).get(property, {})
	if row.is_empty():
		return "%s has no %s" % [facet, property]
	if value != null and String(Types.resolve(row).get("control", "")) == "number" and not (value is float or value is int):
		return "%s is a number" % property
	return ""


## [param value] as property [param property] of facet [param facet] keeps it: a number held to its bounds.
static func held(facet: String, property: String, value: Variant) -> Variant:
	var r := Types.resolve(properties(facet).get(property, {}))
	if (value is float or value is int) and r.has("min") and r.has("max"):
		return clampf(float(value), float(r["min"]), float(r["max"]))
	return value


## Property [param property] of facet [param facet] as the thing is made: its `unset` where it names one, else its default; null
## for none.
static func made(facet: String, property: String) -> Variant:
	var r := Types.resolve(properties(facet).get(property, {}))
	return r["unset"] if r.has("unset") else r.get("default")


## Whether [param value] is property [param property] of facet [param facet] as the thing is made ([method made]).
static func as_made(facet: String, property: String, value: Variant) -> bool:
	var d: Variant = made(facet, property)
	if d == null or value == null:
		return value == null
	if (d is float or d is int) and (value is float or value is int):
		return is_equal_approx(float(d), float(value))
	return d == value


## [param block] of facet [param facet] as it is written now: each map its `spread` names (a block written before kept it nested)
## spread into it, a leaf keyed by its path inside joined with `_` (`filters: {noir: 0.35}` is `noir: 0.35`, `tonemap_adjust:
## {agx: {exposure: 0.25}}` is `agx_exposure: 0.25`); a key the block writes itself wins.
static func migrated(facet: String, block: Dictionary) -> Dictionary:
	var out := block.duplicate(true)
	for k: Variant in (all().get(facet, {}) as Dictionary).get("spread", []):
		var old: Variant = out.get(k)
		out.erase(k)
		var flat := {}
		if old is Dictionary:
			_spread(old, "", flat)
		for p: String in flat:
			if not out.has(p):
				out[p] = flat[p]
	return out


static func _spread(map: Dictionary, at: String, into: Dictionary) -> void:
	for k: Variant in map:
		var key := String(k) if at.is_empty() else at + "_" + String(k)
		if map[k] is Dictionary:
			_spread(map[k], key, into)
		else:
			into[key] = map[k]


## A note's things as they may be kept ([Things]): `{thing: {facet: {property: value}}}`, an unknown facet or property and a value
## that is no value of it left out, as is one as the thing is made ([method as_made]), a number held to its bounds.
static func clean(block: Variant) -> Dictionary:
	var out := {}
	if not (block is Dictionary):
		return out
	for thing: Variant in block:
		var facets: Variant = block[thing]
		if not (facets is Dictionary):
			continue
		var kept := {}
		for facet: Variant in facets:
			var vals: Variant = facets[facet]
			if not (vals is Dictionary):
				continue
			var one := {}
			for p: Variant in vals:
				if wrong(String(facet), String(p), vals[p]).is_empty() \
						and not as_made(String(facet), String(p), held(String(facet), String(p), vals[p])):
					one[String(p)] = held(String(facet), String(p), vals[p])
			if not one.is_empty():
				kept[String(facet)] = one
		if not kept.is_empty():
			out[String(thing)] = kept
	return out
