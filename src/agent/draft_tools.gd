extends AgentToolset
class_name DraftTools

## DraftTools - the tools an agent works on a draft with, from a file of `data/toolsets/`: the draft is a map of fields and of
## lists whose rows have names, and each tool a row that says what it puts in it, takes out of it, shows of it or hands in. One is
## written with no code beside it.
##
## `draft` is what it begins as (with what it is opened with as `begun` laid over it); `named` the lists in it, each with the
## field its rows are told apart by, or a map: `by` that field, one with none named `else` (or what its `else_of` says) and a
## number, told apart by a slug of it or, `as` "text", as written; `keeps` the fields one put again hands on where it is given
## none; `but` a field whose rows are left to `settles`; `empties`, put as an empty list it is emptied. A list in a map of the
## draft is named by its path (`light/lamps`). `held`, a read, the names nothing puts or takes. `stage`, what it was opened with
## that is let go of as it closes (`release()`, or `halt()` while a call goes on). `guards` (as a tool's `checks`) come before any
## tool, `keeps` is a read done after every change to the draft, and `doing` the line its run is shown by as a tool (`tool`, a
## name) begins, `comes_to` after it what the run has come to once one is answered; `resumes`, more words for whoever goes on with
## a draft. `made` is the read that works the draft out (`away`: on a worker, said so; `opens`: before the first tool of all too),
## done again after every change and before it is handed in. A tool does what its row has, in this order:
##   guards    as `checks`, before anything is changed
##   takes     rows out of `lists`, by the names its argument `from` gives
##   puts its `fields` as they are given, its `merges` laid over the maps there (null takes a key away, a named list in one is put
##   by name), and the rows of each of its `lists`: one of a name already there replaces it where it stands settles the read the
##   whole draft is made by then, or `{"refused": reply, ...}` or `{"error": words}`: nothing is changed; or `{draft, ...}`, the
##   rest of it names for what comes after checks what turns it away: the first whose `where` is above 0, by its `says` (one of
##   the rules file's `replies`), its `told` the
##             slots. `once`: sent back one time only. `fine`: no error, only all there is to say
##   finds a read waited for, a name (`found`) for what comes after; `fails`, the reply where it is `{error}`; `holds`, as
##   `checks`, what turns it away by what was found; `lands`, what of it is laid over the draft looks a picture, the read that
##   takes it (`{image}`, `{images}` - which `counts` for as many as it says - or `{error}`), counted against [method looks_most]
##   but where it is `free`; a name (`found`) for its `told`. `marks`, a read, remembers it under
##             that name, with what `leaves` reads, until a row of it is put again ("whole", the draft itself: until anything that
##             `shows` is changed); `replies` are its own in place of `looked` and `unshown`, or with `answers` those say it. With
##             a `sight`, it is taken only where that is above 0, and the `answers` stand without (`found` is null then)
##   hands     what is handed in, and the tool's last word
##   answers   what it says: a text (or `{error}`), or `says` with its `told`
## `at` (a path, its parts plain or reads) is where in the draft `puts` and `takes` work, one begun there as `begins` says.
##
## Opened with a toolset as `beside`, it adds its tools to that one's. Every read is one of [Pipeline]'s, over these names and
## whatever it was opened with: `draft`, `made`, `args` (the call's), `fits` (those of them that are what their types say), `dir`
## (the job's folder), `left` (the looks left), `looks` (how many taken), `times` (which call of this tool it is, 1 up), `gone`
## (the names it took out), `missing` (those it was given and did not find), `put` (those it put in), `puts` (them by their list),
## `stays` (those it was given that are `held`), `junk` (how many rows were no map), `open` (what says whether its run goes on,
## for a gatherer that waits), `seen` (what is marked as looked at), `here` (what `made` holds under the last of the tool's `at`)
## and the file's own `reads`.
##
## Test: tests/agent/draft_tools_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What is worked on with it."},
	"rules": {"type": "key", "required": true, "blurb": "The file of rules/ its words are in."},
	"looks": {"type": "count", "default": 0, "blurb": "The most pictures a run may take."},
	"closes": {"type": "toggle", "default": false, "blurb": "Handing in closes it."},
	"draft": {"type": "data", "default": {}, "blurb": "What the draft begins as."},
	"named": {"type": "map", "default": {}, "of": {"type": "data"},
		"blurb": "The draft's lists, each with the field its rows are told apart by."},
	"held": {"type": "data", "blurb": "The names nothing puts or takes, in small letters."},
	"stage": {"type": "key", "blurb": "What it was opened with that is let go of as it closes."},
	"made": {"type": "data", "blurb": "The read that works the draft out."},
	"away": {"type": "text", "default": "", "blurb": "Worked out on a worker, said so."},
	"opens": {"type": "toggle", "default": false,
		"blurb": "The draft is worked out before its first tool, not only once it is changed."},
	"guards": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What turns any tool away."},
	"keeps": {"type": "data", "blurb": "The read done after every change to the draft."},
	"doing": {"type": "data", "blurb": "The line its run is shown by as a tool begins."},
	"comes_to": {"type": "data", "blurb": "What it has come to so far, after that line."},
	"resumes": {"type": "data", "blurb": "More words for whoever goes on with its draft."},
	"reads": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "Names for what several of its rows read."},
	"words": {"type": "map", "default": {}, "of": {"type": "data"}, "blurb": "What its words are filled with, a read each."},
	"refuses": {"type": "list", "default": [], "of": {"type": "key"},
		"blurb": "The replies a `settles` may turn a change away with."},
	"tools": {"type": "map", "required": true, "blurb": "Each tool by its name.", "of": {"type": "record", "fields": {
		"args": {"type": "data", "default": {}, "blurb": "Its arguments' types."},
		"required": {"type": "list", "of": {"type": "key"}, "blurb": "Those it must be given."},
		"writes": {"type": "choice", "options": ["nothing", "draft", "job", "note", "episode"], "required": true,
			"blurb": "What it changes."},
		"when": {"type": "text", "blurb": "Offered where this is above 0."},
		"tool": {"type": "key", "blurb": "The name the agent sees, where two rows offer one."},
		"at": {"type": "list", "of": {"type": "data"}, "blurb": "Where in the draft it works."},
		"begins": {"type": "data", "default": {}, "blurb": "What is there before anything is."},
		"guards": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "What turns it away before anything is changed."},
		"takes": {"type": "record", "blurb": "Rows taken out.", "fields": {
			"from": {"type": "key", "required": true, "blurb": "The argument that names them."},
			"lists": {"type": "list", "of": {"type": "text"}, "required": true, "blurb": "The lists they may be in."},
			"keys": {"type": "list", "of": {"type": "text"}, "default": [],
				"blurb": "What else of the draft they may name, by its path."}}},
		"puts": {"type": "record", "blurb": "What is put in.", "fields": {
			"fields": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "Arguments kept as given."},
			"merges": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "Arguments laid over the map there."},
			"lists": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "Arguments whose rows are put by name."}}},
		"settles": {"type": "data", "blurb": "The read the draft is made by then."},
		"checks": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What turns it away."},
		"finds": {"type": "data", "blurb": "A read waited for, `found` for what comes after."},
		"fails": {"type": "key", "blurb": "The reply where that is an error."},
		"holds": {"type": "list", "default": [], "of": {"type": "data"}, "blurb": "What turns it away by what was found."},
		"lands": {"type": "data", "blurb": "What of it is laid over the draft."},
		"looks": {"type": "data", "blurb": "The read that takes its picture."},
		"marks": {"type": "data", "blurb": "What is looked at, remembered until it is put again."},
		"replies": {"type": "map", "default": {}, "of": {"type": "key"}, "blurb": "Its own for `looked` and `unshown`."},
		"leaves": {"type": "data", "default": true, "blurb": "What its mark remembers."},
		"shows": {"type": "toggle", "default": true, "blurb": "What it changes has to be looked at again."},
		"sight": {"type": "text", "blurb": "Its picture is taken where this is above 0, its answer standing without."},
		"free": {"type": "toggle", "default": false, "blurb": "Its picture is not counted, and comes with its answer."},
		"hands": {"type": "data", "blurb": "The read of what is handed in."},
		"told": {"type": "data", "default": {}, "blurb": "The slots of what it says once it has looked or handed in."},
		"answers": {"type": "data", "blurb": "What it says."}}}}}}
