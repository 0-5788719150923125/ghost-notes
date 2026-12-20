extends RefCounted
class_name RoleDesign

## RoleDesign - a role's make designed by an agent from words ([PropMakes] `designed`). The
## agent is told what the role is and what the scene does with it, what the scene works on any make of it (`faces`, `needs`), how
## tall it stands, the show it stands in and the scene's other things already designed, as rules/table/prop_designer.md says; it
## answers a prop as the library writes one ([ThingLibrary]). An answer that lacks what the scene works is told what it lacks and
## asked once more ([constant TRIES]); one that builds is shown to it as built - pictures, and each part that touches nothing -
## and put right once where it was not built as it meant ([method LibraryVersions.shown]).
##
## What it makes is kept in the library under the name the agent gives - or, where a prop of that name is in the library already,
## added to it as a version and used, so one name stays one prop. Another make ([param was] given) is told the one it replaces and
## asked for another kind of it. It runs to its end whoever lets go of it; [member Designing.running] says what each is doing.
##
## THE LIBRARY FIRST ([method library_for]): the designer is shown the library's props closest to what is asked, each written out,
## and may answer `{kept: name}` to play the part with one as it is - looked at as built before it is held, and another design of
## its own answered there where it does not fit - or design one of its own, a variant of one under a name of its own included.
## A kept prop answered back under its own name but changed is a variant, kept under the next free number ("cup 2"), never a
## change to the library's.
##
## A THING OF A PERSON'S OWN WORDS is designed the same way ([method Designing.thing_row]): it plays no role, so the scene works
## nothing on it - what it is, where it stands and how tall are all the designer is told; or it plays one ([method
## Designing.role_row]: a desk of their words), and is told and held to what the role works on it.

## How many times an agent is asked for one make.
const TRIES := 2
## The most library props a designer is shown.
const LIBRARY_MOST := 4
## The design running under [param key] given up: nothing comes of it.
static func stop(key: String) -> void:
	var job := String((Designing.running.get(key, {}) as Dictionary).get("job", ""))
	if not job.is_empty():
		AgentJobs.cancel(job)
	else:
		# (between its jobs, being looked at: [method design] finds it gone and answers that it was stopped)
		Designing.running.erase(key)
		WorkWatch.moved()


## What the designer of role [param role] is told: `{system, prompt}` - for [param show], beside [param others] (the scene's other
## things, `{name, line}`), replacing [param was] (`{name, line}`, or {}), the last answer having lacked [param lacks]; [param
## thing] a thing of a person's own words in the role's place ([method Designing.thing_row]).
static func prompt(role: String, show: String, others: Array = [], was: Dictionary = {},
	lacks := PackedStringArray(), thing := {}) -> Dictionary:
	var row: Dictionary = thing if not thing.is_empty() else PropMakes.ROLES.get(role, {})
	var tall: Array = row.get("tall", [10.0, 100.0])
	var needs := Designing.needs_text(role) if thing.is_empty() else Designing.needs_of(thing)
	var vars := {"role": String(row.get("label", role)), "blurb": String(row.get("blurb", "")), "needs": needs,
		"has_needs": not needs.is_empty(),
		"tall_lo": _cm(float(tall[0])), "tall_hi": _cm(float(tall[1])), "show": show, "others": others,
			"has_others": not others.is_empty(),
		"another": not was.is_empty(), "was_name": String(was.get("name", "")), "was_line": String(was.get("line", "")),
		"wrong": not lacks.is_empty(), "lacks": ", ".join(lacks), "props": Props.describe(true), "max_parts": Props.MAX_PARTS,
		"cardless": true, "tools": false, "ornaments": OrnamentLibrary.listing(),
			"textures": OrnamentLibrary.listing(OrnamentLibrary.TEXTURE)}
	var lib := library_for(role, row, String(was.get("name", "")), thing.is_empty())
	vars["has_library"] = not lib.is_empty()
	vars["library"] = lib
	return {"system": Rules.say("table/prop_designer.system", vars), "prompt": Rules.say("table/prop_designer.prompt", vars)}


