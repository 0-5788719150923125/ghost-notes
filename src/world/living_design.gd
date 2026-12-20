extends RefCounted
class_name LivingDesign

## LivingDesign - one of an episode's living figures ([LivingFigures]) as a card pictures it, shows it whole and has it redrawn:
## the figure of a row as the episode has it ([method figure_of]), its picture, its model acting ([method model]), and its text
## for a conversation about it ([method text_of], [method read]).
##
## A FIGURE REDRAWN IS THE EPISODE'S OWN, kept with how its row is tuned (`figure`, [method PlacedRows.tune], [method
## Distribution.tuned]): the figure's file, which every episode shares, is never written.
##
## The text of a figure that is modeled is all of it, as JSON. One the figure tools made ([MadeFigure]) is told by its colors
## and what is left out of it: its pieces are theirs to change.
##
## Test: tests/world/living_design_unit.gd.

const FIELDS: Array[String] = ["label", "joints", "skin", "worn", "poses", "acts", "does"]
const MADE_FIELDS: Array[String] = ["label", "colors", "without", "does"]
## The longest line a value is written on before it is opened out.
const LINE := 110
## Where its pictures are taken from.
const SIDES := {"side": Vector3(1.0, 0.12, 0.0), "front": Vector3(0.0, 0.12, 1.0), "quarter": Vector3(0.8, 0.45, 0.8)}
const VIEW := Vector2i(720, 560)
## How much of its bounds its small picture is framed to.
const CLOSER := 0.66


## A figure acting by itself, as a 3D view runs a prop's parts ([member PropViewer._rig]).
class ByItself:
	extends RefCounted
	var who: LivingFigures

	func _init(figures: LivingFigures) -> void:
		who = figures

	func moves() -> bool:
		return true

	func pose(t: float) -> void:
		if is_instance_valid(who):
			who.tick(t, 0.0, Vector3.ZERO, LivingFigures.LONG)


## The figure row [param row] is played by, tuned as [param how] (its [method PlacedRows.tuning]) says; "" for none.
static func figure_of(row: Dictionary, how: Dictionary) -> String:
	var own: Variant = how.get("figure")
	return LivingFigures.own(own) if own is Dictionary else String(DataPath.record(row.get("acts")).get("figure", ""))


## What [param key]'s picture is kept by.
static func hash_of(key: String) -> String:
	return "living-" + LivingFigures.digest(key)


## Figure [param key] built, to be pictured or turned: `{node, size, acting}`, {} where it cannot be. On a worker.
static func built(key: String) -> Dictionary:
	var who := LivingFigures.figure(key)
	if who == null or who.mesh == null:
		return {}
	var alone := LivingFigures.alone(key)
	var box := who.mesh.get_aabb()
	# (a long one seen from its side, one that stands from its front)
	alone.basis = Basis(Vector3.UP, deg_to_rad(55.0 if box.size.z > box.size.x else 20.0))
	var node := Node3D.new()
	node.add_child(alone)
	return {"node": node, "size": Transform3D(alone.basis, Vector3.ZERO) * box, "acting": alone}


## Figure [param key] whole, as a 3D view holds one ([method PropViewer.hold]).
static func model(key: String) -> Dictionary:
	var b: Dictionary = await Workers.away(func() -> Dictionary: return built(key), "a living figure", {})
	return PropStudio.model_made(b).merged({"rig": ByItself.new(b["acting"])}) if not b.is_empty() else {}


## Figure [param key]'s picture, taken once and kept; null where none can be taken.
static func picture(key: String) -> Image:
	var h := hash_of(key)
	var have := PropStudio.cached(h)
	if have.is_empty() and PropStudio.can_see():
		var b: Dictionary = await Workers.away(func() -> Dictionary: return built(key), "a living figure's picture", {})
		if not b.is_empty():
			# (framed closer than a prop, for it is seen small)
			var box: AABB = b["size"]
			b["size"] = AABB(box.get_center() - box.size * CLOSER * 0.5, box.size * CLOSER)
			have = await PropStudio.picture_made(b, h, not Settings.is_read_only())
	return have.get("image")


## Pictures of figure [param key] from [constant SIDES], written into [param dir]: their paths.
static func views(key: String, dir: String) -> Array:
	var out: Array = []
	if not PropStudio.can_see():
		return out
	var b: Dictionary = await Workers.away(func() -> Dictionary: return built(key), "a living figure", {})
	if b.is_empty():
		return out
	(b["acting"] as Node3D).basis = Basis.IDENTITY
	var who := LivingFigures.figure(key)
	var studio := PropStudio.new()
	var box := studio.hold_built({"node": b["node"], "size": who.mesh.get_aabb(), "wicks": []})
	DirAccess.make_dir_recursive_absolute(dir)
	for side: String in SIDES:
		var img: Image = await studio.shot(box, SIDES[side], VIEW, "")
		if img != null:
			var path := dir.path_join("figure_%s.png" % side)
			Files.save_image(img, path)
			out.append(path)
	studio.release()
	return out


