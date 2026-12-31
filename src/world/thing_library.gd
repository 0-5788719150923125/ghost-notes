extends RefCounted
class_name ThingLibrary

## ThingLibrary - props kept to stand in any set: the library's `things` shelf ([Library]), one folder per
## prop, `<slug>/`, its versions kept as every kind's are ([KeptVersions], `versions.json`): `{name, line, aka, versions:
## [{prop: {thing, materials}, note, by, at, name, line}], used}`. Read ([method read_file]), a prop is `{name, line, thing,
## materials, hash, aka, versions, at}`. EVERY PROP MADE IS KEPT, and is the thing alone - its parts, its scale and the materials
## they use - never where it stood on the table it came from, its group or why it was there ([constant OWN]).
##
## ONE NAME, ONE PROP ([method keep]): a prop made under a name the library has is a new version of that prop, and used; one
## whose hash any prop holds already adds nothing. A number after a name ("cup 2") is another prop, kept only where it is asked
## for by that name.
##
## A prop refined is still one prop: its folder keeps every version (oldest first, [method versions]) and which of them is used
## (`at` as it is read), and its `thing`, `materials` and `hash` are that one's ([method use_version]). A new version is added
## beside the rest and used only when a person says so ([method add_version]); none is ever taken away. It is found as kept by
## the hash of any of its versions ([method kept_as], [method hashes_of]), so the prop it was kept from is never kept again.
##
## A VERSION MAY CARRY A NAME AND A LINE of its own (an agent's refinement that made it something else, or a person's naming it),
## and the prop takes them when that version is used. A prop renamed keeps its former names (`aka`), so whatever chose it by one
## of them (a desk's part, a Dispatch role) still finds it ([method read], [method Library.find]); a new prop is never kept under
## one.
##
## Put on a table ([method put_on]) it is that thing again: named so no other thing there shares its name, each material it
## uses added under its own name, and renamed where the table has another of that name, so it looks the same on every table.
## A file from anywhere (one handed on, or edited by hand) comes in through [method sanitized], bounded as a made one is
## ([method Props.sanitize]).
##
## HOW LARGE IT IS IN LIFE: a version says what one centimeter of its drawing truly is (`unit`, meters), kept beside its parts and
## never in them, so it changes nothing that is built or pictured; one that says none is drawn life-size ([constant LIFE]). A
## person is shown its true size ([method size_said]); what builds it or draws it works in its centimeters.

const SHELF := "things"
## What a thing keeps when it is kept: what it is, never where it stood or why.
const OWN := ["name", "parts", "scale", "holds", "bridge", "legs"]
## The most props a search answers with ([method search]).
const FOUND := 6
## The longest line saying what a prop is ([method line_of]).
const LINE_MOST := 600
## The longest direction a version keeps as what made it.
const NOTE_MOST := 2000
## The ending of a prop handed on as a file ([method export_to]).
const EXPORT := ".prop.json"
## The field a version keeps the prop under in its folder's [KeptVersions]: `{thing, materials}`, the thing without its name.
const PROP := "prop"
## What a centimeter of a prop drawn life-size is, in meters.
const LIFE := 0.01

## The shelf: a prop a folder of its versions, answering to every name it had (`aka`) too ([Library]). Each entry is read once
## for each time its file changes ([method _copy_held]); the listing is held and shared.
static var shelf := Library.new(SHELF, _copy_held, PackedStringArray(), KeptVersions.FILE).known_by("aka", 0)


## The shelf's folder, absolute.
static func dir() -> String:
	return shelf.dir()


## A kept prop's name made generic: whose it was taken off its front ("Mike's glass of water" is a glass of water). A prop is kept
## to stand on any show's table, where nobody of the show it came from exists; a place's name in it is the namer's to leave out.
static func generic(name: String) -> String:
	var rx := RegEx.create_from_string("^(?:[A-Z][\\w.-]*\\s+)*[A-Z][\\w.-]*['\u2019]s\\s+")
	var out := rx.sub(name.strip_edges(), "")
	return out if not out.is_empty() else name.strip_edges()


## The entry [param thing] would be, kept with what [param materials] has of the ones its parts use and [param line] saying what
## it is: `{name, line, thing, materials, hash}`; {} for a thing with no name or no parts.
static func entry_of(thing: Dictionary, materials: Dictionary, line := "") -> Dictionary:
	var name := generic(String(thing.get("name", "")))
	if name.is_empty() or not (thing.get("parts") is Array) or (thing["parts"] as Array).is_empty():
		return {}
	var own := {}
	for k: Variant in OWN:
		if thing.has(k):
			own[k] = DataPath.copy(thing[k])
	own["name"] = name
	if own.has("scale") and is_equal_approx(float(own["scale"]), 1.0):
		own.erase("scale")
	var mats := {}
	for m: Variant in materials_used(own):
		if materials.has(m):
			mats[m] = (materials[m] as Variant) if not (materials[m] is Dictionary) \
				else (materials[m] as Dictionary).duplicate(true)
	return {"name": name, "line": line_of(line), "thing": own, "materials": mats, "hash": hash_of(own, mats)}


## [param said] as the line saying what a prop is: one too long ends at the last whole word that fits, and "..." says there was
## more.
static func line_of(said: String) -> String:
	var line := said.strip_edges()
	if line.length() <= LINE_MOST:
		return line
	var cut := line.left(LINE_MOST - 3)
	return (cut.left(cut.rfind(" ")) if cut.contains(" ") else cut).strip_edges() + "..."