const RESUME_FIELDS := ["kept", "made", "_looks", "_sent", "_times", "_seen", "submitted"]

## The toolset's file.
var file := {}
## What it was opened with, by name.
var given := {}
## The draft as written.
var kept := {}
## The line its run is shown by ([method AgentJobs.line_of]), "" before any tool is called.
var doing := ""
## What the draft was last worked out as.
var made := {}
var _comes_to := ""
var _sent := {}                 # a check sent back once -> true
var _times := {}                # a tool -> how often it was called
var _seen := {}                 # what is marked as looked at -> what that left


## The toolset [param name] of data/toolsets/, opened in [param job_dir] with [param with] by name; [param keep]: its run goes on.
static func of(name: String, job_dir: String, with := {}, keep := false) -> DraftTools:
	return DraftTools.new(Data.read("toolsets", name), job_dir, with, keep)


## What [param toolset] was opened with as [param named]; null where it is none of these.
static func given_to(toolset: Variant, named: String) -> Variant:
	return (toolset as DraftTools).given.get(named) if toolset is DraftTools else null


func _init(doc: Dictionary, job_dir: String, with := {}, keep := false) -> void:
	file = doc
	rules = String(doc["rules"])
	given = with
	closes_on_hand_in = bool(doc.get("closes", false))
	kept = (doc.get("draft", {}) as Dictionary).duplicate(true)
	kept.merge((with.get("begun", {}) as Dictionary).duplicate(true), true)
	if not job_dir.is_empty():
		begin_run(job_dir, keep, true)


