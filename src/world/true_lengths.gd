extends RefCounted
class_name TrueLengths

## TrueLengths - the one door between what a place is written in and what it is drawn in (next/true_size.md). A place's file
## (`distributions.json`, `place.json`) says how large the place is in life, `world.scale` - how many true meters one meter of its
## model stands for, 100 a town at one to a hundred - and every length in it is then a TRUE one, in meters. What draws it works in
## the model's own centimeters: [method read] hands them over, and nothing past this door knows a scale.
##
## AT 100 A CENTIMETER OF THE MODEL IS A METER, so the numbers are the same on both sides. A file that names no scale is in its
## model's centimeters as it stands; one set in another place ([SharedPlace]) and naming none is in that place's.
##
## Which numbers are lengths is said where each is declared: a field of the type `centimeters` or `meters`, or one whose row has
## `length` (true: worked in centimeters; "m": in meters) - every number in it is one. A land's, a sky's and a law's names say
## theirs in lists of their own ([constant LAND], [constant SkyField.LENGTHS], [constant Distribution.LENGTHS]). A
## row's bounds and its default are the model's, and so grow with the scale.
##
## A law's formulas are written again for the other unit ([Resized]). Pure.
##
## Test: tests/world/true_lengths_unit.gd.

## How far a term its author named may be from a bare number: each is one or a length, whichever leaves the law plainest.
const PASSES := 3


## What of a land's words ([Landform]) is a length: its own, then each part's.
const LAND := {"": ["height", "size", "flat", "reach"], "beyond": ["height", "size", "from", "full", "summit"],
	"mounds": ["at", "size", "height"], "torn": ["at", "size", "deep", "piece", "up", "thick", "hill"],
	"paint": ["broad", "gather", "high_from", "path_width", "field_size", "field_from", "field_to"],
	"rims": ["height", "wide", "size", "long"], "water": ["level", "murk", "swell"], "grounds": ["at", "size"]}


## What a place says of an Environment element of a kind with true lengths ([constant Surroundings.STAGE]): its `seen` key, the
## kind.
const SHOWN := {"clouds": "cumulus", "fireworks": "fireworks", "city_lights": "city_lights"}


## The place file at [param path] as it is drawn: its lengths in its model's centimeters. Null for none.
static func read(path: String) -> Variant:
	var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return drawn(file, path.get_base_dir())


## Place [param file] (parsed, as written) as it is drawn; [param dir] its episode's folder, where what it is set in is found.
static func drawn(file: Variant, dir := "") -> Variant:
	var scale := scale_of(file, dir)
	return file if scale == 0.0 else _turned(file, scale, false)


## Place [param file] as it is drawn, written in true lengths at [param scale].
static func written(file: Dictionary, scale: float) -> Dictionary:
	var out: Dictionary = _turned(file, scale, true)
	var world := DataPath.record(out.get("world")).duplicate()
	world["scale"] = scale
	out["world"] = world
	return out


## How many true meters one meter of the model of [param file] stands for: its own `world.scale`, else that of the place it is set
## in, the folder [param dir] its episode's; 0 where nothing says.
static func scale_of(file: Variant, dir := "", deep := 0) -> float:
	if not file is Dictionary:
		return 0.0
	var own: Variant = DataPath.record((file as Dictionary).get("world")).get("scale")
	if Schema.is_number(own) and float(own) > 0.0:
		return float(own)
	var set_in: Variant = (file as Dictionary).get("set_in")
	if dir.is_empty() or deep > 2 or not set_in is Dictionary:
		return 0.0
	var there := dir
	var name := SharedPlace.DRAWN
	if (set_in as Dictionary).get("drawn", false) != true:
		there = dir.get_base_dir().path_join(str(int((set_in as Dictionary).get("episode", 0))))
		name = "distributions.json"
	var path := there.path_join(name)
	var base: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return scale_of(base, there, deep + 1)


## The scale of the episode in the folder [param dir], 0 where it has no place or its place says none.
static func scale_in(dir: String) -> float:
	for name: String in ["distributions.json", SharedPlace.DRAWN]:
		var path := dir.path_join(name)
		if not dir.is_empty() and FileAccess.file_exists(path):
			return scale_of(JSON.parse_string(FileAccess.get_file_as_string(path)), dir)
	return 0.0


# `file` with every length in it turned over, to the model's (`back` false) or to true meters.
static func _turned(file: Dictionary, scale: float, back: bool) -> Dictionary:
	# (how many times itself a number worked in centimeters becomes, and one worked in meters)
	var cm := scale / 100.0 if back else 100.0 / scale
	return _place(file, cm, cm * (100.0 if back else 0.01), back)


