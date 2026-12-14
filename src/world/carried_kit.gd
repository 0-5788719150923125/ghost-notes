extends RefCounted
class_name CarriedKit

## CarriedKit - what a character carries or wears on its body, as plain shapes on its stand-in (data/figures/carried.json), so
## every guide a painter paints it over - the turnaround, a model, the pose sheets, the heads its mouths are painted on - shows
## each thing where it is, on its side and pointing its way, in every turn and pose. A kit is a list of `{thing, side, head}`:
## `thing` a row, `side` the character's own "left" or "right" (where the row is `sided`), `head` one of a long one's `heads`.
##
## It is read from what is written of a character by a writer (rules/cartoon/carried.md `read`, [method prompt], [method
## from_reply]) and kept in the library by those words ([method kept_for], [method keep]): the same words carry the same things
## wherever they are drawn. The same writer reads how the character is built - how many heads tall, how long its legs, how wide
## ([method build_from_reply], [method FigureFit.written]) - kept beside the kit ([method build_for]), so every stand-in it is
## painted over is built to its proportions; words kept before builds were read are read again. [method worn] puts a kit's pieces
## on a stand-in's spec before it is fitted ([FigureFit]) and built ([FigureBuild]); [method told] is the kit said plainly, for a
## painter's brief and its art director.
##
## Test: tests/world/carried_kit_unit.gd.

const FILE := "res://data/figures/carried.json"
## Where kits read from words are kept, one file a character's words (`<sha>.json`).
const KEPT := "user://library/carried"
## The most things one character carries.
const MOST := 6
## What every piece of a kit is named after.
const PREFIX := "carried_"
const SIDES := ["left", "right"]


## The rows, by thing.
static func rows() -> Dictionary:
	var got: Variant = Files.held(FILE, _parsed)
	return (got as Dictionary).get("things", {}) if got is Dictionary else {}


## The color every carried shape is drawn in.
static func color() -> String:
	var got: Variant = Files.held(FILE, _parsed)
	return String((got as Dictionary).get("color", "#8a8d96")) if got is Dictionary else "#8a8d96"