## What [param thing] built of [param materials] is, as a short hash: the same prop on any table, by any name and with its
## materials called anything, hashes the same (only what it keeps counts, [constant OWN], its name left out, and each material
## named by the order its parts first use it - a table renames one where it has another of the name, [method put_on]); a part or a
## material changed does not. Never kept: read from a file, it is worked out again ([method read_file], [method versions_of]).
static func hash_of(thing: Dictionary, materials: Dictionary) -> String:
	var t := {}
	for k: Variant in OWN:
		if k != "name" and thing.has(k):
			t[k] = DataPath.copy(thing[k])
	if t.has("scale") and (not (t["scale"] is float or t["scale"] is int) or is_equal_approx(float(t["scale"]), 1.0)):
		t.erase("scale")
	var names := materials_used(t)
	var canon := {}
	for i in names.size():
		canon[names[i]] = "m%d" % i
	rename_materials(t, canon)
	var used := {}
	for m: Variant in names:
		if materials.has(m):
			used[canon[m]] = materials[m]
	# every number as a file reads it back (a whole number in memory is a float from JSON), so it hashes the same written or read
	return JSON.stringify(JSON.parse_string(JSON.stringify([t, used])), "", true).sha256_text().left(16)


## Thing [param thing] kept with what [param materials] has of the ones its parts use, and [param line] saying what it is, made by
## [param by] as [param note] directed: a new prop, or a new version of the prop of its name, used; nothing where a prop holds it
## already. A name another prop once had ([method rename]) is never taken over: it is kept under the next free one ("vase 2").
## [param unit] is what a centimeter of it truly is (meters, 0 unsaid). "" kept, else why not.
static func keep(thing: Dictionary, materials: Dictionary, line := "", by := "", note := "", unit := 0.0) -> String:
	var e := entry_of(thing, materials, line)
	if e.is_empty():
		return "a prop needs a name and a part to be kept"
	if not kept_as(String(e["hash"])).is_empty():
		return ""
	var name := String(e["name"])
	# ...a name another prop once had is never taken over: a new prop under the next free one
	if shelf.find(name, false).is_empty() and not read(name).is_empty():
		name = free_name(name)
		e["name"] = name
		(e["thing"] as Dictionary)["name"] = name
	if read(name).is_empty():
		e["versions"] = [{"thing": e["thing"], "materials": e["materials"], "hash": e["hash"], "by": by.left(100),
			"note": note.strip_edges().left(NOTE_MOST), "made": int(Time.get_unix_time_from_system()), "unit": unit}]
		return _write(e)
	var why: Array = []
	var i := add_version(name, thing, materials, note, by, why, -1, "", line)
	if i < 0:
		return "; ".join(PackedStringArray(why))
	var err := say_unit(name, String(e["hash"]), unit) if unit > 0.0 else ""
	return err if not err.is_empty() else use_version(name, i)


static func _write(e: Dictionary) -> String:
	return shelf.write(String(e["name"]), _kept(e))


## Entry [param e] (one [method read_file] reads, or [method entry_of] makes) as its folder keeps it ([KeptVersions]): every
## version's thing without its name, its own name and line only where it has them.
static func _kept(e: Dictionary) -> Dictionary:
	var out := {"name": String(e["name"]), "line": String(e.get("line", "")),
		"aka": (e["aka"] as Array).duplicate() if e.get("aka") is Array else [], "versions": [], "used": maxi(used_of(e), 0)}
	for vd: Dictionary in versions_of(e):
		var thing: Dictionary = (vd["thing"] as Dictionary).duplicate(true)
		thing.erase("name")
		var kept := {PROP: {"thing": thing, "materials": (vd["materials"] as Dictionary).duplicate(true)}, "note": vd["note"],
			"by": vd["by"], "at": vd["made"]}
		for k: String in ["name", "line"]:
			if not String(vd[k]).is_empty():
				kept[k] = vd[k]
		if float(vd["unit"]) > 0.0:
			kept["unit"] = vd["unit"]
		(out["versions"] as Array).append(kept)
	return out


## The prop kept in the folder at [param path] as [method read_file] reads it, read once for each time its file changes ([method
## Files.held]): a copy, the caller's own.
static func _copy_held(path: String) -> Dictionary:
	var e: Variant = Files.held(path.path_join(KeptVersions.FILE), read_file)
	return (e as Dictionary).duplicate(true) if e is Dictionary else {}


## Every thing [param table] stands that is written as parts kept ([method keep], made by [param by]): under its own name, a
## version of the prop of that name; nothing where the library holds it already, nor for a library prop placed with the scene's
## own colors or size ([method placed]), nor where nothing is kept. Each that could not be kept is warned of; "".
static func keep_table(table: Variant, by: String) -> String:
	if not Library.writable() or not (table is Dictionary) or not ((table as Dictionary).get("things") is Array):
		return ""
	var mats: Dictionary = (table as Dictionary)["materials"] if (table as Dictionary).get("materials") is Dictionary else {}
	for t: Variant in (table as Dictionary)["things"]:
		if t is Dictionary and (t as Dictionary).get("parts") is Array and not placed(t):
			var why := keep(t, mats, String((t as Dictionary).get("line", "")), by)
			if not why.is_empty():
				push_warning("ghost: %s - not kept in the library: %s" % [String((t as Dictionary).get("name", "")), why])
	return ""


## Whether [param thing] is a prop of the library as a scene placed it: the prop of its name (or its name less a number after it,
## a second of it on one table, [method put_on]) built of the same parts but for their materials and its scale - a scene's own
## colors and size, never a version of the prop.
static func placed(thing: Dictionary) -> bool:
	var name := String(thing.get("name", "")).strip_edges()
	var e := read(name)
	var cut := name.rfind(" ")
	if e.is_empty() and cut > 0 and name.substr(cut + 1).is_valid_int():
		e = read(name.left(cut))
	if e.is_empty():
		return false
	var mine := _shape_of(thing)
	return versions_of(e).any(func(v: Dictionary) -> bool: return _shape_of(v["thing"]) == mine)


