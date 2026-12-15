extends RefCounted
class_name FigureForm

## FigureForm - a part of a figure made from measures (data/figures/forms/NAME.json): a form is a piece written once as sculpt
## strokes whose numbers are formulas ([Formula], the one value notation `{"formula": "..."}`) over named measures, and a figure's
## piece that says `"form": NAME` with `measures` is made from it ([method expanded]) until its designer takes it over by writing
## its own `strokes`. A head, a body, a creature's snout: each a form in data, none in code.
##
## A form's file: `piece` (the piece's own fields where the figure's does not say them: bones, blend, mirror, fit, fine, and its
## binds, tints and marks), `face` (the face's `shapes` it brings, each where the figure's face writes none of that name),
## `measures` (field rows as [Roll] reads them: `label`, `blurb`, `type`, `default`, `min`, `max`, `roll` - so a piece with a
## `seed` and no measures set is another variant inside the rolls, as a thing's properties are), `derived` (names worked out from
## the measures, in order) and `strokes`. A formula may name the measures, what is derived, every joint of the figure at rest as
## `JOINT_x`, `JOINT_y`, `JOINT_z` (centimeters, its right side mirrored), and `eyeball` (the face's eyeball's radius). A measure
## set is held to its row's `min` and `max`.
##
## A piece may also name a STYLE ([constant STYLES]): a garment or a plate (`garment`), or a head's hair (`hair`), each written
## once in data with its own `measures`, which the piece sets as it sets a form's ([method style_measures]). A head's brows take
## the face's `brows` color, or its hair's.
##
## Pure, any thread; each form read and compiled once. Test: tests/stage/figure_form_unit.gd.

const DIR := "res://data/figures/forms/"
## The measures' types that are lengths: what grows with a figure fitted larger ([method lengths_scaled]).
const LENGTHS := ["centimeters", "meters"]

static var _forms := {}           # name -> the form read, its formulas compiled
static var _lock := Mutex.new()


## Every form there is, by name.
static func names() -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


## Form [param name] as read (its `measures`, `piece`, `derived`, `strokes`), {} for none.
static func form(name: String) -> Dictionary:
	_lock.lock()
	var got: Variant = _forms.get(name)
	_lock.unlock()
	if got != null:
		return got
	var path := DIR.path_join(name + ".json")
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var made: Dictionary = _compiled(read as Dictionary) if read is Dictionary else {}
	_lock.lock()
	_forms[name] = made
	_lock.unlock()
	return made


## The measures of a piece written [param p] made from its form: each set one held to its row, the rest drawn by its `seed` or
## each row's `default` ([method Roll.own_or_drawn]). {} for a piece with no form.
static func measures_of(p: Dictionary) -> Dictionary:
	var f := form(String(p.get("form", "")))
	if f.is_empty():
		return {}
	var rows: Dictionary = f["measures"]
	var spec: Dictionary = (p["measures"] as Dictionary).duplicate() if p.get("measures") is Dictionary else {}
	for k: Variant in spec.keys():
		var row: Dictionary = rows.get(k, {})
		if row.is_empty() or not (spec[k] is float or spec[k] is int):
			spec.erase(k)
			continue
		spec[k] = clampf(float(spec[k]), float(row.get("min", -INF)), float(row.get("max", INF)))
	if p.get("seed") is float or p.get("seed") is int:
		spec["seed"] = int(p["seed"])
	return Roll.own_or_drawn(rows, spec)


## Form [param name]'s measures as a list a writer reads: each its key, its range and default, and its blurb, one a line. ""
## for no such form.
static func measures_said(name: String) -> String:
	var f := form(name)
	if f.is_empty():
		return ""
	return _rows_said(f["measures"], "")


# Measure rows [param rows] as a list a writer reads, each line begun with [param indent]: its key, its range and default, and its
# blurb.
static func _rows_said(rows: Dictionary, indent: String) -> String:
	var lines := PackedStringArray()
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		lines.append("%s- `%s` (%s to %s, %s): %s" % [indent, k, str(row.get("min", "")), str(row.get("max", "")),
			str(row.get("default", "")), String(row.get("blurb", ""))])
	return "\n".join(lines)


