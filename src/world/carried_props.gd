extends RefCounted
class_name CarriedProps

## CarriedProps - the props a new episode stands before its set is made ([EpisodeOwn]): each thing on the table of the
## episode it was begun from, padlocked - open until a hand locks it, so nothing is carried that nobody chose - and taken off by
## its × (`off`); and each prop a hand put on (`added`), placed by whoever sets the table. A Props section lists them ([method
## rows]); the table Generate sets is given them ([method onto]).
##
## A SHOW'S OWN PROPS ARE GIVEN THE SAME WAY: what a brief stands on each episode's table as written (a mask on its stand, an
## artist's tools), a fenced JSON block under a heading of its own ([constant HEADING]), `{things, materials, light, sound}` as a
## set dresser writes a table's ([method fixed_of]). A hand may leave any of them out: each is a row of its own on an episode not
## yet set ([method show_rows]), ticked until a hand unticks it, and one unticked - or unlocked on a set table - stands on neither
## that episode nor those begun from it ([method standing]); a prop put on takes its place. Whoever sets the table starts with the
## rest standing, builds round them and can neither move nor take them away; what they hand in is given them whatever they wrote
## ([method given]). One written with no `at` they place ([method SetTold.unplaced]). No agent reads the JSON: the brief it is
## told says in a line what stands there ([method said]).
##
## Test: tests/app/episode_props_check.gd; what stands, tests/world/fixed_carry_unit.gd.

## What an unlocked carried thing's padlock says a new episode does.
const ANEW := "sets the table without it"
## ...and one of the show's own does where it is unlocked.
const WITHOUT := "stands without it"


## The rows of an episode whose own is [param own], begun from the one whose table is [param before], each picture from
## [param pictures]: the carried things a hand did not take off (none named in [param mine], lower-cased: the show's own, listed
## as such), then the props put on.
static func rows(own: Dictionary, before: Dictionary, pictures: PropPictures, mine := []) -> Array:
	var from := String(own.get("from", ""))
	var off: Array = own.get("off", []) if own.get("off") is Array else []
	var mats := _materials(before)
	var out: Array = []
	for th: Variant in _things(before):
		var name := String((th as Dictionary).get("name", "")) if th is Dictionary else ""
		if name.is_empty() or off.has(name) or mine.has(name.strip_edges().to_lower()):
			continue
		var on := EpisodeOwn.locked(own, name, false)
		out.append({"key": "carried:" + name, "name": name, "group": "used", "tip": String((th as Dictionary).get("why", name)),
			"line": ("on episode #%s's table, locked: Generate sets it on this one, where it stood" if on
				else "on episode #%s's table: Generate sets this one's without it") % from,
			"picture": pictures.of(ThingLibrary.hash_of(th, mats), th, mats), "verbs": [], "locked": on,
			"lock_tip": PropSection.lock_tip(on, true, ANEW),
			"remove_tip": "Take it off this episode: Generate sets the table without it. \"+ Add a prop\" puts it back."})
	for e: Dictionary in added(own):
		var name := String(e.get("name", ""))
		out.append({"key": "added:" + name, "name": name, "group": "used", "tip": name,
			"line": "added: Generate sets it on this episode's table, placed by the set dresser",
			"picture": pictures.of(ThingLibrary.hash_of(e["thing"], _materials(e)), e["thing"], _materials(e)), "verbs": [],
			"remove_tip": "Take it off this episode: Generate sets the table without it."})
	return out


## The show's own props ([method fixed_of]) as rows of a new episode whose own is [param own]: each ticked while it stands on this
## episode's table, each picture from [param pictures].
static func show_rows(own: Dictionary, fixed: Dictionary, pictures: PropPictures) -> Array:
	var mats := _materials(fixed)
	var out: Array = []
	for t: Variant in _things(fixed):
		var name := String((t as Dictionary).get("name", "")) if t is Dictionary else ""
		if name.is_empty():
			continue
		var on := EpisodeOwn.locked(own, name)
		out.append({"key": "show:" + name, "name": name, "group": "used", "tip": String((t as Dictionary).get("why", name)),
			"line": "the show's own: Generate sets it on this episode's table" if on
				else "the show's own, left out: Generate sets this episode's table without it",
			"picture": pictures.of(ThingLibrary.hash_of(t, mats), t, mats), "verbs": [], "on": on,
			"on_tip": "Ticked, it stands on this episode's table; unticked, neither this one nor those begun from it have it - "
				+ "\"+ Add a prop\" puts another in its place."})
	return out