static func _place(file: Dictionary, cm: float, m: float, back: bool) -> Dictionary:
	var out: Dictionary = _walked(file, Distribution.SCHEMA, cm, m)
	if out.get("distributions") is Array:
		out["distributions"] = (out["distributions"] as Array).map(func(row: Variant) -> Variant:
			return _row(row, file, cm, m, back) if row is Dictionary else row)
	if out.get("routines") is Array:
		out["routines"] = (out["routines"] as Array).map(func(run: Variant) -> Variant:
			if not run is Dictionary or not (run as Dictionary).get("with") is Dictionary:
				return run
			var now := (run as Dictionary).duplicate()
			now["with"] = routine(String(now.get("use", "")), now["with"], cm, m)
			return now)
	if out.get("through") is Dictionary:
		out["through"] = _place(out["through"], cm, m, back)
	if out.get("seen") is Dictionary:
		out["seen"] = _seen(out["seen"], cm, m)
	return out


## Numbers [param with] of routine [param use] turned over: [param cm] times one worked in centimeters, [param m] in meters.
static func routine(use: String, with: Dictionary, cm: float, m: float) -> Dictionary:
	if not Data.keys("routines").has(use):
		return with
	return _walked(with, {"type": "record", "fields": Routines.fields_of(String(Routines.row(use)["does"]))}, cm, m)


## How a hand has the routines of [param file], drawn ([param tuned], [constant Routines.TUNED]: their numbers true lengths, as
## they are kept), as they are run in its model.
static func tuned(tuned: Dictionary, file: Variant) -> Dictionary:
	if tuned.is_empty() or not file is Dictionary:
		return tuned
	var scale := scale_of(file)
	var by := 100.0 / scale if scale > 0.0 else 1.0
	var out := tuned.duplicate()
	for run in Routines.runs_of(file, tuned):
		var mine := DataPath.record(tuned.get(run.key))
		if mine.get("with") is Dictionary:
			out[run.key] = mine.merged({"with": routine(run.use, mine["with"], by, by * 0.01)}, true)
	return out


## Rows [param fields] ([SchemaForm]'s) of what is worked in a place's model as a form shows them, in its true lengths at [param
## scale] (0: as at 100): each length a `length`, its bounds and default as many times larger as the place is than its model.
static func shown(fields: Dictionary, scale: float) -> Dictionary:
	var cm := scale / 100.0 if scale > 0.0 else 1.0
	var out := {}
	for k: String in fields:
		var f: Dictionary = fields[k]
		var unit := worked_in(f)
		out[k] = f
		if unit.is_empty():
			continue
		var by := cm * (1.0 if unit == "cm" else 100.0)
		var now := Types.resolve(f)
		for b: String in ["default", "min", "max", "step"]:
			if now.has(b) and now[b] != null:
				now[b] = times(now[b], by)
		if String(now.get("control", "")) == "number":
			now["type"] = "length"
			now["meters"] = 1.0
			now.erase("suffix")
		out[k] = now
	return out


static func _row(row: Dictionary, file: Dictionary, cm: float, m: float, back: bool) -> Dictionary:
	var out := row.duplicate()
	var by := lengths_of(row, file, cm)
	if row.get("layout") is Dictionary:
		var lay: Dictionary = _walked(row["layout"], Layouts.SHAPES, cm, m)
		if lay.get("where") is String and String(lay.get("use", "")) == "grown":
			lay["where"] = Resized.formula(String(lay["where"]), by)
		if lay.get("how") is Dictionary:
			lay["how"] = _walked(lay["how"], LineNet.FIELDS, cm, m)
		out["layout"] = lay
	# A THING IS DRAWN IN CENTIMETERS: at `size` 1 a copy is as large as it is drawn in the model's lengths, and life size in true
	# ones. Where the law says how wide, deep or tall a copy is its `size` is times that, and what is left to the thing's own
	# drawing goes by the row's `unit`.
	var terms: Array = row["law"] if row.get("law") is Array else []
	var said := PackedStringArray(terms.map(func(t: Variant) -> String: return String(DataPath.record(t).get("name", ""))))
	var says := int(said.has("w")) + int(said.has("d")) + int(said.has("h"))
	var strung := String(DataPath.record(row.get("layout")).get("use", "")) == "strung"
	if row.has("law"):
		out["law"] = law(terms, by, cm, m if says == 0 else 1.0)
	if strung:
		return out
	if says == 0 and not said.has("size") and not Resized.is_one(m):
		out["law"] = (out["law"] as Array if out.get("law") is Array else []) \
			+ [{"name": "size", "formula": Measure.number(Measure.rounded(m))}]
	elif says in [1, 2]:
		# (a place's file that names no unit has the rest go in proportion to what the law says, the model's 0)
		out["unit"] = Measure.rounded(float(row.get("unit", 1.0 if back else 0.0)) * m)
		if not back and Resized.is_one(out["unit"]):
			out.erase("unit")
	return out


