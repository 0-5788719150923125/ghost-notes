extends RefCounted
class_name Schema

## Schema - what a value may be, written as rows, and what is wrong with one (the data rules, docs/design.md: one schema per kind
## of data, checked once where it enters). A shape is a row as a part's `FIELDS` row is: a `type` from data/types.json ([Types],
## its chain read to the root that says how a value is written) with a `label` and a `blurb`, or one of the shapes made of others:
##
##   record   a map of named fields, each a shape (`fields`); a field it does not name is an error, one marked `required` missing
##            is too
##   list     a list; `of`, where it says one, the shape of each element
##   map      values by name; `of`, where it says one, the shape of each value; with `fields`, a record
##   one_of   a record whose field `by` says which of `shapes` (each a record shape) it is, the fields every one of them has
##            in its own `fields`
##
## and among the types, those whose meaning is checked:
##
##   ref      one key of the catalog `to` names (handed in `catalogs`: name -> its keys), or "" for none, as a form offers it;
##            a catalog not handed is not checked
##   choice   one of `options` (a list, or a catalog's name)
##   key      one opaque key: a name no reader splits
##   told     words an agent reads
##   value    a number, `{"roll": [lo, hi]}` (lo no more than hi) or `{"formula": "..."}` over the names its row lists (`names`),
##            compiled to see it can be ([Formula]): the one way data writes a number drawn or worked out
##
## A value left out or null is unset and fine, unless its row is `required`. A row's `default` is its own, as [Types] says:
## [method filled] lays a record's defaults under what it was given. Bounds (`min`, `max`, `range`) are a form's, not checked
## here. Pure.
##
## Test: tests/core/schema_unit.gd.

## The shapes made of other shapes, beside the types of data/types.json.
const SHAPES := ["record", "one_of"]
## A color as data writes it.
const COLOR := "^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$"
static var _color := RegEx.create_from_string(COLOR)


## What is wrong with [param value] against [param shape], each problem naming its path from [param at]. [param catalogs]: a
## catalog's name -> the keys a `ref` to it, or a `choice` whose `options` name it, may be.
static func problems(value: Variant, shape: Dictionary, at: String, catalogs: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	_check(value, shape, at, catalogs, out)
	return out


## [param value] with every default its shape gives laid under what it holds, records within records too. A new value; the given
## one is not changed.
static func filled(value: Variant, shape: Dictionary) -> Variant:
	if value is Dictionary and _is_record(shape):
		var fields := _fields_of(value, shape)
		var out := {}
		for k: Variant in value:
			out[k] = filled(value[k], fields.get(k, {}) as Dictionary)
		for k: Variant in fields:
			if not out.has(k) and (fields[k] as Dictionary).has("default"):
				out[k] = (fields[k] as Dictionary)["default"]
		return out
	if shape.get("of") is Dictionary:
		if value is Array:
			return (value as Array).map(func(x: Variant) -> Variant: return filled(x, shape["of"]))
		if value is Dictionary:
			var out := {}
			for k: Variant in value:
				out[k] = filled(value[k], shape["of"])
			return out
	return value


## [method filled], a record nobody wrote filled from its own fields' defaults too, as deep as they go.
static func whole(value: Variant, shape: Dictionary) -> Variant:
	if value is Dictionary and _is_record(shape):
		var out: Dictionary = filled(value, shape)
		var fields := _fields_of(value, shape)
		for k: Variant in fields:
			if out.has(k):
				out[k] = whole(out[k], fields[k] as Dictionary)
		return out
	if value is Array and shape.get("of") is Dictionary:
		return (value as Array).map(func(x: Variant) -> Variant: return whole(x, shape["of"]))
	return value


## The type a value of [param shape] is written as: one of [constant SHAPES], or the root of its type's chain in [Types]; "" for a
## row with no type (anything), and [code]?[/code] for a type that is not there.
static func root_of(shape: Dictionary) -> String:
	var t := String(shape.get("type", ""))
	if t.is_empty() or t in SHAPES:
		return t
	var rows := Types.rows()
	var seen := {}
	while rows.has(t) and (rows[t] as Dictionary).has("is") and not seen.has(t):
		seen[t] = true
		t = String((rows[t] as Dictionary)["is"])
	return t if rows.has(t) else "?"


static func _is_record(shape: Dictionary) -> bool:
	var t := String(shape.get("type", ""))
	return t == "record" or t == "one_of" or (shape.has("fields") and root_of(shape) == "map")


static func _fields_of(value: Dictionary, shape: Dictionary) -> Dictionary:
	if String(shape.get("type", "")) != "one_of":
		return shape.get("fields", {})
	var by := String(shape.get("by", ""))
	var chosen: Dictionary = (shape.get("shapes", {}) as Dictionary).get(String(value.get(by, "")), {})
	var out: Dictionary = (shape.get("fields", {}) as Dictionary).duplicate()
	out.merge(chosen.get("fields", {}) as Dictionary, true)
	if not out.has(by):
		out[by] = {"type": "key"}
	return out


## Whether [param v] is a number, whole or not, and finite: what a person or an agent wrote may be anything.
static func is_number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))


