extends RefCounted
class_name PropTakes

## PropTakes - a prop that takes properties: one description that stands as many things, by what it is told (a desk's drawers, its
## height, what holds it up). Beside its `thing` and `materials` ([Props]) a description has
## - `takes`: what it is told, each a row as a card's form writes one ([SchemaForm]: `type`, `default`, `options`);
## - `terms`: numbers worked from them in order, `[[name, formula], ...]` ([Terms]).
##
## Anywhere in the thing or its materials a number may be `{"formula": "..."}` over those names, anything else `{"take": name}` (a
## color `darken`ed by a share), and a part written with a `when` is left out where that formula is nought. A choice is read by a
## formula as one name for each of its options, `NAME_OPTION`, 1 for the one taken; a toggle as 1 or 0.
##
## [method written] is the description with all of it worked out: one any reader of [Props] takes.
##
## Test: tests/world/prop_takes_unit.gd.


## Description [param desc] told [param values] (what it leaves out at its default): the same with no takes left in it.
static func written(desc: Dictionary, values := {}) -> Dictionary:
	if not desc.has("takes"):
		return desc
	var told := told_of(desc, values)
	var names := numbers_of(desc["takes"], told)
	var terms := Terms.compile(desc.get("terms", []), PackedStringArray(names.keys()))
	if not bool(terms["ok"]):
		push_error("PropTakes: %s: %s" % [desc.get("name", "a prop"), terms["error"]])
		return {}
	Terms.work(terms["code"], names)
	var out := {}
	for k: Variant in desc:
		if not String(k) in ["takes", "terms"]:
			out[k] = _worked(desc[k], told, names)
	return out


## What description [param desc] is told by [param values]: each of its `takes`, at its default where they leave it out.
static func told_of(desc: Dictionary, values: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in desc.get("takes", {}):
		out[k] = values.get(k, (desc["takes"][k] as Dictionary).get("default"))
	return out


## The names a formula reads of [param told] by its rows [param takes]: a number itself, a toggle as 1 or 0, a choice as a name
## an option.
static func numbers_of(takes: Dictionary, told: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in takes:
		var v: Variant = told[k]
		if (takes[k] as Dictionary).get("options") is Array:
			for o: Variant in takes[k]["options"]:
				out["%s_%s" % [k, o]] = float(String(v) == String(o))
		elif v is bool or v is int or v is float:
			out[String(k)] = float(v)
	return out


## Why description [param desc] cannot be told its properties, "" where it can: a term or a formula that does not read, a `take`
## of nothing it takes.
static func why_not(desc: Dictionary) -> String:
	var told := told_of(desc, {})
	var names := numbers_of(desc.get("takes", {}), told)
	var terms := Terms.compile(desc.get("terms", []), PackedStringArray(names.keys()))
	if not bool(terms["ok"]):
		return String(terms["error"])
	Terms.work(terms["code"], names)
	return _wrong([desc.get("thing"), desc.get("materials")], told, names)


static func _wrong(v: Variant, told: Dictionary, names: Dictionary) -> String:
	if v is Array:
		for x: Variant in v:
			var why := _wrong(x, told, names)
			if not why.is_empty():
				return why
	elif v is Dictionary:
		var d: Dictionary = v
		if d.has("take") and not told.has(d["take"]):
			return "nothing it takes is called \"%s\"" % d["take"]
		for k: String in ["formula", "when"]:
			if d.has(k):
				var got := Formula.compile(str(d[k]), PackedStringArray(names.keys()))
				if not bool(got["ok"]):
					return "\"%s\" does not read: %s" % [d[k], got["error"]]
		for k: Variant in d:
			var why := _wrong(d[k], told, names)
			if not why.is_empty():
				return why
	return ""


## [param v] with every formula and take in it worked out, and no part whose `when` is nought.
static func _worked(v: Variant, told: Dictionary, names: Dictionary) -> Variant:
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			if not (x is Dictionary and (x as Dictionary).has("when")
				and is_zero_approx(Layout.value({"formula": x["when"]}, names))):
				out.append(_worked(x, told, names))
		return out
	if not (v is Dictionary):
		return v
	var d: Dictionary = v
	if d.has("formula"):
		return Layout.value(d, names)
	if d.has("take"):
		var got: Variant = told.get(d["take"])
		return "#" + Color.html(String(got)).darkened(float(d["darken"])).to_html(false) if d.has("darken") else got
	var out := {}
	for k: Variant in d:
		if String(k) != "when":
			out[k] = _worked(d[k], told, names)
	return out