## The library's props closest to what [param row] asks ([method ThingLibrary.search]), [constant LIBRARY_MOST] at most, each
## `{name, line, text}` - `text` the prop written out as a designer writes one - leaving out [param was] (the make being
## replaced) and, where [param held] (a role the scene works), any that lacks what the scene works on [param role].
static func library_for(role: String, row: Dictionary, was: String, held: bool) -> Array:
	var out: Array = []
	for e: Dictionary in ThingLibrary.search("%s %s" % [String(row.get("label", role)), String(row.get("blurb", ""))], 12):
		if out.size() >= LIBRARY_MOST:
			break
		if String(e["name"]) == was or held and not PropMakes.fits(role, e["thing"]):
			continue
		var t: Dictionary = (e["thing"] as Dictionary).duplicate(true)
		t.erase("name")
		out.append({"name": String(e["name"]), "line": String(e["line"]),
			"text": JSON.stringify({"thing": t, "materials": e["materials"]})})
	return out


## Role [param role]'s make designed for [param show] by the agent [param pick] (`{agent, model, effort}`, [AgentPick]) and held
## in the library: `{name}` (what it is kept or held as), or `{error}`. [param key] names it in [member Designing.running]; [param
## others], [param was] and [param thing] as [method prompt] takes them.
static func design(key: String, role: String, show: String, pick: Dictionary, others: Array = [],
	was: Dictionary = {}, thing := {}) -> Dictionary:
	if Designing.running.has(key):
		return {"error": "it is being designed already"}
	if not Library.writable():
		return {"error": "this session is read-only"}
	Designing.running[key] = {"line": "designing it", "job": ""}
	var lacks := PackedStringArray()
	var out := {}
	for attempt in TRIES:
		var p := prompt(role, show, others, was, lacks, thing)
		var dir := ProjectSettings.globalize_path(Library.root.path_join("jobs").path_join("design_%d_%d"
			% [int(Time.get_unix_time_from_system()), randi() % 100000]))
		var res := await _asked(key, p, pick, "prop design", dir)
		if not bool(res.get("ok", false)):
			out = {"error": String(res["error"])}
			break
		var got := answer(role, String(res.get("text", "")), thing)
		if got.has("lacks") and attempt + 1 < TRIES:
			lacks = got["lacks"]
			Designing.running[key] = {"line": "asked again: it lacked %s" % ", ".join(lacks), "job": ""}
			continue
		if got.has("lacks"):
			out = {"error": "the design lacks %s" % ", ".join(got["lacks"])}
			break
		if got.has("error"):
			out = got
			break
		# looked at as built before it is held, and put right once where it was not built as meant ([method
		# LibraryVersions.shown]): what it then answers is held to the role as the first was
		var asked := String((thing if not thing.is_empty() else PropMakes.ROLES.get(role, {}) as Dictionary).get("label", role))
		Designing.running[key] = {"line": "looking at what it made", "job": ""}
		var chosen := String(got.get("kept", ""))
		var look := await LibraryVersions.shown(String(got["name"]), String(got["line"]), got["thing"], got["materials"], asked,
			dir.path_join("made"), Callable(), not chosen.is_empty())
		if not Designing.running.has(key):
			return {"error": "stopped"}
		if not look.is_empty():
			var res2 := await _asked(key, look, pick, "prop design", dir)
			if String(res2.get("error", "")) == "cancelled":
				out = {"error": "cancelled"}
				break
			if String(res2.get("error", "")) != AgentJobs.NOT_HERE:
				var first := String(res.get("text", "")) if chosen.is_empty() else JSON.stringify({"name": got["name"],
					"line": got["line"], "thing": got["thing"], "materials": got["materials"]})
				var fixed := answer(role, LibraryVersions.put_right(first,
					String(res2.get("text", "")) if bool(res2.get("ok", false)) else ""), thing)
				if not fixed.has("lacks") and not fixed.has("error"):
					got = fixed
					# ...a library prop changed under its own name is a variant of it, never a change to the library's
					if not chosen.is_empty() and String(got["name"]) == chosen \
						and ThingLibrary.kept_as(ThingLibrary.hash_of(got["thing"], got["materials"])).is_empty():
						got["name"] = ThingLibrary.free_name(chosen)
		out = held(got, by_of(pick), "designed as %s"
			% String((thing if not thing.is_empty() else PropMakes.ROLES.get(role, {}) as Dictionary).get("label",
				role)).to_lower(), float((PropMakes.ROLES.get(role, {}) as Dictionary).get("unit", 0.0)))
		break
	Designing.running.erase(key)
	return out