## Piece [param p]'s measures (made from a form) as they are built, set or drawn: `key value` pairs. "" for a piece with no form.
static func drawn_said(p: Dictionary) -> String:
	var now := measures_of(p)
	var out := PackedStringArray()
	for k: Variant in now:
		if String(k) != "seed":
			out.append("%s %s" % [k, str(snappedf(float(now[k]), 0.01))])
	return ", ".join(out)


## The measures of piece [param p] (made from a form) with each that is a length ([constant LENGTHS]) times [param k], as a piece
## fitted to another build grows: every measure, set. {} for a piece with no form.
static func lengths_scaled(p: Dictionary, k: float) -> Dictionary:
	var now := measures_of(p)
	if now.is_empty():
		return {}
	var rows: Dictionary = form(String(p["form"]))["measures"]
	for m: Variant in now:
		if LENGTHS.has(String((rows[m] as Dictionary).get("type", ""))):
			now[m] = float(now[m]) * k
	return now


## Spec [param spec] with each piece that names a form and writes no strokes of its own made from it: its strokes worked out of
## its measures on this figure's joints, and the form's own fields where the piece does not say them. A new spec where any piece
## is made; [param spec] itself where none is.
static func expanded(spec: Dictionary) -> Dictionary:
	var pieces: Array = spec.get("pieces", []) if spec.get("pieces") is Array else []
	var any := false
	for p: Variant in pieces:
		any = any or (p is Dictionary and (((p as Dictionary).has("form") and not (p as Dictionary).has("strokes"))
			or _has_landmarks(p as Dictionary) or (p as Dictionary).get("garment") is String))
	if not any:
		return spec
	var out := spec.duplicate()
	var names := names_of(spec)
	var made: Array = []
	var face: Dictionary = (spec["face"] as Dictionary).duplicate() if spec.get("face") is Dictionary else {}
	var shapes: Dictionary = (face["shapes"] as Dictionary).duplicate() if face.get("shapes") is Dictionary else {}
	for p: Variant in pieces:
		if p is Dictionary and (p as Dictionary).has("form") and not (p as Dictionary).has("strokes"):
			made.append(_browed(_landmarked(piece_of(p as Dictionary, names), names), _brow_color(face, p as Dictionary)))
			# (the face's shapes the form writes, where the figure's face writes none of that name)
			var own: Dictionary = face_of(p as Dictionary, names).get("shapes", {})
			for k: Variant in own:
				if not shapes.has(k):
					shapes[k] = own[k]
		elif p is Dictionary and (p as Dictionary).get("garment") is String:
			made.append(garment_piece(p as Dictionary, names))
		elif p is Dictionary and _has_landmarks(p as Dictionary):
			made.append(_landmarked(p as Dictionary, names))
		else:
			made.append(p)
	out["pieces"] = made
	if not shapes.is_empty():
		face["shapes"] = shapes
		out["face"] = face
	return out


# The brows' color on head piece [param p] as the face [param face] says it (`brows`: `{color}`), or else its hair's, a little
# darker: "" for the form's own.
static func _brow_color(face: Dictionary, p: Dictionary) -> String:
	if face.get("brows") is Dictionary and (face["brows"] as Dictionary).get("color") is String:
		return String(face["brows"]["color"])
	var hair: Variant = p.get("hair")
	if hair is Dictionary and (hair as Dictionary).get("color") is String:
		return Color(String(hair["color"])).darkened(0.12).to_html(false)
	return ""


# Piece [param p] with its `brows` part colored [param color] ("" leaves it as it is).
static func _browed(p: Dictionary, color: String) -> Dictionary:
	if color.is_empty() or not (p.get("parts") is Array):
		return p
	var out := p.duplicate()
	var parts: Array = []
	for r: Variant in (p["parts"] as Array):
		if r is Dictionary and String((r as Dictionary).get("name", "")) == "brows":
			var row := (r as Dictionary).duplicate()
			row["color"] = color
			parts.append(row)
		else:
			parts.append(r)
	out["parts"] = parts
	return out


## What a piece lays on itself at a place ([constant LAID]): each row's `at` a place, or a LANDMARK - `{"joint": name, "off":
## [x, y, z]}`, that joint's place on this figure moved by `off` centimeters - so paint and binds follow the body as its build
## and measures move it.
const LAID := ["tints", "marks", "binds"]


static func _has_landmarks(p: Dictionary) -> bool:
	for field: String in LAID:
		for row: Variant in (p.get(field, []) as Array if p.get(field) is Array else []):
			if row is Dictionary and (row as Dictionary).get("at") is Dictionary:
				return true
	return false