## Whether [param v] is an opaque color as data writes it, `#rrggbb`.
static func is_color(v: Variant) -> bool:
	return v is String and (v as String).strip_edges().length() == 7 and _color.search((v as String).strip_edges()) != null


static func _number(v: Variant) -> bool:
	return v is int or v is float


static func _numbers(v: Variant, n: int) -> bool:
	return v is Array and (v as Array).size() == n and (v as Array).all(_number)


static func _check(v: Variant, shape: Dictionary, at: String, catalogs: Dictionary, out: PackedStringArray) -> void:
	if v == null:
		return
	var root := root_of(shape)
	var bad := ""
	match root:
		"", "data":
			pass
		"?":
			bad = "its row names a type data/types.json has not ('%s')" % shape.get("type")
		"number":
			if not _number(v):
				bad = "a number"
			elif bool(Types.of(String(shape["type"])).get("whole", false)) and float(v) != floorf(float(v)):
				bad = "a whole number"
		"sampled":
			if not _number(v):
				bad = _value_wrong(v, {}) if v is Dictionary and (v as Dictionary).has("roll") else "a number or {roll: [lo, hi]}"
		"value":
			bad = _value_wrong(v, shape)
		"toggle":
			if not (v is bool):
				bad = "true or false"
		"text", "image", "told", "scene", "actor":
			if not (v is String):
				bad = "words"
		"key":
			if not (v is String) or (v as String).is_empty():
				bad = "a key"
		"color":
			if not (v is String) or _color.search(v) == null:
				bad = "a color written #rrggbb"
		"vec2", "pair":
			if not _numbers(v, 2):
				bad = "two numbers"
		"vec3":
			if not (v is Array and (v as Array).size() == 3
					and (v as Array).all(func(x: Variant) -> bool: return _number(x) or x is String)):
				bad = "three numbers (each may be a range lo..hi)"
		"rect":
			if not _numbers(v, 4):
				bad = "four numbers: a corner x, z, a width and a depth"
		"box":
			if not _numbers(v, 6):
				bad = "six numbers: x, y, z and a size"
		"boxes":
			if not (v is Array and (v as Array).all(func(x: Variant) -> bool: return _numbers(x, 6))):
				bad = "a list of boxes, each six numbers"
		"points":
			if not (v is Array and (v as Array).size() >= 3
					and (v as Array).all(func(x: Variant) -> bool: return _numbers(x, 2))):
				bad = "three or more places, each two numbers"
		"weights":
			if not (v is Array and (v as Array).all(func(x: Variant) -> bool:
					return x is Array and (x as Array).size() == 2 and _number((x as Array)[1]))):
				bad = "a list of [choice, weight]"
		"targets":
			if not (v is Array and (v as Array).all(func(x: Variant) -> bool: return x is String)):
				bad = "a list of names"
		"choice":
			_check_choice(v, shape, at, catalogs, out)
		"ref":
			if not (v is String):
				bad = "a key of %s" % shape.get("to", "a catalog")
			elif not (v as String).is_empty() and catalogs.has(String(shape.get("to", ""))) \
					and not (catalogs[shape["to"]] as Array).has(v) \
					and not ((v as String).begins_with("res://") and FileAccess.file_exists(v)):
				bad = "a key of %s ('%s' is none)" % [shape["to"], v]
		"list":
			if not (v is Array):
				bad = "a list"
			elif shape.get("of") is Dictionary:
				for i in (v as Array).size():
					_check(v[i], shape["of"], "%s[%d]" % [at, i], catalogs, out)
		"map":
			if not (v is Dictionary):
				bad = "a map of values by name"
			elif shape.has("fields"):
				_check_record(v, shape, at, catalogs, out)
			elif shape.get("of") is Dictionary:
				for k: Variant in v:
					_check(v[k], shape["of"], "%s.%s" % [at, k], catalogs, out)
		"record", "one_of":
			if not (v is Dictionary):
				bad = "a map of fields"
			else:
				_check_record(v, shape, at, catalogs, out)
		_:
			bad = "a value of the type '%s', which nothing here checks" % root
	if not bad.is_empty():
		out.append("%s is %s, where it must be %s" % [at, _shown(v), bad])


