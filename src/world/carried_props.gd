extends RefCounted
class_name CarriedProps

## CarriedProps - the props a new table episode stands before its table is set ([EpisodeOwn]): each thing on the table of the
## episode it was begun from, padlocked - open until a hand locks it, so nothing is carried that nobody chose - and taken off by
## its × (`off`); and each prop a hand put on (`added`), placed by whoever sets the table. A Props section lists them ([method
## rows]); the table Generate sets is given them ([method onto]).
##
## Test: tests/app/episode_props_check.gd; what stands, tests/legacy/bespoke/fixed_carry_unit.gd.

## What an unlocked carried thing's padlock says a new episode does.
const ANEW := "sets the table without it"


## The rows of an episode whose own is [param own], begun from the one whose table is [param before], each picture from
## [param pictures]: the carried things a hand did not take off, then the props put on.
static func rows(own: Dictionary, before: Dictionary, pictures: PropPictures) -> Array:
	var from := String(own.get("from", ""))
	var off: Array = own.get("off", []) if own.get("off") is Array else []
	var mats := _materials(before)
	var out: Array = []
	for th: Variant in _things(before):
		var name := String((th as Dictionary).get("name", "")) if th is Dictionary else ""
		if name.is_empty() or off.has(name):
			continue
		var on := EpisodeOwn.locked(own, name, false)
		out.append({"key": "carried:" + name, "name": name, "group": "table", "tip": String((th as Dictionary).get("why", name)),
			"line": ("on episode #%s's table, locked: Generate sets it on this one, where it stood" if on
				else "on episode #%s's table: Generate sets this one's without it") % from,
			"picture": pictures.of(ThingLibrary.hash_of(th, mats), th, mats), "verbs": [], "locked": on,
			"lock_tip": PropSection.lock_tip(on, true, ANEW),
			"remove_tip": "Take it off this episode: Generate sets the table without it. \"+ Add a prop\" puts it back."})
	for e: Dictionary in added(own):
		var name := String(e.get("name", ""))
		out.append({"key": "added:" + name, "name": name, "group": "table", "tip": name,
			"line": "added: Generate sets it on this episode's table, placed by the set dresser",
			"picture": pictures.of(ThingLibrary.hash_of(e["thing"], _materials(e)), e["thing"], _materials(e)), "verbs": [],
			"remove_tip": "Take it off this episode: Generate sets the table without it."})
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


## The prop row [param key] (`carried:` or `added:`) shows: `{name, thing, materials, hash}`, {} for none.
static func prop_of(key: String, own: Dictionary, before: Dictionary) -> Dictionary:
	var name := key.substr(key.find(":") + 1)
	var th := {}
	var mats := {}
	if key.begins_with("carried:"):
		mats = _materials(before)
		for t: Variant in _things(before):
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


## [param fixed] (a brief's fixed things) with what [param own] carries standing in it: each thing on [param before] a hand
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