# Piece [param p] with each landmark it lays a row at ([constant LAID]) made a place on a figure whose names are [param names]:
# one on a joint the figure has none of is left out.
static func _landmarked(p: Dictionary, names: Dictionary) -> Dictionary:
	if not _has_landmarks(p):
		return p
	var out := p.duplicate()
	for field: String in LAID:
		if not (p.get(field) is Array):
			continue
		var rows: Array = []
		for row: Variant in (p[field] as Array):
			if not (row is Dictionary) or not ((row as Dictionary).get("at") is Dictionary):
				rows.append(row)
				continue
			var mark: Dictionary = (row as Dictionary)["at"]
			var j := String(mark.get("joint", ""))
			if not names.has(j + "_x"):
				continue
			var off: Array = mark.get("off", [0, 0, 0]) if mark.get("off") is Array and (mark["off"] as Array).size() >= 3 \
				else [0, 0, 0]
			var r := (row as Dictionary).duplicate()
			r["at"] = [float(names[j + "_x"]) + float(off[0]), float(names[j + "_y"]) + float(off[1]),
				float(names[j + "_z"]) + float(off[2])]
			rows.append(r)
		out[field] = rows
	return out


## Piece [param p] made from its form, on a figure whose names are [param names] ([method names_of]): the piece with `strokes`
## (and the form's own fields where it has none). As it is for a form there is none of.
static func piece_of(p: Dictionary, names: Dictionary) -> Dictionary:
	var f := form(String(p.get("form", "")))
	if f.is_empty():
		return p
	var vars := _vars(f, p, names)
	var out := p.duplicate()
	for k: Variant in (f["piece"] as Dictionary):
		if not out.has(k):
			out[k] = _worked(f["piece"][k], vars)
	# (a figure's own parts, and its hair's, join its form's, one of the same name in its place; their formulas read the form's
	# names)
	var adds: Array = hair_parts(p.get("hair"))
	if p.get("parts") is Array:
		adds.append_array(p["parts"] as Array)
	if not adds.is_empty() and (f["piece"] as Dictionary).get("parts") is Array:
		var joined: Array = _worked(f["piece"]["parts"], vars)
		var own: Array = _compile_value(adds, PackedStringArray(vars.keys()), "parts", PackedStringArray())
		for r: Variant in (_worked(own, vars) as Array):
			var at := -1
			for i in joined.size():
				if r is Dictionary and joined[i] is Dictionary and (joined[i] as Dictionary).get("name") != null \
						and (joined[i] as Dictionary).get("name") == (r as Dictionary).get("name"):
					at = i
			if at >= 0:
				joined[at] = r
			else:
				joined.append(r)
		out["parts"] = joined
	var strokes: Array = []
	for s: Variant in (f["strokes"] as Array):
		strokes.append(_worked(s, vars))
	out["strokes"] = strokes
	return out


## The garments a figure may wear (data/figures/garments.json).
const GARMENTS := "res://data/figures/garments.json"
## The hair styles a head may name (data/figures/hair.json).
const HAIR := "res://data/figures/hair.json"
## The files of styles a piece names one of, by what it names it with: each `{label, blurb, styles}`, a style's rows formulas of
## the figure's names and of the style's own `measures` (rows as a form's are), which a piece sets as it sets a form's.
const STYLES := {"garment": GARMENTS, "hair": HAIR}
## The fields whose words are names, never formulas: a style's measures are not put in for words there.
const WORDS := ["make", "name", "joint", "side", "color", "tip", "chart", "shape", "material", "edges"]
static var _styles := {}          # which -> its styles, by key


## The styles of [param which] (a key of [constant STYLES]), by key, each as its file writes it.
static func styles(which: String) -> Dictionary:
	_lock.lock()
	if not _styles.has(which):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(STYLES[which]))) if STYLES.has(which) \
			else null
		_styles[which] = (got as Dictionary).get("styles", {}) if got is Dictionary else {}
	var out: Dictionary = _styles[which]
	_lock.unlock()
	return out


