extends RefCounted
class_name SharedPlace

## SharedPlace - an episode set in another episode's place: its `distributions.json` names that episode (`set_in`, [constant
## SCHEMA]) and writes only what is its own, laid over the other's ([method whole]). What the other's rows copy is played by the
## other's props as they stand, under names of their own ([constant THERE]); the place is grown from the other's number, so it is
## the same place to the last window, its built stages the same ones ([CityStages]), and a change to it is seen in both.
##
## A PLACE DRAWN BEFOREHAND is one too: an episode's own folder may hold a `place.json` ([constant DRAWN], written as a
## `distributions.json` is, of common things), which `set_in: {"drawn": true}` names. That one may itself be set in another
## episode's.
##
## LAID OVER, A NAME IS ONE THING: a row, a course, a form, a routine or a set of colors written again under a key of the other's
## replaces it, a new key is added, and `without` takes rows away with what stands on them and what runs on them. Of `world` and
## `seen` each thing said replaces the other's, the rest stays: a night over the same town is one `sky`.
##
## Test: tests/world/shared_place_unit.gd.

const THERE := "there_"
const DRAWN := "place.json"
const SCHEMA := {"type": "record", "blurb": "For an episode set in a place that stands already, another episode's or one drawn for it: everything of that one stands here as it stands there, and this file says only what is this one's own. A row, course, form or set of colors under a key of the other's replaces it; a new one is added; of `world` and `seen`, what is said here replaces the other's.", "fields": {
	"episode": {"type": "whole", "min": 0, "max": 99999999, "default": 0, "blurb": "The other episode's number."},
	"drawn": {"type": "toggle", "default": false, "blurb": "The place drawn for this episode, not another's."},
	"without": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "Rows of the other's that are not here."}}}


## Episode [param file] (parsed) in the folder [param dir], its plan's [param adds], the [param makes] of its set and its number
## [param seed], with the place it is set in under it: `{file, adds, makes, seed}`, and `lacks` where that place is not to be had.
## One set nowhere else is as it is.
static func whole(file: Variant, adds: Array, makes: Dictionary, seed: int, dir: String, role := "member") -> Dictionary:
	var own := {"file": file, "adds": adds, "makes": makes, "seed": seed}
	if not file is Dictionary or not (file as Dictionary).get("set_in") is Dictionary:
		return own
	var said: Dictionary = Schema.filled((file as Dictionary)["set_in"], SCHEMA)
	if bool(said["drawn"]):
		return _drawn(own, said, dir, role)
	var there := dir.get_base_dir().path_join(str(int(said["episode"])))
	var base: Variant = TrueLengths.read(there.path_join("distributions.json"))
	if base is Dictionary and DataPath.record((base as Dictionary).get("set_in")).get("drawn", false) == true:
		base = whole(base, [], {}, 0, there, role)["file"]
	if not base is Dictionary or not (base as Dictionary).get("distributions") is Array or there == dir \
			or (base as Dictionary).has("set_in"):
		own["lacks"] = "set_in: episode %d has no place of its own to be set in" % int(said["episode"])
		return own
	var its_plan: Variant = _read(there.path_join("plan.json"))
	var its_own: Variant = _read(there.path_join("own.json"))
	var its_adds: Array = DataPath.record(its_plan).get("adds", []) if its_plan is Dictionary else []
	var its_makes := DataPath.record(DataPath.record(DataPath.record(its_own).get("rows")).get("set.makes"))
	var played := makes.duplicate()
	var under: Dictionary = (base as Dictionary).duplicate(true)
	var rows: Array = under["distributions"]
	var names := {}
	for row: Dictionary in rows:
		for m: Dictionary in row.get("members", []):
			var key := String(m["thing"])
			if not names.has(key):
				var choice := PropMakes.make_for(key, its_makes, its_adds, role)
				names[key] = key if choice.is_empty() or choice.has("shipped") and String(choice["shipped"]) == key else THERE \
					+ key
				if names[key] != key:
					played[names[key]] = choice
			m["thing"] = names[key]
	return {"file": _laid(under, file, said["without"]), "adds": adds, "makes": played, "seed": int(said["episode"])}