## [param fixed] (a show's own props) with those [param own] leaves out gone, and the materials only they wear.
static func standing(fixed: Dictionary, own: Dictionary) -> Dictionary:
	var out := fixed.duplicate(true)
	var stay: Array = []
	var gone: Array = []
	for t: Variant in _things(fixed):
		(stay if not (t is Dictionary) or EpisodeOwn.locked(own, String((t as Dictionary).get("name", ""))) else gone).append(t)
	if gone.is_empty():
		return fixed
	out["things"] = stay.duplicate(true)
	var worn := _materials_of(stay)
	for m: Variant in _materials_of(gone):
		if not worn.has(m) and out.get("materials") is Dictionary:
			(out["materials"] as Dictionary).erase(m)
	return out


## The carried things of [param own] begun from [param before] still listed and unlocked: what Clear unlocked takes off.
static func unlocked(own: Dictionary, before: Dictionary) -> Array[String]:
	var off: Array = own.get("off", []) if own.get("off") is Array else []
	var out: Array[String] = []
	for t: Variant in _things(before):
		var name := String((t as Dictionary).get("name", "")) if t is Dictionary else ""
		if not name.is_empty() and not off.has(name) and not EpisodeOwn.locked(own, name, false):
			out.append(name)
	return out


## What a Props section's add button does on an episode whose own is [param own], begun from [param before], before its table
## is set ([method PropSection.adds]): with Clear unlocked beside it while an unlocked thing is carried.
static func adds(own: Dictionary, before: Dictionary) -> Dictionary:
	var out := {"label": "+ Add a prop", "verb": "Use",
		"tip": "Use it on this episode's table: Generate sets it there, placed by the set dresser."}
	if not unlocked(own, before).is_empty():
		out["clears"] = {"label": "Clear unlocked",
			"tip": "Take every unlocked prop off this episode's list: Generate sets the table without them. Locked ones stay."}
	return out


## What a set table [param table] adds: its "+ Add a prop", and Clear all while anything stands on it or is set aside.
static func set_adds(table: Variant) -> Dictionary:
	var out := {"label": "+ Add a prop", "verb": "Use",
		"tip": "Use it on this episode's table, at the middle of the reading - the table is then yours, to move it where it goes."}
	if not emptied(table).is_empty():
		out["clears"] = {"label": "Clear all",
			"tip": "Take every prop off this episode's table, and every one set aside, as each "
			+ "× does: the table and its cloths stay, and the table is then yours."}
	return out


## Set table [param table] with nothing on it and nothing set aside, its furniture kept; {} where there was nothing to take.
static func emptied(table: Variant) -> Dictionary:
	if not (table is Dictionary):
		return {}
	var t: Dictionary = table
	if (t.get("things", []) as Array).is_empty() and (t.get("aside", []) as Array).is_empty():
		return {}
	var out := t.duplicate(true)
	out["things"] = []
	out.erase("aside")
	return out


## [param own] with every unlocked carried thing taken off ([method unlocked], [method EpisodeOwn.with_off]).
static func cleared(own: Dictionary, before: Dictionary) -> Dictionary:
	var out := own
	for name: String in unlocked(own, before):
		out = EpisodeOwn.with_off(out, name)
	return out