## The styles of [param which] as a list a writer reads: each its key, its label and blurb, then its measures (each its key, its
## range and default, and its blurb). "" for none.
static func styles_said(which: String) -> String:
	var all := styles(which)
	var lines := PackedStringArray()
	for k: Variant in all:
		var st: Dictionary = all[k]
		lines.append("- `%s` (%s): %s" % [k, String(st.get("label", k)), String(st.get("blurb", ""))])
		if st.get("measures") is Dictionary and not (st["measures"] as Dictionary).is_empty():
			lines.append(_rows_said(st["measures"], "  "))
	return "\n".join(lines)


## Field [param key] of the style piece [param p] wears (`garment`: its style's `piece` row), or else [param default]: where a
## garment's or plate's bones and layer come from when it does not say them.
static func style_field(p: Dictionary, key: String, default: Variant = null) -> Variant:
	if not p.has("garment"):
		return default
	var style: Dictionary = styles("garment").get(String(p["garment"]), {})
	return (style["piece"] as Dictionary).get(key, default) if style.get("piece") is Dictionary else default


## What is wrong with the styles piece [param p] names: a garment or plate (`garment`) or a head's `hair` that is no style, or a
## measure its style has no row for - each said with what there is. [] for none.
static func style_faults(p: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var name := String(p.get("name", "?"))
	if p.has("garment"):
		var key := String(p["garment"])
		var all := styles("garment")
		if not all.has(key):
			out.append("its piece \"%s\" wears the garment \"%s\": there is none - the garments and plates are %s"
				% [name, key, ", ".join(PackedStringArray(all.keys()))])
		else:
			out.append_array(_measure_faults("its piece \"%s\"" % name, key, all[key] as Dictionary, p.get("measures")))
	var hair: Variant = p.get("hair")
	var hair_key := String(hair) if hair is String else String((hair as Dictionary).get("style", "")) if hair is Dictionary \
		else ""
	if not hair_key.is_empty():
		var all := styles("hair")
		if not all.has(hair_key):
			out.append("its piece \"%s\" has the hair \"%s\": there is none - the hair styles are %s"
				% [name, hair_key, ", ".join(PackedStringArray(all.keys()))])
		elif hair is Dictionary:
			out.append_array(_measure_faults("its piece \"%s\"'s hair" % name, hair_key, all[hair_key] as Dictionary,
				(hair as Dictionary).get("measures")))
	return out


# The measures in [param given] that style [param key] ([param style]) has no row for, each said as [param who]'s with the ones
# it has.
static func _measure_faults(who: String, key: String, style: Dictionary, given: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not (given is Dictionary):
		return out
	var rows: Dictionary = style.get("measures", {}) if style.get("measures") is Dictionary else {}
	for k: Variant in (given as Dictionary):
		if not rows.has(k):
			var has := ", ".join(PackedStringArray(rows.keys())) if not rows.is_empty() else "none"
			out.append("%s sets the measure \"%s\": the %s has %s" % [who, k, key, has])
	return out


## Style [param style]'s measures as [param given] (`{key: number}`) sets them: each of its `measures` rows its default where
## not given, held to its `min` and `max`.
static func style_measures(style: Dictionary, given: Variant) -> Dictionary:
	var rows: Dictionary = style.get("measures", {}) if style.get("measures") is Dictionary else {}
	var set: Dictionary = given if given is Dictionary else {}
	var out := {}
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		var v: Variant = set.get(k)
		var x := float(v) if v is float or v is int else float(row.get("default", 0.0))
		out[k] = clampf(x, float(row.get("min", -INF)), float(row.get("max", INF)))
	return out


# [param v] with each of [param consts]' values put in for its name in every formula of it - a `{"formula"}`'s words or a
# maker's own - so a style's rows read its measures; the fields [constant WORDS] names are left as they are.
static func _bound(v: Variant, consts: Dictionary, word: RegEx = null) -> Variant:
	if consts.is_empty():
		return v
	if word == null:
		word = RegEx.create_from_string("[A-Za-z_][A-Za-z_0-9]*")
	if v is String:
		var s := String(v)
		var out := ""
		var at := 0
		for m: RegExMatch in word.search_all(s):
			if consts.has(m.get_string()):
				out += s.substr(at, m.get_start() - at) + "(%.5f)" % float(consts[m.get_string()])
				at = m.get_end()
		return out + s.substr(at) if at > 0 else s
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = v[k] if String(k) in WORDS else _bound(v[k], consts, word)
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_bound(x, consts, word))
		return out
	return v


## Piece [param p] wearing a garment by name (`garment`: a style's key in [constant GARMENTS]): the style's piece fields where
## the piece does not say them, and its `garment` row - or its `plate` row, for a plate - each `{"formula"}` worked on this
## figure's joints ([param names]) and the style's measures as the piece's `measures` set them ([method style_measures]); a
## formula written as plain words is the maker's own, read at each point of it as the maker reads it. The piece as written for a
## style there is none of.
static func garment_piece(p: Dictionary, names: Dictionary) -> Dictionary:
	var style: Dictionary = styles("garment").get(String(p["garment"]), {})
	var consts := style_measures(style, p.get("measures"))
	var maker := "garment" if style.get("garment") is Dictionary else "plate"
	if style.is_empty() or not (style.get(maker) is Dictionary):
		push_error("FigureForm: no garment '%s'" % String(p["garment"]))
		return p
	var known := PackedStringArray(names.keys())
	var faults := PackedStringArray()
	var out := p.duplicate()
	var piece: Dictionary = _bound(style.get("piece", {}) if style.get("piece") is Dictionary else {}, consts)
	for k: Variant in piece:
		if not out.has(k):
			out[k] = _worked(_compile_value(piece[k], known, String(k), faults), names)
	out.erase("garment")
	out[maker] = _worked(_compile_value(_bound(style[maker], consts), known, maker, faults), names)
	if not faults.is_empty():
		push_error("FigureForm: the garment '%s' does not work out: %s" % [String(p["garment"]), str(faults)])
	return out


## The parts hair [param v] adds to a head (a style's key in [constant HAIR], or `{style, color, measures}`), as its style
## writes them with its measures as `measures` sets them ([method style_measures]): a `color` colors its tufts, lighter at their
## tips, and its cap darker. [] for none.
static func hair_parts(v: Variant) -> Array:
	var key := String(v) if v is String else String((v as Dictionary).get("style", "")) if v is Dictionary else ""
	if key.is_empty():
		return []
	var style: Dictionary = styles("hair").get(key, {})
	var given: Variant = (v as Dictionary).get("measures") if v is Dictionary else null
	var parts: Array = _bound((style.get("parts", []) as Array).duplicate(true), style_measures(style, given))
	if v is Dictionary and (v as Dictionary).get("color") is String:
		var c := Color(String(v["color"]))
		for r: Variant in parts:
			if not (r is Dictionary):
				continue
			var row: Dictionary = r
			if String(row.get("make", "")) == "cap":
				row["color"] = c.darkened(0.16).to_html(false)
			else:
				row["color"] = c.to_html(false)
				row["tip"] = c.lightened(0.3).to_html(false)
	return parts


## Piece [param p]'s field [param key] as it is built: its own, or else its form's piece's, or else [param default] - for a reader
## of a piece as written (its `fit`, `bones`, `mirror`, `side`).
static func field(p: Dictionary, key: String, default: Variant = null) -> Variant:
	if p.has(key):
		return p[key]
	var f := form(String(p.get("form", "")))
	return (f["piece"] as Dictionary).get(key, default) if not f.is_empty() else default


## The face piece [param p] (made from a form) brings, its places worked out on a figure whose names are [param names]: the
## form's `face` (its `shapes`, each a face's shape as a figure's face writes one). {} for none.
static func face_of(p: Dictionary, names: Dictionary) -> Dictionary:
	var f := form(String(p.get("form", "")))
	if f.is_empty() or (f["face"] as Dictionary).is_empty():
		return {}
	return _worked(f["face"], _vars(f, p, names))


# Every name form [param f]'s formulas may read for piece [param p] on a figure whose names are [param names]: those, the
# piece's measures, and what is derived from them in order.
static func _vars(f: Dictionary, p: Dictionary, names: Dictionary) -> Dictionary:
	var vars := names.duplicate()
	vars.merge(measures_of(p), true)
	for d: Array in (f["derived"] as Array):
		vars[d[0]] = Formula.run(d[1] as Array, vars)
	return vars


## What a form's formulas may name on figure [param spec]: every joint at rest as `JOINT_x`, `JOINT_y`, `JOINT_z`, its distance
## from its parent joint as `JOINT_from` (a palm's length is `middle_1_l_from`), and `eyeball`.
static func names_of(spec: Dictionary) -> Dictionary:
	var out := {}
	var rest := FigureBody.rest_of(spec.get("joints", {}) as Dictionary)
	for j: Variant in rest:
		var v: Vector3 = rest[j]
		out[String(j) + "_x"] = v.x
		out[String(j) + "_y"] = v.y
		out[String(j) + "_z"] = v.z
		var up := FigureBody.parent_in(String(j), rest)
		out[String(j) + "_from"] = v.distance_to(rest[up] as Vector3) if not up.is_empty() and rest.has(up) else 0.0
	var face: Dictionary = spec.get("face", {}) if spec.get("face") is Dictionary else {}
	var eyes: Dictionary = face.get("eyes", {}) if face.get("eyes") is Dictionary else {}
	out["eyeball"] = float(eyes.get("r", 1.2))
	return out


## What is wrong with form [param name] as written: each formula that does not compile, by where it is. [] for none.
static func faults(name: String) -> PackedStringArray:
	var f := form(name)
	if f.is_empty():
		return PackedStringArray(["there is no form \"%s\"" % name])
	return f.get("faults", PackedStringArray())


# Form [param raw] with every formula compiled against the names it may use, in order: the measures, then each derived name as it
# comes, then (for the strokes) all of them with the joints' and `eyeball`. A formula that does not compile is a fault, and works
# out to 0.
static func _compiled(raw: Dictionary) -> Dictionary:
	var faults := PackedStringArray()
	var measures: Dictionary = raw.get("measures", {}) if raw.get("measures") is Dictionary else {}
	var known := PackedStringArray(measures.keys())
	known.append_array(PackedStringArray(["eyeball"]))
	for j: String in FigureBody.JOINTS:
		for n: String in [j, FigureBody.mirrored(j), j + "_tip", FigureBody.mirrored(j) + "_tip"]:
			for ax: String in ["_x", "_y", "_z", "_from"]:
				if measures.has(n + ax):
					faults.append("measure %s: hides a joint's name" % (n + ax))
				if not known.has(n + ax):
					known.append(n + ax)
	var derived: Array = []
	var dv: Dictionary = raw.get("derived", {}) if raw.get("derived") is Dictionary else {}
	for k: Variant in dv:
		if known.has(String(k)):
			faults.append("derived %s: hides a name it may read (a measure, a joint's or one derived before)" % k)
		var c := Formula.compile(String(dv[k]), known)
		if not bool(c["ok"]):
			faults.append(_fault("derived " + String(k), String(c["error"])))
		derived.append([String(k), c["code"] if bool(c["ok"]) else []])
		known.append(String(k))
	var strokes: Array = []
	var i := 0
	for s: Variant in (raw.get("strokes", []) as Array if raw.get("strokes") is Array else []):
		strokes.append(_compile_value(s, known, "stroke %d" % i, faults))
		i += 1
	var piece: Variant = _compile_value(raw.get("piece", {}) if raw.get("piece") is Dictionary else {}, known, "piece", faults)
	var face: Variant = _compile_value(raw.get("face", {}) if raw.get("face") is Dictionary else {}, known, "face", faults)
	return {"label": raw.get("label", ""), "blurb": raw.get("blurb", ""), "measures": measures, "derived": derived,
		"piece": piece, "face": face, "strokes": strokes, "faults": faults}


# [param v] with each `{"formula": ...}` in it compiled: `{"code": [...]}` in its place.
# A formula's fault at [param at]: its error with the names it knows said as their kinds (they run to every joint's four).
static func _fault(at: String, error: String) -> String:
	return "%s: %s (a form knows its measures, what it derives, eyeball and JOINT_x, JOINT_y, JOINT_z, JOINT_from)" \
		% [at, error.get_slice(" (it knows", 0)]


static func _compile_value(v: Variant, known: PackedStringArray, at: String, faults: PackedStringArray) -> Variant:
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).get("formula") is String:
		var c := Formula.compile(String(v["formula"]), known)
		if not bool(c["ok"]):
			faults.append(_fault(at, String(c["error"])))
		return {"code": c["code"] if bool(c["ok"]) else []}
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _compile_value(v[k], known, at, faults)
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_compile_value(x, known, at, faults))
		return out
	return v


# [param v] with each compiled formula worked out over [param vars].
static func _worked(v: Variant, vars: Dictionary) -> Variant:
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).get("code") is Array:
		return Formula.run(v["code"] as Array, vars)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _worked(v[k], vars)
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_worked(x, vars))
		return out
	return v