## What a value of type `value` must be where [param v] is not one ("" where it is): a number, a range or a formula
## over [param shape]'s `names` that compiles.
static func _value_wrong(v: Variant, shape: Dictionary) -> String:
	if _number(v):
		return ""
	if v is Dictionary and (v as Dictionary).size() == 1:
		if (v as Dictionary).has("roll"):
			var r: Variant = v["roll"]
			return "" if _numbers(r, 2) and float(r[0]) <= float(r[1]) else "a range {roll: [lo, hi]}, lo no more than hi"
		if (v as Dictionary).has("formula") and v["formula"] is String:
			var got := Formula.compile(String(v["formula"]), PackedStringArray(shape.get("names", [])))
			return "" if bool(got["ok"]) else "a formula that works (%s)" % got["error"]
	return "a number, {roll: [lo, hi]} or {formula: ...}"


static func _check_choice(v: Variant, shape: Dictionary, at: String, catalogs: Dictionary, out: PackedStringArray) -> void:
	var options: Variant = shape.get("options", [])
	if options is String:
		options = catalogs.get(options)
	if not (options is Array) or (options as Array).is_empty():
		return
	for o: Variant in options:
		var said: Variant = (o as Array)[0] if o is Array and not (o as Array).is_empty() else o
		if said == v or (_number(said) and _number(v) and float(said) == float(v)):
			return
	out.append("%s is %s, where it must be one of %s" % [at, _shown(v), ", ".join((options as Array).map(
		func(o: Variant) -> String: return str((o as Array)[0] if o is Array and not (o as Array).is_empty() else o)))])


static func _check_record(v: Dictionary, shape: Dictionary, at: String, catalogs: Dictionary, out: PackedStringArray) -> void:
	if String(shape.get("type", "")) == "one_of":
		var by := String(shape.get("by", ""))
		var shapes: Dictionary = shape.get("shapes", {})
		if not shapes.has(String(v.get(by, ""))):
			out.append("%s.%s is %s, where it must be one of %s" % [at, by, _shown(v.get(by)), ", ".join(shapes.keys())])
			return
	var fields := _fields_of(v, shape)
	for k: Variant in v:
		if not fields.has(k):
			out.append("%s has the field '%s', which it has not (%s)" % [at, k, ", ".join(fields.keys())])
		else:
			_check(v[k], fields[k], "%s.%s" % [at, k], catalogs, out)
	for k: Variant in fields:
		if bool((fields[k] as Dictionary).get("required", false)) and v.get(k) == null:
			out.append("%s has no '%s', which it must" % [at, k])


static func _shown(v: Variant) -> String:
	var s := JSON.stringify(v) if not (v is String) else "'%s'" % v
	return s if s.length() <= 60 else s.left(57) + "..."