## [param thing]'s parts as one value, their materials left out.
static func _shape_of(thing: Dictionary) -> String:
	return JSON.stringify(_unmade(DataPath.copy(thing.get("parts", []))), "", true)


static func _unmade(v: Variant) -> Variant:
	if v is Dictionary:
		(v as Dictionary).erase("material")
		for k: Variant in (v as Dictionary):
			_unmade((v as Dictionary)[k])
	elif v is Array:
		for x: Variant in v:
			_unmade(x)
	return v


## Every prop kept, by name, sorted.
static func names() -> Array:
	return shelf.entries().map(func(e: Dictionary) -> String: return String(e["name"]))


## The prop kept as [param name], or once called it ([method rename]): its entry, {} for none.
static func read(name: String) -> Dictionary:
	var e := held(name)
	return e.duplicate(true) if not e.is_empty() else shelf.find(name)


## The prop kept as [param name] as [method read] answers, read once for each time its file changes (its hashes worked out once,
## [method Files.held]) and SHARED: for a question that only reads it ([method PropMakes.spec]), never changed. {} where its name
## is no file's (a former name is [method read]'s).
static func held(name: String) -> Dictionary:
	var e: Variant = Files.held(shelf.path_of(name).path_join(KeptVersions.FILE), read_file)
	return e if e is Dictionary else {}


## Which of its versions the prop kept as [param name] is played as now, as a word that changes when it is refined or another
## version is used ("" where it is not kept): what a scene standing it compares, read as [method held] reads.
static func stamp(name: String) -> String:
	var e := held(name)
	if e.is_empty():
		return ""
	var vs: Variant = e.get("versions")
	if not (vs is Array) or (vs as Array).is_empty():
		return "kept"
	var at: Variant = e.get("at")
	var n := (vs as Array).size()
	var i := clampi(int(at), 0, n - 1) if (at is float or at is int) else n - 1
	return "%d of %d %s" % [i, n, String((vs[i] as Dictionary).get("hash", "")) if vs[i] is Dictionary else ""]


## The prop kept in the folder at [param path] (or its versions' file, [KeptVersions]) as it is read: `{name, line, thing,
## materials, hash, aka, versions, at}`, each version as [method versions_of] gives it and the prop's thing, materials and
## hash the one used's; {} where it is no prop.
static func read_file(path: String) -> Dictionary:
	var d := KeptVersions.entry(path.get_base_dir() if path.get_file() == KeptVersions.FILE else path)
	var name := String(d["name"]).strip_edges() if d.get("name") is String else ""
	if name.is_empty():
		return {}
	var vs: Array = []
	for v: Variant in d.get("versions", []):
		var p: Variant = (v as Dictionary).get(PROP) if v is Dictionary else null
		if not (p is Dictionary) or not ((p as Dictionary).get("thing") is Dictionary):
			continue
		var vd: Dictionary = v
		var thing: Dictionary = ((p as Dictionary)["thing"] as Dictionary).duplicate(true)
		thing["name"] = name
		var mats: Dictionary = ((p as Dictionary)["materials"] as Dictionary).duplicate(true) \
			if (p as Dictionary).get("materials") is Dictionary else {}
		# its hash worked out as it is read, never kept: a version kept under another way of hashing still matches what stands
		# on a table
		vs.append({"thing": thing, "materials": mats, "hash": hash_of(thing, mats), "note": _said(vd, "note"),
			"by": _said(vd, "by"), "made": int(vd["at"]) if (vd.get("at") is float or vd.get("at") is int) else 0,
			"name": _said(vd, "name").strip_edges(), "line": _said(vd, "line").strip_edges(), "unit": _unit(vd)})
	if vs.is_empty():
		return {}
	var u: Variant = d.get("used")
	var at := clampi(int(u), 0, vs.size() - 1) if (u is float or u is int) else vs.size() - 1
	var used: Dictionary = vs[at]
	var aka: Array = (d["aka"] as Array).filter(func(a: Variant) -> bool: return a is String and not String(a).strip_edges().is_empty()) \
		if d.get("aka") is Array else []
	return {"name": name, "line": _said(d, "line"), "thing": (used["thing"] as Dictionary).duplicate(true),
		"materials": (used["materials"] as Dictionary).duplicate(true), "hash": String(used["hash"]), "aka": aka,
		"versions": vs, "at": at, "unit": used["unit"]}


## What one centimeter of [param d] (a version, or a prop handed on) says it truly is, in meters; 0 where it says nothing.
static func _unit(d: Dictionary) -> float:
	var u: Variant = d.get("unit")
	return float(u) if (u is float or u is int) and is_finite(float(u)) and float(u) > 0.0 else 0.0


## Field [param k] of [param d] where it is words, else "".
static func _said(d: Dictionary, k: String) -> String:
	return String(d[k]) if d.get(k) is String else ""


## The name of the prop kept whose hash, or one of whose versions' hashes, is [param h] ([method hash_of]), ""
## for none.
static func kept_as(h: String) -> String:
	for e: Variant in shelf.entries():
		if hashes_of(e).has(h):
			return String((e as Dictionary)["name"])
	return ""


# --- how large one is in life --------------------------------------------------------------------------------------------

# the shelf's listing the units were read of, and each version's, by its hash
static var _units_of: Variant = null
static var _units := {}
static var _units_heard := {}
static var _units_lock := Mutex.new()


## What one centimeter of the prop, or the version of one, whose hash is [param h] truly is, in meters: [constant LIFE] for one
## that says nothing or is neither kept nor heard of ([method hear_unit]).
static func unit_of(h: String) -> float:
	var all := shelf.entries()
	_units_lock.lock()
	if not is_same(all, _units_of):
		_units = {}
		for e: Dictionary in all:
			for v: Dictionary in e.get("versions", []):
				if _unit(v) > 0.0:
					_units[String(v["hash"])] = _unit(v)
		_units_of = all
	var out := float(_units.get(h, _units_heard.get(h, LIFE)))
	_units_lock.unlock()
	return out


