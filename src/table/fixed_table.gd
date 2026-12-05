extends RefCounted
class_name FixedTable

## FixedTable - a show's fixed things (next/painted_surface.md; next/table_work.md section 11): what a brief says stands on every
## episode's table exactly as written (a mask on its stand, an artist's station), which every set dresser would otherwise build
## anew each episode.
##
## A fenced JSON block under a heading of the brief's ([constant HEADING]): `{things, materials, light, sound}` written as a set
## dresser writes a table's. The set dresser starts with them standing ([SetDresserTools]), builds round them and can neither move
## nor take them away; the table it hands in is given them, whatever it wrote ([method merge]); no agent reads the JSON itself -
## the brief they are told says in a line what stands there ([method strip]).
##
## A fixed thing written with no `at` is placed by the set dresser ([method placed_by_dresser]): it starts built as written, and
## the table it hands in keeps where it put it.
##
## WHAT A NEW EPISODE CARRIES LOCKED STANDS FIXED TOO ([method carried], [EpisodeOwn]): each thing locked on the table of the
## episode it was begun from, where it stood; one unlocked is the set dresser's to set again or leave off.

## The heading the block is under (a Markdown heading of any level).
const HEADING := "^(#{1,6})\\s+(?i:the fixed table|fixed things)\\s*$"
## What of a table the block may fix.
const FIXES := ["things", "materials", "light", "sound"]


## The fixed things of brief [param body] (with or without its frontmatter): `{things, materials, light, sound}` as written, `{}`
## when it has none or its block is not JSON.
static func parse(body: String) -> Dictionary:
	var sec := Manuscript.section(body, HEADING)
	if sec.is_empty():
		return {}
	var block := _block("\n".join(PackedStringArray(sec["lines"])))
	if block.is_empty():
		return {}
	var j := JSON.new()
	if j.parse(block) != OK or not (j.data is Dictionary):
		push_warning("ghost: the brief's fixed table is not JSON: %s" % j.get_error_message())
		return {}
	var out := {}
	for k: Variant in FIXES:
		if (j.data as Dictionary).has(k):
			out[k] = (j.data as Dictionary)[k]
	if not (out.get("things") is Array):
		out["things"] = []
	if not (out.get("materials") is Dictionary):
		out["materials"] = {}
	return out


## The first fenced block in [param text] (```json ... ``` or ``` ... ```), its insides.
static func _block(text: String) -> String:
	var rx := RegEx.create_from_string("(?s)```(?:json)?\\s*\\n(.*?)\\n\\s*```")
	var m := rx.search(text)
	return m.get_string(1) if m != null else ""


## Brief [param body] as the agents read it: the fixed table's JSON taken out and said in a line - what stands there by name.
static func strip(body: String) -> String:
	var sec := Manuscript.section(body, HEADING)
	if sec.is_empty():
		return body
	var fixed := parse(body)
	var names := PackedStringArray()
	for t: Variant in fixed.get("things", []):
		if t is Dictionary and not String((t as Dictionary).get("name", "")).is_empty():
			names.append("\"%s\"" % String((t as Dictionary)["name"]))
	var text := "\n".join(PackedStringArray(sec["lines"]))
	var rx := RegEx.create_from_string("(?s)```(?:json)?\\s*\\n.*?\\n\\s*```")
	var said := "(These stand on every episode's table exactly as they are written, built by the show itself: %s%s.)" \
		% [", ".join(names),
		", and the table's light and sound" if fixed.has("light") or fixed.has("sound") else ""]
	text = rx.sub(text, said)
	return String(sec["before"]) + String(sec["head"]) + "\n" + text + String(sec["after"])