## The names a law of [param row] is handed that are lengths, each [param cm] times what it was: those every point has, its
## layout's, and each course's of [param file].
static func lengths_of(row: Dictionary, file: Dictionary, cm: float) -> Dictionary:
	var by := {}
	for k: String in Distribution.LENGTHS:
		by[k] = cm
	var lay := DataPath.record(row.get("layout"))
	var said: Dictionary = (Layouts.REGISTRY.get(String(lay.get("use", "")), {}) as Dictionary).get("names", {})
	for k: String in Layouts.LENGTHS:
		if said.has(k):
			by[k] = cm
	for c: Variant in file.get("courses", []) if file.get("courses") is Array else []:
		by[String(DataPath.record(c).get("key", ""))] = cm
		by[String(DataPath.record(c).get("key", "")) + "_at"] = cm
	return by


## Law [param terms] with its names [param by] times what they were, its own lengths ([constant Distribution.READ_LENGTHS]) to be
## [param cm] times theirs and its `size` [param size] times. A term its author named is a length or a bare number, whichever
## leaves the law with fewest numbers written into it. A term that does not read is left as it is: the law's own check says what
## is wrong.
static func law(terms: Array, by: Dictionary, cm: float, size := 1.0) -> Array:
	if Resized.is_one(cm) and Resized.is_one(size):
		return terms
	var texts: Array = []
	var names: Array[String] = []
	var said := {}
	for t: Variant in terms:
		names.append(String(DataPath.record(t).get("name", "")))
		texts.append(String(DataPath.record(t).get("formula", "")))
		said[names.back()] = true
	# (a term named as a constant is that term in the whole law, never the constant: [method Distribution.law_terms])
	var safe := {}
	for nm: String in said:
		if Formula.CONSTANTS.has(nm):
			safe[nm] = "own_" + nm
	for i in texts.size():
		for nm: String in safe:
			texts[i] = RegEx.create_from_string("\\b%s\\b" % nm).sub(texts[i], safe[nm], true)
	var of := by.duplicate()
	var free: Array[int] = []
	for i in names.size():
		var nm: String = safe.get(names[i], names[i])
		of[nm] = cm if Distribution.READ_LENGTHS.has(names[i]) else size if names[i] == "size" else 1.0
		of["was_" + nm] = of[nm]
		if not Distribution.READS.has(names[i]) and not names[i].begins_with("paint_"):
			free.append(i)
	var costs: Array[int] = []
	for i in names.size():
		costs.append(_cost(texts, names, safe, of, i))
	free.reverse()
	for _pass in PASSES:
		var moved := false
		for i in free:
			var nm: String = safe.get(names[i], names[i])
			var was: float = of[nm]
			var readers: Array[int] = [i]
			for j in names.size():
				if j != i and (Formula.names_in(texts[j]).has(nm) or Formula.names_in(texts[j]).has("was_" + nm)):
					readers.append(j)
			var before := 0
			for j in readers:
				before += costs[j]
			of[nm] = 1.0 if was != 1.0 else cm
			of["was_" + nm] = of[nm]
			var now := {}
			var after := 0
			for j in readers:
				now[j] = _cost(texts, names, safe, of, j)
				after += int(now[j])
			if after < before or after == before and was != 1.0:
				for j: int in now:
					costs[j] = now[j]
				moved = moved or after < before
			else:
				of[nm] = was
				of["was_" + nm] = was
		if not moved:
			break
	var out: Array = []
	for i in terms.size():
		if not terms[i] is Dictionary:
			out.append(terms[i])
			continue
		var t: Dictionary = (terms[i] as Dictionary).duplicate()
		var text := Resized.formula(texts[i], of, float(of[safe.get(names[i], names[i])]))
		if text.is_empty():
			out.append(t)
			continue
		for nm: String in safe:
			text = RegEx.create_from_string("\\b%s\\b" % safe[nm]).sub(text, nm, true)
		t["formula"] = text
		out.append(t)
	return out


