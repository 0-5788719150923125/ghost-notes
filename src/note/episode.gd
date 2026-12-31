extends KeptSteps
class_name Episode

## Episode - one episode of a show made in steps, as it lies on disk: everything one seed of a show produced, under
## `<root>/<show>/<seed>/`, one file a step, written the moment it is made, so:
##
##   - making a seed again uses what it produced, and nothing is made twice by accident (it costs the author's quota);
##   - a step that failed, or a run that quit half way, picks up where it stopped ([ShowProducer]);
##   - every step is kept, never deleted ([KeptSteps]): what replaces a step's file moves it a version back first, a hand's
##     edit is a version too, and each step's record says who made it and from what.
##
## Each step's file is read and written here, through [Files]. The job folders under `jobs/` keep every prompt exactly as sent,
## beside the reply and its resume records ([method job_dir], [AgentResume]).
##
## Which steps it has, what each is made from and which of those it waits on only for order are its pipeline's ([member pipeline],
## [Pipeline]: rows of `data/pipelines/`), and so is each one's file. What is so of an episode is asked of it by the names of that
## file ([method fact], [method says], [method copied]); what they are worked from that no step made is [method handed].

## The folder of an episode its paintings to be cut land in ([method painted_of]).
const PAINTED := "painted"
## Where episodes live: `<root>/<show>/<seed>/`.
const ROOT := "user://table"

## Where episodes live. Moved aside under test, so a test never touches the author's episodes.
static var root := ROOT
## How a deleted episode's folder is thrown away, when set: the test's seam, so a check never fills the author's trash
## (`(path) -> String`, "" done, else why not: [method Files.remove_tree]). Unset, it goes to the system's trash ([method trash]).
static var discard: Callable = Callable()

## The step that is all an episode says, and its take beside it ([method keep_take]).
const SCRIPT := "script"
const TAKE := "take.wav"

var show := ""
var seed := 0
## What it is made by; null for an episode that lists its steps itself.
var pipeline: Pipeline = null
## What the note hands a step while it is made, by name ([method ShowProducer._given]).
var given := {}
## Names of its pipeline that stand for what is held here, whatever they read.
var known := {}
## The format the note shows it in, for one with no plan yet: set as it is opened, "" for none.
var meant := ""
## The frame its pictures are painted for now, a key of [constant Format.FRAME_SIZES], told by whoever has it open; landscape for
## one nobody frames (a test, a render).
var frame := "landscape"


## Episode [param seed_value] of [param show_key], made by pipeline [param made_by] ("": the one named as the folder they live
## in).
static func open(show_key: String, seed_value: int, made_by := "") -> Episode:
	var e := Episode.new()
	e.pipeline = _pipeline(made_by)
	e.locate(show_key, seed_value)
	return e


## The episode kept in folder [param path] (absolute, or under user://): `<show>/<seed>`, named by the folder's own names.
static func at_dir(path: String, made_by := "") -> Episode:
	var e := Episode.new()
	e.pipeline = _pipeline(made_by)
	e.locate_at(path)
	return e


static func _pipeline(made_by: String) -> Pipeline:
	return Pipeline.of(made_by if not made_by.is_empty() else ROOT.get_file())


## Every seed of [param show_key] with the step episodes are listed by ([member Pipeline.listed]), newest first: `[{seed, plan,
## at}]`, `plan` what that step made - {} for one not made yet that has a [Direction] of its own (`direction`, its words).
static func history(show_key: String, made_by := "") -> Array:
	var base := ProjectSettings.globalize_path(root.path_join(show_key))
	var by := _pipeline(made_by)
	var out: Array = []
	if not DirAccess.dir_exists_absolute(base):
		return out
	for d in DirAccess.get_directories_at(base):
		if not String(d).is_valid_int():
			continue
		var p := base.path_join(d).path_join(by.file_named(by.listed))
		var got: Variant = json_at(p) if FileAccess.file_exists(p) else null
		if got is Dictionary:
			out.append({"seed": int(d), "plan": got, "at": FileAccess.get_modified_time(p)})
			continue
		var told := base.path_join(d).path_join(by.file_named(Direction.KEY)) if not by.file_named(Direction.KEY).is_empty() \
			else ""
		if not told.is_empty() and FileAccess.file_exists(told):
			out.append({"seed": int(d), "plan": {}, "at": FileAccess.get_modified_time(told),
				"direction": FileAccess.get_file_as_string(told)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) > int(b["at"]))
	return out