## [param fixed] (the brief's) with what the episode in folder [param dir] carries locked from the one it was begun from
## ([EpisodeOwn]): each thing on that episode's table a hand did not unlock, as and where it stood, and the materials it wears -
## a thing of the same name the brief fixes staying the brief's. [param fixed] as it is for an episode begun from none.
static func carried(fixed: Dictionary, dir: String) -> Dictionary:
	var own := EpisodeOwn.read(dir)
	var from := String(own.get("from", ""))
	if dir.is_empty() or from.is_empty():
		return fixed
	var before: Variant = TableEpisode.at_dir(dir.get_base_dir().path_join(from)).read_json("table")
	if not (before is Dictionary) or not ((before as Dictionary).get("things") is Array):
		return fixed
	var theirs: Dictionary = (before as Dictionary).get("materials", {}) \
		if (before as Dictionary).get("materials") is Dictionary \
		else {}
	var out := fixed.duplicate(true)
	var things: Array = out.get("things", []) if out.get("things") is Array else []
	var mats: Dictionary = out.get("materials", {}) if out.get("materials") is Dictionary else {}
	var mine := names(fixed)
	for t: Variant in (before as Dictionary)["things"]:
		var name := String((t as Dictionary).get("name", "")).strip_edges() if t is Dictionary else ""
		if name.is_empty() or mine.has(name.to_lower()) or not EpisodeOwn.locked(own, name):
			continue
		things.append((t as Dictionary).duplicate(true))
		for m: Variant in _materials_of(t):
			if theirs.has(m) and not mats.has(m):
				mats[m] = theirs[m]
	if things.is_empty():
		return fixed
	out["things"] = things
	out["materials"] = mats
	return out


## The materials [param v] (a thing, or any of its parts) names, by key.
static func _materials_of(v: Variant) -> Array:
	var out: Array = []
	if v is Dictionary:
		if (v as Dictionary).get("material") is String:
			out.append(String((v as Dictionary)["material"]))
		for k: Variant in v:
			out.append_array(_materials_of((v as Dictionary)[k]))
	elif v is Array:
		for e: Variant in v:
			out.append_array(_materials_of(e))
	return out


## The names of the things [param fixed] stands, lower-cased.
static func names(fixed: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in fixed.get("things", []):
		if t is Dictionary:
			out.append(String((t as Dictionary).get("name", "")).strip_edges().to_lower())
	return out


## The fixed things [param fixed] stands that whoever sets the table places (no `at` written), lower-cased.
static func placed_by_dresser(fixed: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in fixed.get("things", []):
		if t is Dictionary and not (t as Dictionary).has("at"):
			out.append(String((t as Dictionary).get("name", "")).strip_edges().to_lower())
	return out


## [param table] (a set dresser's, as written) with the fixed things [param fixed] standing in it: each in place of one of its
## name, or added - one written with no `at` where the set dresser put it and turned it, at its written size ([method
## placed_by_dresser]); their materials over any of the same name; the light and sound the brief fixes, if it does.
static func merge(table: Dictionary, fixed: Dictionary) -> Dictionary:
	if fixed.is_empty():
		return table
	var out := table.duplicate(true)
	var mine := names(fixed)
	var written := {}
	for t: Variant in (out.get("things", []) if out.get("things") is Array else []):
		if t is Dictionary:
			written[String((t as Dictionary).get("name", "")).strip_edges().to_lower()] = t
	var things: Array = []
	for t: Variant in fixed.get("things", []):
		if t is Dictionary:
			var ft := (t as Dictionary).duplicate(true)
			var was: Variant = written.get(String(ft.get("name", "")).strip_edges().to_lower())
			if not ft.has("at") and was is Dictionary:
				for k: Variant in ["at", "turn"]:
					if (was as Dictionary).has(k):
						ft[k] = (was as Dictionary)[k]
			things.append(ft)
	for t: Variant in (out.get("things", []) if out.get("things") is Array else []):
		if t is Dictionary and not mine.has(String((t as Dictionary).get("name", "")).strip_edges().to_lower()):
			things.append(t)
	out["things"] = things
	var mats: Dictionary = out.get("materials", {}) if out.get("materials") is Dictionary else {}
	for k: Variant in (fixed.get("materials", {}) as Dictionary):
		mats[k] = (fixed["materials"] as Dictionary)[k]
	out["materials"] = mats
	for k: Variant in ["light", "sound"]:
		if fixed.has(k):
			out[k] = fixed[k]
	return out