## One call at a time: a draft is worked out between two of them.
func _one_at_a_time() -> bool:
	return true


## Closed: what it holds is let go of now, or given up and let go of once the call in hand is over.
func release() -> void:
	super()
	var held := _stage()
	if held != null:
		held.call("halt" if _busy else "release")


## What is worked out as it opens is worked out again: its stage came up new.
func resumed() -> void:
	if bool(file.get("opens", false)):
		made = {}


## Whether its run goes on.
func is_open() -> bool:
	return not _released


func resume_note() -> String:
	return String(Bench.new(self, {}).read(file["resumes"])) if file.has("resumes") else ""


func so_far() -> String:
	return _comes_to


## What [param toolset] holds in its draft as [param named]; null where it is none of these.
static func held_in(toolset: Variant, named: String) -> Variant:
	return (toolset as DraftTools).kept.get(named) if toolset is DraftTools else null


func _answered() -> void:
	if file.has("comes_to"):
		_comes_to = String(Bench.new(self, {}).read(file["comes_to"]))
	if _released and _stage() != null:
		_stage().call("release")


func _stage() -> Object:
	return given.get(file.get("stage", ""))


func rows_of() -> Dictionary:
	return file["tools"]


func looks_most() -> int:
	return int(file.get("looks", 0))


## The toolset it was opened `beside`, whose tools are offered first.
func _beside_tools() -> Object:
	return given.get("beside")


func instructions() -> String:
	var first := _beside_tools()
	return super() if first == null else String(first.call("instructions")) + " " + super()


## The draft as written - the shape a one-reply answer has.
func draft() -> Dictionary:
	return kept.duplicate(true)


func _words() -> Dictionary:
	return Bench.new(self, {}).told_all(file.get("words", {}))


func _offered(row: Dictionary) -> bool:
	return not row.has("when") or Bench.new(self, {}).number(String(row["when"])) > 0.0


func _by_row(key: String, row: Dictionary, args: Dictionary) -> Variant:
	_times[key] = int(_times.get(key, 0)) + 1
	var bench := Bench.new(self, args,
		{"times": _times[key], "gone": [], "missing": [], "put": [], "puts": {}, "stays": [], "junk": 0, "seen": _seen,
		"tool": key,
		"fits": _fitting(args, row.get("args", {}))})
	if file.has("doing"):
		doing = String(bench.read(file["doing"]))
	var no := _turned_away("any", file.get("guards", []), bench)
	if no.is_empty():
		no = _turned_away(key + " guard", row.get("guards", []), bench)
	if no.is_empty() and row.has("looks") and not bool(row.get("free", false)) and not row.has("sight"):
		no = looks_spent(looks_most())
	if not no.is_empty():
		return no
	if made.is_empty() and bool(file.get("opens", false)):
		await _work_out()
	bench.path = (row.get("at", []) as Array).map(bench.handed_on)
	if row.has("takes") or row.has("puts") or row.has("settles"):
		no = _changed(row, args, bench)
		if not no.is_empty():
			return no
		if file.has("keeps"):
			bench.read(file["keeps"])
	if String(row.get("writes", "nothing")) != "nothing":
		await _work_out()
	no = _turned_away(key, row.get("checks", []), bench)
	if not no.is_empty():
		return no
	if row.has("finds"):
		var found: Variant = await bench.waited(row["finds"])
		bench.slots["found"] = found
		if row.has("fails") and found is Dictionary and (found as Dictionary).has("error"):
			return {"text": reply(String(row["fails"]), found), "error": true}
		no = _turned_away(key + " found", row.get("holds", []), bench)
		if not no.is_empty():
			return no
		if row.has("lands"):
			kept.merge(bench.read(row["lands"]), true)
	if row.has("sight"):
		var taken: Variant = await bench.waited(row["looks"]) if bench.number(String(row["sight"])) > 0.0 else null
		var images := _images_of(taken)
		if not images.is_empty():
			_looks += 1
			_mark(row, bench)
		bench.slots["found"] = taken
		var said := await _answer(row, bench)
		return said.merged({"images": images} if not images.is_empty() else {"error": true} if taken is Dictionary
			and (taken as Dictionary).has("error") else {})
	if row.has("looks"):
		return await _looked(row, bench)
	if row.has("hands"):
		return hand_in(bench.read(row["hands"]), bench.told_all(row.get("told", {})))
	return await _answer(row, bench)