## Prop [param e] (as [method sanitized] hands one), kept on no shelf - one shipped with the app - heard of for what its
## centimeters truly are.
static func hear_unit(e: Dictionary) -> void:
	if e.has("hash") and _unit(e) > 0.0:
		_units_lock.lock()
		_units_heard[String(e["hash"])] = _unit(e)
		_units_lock.unlock()


## The size of the prop whose hash is [param h] as a person is shown it, in life: from [param drawn], its size as it is drawn
## ([method PropStudio.size_text]).
static func size_said(h: String, drawn: String) -> String:
	return Measure.sides(drawn, unit_of(h))


## Version [param h] (its hash) of the prop kept as [param name] said to be [param unit] meters in life a centimeter of it: ""
## done, else why not.
static func say_unit(name: String, h: String, unit: float) -> String:
	var e := read(name)
	var vs := versions_of(e)
	for v: Dictionary in vs:
		if String(v["hash"]) == h:
			v["unit"] = Measure.rounded(unit) if unit > 0.0 else 0.0
			e["versions"] = vs
			return _write(e)
	return "%s has no such version" % name


# --- versions ------------------------------------------------------------------------------------------------------------

## Entry [param e]'s versions, oldest first: each `{thing, materials, hash, note, by, made, name, line}` - `note` the direction
## that made it from the one before ("" for the first), `by` who made it (an agent and its model), `made` when (unix seconds, 0
## unknown), `name` and `line` what it is called and said to be where it says ("" where it takes the prop's), `unit` what one
## centimeter of it truly is (meters, 0 unsaid). An entry never refined has one, itself. [] for no entry.
static func versions_of(e: Dictionary) -> Array:
	if e.is_empty():
		return []
	var out: Array = []
	for v: Variant in (e.get("versions", []) if e.get("versions") is Array else []):
		if not (v is Dictionary) or not ((v as Dictionary).get("thing") is Dictionary):
			continue
		var vd: Dictionary = v
		var thing: Dictionary = (vd["thing"] as Dictionary).duplicate(true)
		thing["name"] = String(e["name"])
		var mats: Dictionary = (vd["materials"] as Dictionary).duplicate(true) if vd.get("materials") is Dictionary else {}
		var h := String(vd["hash"]) if vd.get("hash") is String and not String(vd["hash"]).is_empty() else hash_of(thing, mats)
		out.append({"thing": thing, "materials": mats, "hash": h, "note": String(vd.get("note", "")) if vd.get("note") is String
			else "",
			"by": String(vd.get("by", "")) if vd.get("by") is String else "", "made": int(vd.get("made", 0))
				if (vd.get("made") is float or vd.get("made") is int) else 0,
			"name": String(vd["name"]).strip_edges() if vd.get("name") is String else "",
			"line": String(vd["line"]).strip_edges() if vd.get("line") is String else "", "unit": _unit(vd)})
	if out.is_empty():
		out.append({"thing": (e["thing"] as Dictionary).duplicate(true),
			"materials": (e["materials"] as Dictionary).duplicate(true),
			"hash": String(e["hash"]), "note": "", "by": "", "made": 0, "name": "", "line": "", "unit": _unit(e)})
	return out


## What version [param v] of entry [param e] is called: its own name, else the prop's.
static func name_of_version(e: Dictionary, v: Dictionary) -> String:
	var own := String(v.get("name", ""))
	return own if not own.is_empty() else String(e.get("name", ""))


## Whether [param name] is free for the prop kept as [param own] to take: no other prop is called it, or was.
static func free_for(name: String, own: String) -> bool:
	var other := read(name)
	return other.is_empty() or Manuscript.slug(String(other["name"])) == Manuscript.slug(own)


## [param name], or the first of it with a number after it no prop has ("cup 2").
static func free_name(name: String) -> String:
	var base := name.strip_edges()
	var to := base
	var n := 2
	while not read(to).is_empty():
		to = "%s %d" % [base, n]
		n += 1
	return to


## The prop kept as [param name]'s versions ([method versions_of]).
static func versions(name: String) -> Array:
	return versions_of(read(name))


## Which of entry [param e]'s versions is the one used: its index in [method versions_of], the last where it does not say.
static func used_of(e: Dictionary) -> int:
	var n := versions_of(e).size()
	if n == 0:
		return -1
	var at: Variant = e.get("at")
	return clampi(int(at), 0, n - 1) if (at is float or at is int) else n - 1


## The hash of every one of entry [param e]'s versions.
static func hashes_of(e: Dictionary) -> Array:
	return versions_of(e).map(func(v: Dictionary) -> String: return String(v["hash"]))