# --- its text ------------------------------------------------------------------------------------

## Whether figure [param said] is one the figure tools made.
static func is_made(said: Dictionary) -> bool:
	return not DataPath.record(said.get("made")).is_empty()


## Figure [param key] as the text a conversation changes.
static func text_of(key: String) -> String:
	var said := LivingFigures.said(key)
	var out := {}
	for k in (MADE_FIELDS if is_made(said) else FIELDS):
		out[k] = said[k]
	return written(out)


## The pieces of figure [param key] that take a color, `{name, color}` each; none of one that is modeled.
static func pieces_of(key: String) -> Array:
	var said := LivingFigures.said(key)
	var out: Array = []
	for p: Dictionary in DataPath.record(said["made"]).get("pieces", []):
		out.append({"name": String(p.get("name", "")), "color": String(p.get("color", ""))})
	return out


## [param text], the figure of a file [param from] changed, read back: `{kept, fault}` - what an episode keeps of it ([method
## LivingFigures.own]), or why it is none. [param needs] are the acts its row has it do.
static func read(text: String, from: String, needs: Array = []) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return _no("it is not JSON: line %d, %s" % [json.get_error_line() + 1, json.get_error_message()])
	if not json.data is Dictionary:
		return _no("it is not one object")
	var d: Dictionary = json.data
	var base := LivingFigures.said(from)
	var made := is_made(base)
	var fields := MADE_FIELDS if made else FIELDS
	for k: Variant in d:
		if not fields.has(k):
			return _no("it has no \"%s\"" % k)
	for k in fields:
		if not d.has(k):
			return _no("\"%s\" is missing" % k)
		var list := k in ["skin", "worn", "without"]
		if typeof(d[k]) != (TYPE_STRING if k == "label" else TYPE_ARRAY if list else TYPE_DICTIONARY):
			return _no("\"%s\" is not %s" % [k, "text" if k == "label" else "a list" if list else "an object"])
	var acts: Dictionary = base["acts"] if made else d["acts"]
	var why := _made_fault(d, base) if made else _modeled_fault(d)
	if why.is_empty():
		for a: Variant in (d["does"] as Dictionary).keys() + needs:
			if not acts.has(a):
				why = "it has to know the act \"%s\"" % a
		for a: Variant in d["does"]:
			if not _number(d["does"][a]):
				why = "does.%s is not a number" % a
	if why.is_empty() and not made and _goes(base["acts"]) and not _goes(acts):
		why = "one of its acts has to go somewhere (`goes`)"
	if not why.is_empty():
		return _no(why)
	return {"kept": {"from": from, "text": text}, "fault": ""}


static func _no(why: String) -> Dictionary:
	return {"kept": {}, "fault": why}


static func _goes(acts: Dictionary) -> bool:
	return acts.values().any(func(a: Dictionary) -> bool: return float(a.get("goes", 0.0)) > 0.0)


static func _made_fault(d: Dictionary, base: Dictionary) -> String:
	var names: Array = (DataPath.record(base["made"]).get("pieces", []) as Array).map(
		func(p: Dictionary) -> String: return String(p.get("name", "")))
	for k: Variant in (d["colors"] as Dictionary).keys() + (d["without"] as Array):
		if not names.has(k):
			return "it has no piece \"%s\"" % k
	for k: Variant in d["colors"]:
		if not _color(d["colors"][k]):
			return "colors.%s is not a color, \"#rrggbb\"" % k
	return ""


static func _modeled_fault(d: Dictionary) -> String:
	var joints := {}
	for nm: String in d["joints"]:
		var j: Variant = d["joints"][nm]
		if not j is Array or (j as Array).size() != 4 or not j[0] is String or not _numbers((j as Array).slice(1), 3):
			return "joints.%s is not [parent, x, y, z]" % nm
		if not (j[0] as String).is_empty() and not joints.has(j[0]):
			return "joints.%s hangs from \"%s\", which is not before it" % [nm, j[0]]
		if joints.is_empty() != (j[0] as String).is_empty():
			return "joints.%s: the first joint, and only that one, hangs from none" % nm
		joints[nm] = true
		if nm.ends_with("_r"):
			joints[nm.trim_suffix("_r") + "_l"] = true
	if joints.size() < 2:
		return "it has no joints"
	if (d["skin"] as Array).is_empty() and (d["worn"] as Array).is_empty():
		return "it has no skin"
	for i in (d["skin"] as Array).size():
		var s: Variant = d["skin"][i]
		if not s is Dictionary or not (s as Dictionary).get("strokes") is Array:
			return "skin %d has no strokes" % (i + 1)
		var why := _part_fault({"shape": "sculpt", "strokes": s["strokes"]}, s)
		if not why.is_empty():
			return "skin %d: %s" % [i + 1, why]
	for i in (d["worn"] as Array).size():
		var w: Variant = d["worn"][i]
		if not w is Dictionary or not joints.has((w as Dictionary).get("joint")) \
			or not (w as Dictionary).get("part") is Dictionary:
			return "worn %d needs a joint there is, and a part" % (i + 1)
		var why := _part_fault(w["part"], w)
		if not why.is_empty():
			return "worn %d: %s" % [i + 1, why]
	return _acting_fault(d, joints)