static func _parsed(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


## Why [param kit] is not a kit: "" where every entry is a known thing, on a side where it has one, with a head it has.
static func why_not(kit: Variant) -> String:
	if not (kit is Array):
		return "a kit is a list"
	var all := rows()
	for e: Variant in kit:
		if not (e is Dictionary):
			return "each thing carried is {thing, side, head}"
		var d: Dictionary = e
		var thing := String(d.get("thing", ""))
		if not all.has(thing):
			return "no such thing to carry: \"%s\" (%s)" % [thing, ", ".join(PackedStringArray(all.keys()))]
		var row: Dictionary = all[thing]
		if bool(row.get("sided", false)) and not String(d.get("side", "")) in SIDES:
			return "%s needs a side: left or right, not \"%s\"" % [thing, String(d.get("side", ""))]
		var heads: Dictionary = row.get("heads", {})
		if d.has("head") and not String(d["head"]).is_empty() and not heads.has(String(d["head"])):
			return "%s has no head \"%s\" (%s)" % [thing, String(d["head"]),
				", ".join(PackedStringArray(heads.keys())) if not heads.is_empty() else "none"]
	return ""


## [param kit] as it is drawn: each entry a known thing, its side "left" or "right" (left where it has none), its head where it
## has one (its first where it names none), one of each thing on each side, at most [constant MOST]; what is not known left out.
static func sanitized(kit: Variant) -> Array:
	var out: Array = []
	if not (kit is Array):
		return out
	var all := rows()
	var seen := {}
	for e: Variant in kit:
		if not (e is Dictionary) or out.size() >= MOST:
			continue
		var d: Dictionary = e
		var thing := String(d.get("thing", ""))
		if not all.has(thing):
			continue
		var row: Dictionary = all[thing]
		var side := String(d.get("side", "left")) if bool(row.get("sided", false)) else ""
		if bool(row.get("sided", false)) and not side in SIDES:
			side = "left"
		if seen.has(thing + side):
			continue
		seen[thing + side] = true
		var one := {"thing": thing}
		if not side.is_empty():
			one["side"] = side
		var heads: Dictionary = row.get("heads", {})
		if not heads.is_empty():
			var head := String(d.get("head", ""))
			one["head"] = head if heads.has(head) else String(heads.keys()[0])
		out.append(one)
	return out


## The stand-in's pieces for [param kit] ([method sanitized]): each thing's strokes (and its head's), on its own left as written
## or mirrored onto its right, in [method color], named [constant PREFIX] + the thing (+ `_r` on the right).
static func pieces(kit: Array) -> Array:
	var all := rows()
	var out: Array = []
	for e: Dictionary in sanitized(kit):
		var row: Dictionary = all[String(e["thing"])]
		var strokes: Array = (row.get("strokes", []) as Array).duplicate(true)
		if e.has("head"):
			strokes.append_array((((row.get("heads", {}) as Dictionary).get(String(e["head"]), {}) as Dictionary)
				.get("strokes", []) as Array).duplicate(true))
		var p := {"name": PREFIX + String(e["thing"]), "fit": String(row.get("fit", "body")), "bones": row.get("bones", []),
			"blend": float(row.get("blend", 30.0)), "color": color(), "strokes": strokes}
		out.append(FigureBuild.mirrored_piece(p) if String(e.get("side", "")) == "right" else p)
	return out


## Stand-in [param spec] (as [method FigureFit.mannequin] gives it) carrying [param kit]: a new spec, its pieces after the body's.
static func worn(spec: Dictionary, kit: Array) -> Dictionary:
	var out := spec.duplicate(true)
	var list: Array = out.get("pieces", [])
	list.append_array(pieces(kit))
	out["pieces"] = list
	out["carries"] = sanitized(kit)
	return out


## Whether piece [param p] of a spec is a carried thing.
static func is_carried(p: Dictionary) -> bool:
	return String(p.get("name", "")).begins_with(PREFIX)


## The names of [param spec]'s carried pieces worn on the head (`fit` head): what shows round a head drawn alone.
static func on_head(spec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for p: Variant in spec.get("pieces", []):
		if p is Dictionary and is_carried(p as Dictionary) and String((p as Dictionary).get("fit", "")) == "head":
			out.append(String((p as Dictionary)["name"]))
	return out


## The things of [param kit] worn on the head (`fit` head), [method sanitized].
static func on_head_of(kit: Array) -> Array:
	var all := rows()
	return sanitized(kit).filter(func(e: Dictionary) -> bool:
		return String((all[String(e["thing"])] as Dictionary).get("fit", "")) == "head")


## The outermost points of [param spec]'s carried pieces in a pose: each stroke's ends grown by its thickness (or its ball's size)
## along every axis, at rest, then carried by its first bone's frame - [param rest] the joints at rest, [param f] their frames in
## the pose ([method FigureBody.frames]). Centimeters.
static func posed_points(spec: Dictionary, rest: Dictionary, f: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Variant in spec.get("pieces", []):
		if not (p is Dictionary) or not is_carried(p as Dictionary):
			continue
		var bones: Array = (p as Dictionary).get("bones", [])
		var bone := String(bones[0]) if not bones.is_empty() else ""
		if not (f.has(bone) and rest.has(bone)):
			continue
		var t: Transform3D = f[bone]
		var at: Vector3 = rest[bone]
		for sd: Dictionary in (p as Dictionary).get("strokes", []):
			for a: Array in sd.get("points", []):
				var c := Vector3(float(a[0]), float(a[1]), float(a[2]))
				var half := Vector3.ONE * (float(a[3]) if a.size() >= 4 else 0.0)
				if sd.get("size") is Array:
					var z: Array = sd["size"]
					half = Vector3(float(z[0]), float(z[1]), float(z[2])) * 0.5
				for d: Vector3 in [Vector3(half.x, 0, 0), Vector3(-half.x, 0, 0), Vector3(0, half.y, 0), Vector3(0, -half.y, 0),
						Vector3(0, 0, half.z), Vector3(0, 0, -half.z)]:
					out.append(t.origin + t.basis * (c + d - at))
	return out


## [param kit] said plainly, one thing to a line, for a painter's brief (rules/cartoon/carried.md `told`, by its key); ""
## for none.
static func told(kit: Array) -> String:
	var lines := PackedStringArray()
	for e: Dictionary in sanitized(kit):
		lines.append("- " + Rules.say("cartoon/carried.told", {String(e["thing"]): true, "side": String(e.get("side", "")),
			"head": String(e.get("head", ""))}))
	return "\n".join(lines)


## [param kit] said in a few words for a person: each thing's label, its head and side.
static func label(kit: Array) -> String:
	var all := rows()
	var parts := PackedStringArray()
	for e: Dictionary in sanitized(kit):
		var row: Dictionary = all[String(e["thing"])]
		var bits := PackedStringArray()
		if e.has("head") and String(e["head"]) != "plain":
			bits.append(String((((row.get("heads", {}) as Dictionary).get(String(e["head"]), {}) as Dictionary)
				.get("label", e["head"]))).to_lower())
		if e.has("side"):
			bits.append(String(e["side"]))
		parts.append(String(row.get("label", e["thing"])) + (" (%s)" % ", ".join(bits) if not bits.is_empty() else ""))
	return ", ".join(parts)


## What a writer is told to read the kit of character [param name] from [param words]: `{system, prompt}`.
static func prompt(name: String, words: String) -> Dictionary:
	return {"system": Rules.say("cartoon/carried.read_who"), "prompt": Rules.say("cartoon/carried.read", slots(name, words))}


## ...its slots.
static func slots(name: String, words: String) -> Dictionary:
	var lines := PackedStringArray()
	var heads := PackedStringArray()
	for k: String in rows():
		var row: Dictionary = rows()[k]
		lines.append("- %s: %s" % [k, Rules.say("cartoon/carried.what", {k: true})])
		for h: Variant in (row.get("heads", {}) as Dictionary):
			if not heads.has(String(h)):
				heads.append(String(h))
	return {"name": name.strip_edges(), "words": words.strip_edges(),
			"things": "\n".join(lines), "heads": ", ".join(heads), "most": MOST}


## What [param words] were read as before, kept in the library: `{carries, build}`, null where they were not.
static func known(words: String) -> Variant:
	var kit: Variant = kept_for(words)
	var build: Variant = build_for(words)
	return {"carries": kit, "build": build} if kit is Array and build is Dictionary else null


## A writer's [param reply] as it is kept: `{carries, build}`, or `{"error": why}`.
static func landed(reply: String) -> Dictionary:
	var kit: Variant = from_reply(reply)
	if kit == null:
		return {"error": "the reply was not the JSON asked for" if TextGen.extract_json(reply) == null
			else "the reply's JSON has no list of what the character carries"}
	return {"carries": kit, "build": build_from_reply(reply)}


## The kit in a writer's reply [param text] ([method prompt]), [method sanitized]; null where it gave none.
static func from_reply(text: String) -> Variant:
	var d: Variant = TextGen.extract_json(text)
	if d is Dictionary and (d as Dictionary).get("carries") is Array:
		return sanitized((d as Dictionary)["carries"])
	# ...or the list alone, which reads first as the object inside it
	var a := text.find("[")
	var b := text.rfind("]")
	var j := JSON.new()
	if a < 0 or b <= a or j.parse(text.substr(a, b - a + 1)) != OK:
		return null
	return sanitized(j.data) if j.data is Array else null


## The build in a writer's reply [param text] ([method prompt], [method FigureFit.written]): {} where it gave none.
static func build_from_reply(text: String) -> Dictionary:
	var d: Variant = TextGen.extract_json(text)
	return FigureFit.written((d as Dictionary).get("build")) if d is Dictionary else {}


## The build read from [param words] beside their kit ([method keep]): {} where they say nothing of it; null where they were
## never read, or read before builds were.
static func build_for(words: String) -> Variant:
	var path := KEPT.path_join(sha_of(words) + ".json")
	if not FileAccess.file_exists(path):
		return null
	return build_in(Files.held(path, _parsed))


## The build in kept file [param got] (as [method keep] writes it): null where it was kept before builds were read.
static func build_in(got: Variant) -> Variant:
	return FigureFit.written((got as Dictionary)["build"]) if got is Dictionary and (got as Dictionary).has("build") else null


## What a character's words are kept by.
static func sha_of(words: String) -> String:
	return words.strip_edges().sha256_text()


## The kit read from [param words] and kept ([method keep]); null where they were never read.
static func kept_for(words: String) -> Variant:
	var path := KEPT.path_join(sha_of(words) + ".json")
	if not FileAccess.file_exists(path):
		return null
	var got: Variant = Files.held(path, _parsed)
	return sanitized((got as Dictionary).get("carries", [])) if got is Dictionary else null


## [param kit] kept as what [param words] carry, and [param build] as how they build it ([method FigureFit.written]): "" or why
## not. Never in a read-only session (a test, a render).
static func keep(words: String, kit: Array, build: Dictionary) -> String:
	if not Files.authors_writable():
		return "this session is read-only: what a character carries is not kept"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KEPT))
	return Files.write_json(KEPT.path_join(sha_of(words) + ".json"), {"carries": sanitized(kit),
		"build": FigureFit.written(build)})


## What is carried as a painter is told it ([method told]), [param read] what was read of it as it lies on disk.
static func said_of(read: Variant) -> String:
	return told(sanitized((read as Dictionary).get("carries", []))) if read is Dictionary else ""


## What was [param read] of a character by its [param looks], kept by those words so the same are never read again ([method keep]); "" kept, or nothing is
## kept here.
static func keep_read(looks: String, read: Variant) -> String:
	if not Files.authors_writable() or looks.strip_edges().is_empty() or not (read is Dictionary):
		return ""
	return keep(looks, (read as Dictionary).get("carries", []), DataPath.record((read as Dictionary).get("build")))
