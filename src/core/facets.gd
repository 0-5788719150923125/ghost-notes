extends RefCounted
class_name Facets

## Facets - what a thing carries beside what it is (next/small_core.md, "Property and facet"): a light, a sound of its own. Each
## is a file in `data/facets/` (`<key>.json`: `{label, blurb, properties}`), each property a typed row ([Types]) with its own
## label, blurb and bounds, and `when` where only a thing that says it has it carries it (a flame's flicker). A PROPERTY'S DEFAULT
## IS THE THING AS IT IS MADE: a value equal to it is no value ([method as_made]), unless the property names `unset`: then it is
## made at its `unset` and its `default` is only where a form starts it (a filter off at 0, its dial landing on its default once
## moved); an `unset` of null is a property the show makes, its value as made differing by what plays, so any value set is kept.
## What a thing has set is kept by [Things]; this says what it may be, and how a form shows it ([method fields]: each field
## `facet.property`); a `list` property's `numbers` says how many numbers it holds (`[2, 4]`: two or four). A facet's `spread`
## names the maps a block of it once kept nested ([method migrated]). Its `properties_of` lists rows kept elsewhere that are
## properties of it too ([method laid]), each source laid after its own properties or before the one its `before` names: `rows` a
## source of [constant SOURCES] by key; `take` the fields a row gives (all where it names none), `each` laid over every row,
## `blurb_after` said after each blurb, a row's own default its `start` where `each` lays another; and `per` another source, a
## property for each pair keyed `<per>_<row>` and shown while the property `chosen_by` names is that one (`agx_exposure` while
## `tonemap` is `agx`).
##
## Read once, on first use, under a lock: a set stood on a worker reads its places' rows too. Pure after that.
##
## Test: tests/note/things_unit.gd.

## The rows a facet's `properties_of` may lay in, by key: a kind's file and its key there ([Data]), or a script's constant by
## path.
const SOURCES := {
	"filters": {"kind": "filters", "key": "filters"},
	"tonemap_adjustments": {"kind": "tonemaps", "key": "adjustments"},
	"tonemappers": {"kind": "tonemaps", "key": "tonemappers"},
	"camera_follow": {"script": "res://src/motion/camera_follow.gd", "constant": "FIELDS"},
}

## What a card's declaration in data/cards/ holds ([Data], [FacetCard]): a view of one facet.
const CARD := {"type": "record", "fields": {
	"facet": {"type": "ref", "to": "facets", "required": true, "blurb": "The facet of the note it draws ([Facets])."},
	"entries": {"type": "map", "blurb": "The properties its list holds together as one option ([FacetList]), each other its own.",
		"of": {"type": "record", "fields": {
			"label": {"type": "text", "required": true, "blurb": "Its name on the list."},
			"blurb": {"type": "text", "required": true, "blurb": "What it does."},
			"of": {"type": "list", "of": {"type": "key"}, "required": true,
				"blurb": "Its properties, the one it is named for first."}}}},
	"list": {"type": "key",
		"blurb": "A card whose list ([FacetList]) is drawn below the rows, kept in this one's block under its key."},
	"panel": {"type": "ref", "to": "panels",
		"blurb": "A panel drawn below the rows that keeps its own key of the block ([constant PANELS])."}}}
## The panels a card may hold below its rows ([FacetCard]), by the key of the block each keeps (its script's `KEY`); one with a
## `workspace` is handed the note's.
const PANELS := {"cameras": "res://src/show/camera_list.gd"}

## What a facet's file in data/facets/ holds ([Data]).
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Its name on a card."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is."},
	"spread": {"type": "list", "of": {"type": "key"}, "blurb": "The maps a block of it once kept nested ([method migrated])."},
	"properties": {"type": "map", "required": true, "blurb": "Each property, a typed row ([Types]).", "of": {"type": "record",
		"fields": {
			"type": {"type": "key", "required": true, "blurb": "Its type, data/types.json."},
			"label": {"type": "text", "required": true, "blurb": "Its name on a card."},
			"blurb": {"type": "text", "required": true, "blurb": "What it does."},
			"default": {"blurb": "The thing as it is made: a value equal to it is no value ([method as_made])."},
			"unset": {"blurb": "Where it is made where that is not its default; null: the show makes it."},
			"start": {"blurb": "Where it stands as it is put on a list ([FacetList]), where as made it does nothing."},
			"min": {"type": "number", "blurb": "The least it may be."},
			"max": {"type": "number", "blurb": "The most it may be."},
			"step": {"type": "number", "blurb": "How its dial steps."},
			"slide": {"type": "vec2",
				"blurb": "The span its slider covers, where its range is far wider than a drag places finely."},
			"when": {"type": "key", "blurb": "Only a thing that says it has it carries it."},
			"options_of": {"type": "key", "blurb": "The registry its options are ([FacetCard])."},
			"numbers": {"type": "list", "of": {"type": "whole"}, "blurb": "How many numbers a `list` holds."}}}},
	"properties_of": {"type": "list", "blurb": "Rows kept elsewhere that are properties of it too ([method laid]).",
		"of": {"type": "record", "fields": {
			"rows": {"type": "ref", "to": "facet_sources", "required": true,
				"blurb": "The source the rows are ([constant SOURCES])."},
			"take": {"type": "list", "of": {"type": "key"}, "blurb": "The fields a row gives; all where it names none."},
			"each": {"type": "map", "blurb": "Fields laid over every row."},
			"blurb_after": {"type": "text", "blurb": "Said after each row's blurb."},
			"before": {"type": "key",
				"blurb": "The own property they are laid before; after the facet's own where it names none."},
			"per": {"type": "ref", "to": "facet_sources", "blurb": "Another source's rows: a property for each pair."},
			"chosen_by": {"type": "key", "blurb": "With `per`: the property whose value shows a pair's property."}}}}}}