## A version of the prop kept as [param name] added after the rest: [param thing] built of [param materials] (made safe, as a file
## from anywhere is, [method sanitized]), made by [param by] as [param note] directed, from version [param from] (-1 none). It is
## called [param called] and said to be [param said] where they are given (the prop takes them when it is used: [method
## use_version]), else what the version it came from is - and the versions before it that say nothing are given the prop's own, so
## going back to one goes back to its name. It is as large in life as the version it came from. The version used is left as it is.
## Its index, or -1 with [param why] told why not.
static func add_version(name: String, thing: Dictionary, materials: Dictionary, note: String, by: String, why: Array = [],
	from := -1,
		called := "", said := "") -> int:
	var e := read(name)
	if e.is_empty():
		why.append("%s is not in the library" % name)
		return -1
	var t := thing.duplicate(true)
	t["name"] = String(e["name"])
	var made := sanitized({"name": String(e["name"]), "thing": t, "materials": materials, "line": String(e["line"])})
	if made.is_empty():
		why.append("the revision builds nothing")
		return -1
	var vs := versions_of(e)
	var at := used_of(e)
	var was: Dictionary = vs[from] if from >= 0 and from < vs.size() else {}
	var to_name := generic(called).left(100)
	if to_name.is_empty() or Manuscript.slug(to_name) == Manuscript.slug(String(e["name"])) \
		and String(was.get("name", "")).is_empty():
		to_name = String(was.get("name", ""))
	var to_line := line_of(said)
	if to_line.is_empty():
		to_line = String(was.get("line", ""))
	if not to_name.is_empty() or not to_line.is_empty():
		for v: Variant in vs:
			if String((v as Dictionary)["name"]).is_empty():
				(v as Dictionary)["name"] = String(e["name"])
			if String((v as Dictionary)["line"]).is_empty():
				(v as Dictionary)["line"] = String(e["line"])
	vs.append({"thing": made["thing"], "materials": made["materials"], "hash": String(made["hash"]),
		"note": note.strip_edges().left(NOTE_MOST),
		"by": by.left(100), "made": int(Time.get_unix_time_from_system()), "name": to_name, "line": to_line, "unit": _unit(was)})
	e["versions"] = vs
	e["at"] = at
	var err := _write(e)
	if not err.is_empty():
		why.append(err)
		return -1
	return vs.size() - 1


## Version [param i] of the prop kept as [param name] made the one used: its thing, materials and hash become the prop's, and its
## name and line where it has them (a name another prop has, or had, is passed over). "" done, else why not; [method kept_as] its
## hash finds what it is called now.
static func use_version(name: String, i: int) -> String:
	var e := read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	var vs := versions_of(e)
	if i < 0 or i >= vs.size():
		return "%s has no version %d" % [name, i + 1]
	var v: Dictionary = vs[i]
	var was := String(e["name"])
	if not String(v["name"]).is_empty() and String(v["name"]) != was and free_for(String(v["name"]), was):
		_called(e, String(v["name"]))
	if not String(v["line"]).is_empty():
		e["line"] = String(v["line"])
	e["thing"] = (v["thing"] as Dictionary).duplicate(true)
	(e["thing"] as Dictionary)["name"] = String(e["name"])
	e["materials"] = (v["materials"] as Dictionary).duplicate(true)
	e["hash"] = String(v["hash"])
	e["unit"] = v["unit"]
	e["versions"] = vs
	e["at"] = i
	return shelf.rename(was, String(e["name"]), _kept(e))


## Entry [param e] called [param to]: its name and the thing's (the shelf keeps the name it had among its former ones, [method
## Library.rename]).
static func _called(e: Dictionary, to: String) -> void:
	e["name"] = to
	(e["thing"] as Dictionary)["name"] = to


## Version [param i] of the prop kept as [param name] called [param to] - the prop too, where that is the version used. "" done,
## else why not: a name another prop has, or had, is not taken.
static func name_version(name: String, i: int, to: String) -> String:
	var e := read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	var vs := versions_of(e)
	if i < 0 or i >= vs.size():
		return "%s has no version %d" % [name, i + 1]
	var named := to.strip_edges().left(100)
	if named.is_empty():
		return "a prop needs a name"
	if not free_for(named, String(e["name"])):
		return "another prop is called %s" % named
	if i == used_of(e):
		return rename(String(e["name"]), named, String(e["line"]))
	for v: Variant in vs:
		if String((v as Dictionary)["name"]).is_empty():
			(v as Dictionary)["name"] = String(e["name"])
	(vs[i] as Dictionary)["name"] = named
	e["versions"] = vs
	return _write(e)


## The prop kept as [param name] taken off the shelf, to the trash ([method Library.trash]). "" done, else why not.
static func remove(name: String) -> String:
	return shelf.remove(name)


## The prop kept as [param name] called [param new_name], said by [param line] - and so the version used, which carries them. Its
## former name is kept among those it was known as ([method Library.find]). "" done, else why not.
static func rename(name: String, new_name: String, line: String) -> String:
	var e := read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	var to := new_name.strip_edges()
	if to.is_empty():
		return "a prop needs a name"
	var was := String(e["name"])
	if not free_for(to, was):
		return "another prop is called %s" % to
	var vs := versions_of(e)
	var at := used_of(e)
	if e.get("versions") is Array and at >= 0:
		(vs[at] as Dictionary)["name"] = to
		(vs[at] as Dictionary)["line"] = line_of(line)
		e["versions"] = vs
	if to != was:
		_called(e, to)
	e["line"] = line_of(line)
	return shelf.rename(was, to, _kept(e))


## [param table] with [param entry] ([method read]) put on it: the thing appended, named so no other thing there has its name, and
## standing at [param at] (centimeters from the middle of the reading; null leaves it for whoever sets the table to place); the
## materials it uses added, each renamed where the table has a different one of its name. A new table; the one handed is not
## changed.
static func put_on(table: Dictionary, entry: Dictionary, at: Variant = Vector2.ZERO) -> Dictionary:
	var out := table.duplicate(true)
	var thing: Dictionary = (entry.get("thing", {}) as Dictionary).duplicate(true)
	var things: Array = out.get("things", []) if out.get("things") is Array else []
	var taken := {}
	for t: Variant in things:
		if t is Dictionary:
			taken[String((t as Dictionary).get("name", "")).to_lower()] = true
	var base := String(entry.get("name", thing.get("name", "thing")))
	var name := base
	var n := 2
	while taken.has(name.to_lower()):
		name = "%s %d" % [base, n]
		n += 1
	thing["name"] = name
	if at is Vector2:
		thing["at"] = [(at as Vector2).x, (at as Vector2).y]
	var mats: Dictionary = out.get("materials", {}) if out.get("materials") is Dictionary else {}
	var own: Dictionary = entry.get("materials", {}) if entry.get("materials") is Dictionary else {}
	var renamed := {}
	for m: Variant in own:
		var to := String(m)
		var k := 2
		while mats.has(to) and JSON.stringify(mats[to], "", true) != JSON.stringify(own[m], "", true):
			to = "%s (%s)" % [String(m), base] if k == 2 else "%s (%s %d)" % [String(m), base, k]
			k += 1
		mats[to] = (own[m] as Variant) if not (own[m] is Dictionary) else (own[m] as Dictionary).duplicate(true)
		if to != String(m):
			renamed[String(m)] = to
	if not renamed.is_empty():
		rename_materials(thing, renamed)
	things.append(thing)
	out["things"] = things
	out["materials"] = mats
	return out