## The props put on in [param own] ([method EpisodeOwn.with_added]): each `{name, thing, materials}` that has a thing.
static func added(own: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Variant in (own.get("added", []) if own.get("added") is Array else []):
		if e is Dictionary and (e as Dictionary).get("thing") is Dictionary:
			out.append(e)
	return out


## The prop row [param key] (`show:`, of [param fixed], `carried:` or `added:`) shows: `{name, thing, materials, hash}`, {} for
## none.
static func prop_of(key: String, own: Dictionary, before: Dictionary, fixed := {}) -> Dictionary:
	var name := key.substr(key.find(":") + 1)
	var th := {}
	var mats := {}
	if key.begins_with("carried:") or key.begins_with("show:"):
		var of := before if key.begins_with("carried:") else fixed
		mats = _materials(of)
		for t: Variant in _things(of):
			if t is Dictionary and String((t as Dictionary).get("name", "")) == name:
				th = t
	elif key.begins_with("added:"):
		for e: Dictionary in added(own):
			if String(e.get("name", "")) == name:
				th = e["thing"]
				mats = _materials(e)
	return {} if th.is_empty() else {"name": name, "thing": th, "materials": mats, "hash": ThingLibrary.hash_of(th, mats)}


## [param own] with row [param key] taken off: a carried thing unlocked and listed off ([method EpisodeOwn.with_off]), a prop put
## on gone; {} for a key that is neither.
static func without(own: Dictionary, key: String) -> Dictionary:
	var name := key.substr(key.find(":") + 1)
	if key.begins_with("carried:"):
		return EpisodeOwn.with_off(own, name)
	if key.begins_with("added:"):
		return EpisodeOwn.without_added(own, name)
	return {}


## [param fixed] (a brief's own props) with what [param own] carries standing in it: each thing on [param before] a hand
## locked, as and where it stood, with the materials it wears - one whose name [param fixed] stands (lower-cased in [param
## mine]) staying the brief's - then each prop put on, with no place and its name numbered where one stands. [param fixed] as
## it is where nothing is carried.
static func onto(fixed: Dictionary, own: Dictionary, before: Dictionary, mine: Array) -> Dictionary:
	var out := fixed.duplicate(true)
	var any := false
	var theirs := _materials(before)
	var things: Array = out.get("things", []) if out.get("things") is Array else []
	var mats := _materials(out)
	for t: Variant in _things(before):
		var name := String((t as Dictionary).get("name", "")).strip_edges() if t is Dictionary else ""
		if name.is_empty() or mine.has(name.to_lower()) or not EpisodeOwn.locked(own, name, false):
			continue
		things.append((t as Dictionary).duplicate(true))
		any = true
		for m: Variant in _materials_of(t):
			if theirs.has(m) and not mats.has(m):
				mats[m] = theirs[m]
	out["things"] = things
	out["materials"] = mats
	for e: Dictionary in added(own):
		out = ThingLibrary.put_on(out, e, null)
		any = true
	return out if any else fixed


static func _things(table: Dictionary) -> Array:
	return table.get("things", []) if table.get("things") is Array else []


static func _materials(d: Dictionary) -> Dictionary:
	return d.get("materials", {}) if d.get("materials") is Dictionary else {}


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


# --- what a brief fixes ---------------------------------------------------------------------------

## The heading the block is under (a Markdown heading of any level).
const HEADING := "^(#{1,6})\\s+(?i:the show's props)\\s*$"
## What of a table the block may fix.
const FIXES := ["things", "materials", "light", "sound"]


## A show's own props, off its brief [param body] (with or without its frontmatter): `{things, materials, light, sound}` as
## written, `{}` when it has none or its block is not JSON.
static func fixed_of(body: String) -> Dictionary:
	var sec := Manuscript.section(body, HEADING)
	if sec.is_empty():
		return {}
	var block := _block("\n".join(PackedStringArray(sec["lines"])))
	if block.is_empty():
		return {}
	var j := JSON.new()
	if j.parse(block) != OK or not (j.data is Dictionary):
		push_warning("ghost: the JSON of the show's props does not parse: %s" % j.get_error_message())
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


## Brief [param body] as the agents read it: the JSON of the show's props taken out and said in a line - by name, those that stand
## on the table of the episode in folder [param dir] ("": all of them).
static func said(body: String, dir := "") -> String:
	var sec := Manuscript.section(body, HEADING)
	if sec.is_empty():
		return body
	var fixed := fixed_of(body)
	if not dir.is_empty():
		fixed = standing(fixed, EpisodeOwn.read(dir))
	var names := PackedStringArray()
	for t: Variant in fixed.get("things", []):
		if t is Dictionary and not String((t as Dictionary).get("name", "")).is_empty():
			names.append("\"%s\"" % String((t as Dictionary)["name"]))
	var text := "\n".join(PackedStringArray(sec["lines"]))
	var rx := RegEx.create_from_string("(?s)```(?:json)?\\s*\\n.*?\\n\\s*```")
	var line := "(These stand on this episode's table exactly as they are written, built by the show itself: %s%s.)" \
		% [", ".join(names),
		", and the table's light and sound" if fixed.has("light") or fixed.has("sound") else ""]
	text = rx.sub(text, line)
	return String(sec["before"]) + String(sec["head"]) + "\n" + text + String(sec["after"])


## What brief [param body] carries fixed, with what the episode in folder [param dir] carries locked ([method carried]).
static func carried_in(body: String, dir: String) -> Dictionary:
	return carried(fixed_of(body), dir)


## [param fixed] (a brief's, [method fixed_of]) with what the episode in folder [param dir] carries ([method onto]), from the
## table of the one beside it that it was begun from. [param fixed] as it is where it carries nothing.
static func carried(fixed: Dictionary, dir: String) -> Dictionary:
	if dir.is_empty():
		return fixed
	var own := EpisodeOwn.read(dir)
	var from := String(own.get("from", ""))
	var before: Variant = Files.held(dir.get_base_dir().path_join(from).path_join("table.json"), Episode.json_at) \
		if not from.is_empty() else null
	var stands := standing(fixed, own)
	return onto(stands, own, before if before is Dictionary else {}, names(stands))


## The names of the things [param fixed] stands, lower-cased.
static func names(fixed: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in fixed.get("things", []):
		if t is Dictionary:
			out.append(String((t as Dictionary).get("name", "")).strip_edges().to_lower())
	return out


## [param table] (a set dresser's, as written) with the show's own props [param fixed] standing in it: each in place of one of its
## name, or added - one written with no `at` where the set dresser put it and turned it, at its written size ([method
## unplaced]); their materials over any of the same name; the light and sound the brief fixes, if it does.
static func given(table: Dictionary, fixed: Dictionary) -> Dictionary:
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