## The folder of [param show_key]'s episode [param seed_value], absolute.
static func folder(show_key: String, seed_value: int) -> String:
	return ProjectSettings.globalize_path(root.path_join(show_key).path_join(str(seed_value)))


## The episode is [param show_key]'s seed [param seed_value], kept under [member root].
func locate(show_key: String, seed_value: int) -> void:
	show = show_key
	seed = seed_value
	dir = folder(show_key, seed_value)


## The episode is the one kept in folder [param path] (absolute, or under user://): `<show>/<seed>`, named by the folder's own
## names.
func locate_at(path: String) -> void:
	dir = ProjectSettings.globalize_path(path).trim_suffix("/")
	seed = int(dir.get_file())
	show = dir.get_base_dir().get_file()


# --- a step's file ---------------------------------------------------------------------

## The file [param step], or what is kept with the steps by that name, is in ([method Pipeline.file_named]): "" for none.
func file_of(step: String) -> String:
	var named := pipeline.file_named(step) if pipeline != null else ""
	return dir.path_join(named) if not named.is_empty() else ""


## The files [param step] is: its own, and what is kept with it.
func files_of(step: String) -> Array:
	var out := super(step)
	var with: Variant = pipeline.said(step, "with_files") if pipeline != null else null
	for named: String in with if with is Dictionary else {}:
		out.append(dir.path_join(String(with[named])))
	return out


## [param step]'s file as JSON (null where it is missing or no JSON), a copy of it as read once for each time it changes
## ([method Files.held]).
func read_json(step: String) -> Variant:
	var v: Variant = Files.held(file_of(step), json_at)
	return (v as Dictionary).duplicate(true) if v is Dictionary else (v as Array).duplicate(true) if v is Array else v


## The JSON in the file at [param path], null where there is none or it is no JSON.
static func json_at(path: String) -> Variant:
	var raw := FileAccess.get_file_as_string(path)
	if raw.is_empty():
		return null
	var j := JSON.new()
	return j.data if j.parse(raw) == OK else null


## The text in the file at [param path].
static func text_at(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## The file of an episode's folder what happened in the stretch of passage [param say] is kept in, with all that happened before.
static func events_file(say: String) -> String:
	return "events_%s.json" % say.trim_prefix("say:")


## All that had happened in [param ep] before passage [param say] (in the whole of it, for ""), in order.
static func events_before(ep: Episode, say := "") -> Array:
	var out: Array = []
	for step: String in ep.steps():
		if step == say:
			break
		var at := ep.dir.path_join(events_file(step))
		var got: Variant = json_at(at) if step.begins_with("say:") and ep.has(step) and FileAccess.file_exists(at) else null
		if got is Array:
			out = got
	return out


func read_text(step: String) -> String:
	return FileAccess.get_file_as_string(file_of(step))


## Written atomically (temp beside it, then renamed over), so a file that exists is a step that is done. What it replaces goes a
## version back ([method keep_version]) when it says something else: nothing written over is lost.
func write_text(step: String, text: String) -> String:
	var p := file_of(step)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p) != text:
		keep_version(step)
	return Files.write_text(p, text)


func write_json(step: String, value: Variant) -> String:
	return write_text(step, JSON.stringify(value, "\t"))


# --- its steps, by its pipeline -------------------------------------------------------------

func steps() -> Array:
	return Glance.once([self, "steps"], func() -> Array: return pipeline.steps(self)) as Array if pipeline != null else []


func needs(step: String) -> Array:
	return Glance.once([self, "needs", step], func() -> Array: return pipeline.needs(self, step)) as Array if pipeline != null else []