## What the episode in the folder [param dir] is seen through (its number [param seed]), over the place it is set in, as [method
## whole] has it, with none of its rows read: `{file: {seen}, seed}`, {} where it has no place. A card's question, asked again and
## again: each file is held until it changes ([method Files.json]) and no law or length of it is turned.
static func seen_in(dir: String, seed: int) -> Dictionary:
	return _seen_of(Files.json(dir.path_join("distributions.json")), dir, seed) if not dir.is_empty() else {}


static func _seen_of(file: Variant, dir: String, seed: int) -> Dictionary:
	if not file is Dictionary:
		return {}
	var out := {"file": {"seen": DataPath.record((file as Dictionary).get("seen"))}, "seed": seed}
	if not (file as Dictionary).get("set_in") is Dictionary:
		return out
	var said: Dictionary = Schema.filled((file as Dictionary)["set_in"], SCHEMA)
	var there := dir if bool(said["drawn"]) else dir.get_base_dir().path_join(str(int(said["episode"])))
	var base: Variant = Files.json(there.path_join(DRAWN if bool(said["drawn"]) else "distributions.json"))
	# (a place that names itself, or one that names another in turn, is none: [method whole] refuses it)
	if not base is Dictionary or not bool(said["drawn"]) and there == dir \
			or bool(said["drawn"]) and DataPath.record((base as Dictionary).get("set_in")).get("drawn", false) == true:
		return out
	var under := _seen_of(base, there, seed if bool(said["drawn"]) else int(said["episode"]))
	out["file"]["seen"] = DataPath.record(under["file"]["seen"]).merged(out["file"]["seen"], true)
	out["seed"] = under["seed"]
	return out


# Episode `own`'s file over the place drawn for it, which may be set in another episode's itself.
static func _drawn(own: Dictionary, said: Dictionary, dir: String, role: String) -> Dictionary:
	var base: Variant = TrueLengths.read(dir.path_join(DRAWN))
	if not base is Dictionary or not (base as Dictionary).get("distributions") is Array \
			or DataPath.record((base as Dictionary).get("set_in")).get("drawn", false) == true:
		own["lacks"] = "set_in: no place is drawn for this episode"
		return own
	var under := whole(base, own["adds"], own["makes"], own["seed"], dir, role)
	if not under.has("lacks"):
		under["file"] = _laid(under["file"], own["file"], said["without"])
	return under


# What the file `file` says over the place `under`, the rows `gone` of it left out.
static func _laid(under: Dictionary, file: Dictionary, gone: Array) -> Dictionary:
	var out := file.duplicate(true)
	out.erase("set_in")
	# (what stood on a row that is gone is gone too, and so is what ran on it, unless this file writes a row of that name)
	var own := {}
	for r: Variant in out.get("distributions", []):
		own[str(DataPath.record(r).get("key", ""))] = true
	var left := {}
	for k: Variant in gone:
		left[str(k)] = true
	var stays: Array = []
	for r: Dictionary in under["distributions"]:
		var of := str(DataPath.record(r.get("layout")).get("of", ""))
		if left.has(of) and not own.has(of):
			left[String(r["key"])] = true
		if not left.has(String(r["key"])):
			stays.append(_facing_there(r, under.get("world")))
	var lost := func(of: Variant) -> bool: return left.has(str(of)) and not own.has(str(of))
	out["distributions"] = _over(stays, out.get("distributions", []))
	for list: String in ["courses", "routines"]:
		if under.has(list) or out.has(list):
			out[list] = _over((under.get(list, []) as Array).filter(
				func(d: Dictionary) -> bool: return not lost.call(d.get("of", ""))), out.get(list, []))
	var world := DataPath.record(under.get("world")).merged(DataPath.record(out.get("world")), true)
	var forms := _over(DataPath.record(under.get("world")).get("forms", []), DataPath.record(out.get("world")).get("forms", []))
	if not forms.is_empty():
		world["forms"] = forms
	if not world.is_empty():
		out["world"] = world
	if under.has("seen") or out.has("seen"):
		out["seen"] = DataPath.record(under.get("seen")).merged(DataPath.record(out.get("seen")), true)
	if under.has("colors") or out.has("colors"):
		var colors := DataPath.record(under.get("colors")).merged(DataPath.record(out.get("colors")), true)
		colors["sets"] = DataPath.record(DataPath.record(under.get("colors")).get("sets")).merged(
			DataPath.record(DataPath.record(out.get("colors")).get("sets")), true)
		out["colors"] = colors
	for k: String in ["roads", "heard", "through", "eye"]:
		if under.has(k) and not out.has(k):
			out[k] = under[k]
	if out.get("roads") is Dictionary and (out["roads"] as Dictionary).get("of") is Array:
		var roads: Dictionary = (out["roads"] as Dictionary).duplicate(true)
		roads["of"] = (roads["of"] as Array).filter(func(k: Variant) -> bool: return not lost.call(k))
		out["roads"] = roads
	return out