## Those of [param wanted] (`[{name}]`) that step [param step] of an episode of [param show] other than [param seed] made (its
## file's `figures`, a name -> its thing), newest first, with their materials: `{figures: [{name, thing}], materials}`.
static func made_before(step: String, wanted: Array, show: String, seed: int) -> Dictionary:
	var want := {}
	for f: Dictionary in wanted:
		want[String(f["name"]).to_lower()] = String(f["name"])
	var out := {"figures": [], "materials": {}}
	for h: Variant in Episode.history(show) if not want.is_empty() else []:
		var s := int((h as Dictionary)["seed"])
		var m: Variant = Episode.open(show, s).read_json(step) if s != seed else null
		if not (m is Dictionary) or not ((m as Dictionary).get("figures") is Dictionary):
			continue
		var mats: Dictionary = (m as Dictionary).get("materials", {}) if (m as Dictionary).get("materials") is Dictionary else {}
		for name: String in m["figures"]:
			if not want.has(name.to_lower()) or not (m["figures"][name] is Dictionary):
				continue
			var placed := put_on({"things": [], "materials": out["materials"]},
				{"thing": m["figures"][name], "materials": mats}, null)
			out["materials"] = placed["materials"]
			(out["figures"] as Array).append({"name": want[name.to_lower()], "thing": (placed["things"] as Array)[0]})
			want.erase(name.to_lower())
	return out


## The props kept as [param names] as a show's own props are written ([CarriedProps]): `{things, materials}`, each named its
## own and placed by whoever sets the table (no `at`). A name not kept is left out.
static func given(names: Array) -> Dictionary:
	var out := {"things": [], "materials": {}}
	for n: Variant in names:
		var e := read(String(n))
		if not e.is_empty():
			out = put_on(out, e, null)
	return out


## The props kept that best fit [param words] (what is needed, in words), best first, [param most] at most: each `{name, line,
## parts}` with its entry. A prop is matched by its name, its line, its shapes and its materials' kinds; one sharing no word is
## never offered.
static func search(words: String, most := FOUND) -> Array:
	var want := _words(words)
	var scored: Array = []
	for e: Variant in shelf.entries():
		var said := "%s %s %s" % [String(e["name"]), String(e["line"]), " ".join(PackedStringArray(_traits(e)))]
		var have := _words(said)
		var score := 0.0
		for w: Variant in want:
			if have.has(w):
				score += 2.0 if String(e["name"]).to_lower().contains(w) else 1.0
		if score > 0.0:
			scored.append([score, e])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	return scored.slice(0, most).map(func(s: Array) -> Dictionary: return s[1])


## The props that best fit [param need] ([method search]) as an agent is told them, best first: each `{name, line, size, kinds}`
## - `size` its extent as built ([method PropStudio.size_text]), `kinds` each material it uses and its kind, in words. Built where
## its picture has not measured it yet; on the thread that asks.
static func found(need: String, most := FOUND) -> Array:
	var said: Array = []
	for ed: Dictionary in search(need, most):
		var size := String(PropStudio.cached(String(ed["hash"])).get("size", ""))
		if size.is_empty():
			var safe := Props.sanitize({"things": [ed["thing"]], "materials": ed["materials"]}, [])
			if not (safe["things"] as Array).is_empty():
				var b := Props.build((safe["things"] as Array)[0], safe["materials"], 0)
				var k := float((ed["thing"] as Dictionary).get("scale", 1.0))
				var box: AABB = b["size"]
				size = PropStudio.size_text(AABB(box.position * k, box.size * k))
				(b["node"] as Node3D).free()
		var kinds := PackedStringArray()
		for m: Variant in (ed["materials"] as Dictionary):
			var md: Variant = (ed["materials"] as Dictionary)[m]
			kinds.append("%s (%s)" % [String(m), String((md as Dictionary).get("kind", ""))] if md is Dictionary else String(m))
		said.append({"name": String(ed["name"]), "line": String(ed["line"]), "size": size, "kinds": ", ".join(kinds)})
	return said


## The shapes [param e]'s parts are and the kinds of the materials they use, as words.
static func _traits(e: Dictionary) -> Array:
	var out: Array = []
	var walk: Array = [e["thing"]]
	while not walk.is_empty():
		var p: Dictionary = walk.pop_back()
		if p.get("shape") is String and not out.has(String(p["shape"])):
			out.append(String(p["shape"]))
		for q: Variant in (p.get("parts", []) if p.get("parts") is Array else []):
			if q is Dictionary:
				walk.append(q)
	for m: Variant in (e["materials"] as Dictionary):
		var d: Variant = (e["materials"] as Dictionary)[m]
		out.append(String(m))
		if d is Dictionary and (d as Dictionary).get("kind") is String:
			out.append(String((d as Dictionary)["kind"]))
	return out