## What [member pipeline] is handed by name that no step's file says: the episode's own folder, show and seed, what its show
## adds, and what the note hands a step being made ([member given]).
func handed(named: String) -> Variant:
	match named:
		"dir":
			return dir
		"show":
			return show
		"seed":
			return seed
		"episode":
			return self
		"meant":
			return meant
		"tall":
			return tall()
		"earlier":
			return history(show, pipeline.key).filter(func(h: Dictionary) -> bool: return int(h["seed"]) != seed).map(
				func(h: Dictionary) -> Episode: return open(show, int(h["seed"]), pipeline.key))
		"kind":
			return StepPlan.row_of(str(handed("step")), pipeline.rows)
		"narrator":
			return Manuscript.NARRATOR
		"said_word":
			return given["said_word"] if given.get("said_word") != null else Manuscript.SAID_WORD
		"longest_quiet":
			return Manuscript.QUIET_MOST
	return given.get(named)


## What [param step] made, held until its file changes and SHARED: a JSON file's value (null where there is none), else its text.
func kept_value(step: String) -> Variant:
	var p := file_of(step)
	return Files.held(p, json_at) if p.get_extension() == "json" else read_text(step)


## What its pipeline's name [param named] stands for, for one [param k] of an `each`; and that as a number ([method
## Pipeline.counted]).
func fact(named: String, k: Variant = null) -> Variant:
	return pipeline.fact(self, named, k)


func says(named: String, k: Variant = null) -> float:
	return Pipeline.counted(fact(named, k))


## ...as a map of the caller's own, which it may change.
func copied(named: String) -> Dictionary:
	var got: Variant = fact(named)
	return (got as Dictionary).duplicate(true) if got is Dictionary else {}


## ...with [param more] handed beside what the note hands.
func fact_handed(named: String, more: Dictionary) -> Variant:
	var was := given
	given = given.merged(more, true)
	var got: Variant = fact(named)
	given = was
	return got


## Each of [param reads] (a name -> a read of [constant Pipeline.READ]), with [param more] handed beside what the note hands, for
## one [param k] of an `each`.
func read_with(reads: Dictionary, more: Dictionary, k: Variant = null) -> Dictionary:
	var was := given
	given = given.merged(more, true)
	var all := pipeline.facts(self).at(k)
	var out := {}
	for named: String in reads:
		out[named] = all.handed_on(reads[named])
	given = was
	return out


## Whether its pictures are painted tall, 2:3 for a portrait frame. A 4:3 frame shows a landscape page.
func tall() -> bool:
	return frame == "portrait"


## Every step made - but those its pipeline can do without.
func complete() -> bool:
	return steps().all(func(s: String) -> bool: return bool(pipeline.said(s, "optional", false)) or has(s))


## What is wrong with the episode as it stands, in words - [] for nothing: a step's file that does not parse, what its pipeline's
## `checks` say, and each step made from something changed since. Reads only: what `--episode-check` prints, in seconds.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	if not has(pipeline.listed):
		out.append("there is no %s here (%s)" % [pipeline.listed, dir])
		return out
	for step: String in steps():
		if has(step) and file_of(step).get_extension() == "json" and read_json(step) == null:
			out.append("%s does not parse as JSON" % file_of(step).get_file())
	for named: String in pipeline.checks:
		out.append_array(PackedStringArray(DataPath.strings(fact(named))))
	if take_matches():
		var cut := cut_said(int((_take_side() as Dictionary).get("cut", 0)))
		if not cut.is_empty():
			out.append(cut)
	for step: String in steps():
		if stale(step):
			out.append("%s is stale: made from something that has changed since%s" % [step, " (kept)" if kept(step) else ""])
	return out


# --- what it says, and its take -----------------------------------------------------------

## All it says, ready to speak - "" until it is put together. Asked every frame: read again only when its file changes.
func script() -> String:
	return Files.held(file_of(SCRIPT), text_at) if has(SCRIPT) else ""


