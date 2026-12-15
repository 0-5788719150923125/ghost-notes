extends RefCounted
class_name Described

## Described - a thing's properties read from and written into the description it is built from: the rows of a form
## (`data/forms/`, [constant SchemaForm.ROWS]) each saying where in the description its value lies, so a card tunes a table's top,
## a cloth or a desk with nothing of it in code. A row of a description says, beside what every row does:
##
## - `at`: the path to its value, keys and indexes from the root (`["material", "color"]`, `["size", 0]`);
## - `also`: what else its value writes, `[{at, darken}]` a color that much darker, `[{at, be}]` a value of its own;
## - `whole`: those of its options that stand for all its path begins at (`painting`, in place of a material written out);
## - `keeps`: what beside it stays when it changes (another material, in the color it had): everything, where it does not say;
## - `other`: what it is where the description says a value that is none of its options;
## - `where` and `unless`: `{name: [values]}` of another row or of the description's own keys: the row is neither shown nor
##   written where one of `where` is something else, or one of `unless` is one of its values.
##
## A description somebody wrote who may have written anything is made one the rows can say ([method safe]): what is none of a
## row's options, no color or no number is its default, a number is held to its `min` and `max`. A row there may also say `from`
## (its default, a path in what is made so far), `when` (`[{where, unless, default}]` another default or `[{where, unless, be}]`
## the one value it has, where other rows are something), and for a `list` what it is `of`, its `least` and its `most`.
##
## A row with no `at` is its owner's: never read or written here. Pure: descriptions go in and come out, never changed.
##
## Test: tests/core/described_unit.gd.


## What [param made] (a whole description, as it was made safe) says of each of [param rows] that has a place in it - its default,
## of one that does not apply.
static func values(rows: Dictionary, made: Dictionary) -> Dictionary:
	var said_now := {}
	for k: Variant in rows:
		if (rows[k] as Dictionary).has("at"):
			said_now[k] = _read(rows[k], made)
	var out := {}
	for k: Variant in said_now:
		out[k] = said_now[k] if applies(rows[k], said_now, made) else (rows[k] as Dictionary).get("default")
	return out


## [param rows] that apply to [param made], each standing (`default`) at what it is now.
static func shown(rows: Dictionary, made: Dictionary) -> Dictionary:
	var now := values(rows, made)
	return over(applying(rows, now, made), now)


## Those of [param rows] that apply ([method applies]) where they stand at [param now].
static func applying(rows: Dictionary, now: Dictionary, made := {}) -> Dictionary:
	var out := {}
	for k: Variant in rows:
		if applies(rows[k], now, made):
			out[k] = rows[k]
	return out


