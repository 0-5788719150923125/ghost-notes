extends RefCounted
class_name FigureForm

## FigureForm - a figure's piece made from measures (data/figures/forms/NAME.json): a form is a piece written once as sculpt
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
	var lines := PackedStringArray()
	for k: Variant in (f["measures"] as Dictionary):
		var row: Dictionary = f["measures"][k]
		lines.append("- `%s` (%s to %s, %s): %s" % [k, str(row.get("min", "")), str(row.get("max", "")),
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
			or _has_landmarks(p as Dictionary)))
	if not any:
		return spec
	var out := spec.duplicate()
	var names := names_of(spec)
	var made: Array = []
	var face: Dictionary = (spec["face"] as Dictionary).duplicate() if spec.get("face") is Dictionary else {}
	var shapes: Dictionary = (face["shapes"] as Dictionary).duplicate() if face.get("shapes") is Dictionary else {}
	for p: Variant in pieces:
		if p is Dictionary and (p as Dictionary).has("form") and not (p as Dictionary).has("strokes"):
			made.append(_landmarked(piece_of(p as Dictionary, names), names))
			# (the face's shapes the form writes, where the figure's face writes none of that name)
			var own: Dictionary = face_of(p as Dictionary, names).get("shapes", {})
			for k: Variant in own:
				if not shapes.has(k):
					shapes[k] = own[k]
		elif p is Dictionary and _has_landmarks(p as Dictionary):
			made.append(_landmarked(p as Dictionary, names))
		else:
			made.append(p)
	out["pieces"] = made
	if not shapes.is_empty():
		face["shapes"] = shapes
		out["face"] = face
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
	var strokes: Array = []
	for s: Variant in (f["strokes"] as Array):
		strokes.append(_worked(s, vars))
	out["strokes"] = strokes
	return out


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


## What a form's formulas may name on figure [param spec]: every joint at rest as `JOINT_x`, `JOINT_y`, `JOINT_z`, and `eyeball`.
static func names_of(spec: Dictionary) -> Dictionary:
	var out := {}
	var rest := FigureBody.rest_of(spec.get("joints", {}) as Dictionary)
	for j: Variant in rest:
		var v: Vector3 = rest[j]
		out[String(j) + "_x"] = v.x
		out[String(j) + "_y"] = v.y
		out[String(j) + "_z"] = v.z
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
			for ax: String in ["_x", "_y", "_z"]:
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
# A formula's fault at [param at]: its error with the names it knows said as their kinds (they run to every joint's three).
static func _fault(at: String, error: String) -> String:
	return "%s: %s (a form knows its measures, what it derives, eyeball and JOINT_x, JOINT_y, JOINT_z)" \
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