## The voice's take, kept: a sound file and its sidecar (every word's time), with the digest of the script it was said from - not
## a step: a function of the words and the voices, made again cheaply ([TakeCache]) and never by Generate.
func take_file() -> String:
	return dir.path_join(TAKE)


## Whether the take kept was said from the script as it stands - and, given [param sig] ([method ReadingPanel.take_sig]), in the
## voices as they stand: where it was, the show plans on its words' times and the reading plays it.
func take_matches(sig := "") -> bool:
	var side: Variant = _take_side() if FileAccess.file_exists(take_file()) else null
	return side is Dictionary and has(SCRIPT) and String((side as Dictionary).get("script_sha", "")) == digest(SCRIPT) \
		and (sig.is_empty() or String((side as Dictionary).get("sig", "")) == sig)


## Why lines of the take kept that were meant for an actor's voice are in their reader's (its sidecar's `unconverted`), "" for
## none.
func take_left() -> String:
	var side: Variant = _take_side() if FileAccess.file_exists(take_file()) else null
	return String((side as Dictionary).get("unconverted", "")) if side is Dictionary else ""


## The take kept: its length in seconds (its last word's end and its outro), 0 for none.
func take_length() -> float:
	var side: Variant = _take_side()
	var words: Array = (side as Dictionary).get("words", []) if side is Dictionary \
		and (side as Dictionary).get("words") is Array else []
	if words.is_empty() or not (words.back() is Dictionary):
		return 0.0
	var out: Variant = ((side as Dictionary).get("bookend", {}) as Dictionary).get("out", 0.0) \
		if (side as Dictionary).get("bookend") is Dictionary else 0.0
	return float((words.back() as Dictionary).get("t1", 0.0)) + float(out)


# The take kept's sidecar, held and SHARED (it is large, and asked of at every refresh). null for none.
func _take_side() -> Variant:
	return Files.held(take_file().get_basename() + ".json", json_at)


## [param wav] (a take just rendered) and its sidecar kept as the episode's take, said from the script as it stands now. "" done.
func keep_take(wav: String) -> String:
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(wav.get_basename() + ".json"))
	if not (side is Dictionary):
		return "the take's sidecar is unreadable"
	(side as Dictionary)["script_sha"] = digest(SCRIPT)
	# ...never into an episode thrown away while it was said: its folder made again would bring it back
	if not DirAccess.dir_exists_absolute(dir):
		return "its episode is gone"
	if not Files.copy(wav, take_file()).is_empty():
		return "could not keep the take"
	return _put(take_file().get_basename() + ".json", JSON.stringify(side))


## What is said of a take whose last [param words] words its end cut off (its sidecar's `cut`), "" for none.
static func cut_said(words: int) -> String:
	return "" if words <= 0 else ("The reading runs past the end of the video: its last %d word%s cut. Write it shorter, "
		+ "or give the Intro and outro a longer Length.") % [words, " is" if words == 1 else "s are"]


# --- what its agent made first --------------------------------------------------------------

## What [param step]'s row keeps of it as its agent made it (its `first`), while a hand's version of the step stands: {} for none.
func first_of(step: String) -> Dictionary:
	var at := _first_file(step)
	if at.is_empty() or String(record(step).get("by", "")) != "hand":
		return {}
	var got: Variant = Files.held(at, json_at)
	return got if got is Dictionary else {}


## That kept, before a hand or a refining agent changes the step: where none is, or the step stands as its agent made it. "" kept
## or nothing to keep, else why not.
func keep_first(step: String) -> String:
	var at := _first_file(step)
	var got: Variant = read_json(step)
	if at.is_empty() or not (got is Dictionary) or FileAccess.file_exists(at) and String(record(step).get("by", "")) == "hand":
		return ""
	var out := {}
	for field: String in (pipeline.said(step, "first") as Dictionary)["fields"]:
		out[field] = (got as Dictionary).get(field)
	return _put(at, JSON.stringify(out, "\t"))