# One job of the designer under [param key], [param p] (`{system, prompt}` and what else it is sent with) asked of [param pick],
# its line kept in [member Designing.running]: its outcome ([method AgentJobs.run]).
static func _asked(key: String, p: Dictionary, pick: Dictionary, label: String, dir: String) -> Dictionary:
	return await AgentJobs.run("design|" + key,
		{"kind": "text", "backend": String(pick.get("agent", "claude")), "tier": "best", "role": "designer", "dir": dir,
			"label": label,
		"model": String(pick.get("model", "")), "effort": String(pick.get("effort", ""))}.merged(p, true), null,
		func(line: String, id: String) -> void: Designing.running[key] = {"line": line, "job": id})


# --- a head's phrases -----------------------------------------------------------------------------

## How many phrases a head's bank has.
const PHRASES := Vector2i(8, 12)


## What the designer of [param show]'s head is told ([HeadPlan], [HeadBank]): `{system, prompt}` - and, asked again, its phrases
## [param measured] ([method HeadPlan.report]) and its last [param said].
static func head_prompt(show: String, measured := "", said := "") -> Dictionary:
	var vars := {"show": show, "fields": HeadPlan.fields_told(), "least": PHRASES.x, "most": PHRASES.y, "measured": measured,
		"answer": said}
	return {"system": Rules.say("table/head_designer.system", vars), "prompt": Rules.say("table/head_designer.prompt", vars)}


## Show [param key]'s head phrases designed for [param show] by the agent [param pick] (`{agent, model, effort}`) and kept, the
## bank before a version back: each is performed and measured, the numbers told back once, and what it answers then is kept where
## it holds a bank, else its first. `{count}` (how many it keeps) or `{error}`.
static func head(key: String, show: String, pick: Dictionary) -> Dictionary:
	if Designing.running.has(key):
		return {"error": "it is being designed already"}
	if not Library.writable():
		return {"error": "this session is read-only"}
	var phrases: Array = []
	var out := {}
	for attempt in 2:
		Designing.running[key] = {"line": "measuring its phrases, then asking it to put right what does not do what it says"
			if attempt > 0
			else "designing the head's phrases", "job": ""}
		var p := head_prompt(show) if attempt == 0 \
			else head_prompt(show, HeadPlan.report(phrases), JSON.stringify({"phrases": phrases}))
		var res := await _asked(key, p, pick, "head phrases",
			ProjectSettings.globalize_path(Library.root.path_join("jobs").path_join("head_%d_%d"
			% [int(Time.get_unix_time_from_system()), randi() % 100000])))
		var got := HeadBank.phrases_of(WrittenJson.read(String(res.get("text", "")))) if bool(res.get("ok", false)) else []
		if attempt == 0 and got.is_empty():
			out = {"error": String(res["error"]) if not bool(res.get("ok", false))
				else "the agent's answer holds no phrase that can be performed"}
			break
		if attempt == 0 or got.size() >= 3:
			phrases = got
	if out.is_empty():
		var err := HeadBank.write(key, phrases, "designed for %s" % show.get_slice(":", 0))
		out = {"count": phrases.size()} if err.is_empty() else {"error": err}
	Designing.running.erase(key)
	return out