static func _acting_fault(d: Dictionary, joints: Dictionary) -> String:
	for nm: String in d["poses"]:
		if not d["poses"][nm] is Dictionary:
			return "poses.%s is not an object" % nm
		for k: String in d["poses"][nm]:
			var v: Variant = d["poses"][nm][k]
			if not (_number(v) if k in ["roll", "lift"] else joints.has(k) and _numbers(v, 3)):
				return "poses.%s.%s is no joint's [x, y, z]" % [nm, k]
	if (d["acts"] as Dictionary).is_empty():
		return "it has no acts"
	for nm: String in d["acts"]:
		var a: Variant = d["acts"][nm]
		if not a is Dictionary or not (a as Dictionary).get("poses", []) is Array \
			or not (a as Dictionary).get("moves", []) is Array:
			return "acts.%s is not an act" % nm
		if (a as Dictionary).has("poses") and (a["poses"] as Array).is_empty():
			return "acts.%s has no pose" % nm
		for p: Variant in (a as Dictionary).get("poses", []):
			if p != "stand" and not (d["poses"] as Dictionary).has(p):
				return "acts.%s: there is no pose \"%s\"" % [nm, p]
		for m: Variant in (a as Dictionary).get("moves", []):
			if not m is Dictionary or not joints.has((m as Dictionary).get("joint")) \
				or not _numbers((m as Dictionary).get("by"), 3):
				return "acts.%s: a move needs a joint there is, and `by` [x, y, z]" % nm
			for k: String in ["every", "at", "rests"]:
				if not _number((m as Dictionary).get(k, 0.0)):
					return "acts.%s: a move's %s is not a number" % [nm, k]
		for k: String in ["every", "goes"]:
			if not _number((a as Dictionary).get(k, 0.0)):
				return "acts.%s.%s is not a number" % [nm, k]
	return ""


static func _part_fault(part: Dictionary, said: Dictionary) -> String:
	if said.has("color") and not _color(said["color"]):
		return "its color is not \"#rrggbb\""
	for k: String in ["hair", "gloss", "glow", "blend", "give", "fine"]:
		if not _number(said.get(k, 0.0)):
			return "its %s is not a number" % k
	if not said.get("spots", []) is Array:
		return "its spots are not a list"
	for s: Variant in said.get("spots", []):
		if not s is Dictionary or not _numbers((s as Dictionary).get("at"), 3) or not _color((s as Dictionary).get("color")) \
				or not (_number((s as Dictionary).get("r")) or _numbers((s as Dictionary).get("r"), 3)) \
				or not _number((s as Dictionary).get("much", 1.0)):
			return "a spot is `{at: [x, y, z], r, color}`"
		for r: Variant in s["r"] if s["r"] is Array else [s["r"]]:
			if float(r) <= 0.0:
				return "a spot's r is above 0"
	var safe := Props.sanitize({"things": [{"name": "part", "parts": [part.merged({"material": "m"})]}],
		"materials": {"m": {"kind": "painted", "color": "#ffffff"}}}, ["#ffffff"])
	return "it cannot be built" if (safe.get("things", []) as Array).is_empty() else ""


static func _number(v: Variant) -> bool:
	return v is float or v is int


static func _numbers(v: Variant, n: int) -> bool:
	return v is Array and (v as Array).size() == n and (v as Array).all(_number)


static func _color(v: Variant) -> bool:
	return v is String and Color.html_is_valid(v)


## [param v] as JSON to be read and changed a line at a time: each value on one line where it fits, opened out where it does not.
static func written(v: Variant, under := "") -> String:
	var flat := _flat(v)
	if under.length() + flat.length() <= LINE or not (v is Dictionary or v is Array):
		return flat
	var more := under + "\t"
	var out := PackedStringArray()
	if v is Dictionary:
		for k: Variant in v:
			out.append("%s%s: %s" % [more, JSON.stringify(String(k)), written(v[k], more)])
		return "{\n%s\n%s}" % [",\n".join(out), under]
	for one: Variant in v:
		out.append(more + written(one, more))
	return "[\n%s\n%s]" % [",\n".join(out), under]


static func _flat(v: Variant) -> String:
	if v is Dictionary:
		return "{%s}" % ", ".join(PackedStringArray((v as Dictionary).keys().map(
			func(k: Variant) -> String: return "%s: %s" % [JSON.stringify(String(k)), _flat(v[k])])))
	if v is Array:
		return "[%s]" % ", ".join(PackedStringArray((v as Array).map(_flat)))
	# (a whole number without its point, and none finer than a figure is drawn)
	return String.num(v, 4).trim_suffix(".0") if v is float else JSON.stringify(v)