# What [param row] answers.
func _answer(row: Dictionary, bench: Bench) -> Dictionary:
	var says: Dictionary = row["answers"]
	if says.has("says") and not String(says["says"]).contains("."):
		return {"text": reply(String(says["says"]), bench.told_all(says.get("told", {})))}
	var got: Variant = await bench.waited(says)
	return {"text": String(got["error"]), "error": true} if got is Dictionary else {"text": String(got)}


# The first of [param checks] whose `where` is above 0, as it is answered; {} for none.
func _turned_away(key: String, checks: Array, bench: Bench) -> Dictionary:
	for i in checks.size():
		var check: Dictionary = checks[i]
		var id := "%s %d" % [key, i]
		if _sent.has(id):
			continue
		var scope := Pipeline.Scope.new(bench)
		var slots := scope.told_all(check.get("told", {}), check.get("terms", []))
		if scope.number(String(check["where"])) <= 0.0:
			continue
		if bool(check.get("once", false)):
			_sent[id] = true
		var out := {"text": reply(String(check["says"]), slots)}
		return out if bool(check.get("fine", false)) else out.merged({"error": true})
	return {}


## The draft worked out as it stands.
func _work_out() -> void:
	if not file.has("made"):
		return
	var bench := Bench.new(self, {})
	var got: Variant
	if String(file.get("away", "")).is_empty():
		got = await bench.waited(file["made"])
	else:
		got = await Workers.away(func() -> Variant: return bench.read(file["made"]), String(file["away"]))
	made = got if got is Dictionary else {}


# What [param row]'s picture is, counted, with what is said beside it.
func _looked(row: Dictionary, bench: Bench) -> Dictionary:
	var got: Variant = await bench.waited(row["looks"])
	var seen: Dictionary = got if got is Dictionary else {}
	var images := _images_of(seen)
	bench.slots["found"] = seen
	if bool(row.get("free", false)):
		return (await _answer(row, bench)).merged({"images": images})
	if seen.has("error") or not seen.has("images") and images.is_empty():
		return {"text": reply(_own(row, "unshown"),
			bench.told_all(row.get("told", {})).merged({"error": String(seen.get("error", ""))}, true)), "error": true}
	_mark(row, bench)
	# a picture of several counts for as many as it says
	_looks += int(seen.get("counts", 1)) - 1
	if row.has("answers"):
		_looks += 1
		return (await _answer(row, bench)).merged({"images": images})
	return {"text": look_taken(looks_most(), _own(row, "looked"), bench.told_all(row.get("told", {}))), "images": images}


static func _images_of(got: Variant) -> Array:
	if not (got is Dictionary):
		return []
	return got["images"] if (got as Dictionary).has("images") else [got["image"]] if (got as Dictionary).get("image") != null \
		else []


func _mark(row: Dictionary, bench: Bench) -> void:
	if row.has("marks"):
		_seen[str(bench.handed_on(row["marks"]))] = bench.handed_on(row.get("leaves", true))


func _own(row: Dictionary, said: String) -> String:
	return String((row.get("replies", {}) as Dictionary).get(said, said))