## The agent's answer [param text] read as a make of role [param role]: `{name, line, thing, materials}`, `{lacks}` (what the
## scene works that it has not) or `{error}`; a thing of a person's own words ([param free], [method Designing.thing_row]) lacks
## nothing. Pure.
static func answer(role: String, text: String, free := {}) -> Dictionary:
	var got: Variant = WrittenJson.read(text)
	if not (got is Dictionary):
		return {"error": "the agent's answer is not a prop"}
	var d: Dictionary = got
	# ...a library prop chosen as it is: the library's, by its name
	var chosen := ""
	if d.get("kept") is String and not (d.get("thing") is Dictionary):
		var e := ThingLibrary.read(String(d["kept"]))
		if e.is_empty():
			return {"error": "nothing called \"%s\" is in the library" % String(d["kept"])}
		chosen = String(e["name"])
		d = {"name": chosen, "line": String(e["line"]), "thing": e["thing"], "materials": e["materials"]}
	var thing: Dictionary = (d["thing"] as Dictionary).duplicate(true) if d.get("thing") is Dictionary else {}
	if not (thing.get("parts") is Array) or (thing["parts"] as Array).is_empty():
		return {"error": "the agent's answer has no parts"}
	thing.erase("materials")
	thing.erase("at")
	var mats: Dictionary = d["materials"] if d.get("materials") is Dictionary else {}
	var safe := Props.sanitize({"things": [thing.merged({"name": "x"})], "materials": mats}, ["#888888"])
	if (safe["things"] as Array).is_empty():
		return {"error": "the agent's answer builds nothing"}
	var row: Dictionary = free if not free.is_empty() else PropMakes.ROLES.get(role, {})
	# (a thing of a person's own words that plays a role - its row carrying the role's needs - is held to them)
	var lacks := PropMakes.missing(role, thing, true) if free.is_empty() or not (free.get("needs", {}) as Dictionary).is_empty() \
		else PackedStringArray()
	var has_faces := PropMakes.faces_of(thing["parts"])
	for f: Variant in row.get("faces", []):
		if not has_faces.has(String(f)) and not lacks.has("face " + String(f)):
			lacks.append("face " + String(f))
	if not lacks.is_empty():
		return {"lacks": lacks}
	var label := String(row.get("label", role)).to_lower()
	var name := String(d.get("name", "")).strip_edges() if d.get("name") is String else ""
	return {"name": name if not name.is_empty() else label, "line": String(d.get("line", "")).strip_edges()
		if d.get("line") is String else "",
		"thing": thing, "materials": mats, "kept": chosen}


## Make [param got] (`{name, line, thing, materials}`, [method answer]) kept in the library under its name: a new prop, or a
## version of the prop already of that name, used ([method ThingLibrary.keep]), a centimeter of it [param unit] meters in life.
## `{name}` or `{error}`.
static func held(got: Dictionary, by: String, note: String, unit := 0.0) -> Dictionary:
	var thing := (got["thing"] as Dictionary).merged({"name": String(got["name"])}, true)
	var err := ThingLibrary.keep(thing, got["materials"], String(got["line"]), by, note, unit)
	if not err.is_empty():
		return {"error": err}
	var name := ThingLibrary.kept_as(ThingLibrary.hash_of(thing, got["materials"]))
	return {"name": name} if not name.is_empty() else {"error": "it could not be kept"}


## Who designed it, in a few words: the agent and its model.
static func by_of(pick: Dictionary) -> String:
	var agent := String(pick.get("agent", "claude"))
	var model := String(pick.get("model", ""))
	return agent if model.is_empty() else "%s %s" % [agent, model]


static func _cm(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else String.num(v, 1)