func _first_file(step: String) -> String:
	var first: Variant = pipeline.said(step, "first") if pipeline != null else null
	return dir.path_join(String((first as Dictionary)["file"])) if first is Dictionary else ""


## A step made: made anew by its agent, what was kept of the last is let go.
func note_made(step: String, by: String, from := {}) -> String:
	var at := _first_file(step)
	if by != "hand" and not at.is_empty() and FileAccess.file_exists(at):
		Files.remove(at)
	return super(step, by, from)


# --- what is made from what ------------------------------------------------------------

## Whether [param to] waits on [param from] only for order: listed in its [method needs], yet not made from it, so [param from]
## made again leaves [param to] as it is.
func order_only(from: String, to: String) -> bool:
	return pipeline != null and pipeline.order_only(from, to)


## Everything made from [param step], directly or through another step - never through an edge kept only for order
## ([method order_only]).
func dependents(step: String) -> Array:
	var out: Array = []
	var frontier := [step]
	while not frontier.is_empty():
		var s := String(frontier.pop_front())
		for t: Variant in steps():
			var ts := String(t)
			if out.has(ts) or ts == step:
				continue
			if order_only(s, ts):
				continue
			if needs(ts).has(s):
				out.append(ts)
				frontier.append(ts)
	return out


## What each step would take with it, for every step at once (step -> [method dependents]): [method needs] may parse the
## episode's files on every call, and a list of steps that says what each redo throws away would otherwise parse them row by
## row.
func all_dependents() -> Dictionary:
	var made_into := {}
	var all := steps()
	for t: Variant in all:
		for s: Variant in needs(String(t)):
			if order_only(String(s), String(t)):
				continue
			if not made_into.has(String(s)):
				made_into[String(s)] = []
			(made_into[String(s)] as Array).append(String(t))
	var out := {}
	for step: Variant in all:
		var from := String(step)
		var reached: Array = []
		var frontier: Array = [from]
		while not frontier.is_empty():
			for t: Variant in made_into.get(String(frontier.pop_front()), []):
				if t != from and not reached.has(t):
					reached.append(t)
					frontier.append(t)
		out[from] = reached
	return out


## What making [param roots] again makes again with them, as a cascade does: every step made from them, and from those, in the
## order steps are made - but a 🔒 kept step ([method kept]) and whatever is reached only through one. The roots themselves are not
## in it.
func remade_with(roots: Array) -> Array:
	var made_into := {}
	var all := steps()
	for t: Variant in all:
		for s: Variant in needs(String(t)):
			if not order_only(String(s), String(t)):
				if not made_into.has(String(s)):
					made_into[String(s)] = []
				(made_into[String(s)] as Array).append(String(t))
	var reached := {}
	var frontier: Array = roots.duplicate()
	while not frontier.is_empty():
		for t: Variant in made_into.get(String(frontier.pop_front()), []):
			if reached.has(t) or roots.has(t) or kept(String(t)):
				continue
			reached[t] = true
			frontier.append(t)
	return all.filter(func(s: Variant) -> bool: return reached.has(String(s)))


## What [param step] is made from as it stands, each made step it needs (never one it waits on only for order) -> its digest:
## where its row says what it is painted from alone ([method Pipeline.key_of]), that; where it says it is `made_of` more, all of
## those; and the rules it is made `under`, as `marks`.
func made_from(step: String) -> Dictionary:
	if pipeline == null:
		return super(step)
	var by_key := pipeline.key_of(self, step)
	if not by_key.is_empty():
		return {"page": by_key}
	var out := {}
	var of: Array = pipeline.said(step, "made_of", [])
	for from: String in needs(step) if of.is_empty() else steps().filter(func(s: String) -> bool: return of.has(StepPlan.row_of(s, pipeline.rows))):
		if not order_only(from, step) and has(from):
			out[from] = digest(from)
	var rules := _under(step)
	if not rules.is_empty():
		out["marks"] = rules
	return out


# The fingerprint of the rules [param step] is made under now, "" where its row names none.
func _under(step: String) -> String:
	var under: Variant = pipeline.said(step, "under")
	return DataPath.text(pipeline.facts(self).read(under)) if under is Dictionary else ""