# The draft as [param row] changes it by [param args]; what turns it away, else {}.
func _changed(row: Dictionary, args: Dictionary, bench: Bench) -> Dictionary:
	var path := bench.path
	var held: Array = bench.read(file["held"]) if file.has("held") else []
	var whole := kept.duplicate(true)
	var there: Variant = DataPath.at(whole, path) if not path.is_empty() else whole
	var here: Dictionary = there if there is Dictionary else (row.get("begins", {}) as Dictionary).duplicate(true)
	if row.has("takes"):
		var takes: Dictionary = row["takes"]
		var names := Array(DataPath.strings(args.get(takes["from"])))
		var stays := names.filter(func(n: String) -> bool: return held.has(n.strip_edges().to_lower()))
		(bench.slots["stays"] as Array).append_array(stays)
		names = names.filter(func(n: String) -> bool: return not stays.has(n))
		var found := {}
		for list: String in takes["lists"]:
			var at := _list_at(here, list)
			if at.is_empty() or list.contains("/") and not (at["in"] as Dictionary).has(at["key"]):
				continue
			var map: Dictionary = at["in"]
			var gone := names.map(_name_of.bind(list))
			for r: Variant in map.get(at["key"], []):
				if gone.has(_name_in(list, r)):
					(bench.slots["gone"] as Array).append(str((r as Dictionary).get(_by(list), "")))
					found[_name_in(list, r)] = true
			map[at["key"]] = (map.get(at["key"], []) as Array).filter(func(r: Variant) -> bool: return not gone.has(_name_in(list, r)))
			names = names.filter(func(n: String) -> bool: return not found.has(_name_of(n, list)))
		for key: String in takes.get("keys", []):
			var at := _list_at(here, key)
			for n: String in names.duplicate():
				if n.strip_edges().to_lower() == key.get_slice("/", key.get_slice_count("/") - 1) and not at.is_empty() \
					and (at["in"] as Dictionary).has(at["key"]):
					(at["in"] as Dictionary).erase(at["key"])
					(bench.slots["gone"] as Array).append(n)
					names.erase(n)
		(bench.slots["missing"] as Array).append_array(names)
	if row.has("puts"):
		var puts: Dictionary = row["puts"]
		for f: String in puts.get("fields", []):
			if args.has(f) and _fits(args[f], (row.get("args", {}) as Dictionary).get(f)):
				here[f] = String(args[f]).strip_edges() if args[f] is String else args[f]
		for f: String in puts.get("merges", []):
			if args.get(f) is Dictionary:
				here[f] = _laid_over(f, DataPath.record(here.get(f)), args[f], bench)
		for list: String in puts.get("lists", []):
			if args.has(list) or not _has(list, "empties"):
				here[list] = _put(list, here.get(list, []), args.get(list), bench, held)
	whole = here if path.is_empty() else DataPath.put(whole, path, here)
	if row.has("settles"):
		var got: Variant = Bench.new(self, args, bench.slots.merged({"draft": whole})).read(row["settles"])
		if not (got is Dictionary) or (got as Dictionary).has("refused"):
			return {"text": reply(String(got["refused"]), got), "error": true}
		if (got as Dictionary).has("error"):
			return {"text": String(got["error"]), "error": true}
		whole = got
		if (got as Dictionary).get("draft") is Dictionary:
			whole = got["draft"]
			bench.slots.merge(got as Dictionary, true)
			bench.slots.erase("draft")
	if bool(row.get("shows", true)) and whole != kept:
		_seen.erase("whole")
	kept = whole
	return {}


# [param over] laid over map [param was] at [param path] of the draft: null takes a key away, and a named list in it is put by
# name, an empty one emptying it.
func _laid_over(path: String, was: Dictionary, over: Dictionary, bench: Bench) -> Dictionary:
	var out := was.duplicate()
	for k: Variant in over:
		var key: Variant = String(k).strip_edges()
		var at := "%s/%s" % [path, key]
		if over[k] == null:
			out.erase(key)
		elif (file.get("named", {}) as Dictionary).has(at) and over[k] is Array:
			out[key] = [] if (over[k] as Array).is_empty() \
				else _put(at, out[key] if out.get(key) is Array else [], over[k], bench, [])
		else:
			out[key] = over[k]
	return out


# Where [param path] is under [param here]: `{in: the map it is a key of, key}`; {} where no map is there.
static func _list_at(here: Dictionary, path: String) -> Dictionary:
	var at: Variant = here
	for part in path.split("/").slice(0, -1):
		at = (at as Dictionary).get(part) if at is Dictionary else null
	return {"in": at, "key": path.get_slice("/", path.get_slice_count("/") - 1)} if at is Dictionary else {}


# Whether [param v] is what argument schema [param schema] says it is.
static func _fits(v: Variant, schema: Variant) -> bool:
	match String(DataPath.record(schema).get("type", "")):
		"object":
			return v is Dictionary
		"string":
			return v is String
		"array":
			return v is Array
	return true