## [param text] as the words in it, lower-cased, each also without a closing "s" (cups finds a cup).
static func _words(text: String) -> Dictionary:
	var out := {}
	var rx := RegEx.create_from_string("[\\p{L}\\p{N}]+")
	for m in rx.search_all(text.to_lower()):
		var w := m.get_string()
		if w.length() < 3:
			continue
		out[w] = true
		if w.length() > 3 and w.ends_with("s"):
			out[w.left(-1)] = true
	return out


## What a part names a material by beside `material`: a cluster's or a geode's rock, a vine's leaves, a face's letters, a
## solid's printing. One not listed here is lost as a thing is kept.
const OTHER_MATERIALS := ["base", "leaves", "foil", "printing"]


## The materials [param part] (a thing, or one of its parts) and every part inside it name: its `material` (one, or a list its
## copies take in turn), a cluster's or a geode's rock (`base`), a vine's `leaves`, a face's `foil` and a solid's `printing`.
static func materials_used(part: Dictionary) -> Array:
	var out: Array = []
	var named: Array = []
	if part.get("material") is String:
		named.append(part["material"])
	elif part.get("material") is Array:
		named.append_array(part["material"])
	for k: Variant in OTHER_MATERIALS:
		if part.get(k) is String:
			named.append(part[k])
	for m: Variant in named:
		if m is String and not String(m).strip_edges().is_empty() and not out.has(String(m).strip_edges()):
			out.append(String(m).strip_edges())
	for p: Variant in (part.get("parts", []) if part.get("parts") is Array else []):
		if p is Dictionary:
			for m: Variant in materials_used(p):
				if not out.has(m):
					out.append(m)
	return out


## Every material [param part] and the parts inside it name, renamed as [param to] says (old -> new).
static func rename_materials(part: Dictionary, to: Dictionary) -> void:
	if part.get("material") is String and to.has(String(part["material"]).strip_edges()):
		part["material"] = to[String(part["material"]).strip_edges()]
	elif part.get("material") is Array:
		part["material"] = (part["material"] as Array).map(func(m: Variant) -> Variant:
			return to.get(String(m).strip_edges(), m) if m is String else m)
	for k: Variant in OTHER_MATERIALS:
		if part.get(k) is String and to.has(String(part[k]).strip_edges()):
			part[k] = to[String(part[k]).strip_edges()]
	for p: Variant in (part.get("parts", []) if part.get("parts") is Array else []):
		if p is Dictionary:
			rename_materials(p, to)


## [param d] (an entry, or a bare `{thing, materials}`, from anywhere) made safe to keep: refused ({}) where [method
## Props.sanitize] can build nothing of it, else kept as written but bounded - at most [constant Props.MAX_PARTS] shaped parts
## [constant Props.MAX_DEPTH] groups deep, every list, map and text cut short, every number finite, only what a prop keeps. Every
## table sanitizes what it stands again, so what is kept here needs only to be small and plain.
static func sanitized(d: Dictionary) -> Dictionary:
	if not (d.get("thing") is Dictionary):
		return {}
	var thing: Dictionary = _bounded(d["thing"], 0)
	var name := String(d.get("name", thing.get("name", ""))).strip_edges().left(100)
	thing["name"] = name if not name.is_empty() else "a prop"
	thing["parts"] = _capped(thing.get("parts", []), 0, [Props.MAX_PARTS])
	var mats: Dictionary = _bounded(d["materials"], 0) if d.get("materials") is Dictionary else {}
	if (Props.sanitize({"things": [thing], "materials": mats}, [])["things"] as Array).is_empty():
		return {}
	var out := entry_of(thing, mats, line_of(String(d["line"])) if d.get("line") is String else "")
	if not out.is_empty() and _unit(d) > 0.0:
		out["unit"] = _unit(d)
	return out


## How deep what is kept of a thing may nest: a part in the deepest group a thing may have ([constant Props.MAX_DEPTH]: the
## thing, then a list and a group for each), and what a part itself nests (a loft's `sections` of sizes, a `copies` of a
## `line` of a `step`, a `move`). A VALUE CUT FOR ITS DEPTH LEAVES ITS MAP EMPTY, which builds as that map's defaults - a line
## of rivets left `{}` is three of them two centimeters apart - so the bound is past anything a part can say.
const DEEP := 2 * (Props.MAX_DEPTH + Props.MAX_JOINTS + 1) + 8


## What in a kept thing is a shader's code (an ornament's, a texture's), as long as [Ornaments] lets it be.
const CODE := ["code", "texture_code"]


## [param v] as plain data, bounded: maps and lists cut short, texts cut, numbers finite, anything else - or anything nested
## past [constant DEEP] - dropped (null).
static func _bounded(v: Variant, depth: int) -> Variant:
	if depth > DEEP:
		return null
	match typeof(v):
		TYPE_DICTIONARY:
			var out := {}
			for k: Variant in (v as Dictionary):
				if out.size() >= 48:
					break
				var b: Variant = (v as Dictionary)[k]
				if CODE.has(String(k)) and b is String:
					# (whole, or not at all: cut short it draws nothing, and [method Ornaments.check] refuses what is too long)
					if (b as String).length() <= Ornaments.LONGEST:
						out[String(k)] = b
					continue
				b = _bounded(b, depth + 1)
				if b != null:
					out[String(k).left(40)] = b
			return out
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in (v as Array):
				if out.size() >= maxi(Props.MAX_POINTS * 2, Props.MAX_PARTS):
					break
				var b: Variant = _bounded(x, depth + 1)
				if b != null:
					out.append(b)
			return out
		TYPE_FLOAT:
			return v if is_finite(float(v)) else 0.0
		TYPE_INT, TYPE_BOOL:
			return v
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v).left(400)
	return null