## Whether [param step] is made from something that has changed since ([method KeptSteps.stale]): by what it was recorded as made
## from, or by the rules it was made under.
func stale(step: String) -> bool:
	return bool(Glance.once([self, "stale", step], _stale.bind(step)))


func _stale(step: String) -> bool:
	var from: Variant = record(step).get("from")
	var rules := _under(step) if pipeline != null and from is Dictionary and has(step) else ""
	if not rules.is_empty():
		var was := String((from as Dictionary).get("marks", ""))
		if String(pipeline.stands.get(was, was)) != rules:
			return true
	if pipeline != null and from is Dictionary and (from as Dictionary).has("page") and has(step):
		var by_key := pipeline.key_of(self, step)
		if not by_key.is_empty():
			return String((from as Dictionary)["page"]) != by_key
	return super.stale(step)


## Every step whose row says what it is painted from alone, recorded as made from the steps it needs and fresh by them, recorded
## as painted from that instead: before one of those is written again, so it is judged by its own. "" written, else why not.
func adopt_keys() -> String:
	var all := records().duplicate(true)
	var changed := false
	for s: String in steps():
		if pipeline == null or pipeline.said(s, "key") == null or not has(s) or not (all.get(s) is Dictionary):
			continue
		var from: Variant = (all[s] as Dictionary).get("from")
		if from is Dictionary and not (from as Dictionary).has("page") and not super.stale(s):
			all[s]["from"] = {"page": pipeline.key_of(self, s)}
			changed = true
	return _write_records(all) if changed else ""


## Folder [param fresh] put in place as the episode's [param named], what stood there kept one back, the one before that gone:
## each moved, never copied (a painting's maps are half a gigabyte). "" done, else why not, and what stood stands.
func swap_folder(named: String, fresh: String) -> String:
	var live := ProjectSettings.globalize_path(dir.path_join(named))
	if fresh == live:
		return ""
	var prev := ProjectSettings.globalize_path(dir.path_join(VERSIONS_DIR).path_join("_%s_prev" % named))
	if DirAccess.dir_exists_absolute(live):
		Files.remove_tree(prev)
		DirAccess.make_dir_recursive_absolute(prev.get_base_dir())
		if DirAccess.rename_absolute(live, prev) != OK:
			return "its last %s could not be kept one back" % named
	if DirAccess.rename_absolute(fresh, live) != OK:
		if DirAccess.dir_exists_absolute(prev) and not DirAccess.dir_exists_absolute(live):
			DirAccess.rename_absolute(prev, live)
		return "its new %s could not be put in place" % named
	return ""


# --- a painting, judged -----------------------------------------------------------------

## Where [param step]'s painting lands before it is cut off its ground into the step's own file.
func painted_of(step: String) -> String:
	return dir.path_join(PAINTED).path_join(file_of(step).get_file())


## What was sent back of painting [param step] so far: a list of faults per painting, oldest first. Kept beside the episode, no
## step; the painter of the next is told it.
func sent_back(step: String) -> Array:
	var raw := FileAccess.get_file_as_string(_sent_file(step))
	var j := JSON.new()
	return j.data if not raw.is_empty() and j.parse(raw) == OK and j.data is Array else []


## Every fault found in it, once.
func faults_of(step: String) -> Array:
	var out: Array = []
	for round: Variant in sent_back(step):
		for f in DataPath.strings(round):
			if not out.has(f):
				out.append(f)
	return out


## Painting [param step] sent back for [param faults]. "" written.
func send_back(step: String, faults: Array) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	return Files.write_text(_sent_file(step), JSON.stringify(sent_back(step) + [faults], "\t"))


func _sent_file(step: String) -> String:
	var named := String(pipeline.said(step, "sends", "")) if pipeline != null else ""
	return dir.path_join(named.replace("K", str(StepPlan.k_of(step))) if not named.is_empty()
		else "sent_back_%s.json" % "_".join(step.split(":").slice(1)))