# Those of [param args] that are what their [param types] say; a row alone stands for a list of one.
static func _fitting(args: Dictionary, types: Dictionary) -> Dictionary:
	var out := {}
	for a: String in args:
		if _fits(args[a], types.get(a)) or args[a] is Dictionary and _fits([], types.get(a)):
			out[a] = args[a]
	return out


func _has(list: String, option: String) -> bool:
	return file["named"][list] is Dictionary and (file["named"][list] as Dictionary).has(option)


# [param rows] put into [param was], the draft's list [param list]: one of a name already there in its place, the rest after, none
# of those [param held]; their names said of the call, and no longer marked as looked at.
func _put(list: String, was: Array, rows: Variant, bench: Bench, held: Array) -> Array:
	var all := _has(list, "empties") and rows is Array and (rows as Array).is_empty()
	var out: Array = [] if all else was.duplicate()
	var names: Array = (bench.slots["puts"] as Dictionary).get_or_add(list, [])
	var about: Dictionary = file["named"][list] if file["named"][list] is Dictionary else {}
	for r: Variant in rows if rows is Array else [rows]:
		if not (r is Dictionary):
			bench.slots["junk"] += 0 if r == null else 1
			continue
		if about.has("but") and (r as Dictionary).has(about["but"]):
			continue
		if not about.is_empty():
			r = (r as Dictionary).duplicate(true)
			var called := DataPath.text((r as Dictionary).get(about["by"])).strip_edges()
			if called.is_empty():
				called = "%s %d" % [(r as Dictionary).get(about.get("else_of", ""), about["else"]), out.size() + 1]
			r[about["by"]] = Manuscript.slug(called) if _slugged(list) else called
		var name := _name_in(list, r)
		if held.has(name.to_lower()):
			(bench.slots["stays"] as Array).append(name)
			continue
		if not names.has(name):
			names.append(name)
		if not (bench.slots["put"] as Array).has(name):
			(bench.slots["put"] as Array).append(name)
		_seen.erase(name)
		var at := -1
		for i in out.size() if not name.is_empty() else 0:
			if _name_in(list, out[i]) == name:
				at = i
		if at >= 0:
			for k: String in about.get("keeps", []):
				if not (r as Dictionary).has(k) and (out[at] as Dictionary).has(k):
					r[k] = out[at][k]
			out[at] = r
		else:
			out.append(r)
	return out


func _name_in(list: String, row: Variant) -> String:
	return _name_of((row as Dictionary).get(_by(list), ""), list) if row is Dictionary else ""


func _name_of(v: Variant, list: String) -> String:
	return Manuscript.slug(str(v)) if _slugged(list) else str(v).strip_edges() if file["named"][list] is Dictionary \
		else str(v).strip_edges().to_lower()


func _slugged(list: String) -> bool:
	return file["named"][list] is Dictionary and String((file["named"][list] as Dictionary).get("as", "")) != "text"


# The field the rows of the draft's list [param list] are told apart by.
func _by(list: String) -> String:
	return String(file["named"][list]["by"] if file["named"][list] is Dictionary else file["named"][list])


## What a toolset's rows read: [Pipeline]'s reads, over what the toolset was opened with and has in hand.
class Bench extends Pipeline.Facts:
	var path: Array = []
	var slots := {}
	var _of: DraftTools
	var _args := {}

	func _init(of: DraftTools, args: Dictionary, with := {}) -> void:
		super(null, null)
		_of = of
		_args = args
		slots = with

	func value(n: String) -> Variant:
		if slots.has(n):
			return slots[n]
		match n:
			"draft":
				return _of.draft()
			"made":
				return _of.made
			"args":
				return _args
			"dir":
				return _of.dir
			"looks":
				return _of.looks_used()
			"left":
				return _of.looks_most() - _of.looks_used()
			"open":
				return _of.is_open
			"here":
				return _of.made.get(path[-1])
		return read(_of.file["reads"][n]) if (_of.file.get("reads", {}) as Dictionary).has(n) else _of.given.get(n)

	func told_all(reads: Dictionary) -> Dictionary:
		return Pipeline.Scope.new(self).told_all(reads, [])

	## Read [param r], waited for where its gatherer waits.
	func waited(r: Dictionary) -> Variant:
		if not r.has("asks"):
			return read(r)
		return await Pipeline.gathered(String(r["asks"]), (r.get("with", []) as Array).map(handed_on))