static func _cost(texts: Array, names: Array[String], safe: Dictionary, of: Dictionary, i: int) -> int:
	return Resized.cost(texts[i], of, float(of[safe.get(names[i], names[i])]))


static func _seen(seen: Dictionary, cm: float, m: float) -> Dictionary:
	var out := seen.duplicate()
	if seen.get("land") is Dictionary:
		out["land"] = land(seen["land"], cm)
	if seen.get("sky") is Dictionary:
		out["sky"] = _listed(seen["sky"], SkyField.LENGTHS, cm)
		var later: Variant = (seen["sky"] as Dictionary).get("later")
		if later is Dictionary or later is Array:
			out["sky"]["later"] = SkyField.changes_in(later).map(func(l: Variant) -> Dictionary:
				return _listed(l, SkyField.LENGTHS, cm))
	for k: String in SHOWN:
		if seen.get(k) is Dictionary:
			out[k] = _walked(seen[k], {"type": "record", "fields": Surroundings.fields_of(SHOWN[k])}, cm, m)
	if seen.get("air") is Dictionary:
		out["air"] = air(seen["air"], cm, m)
	return out


## Land [param said] ([Landform]) turned over.
static func land(said: Dictionary, cm: float) -> Dictionary:
	var out := _listed(said, LAND[""], cm)
	for part: String in LAND:
		if not part.is_empty() and said.has(part):
			var of: Array = LAND[part]
			if said[part] is Array:
				out[part] = (said[part] as Array).map(func(d: Variant) -> Variant:
					return _listed(d, of, cm) if d is Dictionary else d)
			elif said[part] is Dictionary:
				out[part] = _listed(said[part], of, cm)
	return out


## Tiers of air [param said] ([AirField]) turned over: whatever is written under an element's kind, its fields'.
static func air(said: Variant, cm: float, m: float) -> Variant:
	if said is Array:
		return (said as Array).map(func(v: Variant) -> Variant: return air(v, cm, m))
	if not said is Dictionary:
		return said
	var out := {}
	for k: Variant in said:
		out[k] = _walked(said[k], {"type": "record", "fields": Surroundings.fields_of(k)}, cm, m) \
			if k is String and Surroundings.KINDS.has(k) and said[k] is Dictionary else air(said[k], cm, m)
	return out


static func _listed(d: Dictionary, lengths: Array, by: float) -> Dictionary:
	var out := d.duplicate(true)
	for k: Variant in lengths:
		if out.has(k):
			out[k] = times(out[k], by)
	return out


## The unit a row's numbers are worked in where they are lengths: "cm", "m", or "" where they are none.
static func worked_in(shape: Dictionary) -> String:
	if shape.has("length"):
		return "m" if str(shape["length"]) == "m" else "cm" if shape["length"] else ""
	var rows := Types.rows()
	var t := String(shape.get("type", ""))
	while rows.has(t):
		if t in ["centimeters", "length", "meters"]:
			return "m" if t == "meters" else "cm"
		t = String((rows[t] as Dictionary).get("is", ""))
	return ""


static func _walked(v: Variant, shape: Dictionary, cm: float, m: float) -> Variant:
	var unit := worked_in(shape)
	if not unit.is_empty():
		return times(v, cm if unit == "cm" else m)
	if v is Dictionary and Schema._is_record(shape):
		var fields := Schema._fields_of(v, shape)
		var out := {}
		for k: Variant in v:
			out[k] = _walked(v[k], fields[k], cm, m) if fields.has(k) else v[k]
		return out
	if shape.get("of") is Dictionary:
		if v is Array:
			return (v as Array).map(func(x: Variant) -> Variant: return _walked(x, shape["of"], cm, m))
		if v is Dictionary:
			var out := {}
			for k: Variant in v:
				out[k] = _walked(v[k], shape["of"], cm, m)
			return out
	return v


## Every number in [param v] [param by] times what it was: one, a list or a map of them, a range written `lo..hi`.
static func times(v: Variant, by: float) -> Variant:
	if Resized.is_one(by):
		return v
	if v is int or v is float:
		return Measure.rounded(float(v) * by)
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return times(x, by))
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = times(v[k], by) if not v[k] is bool else v[k]
		return out
	if v is String and (v as String).contains(".."):
		var ends := (v as String).split("..")
		if ends.size() == 2 and ends[0].is_valid_float() and ends[1].is_valid_float():
			return "%s..%s" % [Measure.number(Measure.rounded(ends[0].to_float() * by)),
				Measure.number(Measure.rounded(ends[1].to_float() * by))]
	return v