static var _all := {}
static var _loaded := false
static var _loading := false
static var _lock := Mutex.new()


## Every facet, by key: `{label, blurb, properties}`.
static func all() -> Dictionary:
	if _loaded:
		return _all
	_lock.lock()
	if not _loaded and not _loading:
		_loading = true
		for key: String in Data.keys("facets"):
			var j := Data.read("facets", key, SCHEMA).duplicate()
			j["properties"] = laid(j)
			_all[key] = j
		_loaded = true
	_lock.unlock()
	return _all


## The properties of the facet declared as [param facet], with the rows each source in its `properties_of` names laid in, by key
## in their order: before the property its `before` names, else after the facet's own.
static func laid(facet: Dictionary) -> Dictionary:
	var own: Dictionary = facet.get("properties", {})
	var before := {}                # an own property -> the rows laid before it
	var after := {}
	for of: Variant in facet.get("properties_of", []):
		var at := String((of as Dictionary).get("before", ""))
		if not at.is_empty() and not own.has(at):
			push_error("Facets: rows laid before %s, which is no property of the facet" % at)
		var into: Dictionary = before.get_or_add(at, {}) if own.has(at) else after
		into.merge(_rows_of(of))
	var out := {}
	for k: String in own:
		out.merge(before.get(k, {}) as Dictionary)
		out[k] = own[k]
	out.merge(after)
	return out


## The properties a source of a facet's `properties_of` names ([param of]), by key.
static func _rows_of(of: Dictionary) -> Dictionary:
	var rows := _source(String(of.get("rows", "")))
	var per: Dictionary = _source(String(of["per"])) if of.has("per") else {"": {}}
	var out := {}
	for p: String in per:
		for k: String in rows:
			var row: Dictionary = rows[k]
			var taken := {}
			for f: Variant in of.get("take", row.keys()):
				if row.has(f):
					taken[f] = row[f]
			var each: Dictionary = of.get("each", {})
			if row.has("default") and each.has("default"):
				taken["start"] = row["default"]
			taken.merge(each, true)
			if of.has("blurb_after"):
				taken["blurb"] = String(taken.get("blurb", "")) + String(of["blurb_after"])
			if not p.is_empty():
				taken["when"] = "%s=%s" % [of.get("chosen_by", ""), p]
			out[k if p.is_empty() else "%s_%s" % [p, k]] = taken
	return out


## The rows of source [param key] ([constant SOURCES]): {} and an error where it has none.
static func _source(key: String) -> Dictionary:
	var src: Dictionary = SOURCES.get(key, {})
	var rows: Variant = null
	if src.has("kind"):
		rows = Data.read(String(src["kind"])).get(String(src["key"]))
	elif src.has("script"):
		var script := load(String(src["script"])) as Script
		rows = script.get_script_constant_map().get(String(src["constant"])) if script != null else null
	if not (rows is Dictionary):
		push_error("Facets: the source '%s' has no rows" % key)
		return {}
	return rows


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
	var r := Types.resolve(row)
	if value != null and String(r.get("control", "")) == "number" and not (value is float or value is int):
		return "%s is a number" % property
	var counts: Array = (r["numbers"] as Array).map(func(n: Variant) -> int: return int(n)) if r.get("numbers") is Array else []
	if value != null and not counts.is_empty() and not (value is Array and counts.has((value as Array).size())
			and (value as Array).all(func(n: Variant) -> bool: return n is float or n is int)):
		return "%s is %s numbers" % [property, " or ".join(PackedStringArray(counts.map(func(n: int) -> String: return str(n))))]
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