## [param step] thrown away, and everything made from it, each moved a version back and never deleted ([method keep_version]): how
## what a look sent back is painted again. Returns what went. A painting starts with nothing sent back, unless [param keep_sent].
func invalidate(step: String, keep_sent := false) -> Array:
	var gone := [step] + dependents(step)
	for s: String in gone:
		keep_version(s, true)
		if not keep_sent and FileAccess.file_exists(_sent_file(s)):
			Files.remove(_sent_file(s))
	return gone


# --- a person by another name --------------------------------------------------------------

## The word files a rename reads and rewrites - never the records, nor the take's own (said again from the script).
const WORD_FILES := ["json", "txt", "md"]
const NOT_RENAMED := [RECORD_FILE, "take.json", "take_es_mixed.json", "take_es_whole.json"]


## Whether [param text] names [param name], whole and in its own case; and [param text] with [param old], so, called [param new].
static func names_in(text: String, name: String) -> bool:
	return not name.is_empty() and _whole(name).search(text) != null


static func renamed_in(text: String, old: String, new: String) -> String:
	return text if old.is_empty() else _whole(old).sub(text, new, true)


static func _whole(name: String) -> RegEx:
	var esc := ""
	for c in name:
		esc += ("\\" + c) if ".^$*+?()[]{}|\\/".contains(c) else c
	return RegEx.create_from_string("(?<![\\p{L}\\p{N}_])" + esc + "(?![\\p{L}\\p{N}_])")


## The files a rename reads: every word file at its folder's top.
func _word_files() -> Array:
	return Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return WORD_FILES.has(f.get_extension()) and not NOT_RENAMED.has(f)) \
		if DirAccess.dir_exists_absolute(dir) else []


## Whether anything it made names [param name].
func names(name: String) -> bool:
	return _word_files().any(func(f: String) -> bool: return names_in(FileAccess.get_file_as_string(dir.path_join(f)), name))


## [param old] called [param new] in everything it made: the script and its passages, what was played, the plan, what is still to
## be painted. A rename is no step's making: every record is carried over ([method KeptSteps.carry_over]), so what was stale stays
## stale and nothing else goes stale; each step whose file changes is kept a version back first. The take is said again from the
## script as it then stands, and only the lines that say the name are new ([TakeCache]). "" done, else why not.
func rename_person(old: String, new: String) -> String:
	if not DirAccess.dir_exists_absolute(dir):
		return ""
	var err := adopt_keys()
	return err if not err.is_empty() else carry_over(func() -> String: return _rewrite(old, new))


func _rewrite(old: String, new: String) -> String:
	var owner := {}
	for step: String in steps():
		for f: String in files_of(step):
			owner[f] = step
	for f: String in _word_files():
		var path := dir.path_join(f)
		var text := FileAccess.get_file_as_string(path)
		var now := renamed_in(text, old, new)
		if now == text:
			continue
		var err := keep_version(String(owner[path])) if owner.has(path) else ""
		if err.is_empty():
			err = Files.write_text(path, now)
		if not err.is_empty():
			return err
	return ""


# --- the whole episode -----------------------------------------------------------------

## Delete the episode: its whole folder - every step, its versions and records, and every job's prompt beside its reply - goes to
## the system's trash ([member discard] under test), so a mistaken delete can be undone from there; its locked references are
## kept beside the show first ([method References.keep_locked]), and nothing is deleted where they could not be. "" on success,
## else why not.
func trash() -> String:
	if not DirAccess.dir_exists_absolute(dir):
		return "there is nothing on disk for episode #%d" % seed
	var kept := References.keep_locked(dir)
	if not kept.is_empty():
		return "could not keep its locked references (%s)" % kept
	var why := String(discard.call(dir)) if discard.is_valid() else Files.trash(dir)
	if why.is_empty() and DirAccess.dir_exists_absolute(dir):
		why = "it is still there"
	if not why.is_empty():
		return "could not move %s to the trash (%s)" % [dir, why]
	_changed()
	return ""