# Row `r` of a place whose `world` is `world`, its `faces` bringing the way it is turned to: it stands as it stands there,
# whatever cameras the episode laid over it has.
static func _facing_there(r: Dictionary, world: Variant) -> Dictionary:
	if not r.get("faces") is Dictionary:
		return r
	var way := Passes.faced_way(r["faces"], world)
	return r if way.is_empty() else r.merged({"faces": (r["faces"] as Dictionary).merged({"path": way["path"]})}, true)


# List `under` with each of `over` in the place of the one of its key, or after them all.
static func _over(under: Array, over: Variant) -> Array:
	var out := under.duplicate()
	for d: Variant in over if over is Array else []:
		var at := -1
		for i in out.size():
			if d is Dictionary and (out[i] as Dictionary).get("key", "") == (d as Dictionary).get("key", null):
				at = i
		if at >= 0:
			out[at] = d
		else:
			out.append(d)
	return out


## The place an episode in the folder [param dir] is set in, as its distributor is told it, where its direction [param direction]
## names another episode of its show that has one (none where it names none): one entry, the number and title, and what stands
## there.
static func told(dir: Variant, direction: Variant) -> Array[Dictionary]:
	if not dir is String or not direction is String or (direction as String).is_empty():
		return []
	var drawn: Variant = _read((dir as String).path_join(DRAWN))
	if drawn is Dictionary:
		return [_said("{\"drawn\": true", "",
			_true(whole({"set_in": {"drawn": true}, "distributions": []}, [], {}, 0, dir)["file"], drawn, dir))]
	var home := (dir as String).get_base_dir()
	for name in DirAccess.get_directories_at(home):
		var there := home.path_join(name)
		if there == dir or not name.is_valid_int() or not FileAccess.file_exists(there.path_join("distributions.json")):
			continue
		var title := _title(DataPath.record(_read(there.path_join("plan.json"))))
		if title.length() < 4 or not (direction as String).containsn("set in " + title):
			continue
		var base := DataPath.record(_read(there.path_join("distributions.json")))
		if base.has("set_in"):
			base = _true(whole(TrueLengths.drawn(base, there), [], {}, 0, there)["file"], base, there)
		return [_said("{\"episode\": %d" % name.to_int(), title, base)]
	return []


# Place `stood`, as it is drawn, in the true lengths of the file `file` in the folder `dir` it was read from.
static func _true(stood: Variant, file: Variant, dir: String) -> Dictionary:
	var scale := TrueLengths.scale_of(file, dir)
	return TrueLengths.written(DataPath.record(stood), scale) if scale > 0.0 else DataPath.record(stood)


# Place `base`, named in `set_in` by `named`, as it is told: what stands there, its courses, its world and its land.
static func _said(named: String, title: String, base: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	for r: Variant in base.get("distributions", []):
		var row := DataPath.record(r)
		var things := PackedStringArray()
		for m: Variant in row.get("members", []):
			things.append(str(DataPath.record(m).get("thing", "")))
		lines.append("- `%s`: %s (%s), %s" % [row.get("key", ""), row.get("label", ""), ", ".join(things),
			JSON.stringify(row.get("layout"))])
	return {"named": named, "title": title, "drawn": title.is_empty(), "rows": "\n".join(lines),
		"courses": JSON.stringify(base.get("courses", [])), "world": JSON.stringify(base.get("world", {})),
		"land": JSON.stringify(DataPath.record(base.get("seen")).get("land", {}))}


# An episode's title without what follows it on every one.
static func _title(plan: Dictionary) -> String:
	return String(plan.get("episode_title", "")).get_slice("#", 0).strip_edges()


static func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