## [param rows], each `default` the one [param now] gives it: the rows of a thing that has values of its own until one is set.
static func over(rows: Dictionary, now: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in rows:
		var row: Dictionary = (rows[k] as Dictionary).duplicate()
		if now.has(k):
			row["default"] = now[k]
		out[k] = row
	return out


## Whether [param row] applies where the rows stand at [param now] and the description is [param made].
static func applies(row: Dictionary, now: Dictionary, made: Dictionary) -> bool:
	for name: Variant in (row.get("where", {}) as Dictionary):
		if not _is_one(now.get(name, made.get(name)), row["where"][name]):
			return false
	for name: Variant in (row.get("unless", {}) as Dictionary):
		if _is_one(now.get(name, made.get(name)), row["unless"][name]):
			return false
	return true


## A whole description of [param vals] (each of [param rows] by its name), laid over [param base] (what it says beyond them).
static func of(rows: Dictionary, vals: Dictionary, base := {}) -> Dictionary:
	var out: Dictionary = base.duplicate(true)
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		# (a text left empty says nothing: what another row wrote there stands)
		if row.has("at") and vals.has(k) and not (vals[k] is String and String(vals[k]).is_empty()) and applies(row, vals, out):
			out = _written(out, row, vals[k])
	return out


## The description as written ([param raw], which may leave anything out) with row [param key] at [param value], read against what
## it was made into ([param made]): all that its path begins at is then written as it stands, the rest of [param raw] as it was. A
## row that is not there, or a value of null, changes nothing.
static func put(rows: Dictionary, raw: Dictionary, made: Dictionary, key: String, value: Variant) -> Dictionary:
	var row: Dictionary = rows.get(key, {})
	if value == null or not row.has("at"):
		return raw.duplicate(true)
	var out: Dictionary = raw.duplicate(true)
	var heads: Array = [(row["at"] as Array)[0]]
	for a: Variant in row.get("also", []):
		heads.append(((a as Dictionary)["at"] as Array)[0])
	for head: Variant in heads:
		if made.has(head):
			out[head] = DataPath.copy(made[head])
	if row.has("keeps"):
		var now := values(rows, made)
		out.erase((row["at"] as Array)[0])
		if not value in (row.get("whole", []) as Array):
			for k: Variant in row["keeps"]:
				out = _written(out, {"at": rows[k]["at"]}, now[k])
	return _written(out, row, value)


## [param raw] with every one of [param rows] made one of its values, in their order, and the rest as it was written - but in a
## map that rows lie in nothing is kept beside them. A row that does not apply is not there. [param lists]: the options a row
## names by `options_of`, each a list or a map by key; [param beside]: what a `where` may read that is no row.
static func safe(rows: Dictionary, raw: Dictionary, lists := {}, beside := {}) -> Dictionary:
	var now: Dictionary = beside.duplicate()
	var out: Dictionary = raw.duplicate(true)
	var begun := {}
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		if not row.has("at"):
			continue
		var path := _path(row["at"])
		if path.size() > 1 and not begun.has(path[0]):
			begun[path[0]] = true
			out[path[0]] = {}
		if not applies(row, now, {}):
			if path.size() == 1:
				out.erase(path[0])
			continue
		var plain: Variant = DataPath.at(out, _path(row["from"]), row.get("default")) if row.has("from") else row.get("default")
		var only: Variant = null
		for w: Dictionary in row.get("when", []):
			if applies(w, now, {}):
				only = w.get("be", only)
				plain = w.get("default", plain)
		now[k] = only if only != null else _safe(row, DataPath.at(raw, path), plain, lists)
		out = _put(out, path, now[k])
	return out


## [param raw], whatever it was, made safe ([method safe]) by the form [param form] of `data/forms/`.
static func landed(form: String, raw: Variant, lists := {}, beside := {}) -> Dictionary:
	return safe(Data.read("forms", form), DataPath.record(raw), lists, beside)


## What [param raw], whatever it was, lacks of the form [param form] of `data/forms/`, each said by its line of rules/ [param
## said] (its flag alone set): a row that is `needed` with nothing at its place, and for a map said of `each`, of each of [param
## members] who it says nothing of, `who` they are, and then what that lacks of its `rows`.
static func lacking(form: String, raw: Variant, members: PackedStringArray, said: String) -> PackedStringArray:
	if not (raw is Dictionary):
		return PackedStringArray([Rules.say(said, {"not_object": true, "who": ""})])
	return _lacking(Data.read("forms", form), raw, members, said, "")


static func _lacking(rows: Dictionary, raw: Dictionary, members: PackedStringArray, said: String,
	who: String) -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		if not row.has("needed"):
			continue
		var v: Variant = DataPath.at(raw, _path(row["at"]))
		var each := String(row.get("each", ""))
		var there := v is Dictionary and (not each.is_empty() or not (v as Dictionary).is_empty()) \
			if Schema.root_of(row) == "map" else v != null and not str(v).strip_edges().is_empty()
		if not there:
			out.append(Rules.say(said, {String(row["needed"]): true, "who": who}))
			continue
		for one in members if not each.is_empty() else PackedStringArray():
			var got: Variant = DataPath.named(v, one)
			if got is Dictionary:
				out.append_array(_lacking(row["rows"], got, members, said, one))
			else:
				out.append(Rules.say(said, {each: true, "who": one}))
	return out


## What somebody's [param reply] writes, where it lacks nothing ([method lacking]); else `{"error": why}`.
static func whole(form: String, reply: String, members: PackedStringArray, said: String) -> Dictionary:
	var got: Variant = JSON.parse_string(reply)
	var wrong := lacking(form, got, members, said)
	return got if wrong.is_empty() else {"error": "; ".join(wrong)}


## What [param made] says under the names of [param rows] alone, in their order.
static func only(rows: Dictionary, made: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in rows:
		if made.has(k):
			out[k] = made[k]
	return out


## [param v] as [param row] may be, [param plain] where it may not. A text that is a `line` is one whatever was written ([method
## DataPath.text]), and a list of them may be written as one text, commas between. An option is told by its key, whatever its
## case, or by beginning with it.
static func _safe(row: Dictionary, v: Variant, plain: Variant, lists: Dictionary) -> Variant:
	match Schema.root_of(row):
		"text" when bool(row.get("line", false)):
			return DataPath.text(v if v != null else plain)
		"choice":
			var offers: Variant = lists.get(String(row["options_of"]), []) if row.has("options_of") else row.get("options", [])
			var keys: Array = (offers as Dictionary).keys() if offers is Dictionary else offers
			var said_so := (v as String).strip_edges().to_lower() if v is String else ""
			for word: String in [said_so, said_so.get_slice(" ", 0)]:
				if not word.is_empty() and word in keys:
					return word
			return plain
		"color":
			return v if Schema.is_color(v) else plain
		"toggle":
			return v if v is bool else plain
		"list":
			var out: Array = []
			var of_lines := bool((row["of"] as Dictionary).get("line", false))
			for one: Variant in Array(DataPath.strings(v)) if of_lines else v if v is Array else []:
				var kept: Variant = _safe(row["of"], one, null, lists)
				if kept != null and out.size() < int(row.get("most", 9999)):
					out.append(kept)
			return out if out.size() >= int(row.get("least", 0)) else DataPath.copy(plain)
		"number":
			var given: Variant = v if Schema.is_number(v) else plain
			if not Schema.is_number(given):
				return plain
			var kind := Types.resolve(row)
			var held := clampf(float(given), float(kind.get("min", -INF)), float(kind.get("max", INF)))
			return int(held) if kind.get("whole") == true else held
	return v if v is String else plain


## What [param vals] are, in a few words: each of [param keys]' value as its row of [param rows] labels it.
static func said(rows: Dictionary, vals: Dictionary, keys: Array) -> String:
	var out := PackedStringArray()
	for k: Variant in keys:
		out.append(String(((rows[k] as Dictionary).get("labels", {}) as Dictionary).get(str(vals.get(k)),
			str(vals.get(k)))).to_lower())
	return ", ".join(out)


static func _read(row: Dictionary, made: Dictionary) -> Variant:
	var path := _path(row["at"])
	var plain: Variant = row.get("default")
	if made.get(path[0]) in (row.get("whole", []) as Array):
		return made[path[0]]
	var v: Variant = DataPath.at(made, path, plain)
	if row.get("options") is Array and not v in (row["options"] as Array):
		return row.get("other", plain)
	return float(v) if plain is float and v is int else v


static func _written(out: Dictionary, row: Dictionary, value: Variant) -> Dictionary:
	var path := _path(row["at"])
	if value in (row.get("whole", []) as Array):
		return _put(out, [path[0]], value)
	out = _put(out, path, value)
	for a: Dictionary in row.get("also", []):
		out = _put(out, _path(a["at"]), "#" + Color.html(String(value)).darkened(float(a["darken"])).to_html(false)
			if a.has("darken")
			else a.get("be"))
	return out


## [method DataPath.put], each list and map on the way made where it is missing or something else.
static func _put(d: Dictionary, path: Array, value: Variant) -> Dictionary:
	for i in range(1, path.size()):
		var up := path.slice(0, i)
		var listed := path[i] is int
		var held: Variant = DataPath.at(d, up)
		if not (held is Array if listed else held is Dictionary):
			d = DataPath.put(d, up, [] if listed else {})
	return DataPath.put(d, path, value)


## A path as it is walked: JSON's whole numbers are indexes.
static func _path(p: Array) -> Array:
	return p.map(func(k: Variant) -> Variant: return int(k) if k is float else k)


static func _is_one(v: Variant, of_these: Array) -> bool:
	return of_these.any(func(x: Variant) -> bool: return DataPath.same(x, v))