## A list of parts kept within [param budget] shaped parts ([constant Props.MAX_PARTS] in all) and [constant Props.MAX_DEPTH]
## groups deep, as [method Props.sanitize] keeps them.
static func _capped(raw: Variant, depth: float, budget: Array) -> Array:
	var out: Array = []
	for p: Variant in (raw if raw is Array else []):
		if int(budget[0]) <= 0:
			break
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			if depth >= Props.MAX_DEPTH:
				continue
			var group := d.duplicate()
			group["parts"] = _capped(d["parts"], Props.deeper(d, depth), budget)
			if not (group["parts"] as Array).is_empty():
				out.append(group)
			continue
		out.append(d)
		budget[0] = int(budget[0]) - 1
	return out


## The prop kept as [param name] written to [param path] as a file anyone can be handed. "" done, else why not.
static func export_to(name: String, path: String) -> String:
	var e := read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	# handed on as the version used, alone
	for k: String in ["folder", "versions", "at", "draft"]:
		e.erase(k)
	if not Files.write_text(path, JSON.stringify(e, "\t")).is_empty():
		return "could not write " + path
	return ""


## The prop in the file at [param path] kept, read through [method sanitized]: its name, or "" with [param why] told why not.
static func import_from(path: String, why: Array = []) -> String:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var e := sanitized(d) if d is Dictionary else {}
	if e.is_empty():
		why.append("%s holds no prop that can be built" % path.get_file())
		return ""
	var err := _write(e)
	if not err.is_empty():
		why.append(err)
		return ""
	return String(e["name"])


## Draft [param draft] with each of [param put] (rows of its list [param list], just put there by name) a thing of its own: one
## that names a thing kept here (`library`) has it copied in whole, its materials beside the draft's; one whose thing has no name
## is called what it is (its `line`, else its own name). A row with no name is dropped. `{"refused": a reply, "name"}` where one
## has no thing, or none that can be built.
static func settled(draft: Dictionary, list: String, put: Variant) -> Dictionary:
	var out := draft.duplicate(true)
	var fresh := {}
	for r: Variant in put if put is Array else []:
		if r is Dictionary:
			fresh[str((r as Dictionary).get("name", "")).strip_edges().to_lower()] = true
	var rows: Array = []
	for r: Dictionary in out[list]:
		r["name"] = str(r.get("name", "")).strip_edges()
		if String(r["name"]).is_empty():
			continue
		rows.append(r)
		if not fresh.has(String(r["name"]).to_lower()):
			continue
		var from := Props.word(r.get("library"), "")
		if not from.is_empty():
			var e := read(from)
			if e.is_empty():
				return {"refused": "not_kept", "name": from}
			var placed := put_on({"things": [], "materials": out["materials"]}, e, null)
			out["materials"] = placed["materials"]
			r["thing"] = (placed["things"] as Array)[0]
		if not (r.get("thing") is Dictionary):
			return {"refused": "no_thing", "name": r["name"]}
		# (a thing kept here stands in other shows: its own name is what it is, the row's what this one calls it)
		if String((r["thing"] as Dictionary).get("name", "")).strip_edges().is_empty():
			var line := Props.word(r.get("line"), "").strip_edges()
			(r["thing"] as Dictionary)["name"] = line if not line.is_empty() else r["name"]
		if (Props.sanitize({"things": [r["thing"]], "materials": out["materials"]}, [])["things"] as Array).is_empty():
			return {"refused": "unbuildable", "name": r["name"]}
	out[list] = rows
	return out


## How many parts [param thing] is built of, a group's own counted and each part copied once.
static func parts_in(thing: Dictionary) -> int:
	var n := 0
	for p: Variant in thing.get("parts", []) if thing.get("parts") is Array else []:
		if p is Dictionary:
			n += maxi(1, parts_in(p)) if (p as Dictionary).get("parts") is Array else 1
	return n


## The rules file what is said of a prop put from it is in.
const WRITTEN := "table/as_written."


## Set [param draft] with each prop of [param asked] put on it as it was kept ([method put_on]): `{kept, name, at, turn, on,
## colors}`, `name` what it is called there (the kept name when left out), `colors` a color for any of its materials by the name
## it was kept with. One already of that name is made again, keeping its place unless one is given. `{draft, lent: the names they
## stand as, said}`, `said` why one was not put: none is kept so, or its name is one of [param held].
static func lent(draft: Dictionary, asked: Variant, held: Array) -> Dictionary:
	var out := draft
	var names: Array = []
	var said: Array = []
	for t: Variant in asked if asked is Array else [asked]:
		if not (t is Dictionary) or not (t as Dictionary).has("kept"):
			continue
		var want := String(t["kept"]).strip_edges()
		var e := read(want)
		var nm := String((t as Dictionary).get("name", e.get("name", ""))).strip_edges()
		if e.is_empty() or held.has(nm.to_lower()):
			said.append(Rules.say(WRITTEN + ("kept_none" if e.is_empty() else "kept_fixed"),
				{"name": want if e.is_empty() else nm}))
			continue
		if not nm.is_empty():
			e["name"] = nm
		for m: Variant in DataPath.record((t as Dictionary).get("colors")):
			var md: Variant = (e["materials"] as Dictionary).get(m)
			if md is Dictionary and t["colors"][m] is String:
				(md as Dictionary)["color"] = String(t["colors"][m])
		var was := {}
		for o: Dictionary in out.get("things", []):
			if String(o.get("name", "")) == String(e["name"]):
				was = o
		out = out.merged({"things": (out.get("things", []) as Array).filter(func(o: Dictionary) -> bool: return not is_same(o, was))}, true)
		out = put_on(out, e, null)
		var thing: Dictionary = (out["things"] as Array).back()
		for k: String in ["at", "turn", "on"]:
			if (t as Dictionary).has(k) or was.has(k):
				thing[k] = t[k] if (t as Dictionary).has(k) else was[k]
		if not names.has(String(thing["name"])):
			names.append(String(thing["name"]))
	return {"draft": out, "lent": names, "said": said}
