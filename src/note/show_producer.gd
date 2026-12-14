extends RefCounted
class_name ShowProducer

## ShowProducer - makes whatever an episode made in steps ([Episode]) is missing, in the order its steps follow from
## each other. One loop for any show made by agents; what a show adds is its makers.
##
## Every [method tick] lands what ended and starts each step whose inputs exist and whose own file does not, within the queue's
## limits ([AgentJobs]): a job that ended is handed to the show to check and write into the episode ([method _land]), a step it
## made is recorded ([method _made]), and the steps after it can start. The order is not a script anywhere - it falls out of what
## each step is made from ([method KeptSteps.needs]).
##
## What a show hands it is its episode and its pipeline's rows ([Pipeline]): how each step is made ([constant MAKERS]), who makes
## it, whether it is made here with no agent, what a draft of it resumes with, how what comes back lands, and what follows.
## [ActorBuilder] makes its own steps ([method _make_step], [method _land_host]). A local step is made on its own wherever what it
## follows was asked for; nothing else runs until a person asks ([method begin]), because every agent step spends the author's
## quota. A show whose host is more than one process says when it has ended ([method _host_ended], [method _end_host]), one that
## makes a kind of step one at a time holds the next back ([method _may_start]), and one that knows when nothing it reads has
## changed spares the look ([method _looks]).
##
## One producer per episode while it has work: [member _live] holds it by the episode's folder, for the card that takes it up.
## A step whose agent works with tools ([AgentTools]) and stops part way resumes from its checkpoint ([method resume],
## [AgentResume]): only against the same inputs, never replaying what it looked at.

signal changed

## How a step may be made, a key each ([Pipeline] `makes`).
const MAKERS := {"worked": &"_make_worked", "agent": &"_make_asked", "painter": &"_make_painted", "host": &"_make_hosted",
	"run": &"_make_run"}
## How long a producer handed over waits for a holder to take it up before it stops ([method hand_over]).
const HANDOVER_S := 10.0
## A step whose job fails is tried this many more times before the episode stops on it.
const RETRIES := 1
## How much of a refused reply its warning quotes (characters).
const REPLY_QUOTED := 200

## The episode it makes.
var made: Episode
## What it was started with (the writer, the painter and their models, the brief): a run carries on with it, whatever is changed
## meanwhile.
var spec: Dictionary = {}
var running := false
## The steps this run was asked for; empty for the whole episode.
var only: Array = []
## The steps made again though they are made (a row's ⟳, [method begin]'s [param remake]): what stands plays until the new one
## lands over it, a version back ([method KeptSteps.keep_version]), and what was made from it goes stale - nothing is thrown away.
var again: Array = []
## Steps asked again with a note: step -> the author's note, told that step's maker alone until it lands.
var asked := {}
## Who ticks it, and stops it on going: the card that took it up last; null while it is handed over.
var holder: Object = null

var _jobs := {}        # step -> AgentJobs id
var _tools := {}       # step -> {url, set}: the tools a step's agent is working with, until it lands
var _errors := {}      # step -> why it failed, once it is out of tries
var _tries := {}       # step -> runs started
var _hosts := {}       # step -> a local process making it: {pid, ...}, landed by [method _land_host]
var _waiting := {}     # step -> what it waits on being installed
var _owed_more := {}   # a step whose job landed and whose making goes on ([method _go_on])
var _from := {}        # step -> what it was made from as its making began ([method KeptSteps.made_from])
var _changing := ""              # what is being asked for of a step made already, while it is asked ([method change_asked])
## A try handed back for what it wrote: step -> why, told on its next try.
var _sent_back := {}

## Episode folder -> the producer making it, while it has work under way.
static var _live := {}
## Disk checkpoints are read only when they change; a card asks four times a second.
var _resume_cache := {}
# Which one part of what it was asked to make again is made again, from 1; 0 for the whole of it ([method begin]).
var _part := 0
## Queue seam for gates: resuming must be testable without asking a real writer.
var _submit_job: Callable = AgentJobs.submit


func _init(ep: Episode = null, sp := {}) -> void:
	made = ep
	spec = sp


## The producer for [param ep]: the one making it now, else a new one.
static func of(ep: Episode) -> ShowProducer:
	var p: ShowProducer = _live.get(ep.dir)
	if p != null and (p.running or p.busy() or not p.again.is_empty()):
		return p
	_live.erase(ep.dir)
	return ShowProducer.new(ep, {})


# --- what a show answers ---------------------------------------------------------------------

## [param step] made as its row's `makes` says ([constant MAKERS]). A subclass makes the steps whose rows name none.
func _make_step(step: String) -> void:
	var by := String(_row(step, "makes", ""))
	if MAKERS.has(by):
		made.given = _given().duplicate()
		call(MAKERS[by], step)


## What the note hands a step as it is made, by name ([method Episode.handed]).
func _given() -> Dictionary:
	return spec


## [param step] worked out here, its row's `with` `what` read: a text or a value written, or `{"error": why}`.
func _make_worked(step: String) -> void:
	var got: Variant = made.pipeline.told(made, step, _row(step, "with", {})).get("what")
	_finish(step, _keep(step, got))


## What a step came to, kept as its file: a text as it is, anything else as JSON. "" kept, else why not - its own `error` where it
## is one. One that comes with files `beside` it (a name in the folder -> its text) or whole `folders` (a name -> the folder put
## in its place, [method Episode.swap_folder]) is written after them, what it `keeps`.
func _keep(step: String, got: Variant) -> String:
	if got is Dictionary and (got as Dictionary).has("error"):
		return String(got["error"])
	if got is Dictionary and (got as Dictionary).has("keeps"):
		var whole: Dictionary = got
		var err := _write_beside(DataPath.record(whole.get("beside")), made.dir)
		var folders := DataPath.record(whole.get("folders"))
		for named: String in folders:
			if err.is_empty():
				err = made.swap_folder(named, String(folders[named]))
		return _keep(step, got["keeps"]) if err.is_empty() else err
	return made.write_text(step, String(got)) if got is String else made.write_json(step, got)


## [param text], what [param step]'s agent said or handed in, kept as its row says (`lands`, handed `reply` and whether it is the
## `last` try, and the `tools` it worked with): "" kept, else why not - and what it is told of that when asked again, its `again`.
func _lands(step: String, text: String, toolset: Variant = null) -> String:
	if not _looked_at(step).is_empty():
		return _judged(step, text)
	_hand(step)
	made.given.merge({"reply": text, "last": _out_of_tries(step), "tools": toolset}, true)
	var got: Variant = made.pipeline.told(made, step, {"what": _row(step, "lands", null)}).get("what")
	if not (got is Dictionary and (got as Dictionary).has("error")):
		_sent_back.erase(step)
	elif (got as Dictionary).has("again"):
		_sent_back[step] = String(got["again"])
	return _keep(step, got)


## [param step] asked of an agent ([method question]). Where its row says what `stands` in its place, that is kept, made by
## `from`, and nothing is asked. It works with its row's `tools`, where its writer takes them.
func _make_asked(step: String) -> void:
	_hand(step)
	_waiting.erase(step)
	if _stood(step):
		return
	var lacks := _lacking(DataPath.strings(_with(step, "installs")))
	if not lacks.is_empty():
		_waiting[step] = lacks
		return
	_clear_tools(step)
	var served := {}
	var toolset: AgentToolset = null
	if _row(step, "tools", null) != null:
		if _takes_tools():
			toolset = made.pipeline.told(made, step, {"set": _row(step, "tools", null)})["set"]
			served = _serve(step, toolset)
		if served.is_empty():
			toolset = null
			if bool(_row(step, "must", false)):
				_errors[step] = "no tools can be served here" if _takes_tools() \
					else "its writer cannot use tools, and it is made with them: pick another"
				return
	var long: Variant = _with(step, "timeout")
	_ask(step, question(step, toolset), String(_row(step, "tier", "best")), served if long == null
		else served.merged({"timeout": long}))


# What the row of [param step] gives its maker under [param named] (`with`); null for nothing.
func _with(step: String, named: String) -> Variant:
	return made.pipeline.told(made, step, {"it": (_row(step, "with", {}) as Dictionary).get(named)})["it"]


# Whether something `stands` in place of making [param step]: then that is kept, made by `from`.
func _stood(step: String) -> bool:
	var there: Variant = _with(step, "stands")
	if there == null:
		return false
	var by: Variant = _with(step, "from")
	_finish(step, _keep(step, there), String(by) if by != null else "code")
	return true


# What is said while any of [param needs] ([Deps]) is still being installed; "" once they all are.
func _lacking(needs: PackedStringArray) -> String:
	var lacks := PackedStringArray()
	for key in needs:
		if not Provision.ensure(key):
			lacks.append("%s (%s)" % [Deps.entry(key).get("name", key), Deps.entry(key).get("size", "")]
				if Deps.entry(key).has("size") else String(Deps.entry(key).get("name", key)))
	return "" if lacks.is_empty() else "waiting for %s to be installed" % " and ".join(lacks)


## [param step] made by a program of ghost's own (its `with`: the `program`, [constant BundledHosts.PROGRAMS], and the `spec` it
## is told), its answer kept by its row's `lands` ([method _land_program]).
func _make_hosted(step: String) -> void:
	_hand(step)
	var told_it: Variant = _with(step, "spec")
	if told_it is Dictionary and (told_it as Dictionary).has("error"):
		_errors[step] = String(told_it["error"])
		return
	_start_program(step, String(_with(step, "program")), told_it)


# Program [param key] started on [param told_it] for [param step], in a folder of its job's, clean: waited for while what it needs
# installs. [param cut]: it cuts a painting off its ground.
func _start_program(step: String, key: String, told_it: Dictionary, cut := false) -> void:
	_waiting.erase(step)
	var of: Dictionary = BundledHosts.PROGRAMS[key]
	var lacks := _lacking(PackedStringArray(of["needs"]))
	if not lacks.is_empty():
		_waiting[step] = lacks
		return
	var py := Deps.venv_bin(String(of["env"]), "python")
	var host := BundledHosts.path(String(of["script"]))
	var tool: Array = of.get("tool", [])
	var bin := Provision.tool_path(String(tool[1]), String(tool[2])) if not tool.is_empty() else ""
	if not FileAccess.file_exists(py) or host.is_empty() or not tool.is_empty() and bin.is_empty():
		_errors[step] = "what it is made by (%s) is not installed" % of["doing"]
		return
	var folder := ProjectSettings.globalize_path(made.job_dir(step).path_join(key))
	if DirAccess.dir_exists_absolute(folder):
		Files.remove_tree(folder)
	DirAccess.make_dir_recursive_absolute(folder)
	var all := told_it.duplicate()
	for named: String in of["told"]:
		all[named] = folder.path_join(String(of["told"][named])) if not String(of["told"][named]).is_empty() else folder
	if not tool.is_empty():
		all[String(tool[0])] = bin.get_base_dir()
	var spec_path := folder.path_join("spec.json")
	var err := Files.write_text(spec_path, JSON.stringify(all, "\t"))
	if not err.is_empty():
		_errors[step] = err
		return
	var args := PackedStringArray(["-I", host] + ([of["word"]] if of.has("word") else []) + [spec_path])
	var log := folder.path_join("program.log")
	var pid := Subprocess.start_logged(py, args, log, "%s %s" % [key, step])
	if pid <= 0:
		_errors[step] = "what it is made by could not start"
		return
	_hosts[step] = {"pid": pid, "out": folder, "log": log, "program": key, "cut": cut}


# What program [param h] answered: `{error}` where it failed, or left nothing.
static func _answered(h: Dictionary) -> Dictionary:
	var at := String(h["out"]).path_join("done.json")
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	if not (got is Dictionary):
		return {"error": "it left no answer: " + FileAccess.get_file_as_string(String(h["log"])).strip_edges().right(400)}
	return got if bool((got as Dictionary).get("ok", true)) else {"error": String((got as Dictionary).get("error", "it failed"))}


# The program making [param step] ended: its answer kept by the row's `lands` (handed `answer`, and the folder it `ran` in), and
# then what the row `remakes` of it, where that stands and is not kept, made again by what stands in its place - at once, as it is
# made from this alone.
func _land_program(step: String, h: Dictionary) -> void:
	var answer := _answered(h)
	var err := String(answer.get("error", ""))
	if err.is_empty():
		_hand(step)
		made.given.merge({"answer": answer, "ran": String(h["out"])}, true)
		err = _keep(step, made.pipeline.told(made, step, {"what": _row(step, "lands", null)})["what"])
	if not err.is_empty():
		_errors[step] = err
		# (with the program's own last lines, its traceback: the card shows only the first)
		var tail := FileAccess.get_file_as_string(String(h["log"])).strip_edges().split("\n")
		push_warning("ghost: %s - %s" % [_job_label(step), err])
		print("ghost: %s - its log (%s) ends:\n%s"
			% [_job_label(step), h["log"], "\n".join(tail.slice(maxi(tail.size() - 12, 0)))])
		return
	var by: Variant = _with(step, "from")
	for after: String in _row(step, "remakes", []):
		if not made.has(after) or made.kept(after):
			continue
		_hand(after)
		var stands: Variant = _with(after, "stands")
		var why := _keep(after, stands) if stands != null else ""
		if not why.is_empty():
			push_warning("ghost: %s - made again from %s: %s" % [_job_label(after), step, why])
		elif stands != null:
			_made(after, "code")
	_made(step, String(by) if by != null else _by(step))


## [param step] made by something that runs here, a tick at a time (`with`'s `run`: an object of `pump`, `busy`, `stop`,
## `activity` and `error`, begun, or `{error}`), and kept by its row's `lands` once it is done.
func _make_run(step: String) -> void:
	_hand(step)
	if _stood(step):
		return
	var run: Variant = _with(step, "run")
	if run is Object:
		_hosts[step] = {"run": run}
	else:
		_errors[step] = String(DataPath.record(run).get("error", "it could not be begun"))


# Whether [param step] has no more tries ([constant RETRIES], or its row's `retries`).
func _out_of_tries(step: String) -> bool:
	return int(_tries.get(step, 0)) > int(_row(step, "retries", RETRIES))


# --- a step edited by a hand --------------------------------------------------------------------

## What [param step]'s row says of it as a person edits it ([param what] of its `edits`), [param text] as it is now written (as it
## stands, for null) and [param base] as it was read; null where its row says nothing.
func edited(step: String, what: String, text: Variant = null, base := "") -> Variant:
	_hand(step)
	made.given.merge({"text": text if text != null else made.read_text(step), "base": base}, true)
	return made.pipeline.told(made, step, {"it": (_row(step, "edits", {}) as Dictionary).get(what)})["it"]


## [param text], a hand's edit of [param step]'s file, written back to what it was made from (its row's `edits` `back`: `{writes:
## {a step: its text}, beside}`, or `{error}`: why it cannot be; a row with none is written as it stands), and made again from
## that, so neither is ever made over the other. AN EDIT LOCKS NOTHING: it is taken as it stands ([method KeptSteps.carry_over]),
## so nothing after it goes stale but what says what it is painted from alone and has that changed. "" written, or nothing to
## write; else why not, and nothing written.
func take_back(step: String, text: String, base := "") -> String:
	if not (_row(step, "edits", {}) as Dictionary).has("back"):
		made.adopt_keys()
		return made.carry_over(func() -> String: return made.write_text(step, text), false) if text != made.read_text(step) else ""
	var got := DataPath.record(edited(step, "back", text, base))
	if got.has("error"):
		return String(got["error"])
	var writes := DataPath.record(got.get("writes"))
	var beside := DataPath.record(got.get("beside"))
	if writes.is_empty() and beside.is_empty():
		return ""
	made.adopt_keys()
	return made.carry_over(func() -> String:
		var err := _write_beside(beside, made.dir)
		for s: String in writes:
			if err.is_empty():
				err = made.write_text(s, String(writes[s]))
		if not err.is_empty():
			return err
		_hand(step)
		return _keep(step, _with(step, "what")), false)


## What [param step]'s agent is asked, as `{system, prompt, images}`, asking nobody: what every agent is told, then its rules'
## `line` filled from its row and what its row `adds`, and the pictures it `shows` - told of [param toolset] as it is served with
## it (handed `tools`).
func question(step: String, toolset: AgentToolset = null) -> Dictionary:
	_hand(step)
	made.given["tools"] = toolset
	var p := made.pipeline
	var who := String(_row(step, "who", ""))
	var system := PackedStringArray([Rules.say(who)] if not who.is_empty() else [])
	if who.is_empty() or bool(_row(step, "knows", false)):
		system.append(Rules.say(String(p.context["says"]), p.told(made, step, p.context["told"])))
	var out := {"system": "\n\n".join(system),
		"prompt": p.prompt(made, step), "images": p.shown_to(made, step)}
	made.given.erase("tools")
	return out


## What [param step]'s agent is asked to change of it as [param words] say ([method reworked]): `{system, prompt, images}`.
func change_asked(step: String, words: String) -> Dictionary:
	_changing = words
	var out := question(step)
	_changing = ""
	made.given.erase("changing")
	return out


## What it answered, [param text], to the change [param words] kept as a hand's version of [param step]: made as it stands, never
## locked (the lock is the author's), the one before it a version back, and what its agent made first kept ([method
## Episode.keep_first]). "" kept, else why not.
func change_landed(step: String, words: String, text: String) -> String:
	_changing = words
	_hand(step)
	made.given["reply"] = text
	var got: Variant = made.pipeline.told(made, step, {"what": _row(step, "lands", null)}).get("what")
	_changing = ""
	made.given.erase("changing")
	if got is Dictionary and (got as Dictionary).has("error"):
		return String(got["error"])
	var err := made.keep_first(step)
	if err.is_empty():
		err = _keep(step, got)
	return err if not err.is_empty() else made.note_made(step, "hand")


## [param step], made already, changed by an agent as [param words] say and nowhere else, as the way of its row asked for while
## something is `changing` tells it: by who [param pick] chooses (`{agent, model, effort}`, [AgentPick]), whether or not whoever
## asked stays; [param said] (`(line, id)`) hears what it is doing, and [method AgentJobs.give_up] of [method changing_key] ends
## it. "" kept, else why not.
func reworked(step: String, words: String, pick: Dictionary, said := Callable()) -> String:
	var asked := change_asked(step, words)
	var res := await AgentJobs.run(changing_key(made, step),
		{"kind": "text", "backend": String(pick.get("agent", "claude")), "tier": "best",
		"dir": made.dir.path_join("jobs").path_join("%s_refine_%d"
			% [step.replace(":", "_"), int(Time.get_unix_time_from_system())]),
		"label": "%s refine" % step, "model": String(pick.get("model", "")),
			"effort": String(pick.get("effort", ""))}.merged(asked, true), null, said)
	return change_landed(step, words, String(res.get("text", ""))) if bool(res.get("ok", false)) else String(res["error"])


## What the changing of [param step] of [param ep] is known by ([method AgentJobs.at_work]).
static func changing_key(ep: Episode, step: String) -> String:
	return "%s|%s" % [step, ep.dir]


## [param step] painted, as its row says: the picture that `stands` in its place copied in, and nothing asked; else what is
## written in the folder before it (`writes`) and drawn for it (`guides`, in its job's folder), and then its painter asked, beside
## its `refs` and after them the guides. One that is `cut` off its ground is painted beside the episode ([method
## Episode.painted_of]) and cut as it lands; a painting whose cut is owed, or that was made from just this and never cut, is cut
## and not painted again - unless it was asked for again.
func _make_painted(step: String) -> void:
	_hand(step)
	var cut := _is_cut(step)
	if cut and (_owed_more.has(step) or not again.has(step) and not made.has(step) and _painted_fits(step)):
		_start_cut(step)
		return
	var p := made.pipeline
	var with: Dictionary = _row(step, "with", {})
	var there := _there(step)
	if not there.is_empty():
		_copied(step, there)
		return
	var of := p.told(made, step, {"writes": with.get("writes"), "guides": with.get("guides"), "sides": with.get("sides")})
	for folder: Array in [[of["writes"], made.dir], [of["guides"], made.job_dir(step)]]:
		var err := _write_beside(folder[0] if folder[0] is Dictionary else {}, String(folder[1]))
		if not err.is_empty():
			_errors[step] = err
			return
	var target := ""
	if cut:
		target = made.painted_of(step)
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		Files.remove(target)
		Files.write_text(target + KEY_SIDE, p.key_of(made, step))
		_side(target, of["sides"])
	_paint(step, p.prompt(made, step), refs_of(step), target)


## The picture that stands in place of painting [param step], the first its row's `stands` gives: `{file, painted, by}`, {} for
## none.
func _there(step: String) -> Dictionary:
	for one: Variant in (_row(step, "with", {}) as Dictionary).get("stands", []):
		var there: Variant = made.pipeline.told(made, step, {"it": one})["it"]
		if there is Dictionary:
			return there
	return {}


## The pictures [param step] is painted beside, in order: its `refs`, then the guides drawn for it.
func refs_of(step: String) -> Array:
	var with: Dictionary = _row(step, "with", {})
	var out := made.pipeline.gathered_from(made, step, with.get("refs", []))
	for named: String in DataPath.record(with.get("guides")).get("all", {}):
		if FileAccess.file_exists(made.job_dir(step).path_join(named)):
			out.append(made.job_dir(step).path_join(named))
	return out


# [param beside] (a name -> a picture, a text or a value) written into folder [param dir]; "" or why not - its own `error` where
# it is one.
func _write_beside(beside: Dictionary, dir: String) -> String:
	if beside.has("error"):
		return String(beside["error"])
	DirAccess.make_dir_recursive_absolute(dir)
	for named: String in beside:
		var v: Variant = beside[named]
		var err := Files.save_image(v as Image, dir.path_join(named)) if v is Image \
			else Files.write_text(dir.path_join(named), v as String if v is String else JSON.stringify(v, "\t"))
		if not err.is_empty():
			return "could not write %s: %s" % [named, err]
	return ""


# What is kept beside painting [param painted] (`sides`: an ending -> its text), and none of it where it has nothing to say.
func _side(painted: String, sides: Variant) -> void:
	for ending: String in sides as Dictionary if sides is Dictionary else {}:
		Files.remove(painted + ending)
		if not String(sides[ending]).is_empty():
			Files.write_text(painted + ending, String(sides[ending]))


# [param there] (`{file, painted, by}`) copied in as [param step]'s picture, and its painting beside it where it has one.
func _copied(step: String, there: Dictionary) -> void:
	made.keep_version(step)
	var err := Files.copy(String(there["file"]), made.file_of(step))
	if not err.is_empty():
		_errors[step] = err
		return
	var painted := String(there.get("painted", ""))
	if not painted.is_empty() and FileAccess.file_exists(painted):
		DirAccess.make_dir_recursive_absolute(made.painted_of(step).get_base_dir())
		Files.copy(painted, made.painted_of(step))
		_side(made.painted_of(step),
			made.pipeline.told(made, step, {"sides": (_row(step, "with", {}) as Dictionary).get("sides")})["sides"])
	print("ghost: %s - kept from %s" % [_job_label(step), there["by"]])
	_made(step, String(there["by"]))


## Beside a painting to be cut, what it was painted from ([method Pipeline.key_of]).
const KEY_SIDE := ".key"


func _is_cut(step: String) -> bool:
	return (_row(step, "with", {}) as Dictionary).has("cut")


# Whether [param step]'s painting, waiting to be cut, was made from what it would be painted from now.
func _painted_fits(step: String) -> bool:
	var painted := made.painted_of(step)
	return FileAccess.file_exists(painted) and FileAccess.file_exists(painted + KEY_SIDE) \
		and FileAccess.get_file_as_string(painted + KEY_SIDE).strip_edges() == made.pipeline.key_of(made, step)


# [param step]'s picture has come, [param res] its job's end: cut where its row says so, else held to its row's `lands` (handed
# nothing: it reads the file) - one refused is taken away, and what it says to tell the next painter (`again`) told it.
func _land_painted(step: String, res: Dictionary) -> bool:
	var err := ""
	if not bool(res.get("ok", false)):
		err = String(res.get("error", "the job failed"))
	elif _is_cut(step):
		if FileAccess.file_exists(made.painted_of(step)):
			_start_cut(step)
			_errors.erase(step)
			return true
		err = "the picture did not arrive"
	elif not made.has(step):
		err = "the picture did not arrive"
	else:
		_hand(step)
		var got: Variant = made.pipeline.told(made, step, {"what": _row(step, "lands", null)})["what"]
		var said: Dictionary = got if got is Dictionary else {}
		err = String(said["error"]) if said.has("error") else _write_beside(DataPath.record(said.get("beside")), made.dir)
		if not err.is_empty():
			Files.remove(made.file_of(step))
		if said.has("again"):
			made.send_back(step, [said["again"]])
	if err.is_empty():
		_errors.erase(step)
		return true
	_refused(step, err, res)
	return false


## The word on the painting [param step] looks at (its row's `judges`), [param text]: kept; or sent back with its faults, told the
## painter of the next ([method Episode.send_back]), and the painting thrown away with what was made from it, so it is painted and
## looked at again - at most its row's `rounds` times. Past that it stands, its faults written down with it.
func _judged(step: String, text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary) or not (String((d as Dictionary).get("verdict", "")) in ["keep", "repaint"]):
		return "the %s's reply was not a verdict" % _by(step)
	var painting := _looked_at(step)
	var faults := Array(DataPath.strings((d as Dictionary).get("faults", [])))
	var rounds := made.sent_back(painting).size()
	if String((d as Dictionary)["verdict"]) == "keep" or faults.is_empty():
		return made.write_json(step, {"kept": true, "sent_back": rounds})
	if rounds >= int(_row(step, "rounds", 2)):
		print("ghost: %s - painted %d times; it stands with: %s" % [_job_label(step), rounds + 1, "; ".join(faults)])
		return made.write_json(step, {"kept": false, "sent_back": rounds, "faults": faults})
	var err := made.send_back(painting, faults)
	if not err.is_empty():
		return err
	print("ghost: %s - sent back: %s" % [_job_label(step), "; ".join(faults)])
	made.invalidate(painting, true)
	# (one waiting to be cut too, or it would be cut again and never painted)
	if FileAccess.file_exists(made.painted_of(painting)):
		Files.remove(made.painted_of(painting))
	# a new painting, and a new look at it: neither is a retry of a failed job
	_tries.erase(step)
	_tries.erase(painting)
	return ""


# The painting [param step] looks at; "" where it looks at none.
func _looked_at(step: String) -> String:
	var painting := String(_row(step, "judges", ""))
	return StepPlan.filled(painting, StepPlan.k_of(step)) if painting.ends_with(":K") else painting


# What [param step]'s row is told of it as it is made now: itself, its job's folder, and why its last was handed back; of a
# painting, where it goes and the faults found in those before it; of a look at one, the painting, what its painter was asked for
# and what it was painted beside.
func _hand(step: String) -> void:
	made.given = _given().merged({"step": step, "job": made.job_dir(step), "sent_back": String(_sent_back.get(step, "")),
		"keep": false,
		"again": again, "part": _part, "changing": _changing, "tries": int(_tries.get(step, 0))}, true)
	if String(_row(step, "makes", "")) == "painter":
		made.given.merge({"target": AgentJobs.paint_target(made.job_dir(step)), "faults": made.faults_of(step)}, true)
	var painting := _looked_at(step)
	if not painting.is_empty():
		var painted := made.painted_of(painting)
		made.given.merge({"painted": painted if FileAccess.file_exists(painted) else made.file_of(painting),
			"beside": refs_of(painting),
			"asked_for": FileAccess.get_file_as_string(made.job_dir(painting).path_join("prompt.txt")).strip_edges()}, true)


## How many pictures the agent making [param step] with its tools has taken, and may in all: `[used, most]` - or `[]` while it has
## no tools open, or they take none.
func looks_of(step: String) -> Array:
	var set: AgentToolset = (_tools.get(step, {}) as Dictionary).get("set")
	var most := AgentToolset.looks_of(set)
	return [set.looks_used(), most] if most > 0 else []


## Who makes [param step], as its record names them.
func _by(step: String) -> String:
	return made.pipeline.by_of(step) if made.pipeline != null else "agent"


## Whether [param step] is made here with no agent: made on its own wherever what it follows was asked for.
func _local(step: String) -> bool:
	return bool(_row(step, "local", false))


## The tools script a draft of [param step] resumes with; "" where it does not resume.
func _resumable(step: String) -> String:
	return made.pipeline.resumed_by(made, step) if made.pipeline != null else ""


func _row(step: String, field: String, otherwise: Variant) -> Variant:
	return made.pipeline.row(made, step).get(field, otherwise) if made.pipeline != null else otherwise


## Whether [param step] may stay missing once made, so Generate has no work for it ([method needs_work]).
func _optional(step: String) -> bool:
	return bool(_row(step, "optional", false))


## A job of [param step] ended with [param res]: what its agent handed in, else what it said, kept by its row's `lands` ([method
## _lands]). Whether it landed.
func _land(step: String, res: Dictionary) -> bool:
	if String(_row(step, "makes", "")) == "painter":
		return _land_painted(step, res)
	var had := _tools.has(step)
	var toolset: Variant = (_tools.get(step, {}) as Dictionary).get("set")
	var handed := _handed_in(step) if had else ""
	_close_tools(step)
	var err := ""
	if handed.is_empty() and not bool(res.get("ok", false)):
		err = String(res.get("error", "the job failed"))
	elif handed.is_empty() and had and bool(_row(step, "must", false)):
		err = "it stopped without handing its work in"
	else:
		err = _lands(step, handed if not handed.is_empty() else String(res.get("text", "")), toolset)
		if not err.is_empty() and had and handed.is_empty():
			err = "the %s stopped without handing its work in" % _by(step)
	if not err.is_empty() and handed.is_empty() and _out_of_tries(step) and _resume_info(step).is_empty():
		_hand(step)
		made.given.merge({"why": err, "tools": toolset}, true)
		var left: Variant = _with(step, "gives_up")
		if left != null:
			err = _keep(step, left)
	if err.is_empty():
		_errors.erase(step)
		return true
	_refused(step, err, res)
	return false


## [param step]'s painting cut off its flat ground into the step's own file: the drawing with what is round it clear, its soft
## edge kept, cropped to it - laid, where its row's `cut` has a `base`, on that picture, only what is changed from it kept.
func _start_cut(step: String) -> void:
	_owed_more.erase(step)
	_hand(step)
	var told_it := {"src": made.painted_of(step), "out": made.file_of(step) + ".part.png"}
	var base: Variant = DataPath.record(_with(step, "cut")).get("base")
	if base != null:
		told_it["base"] = base
	_start_program(step, "cutout", told_it, true)
	if _waiting.has(step):
		_owed_more[step] = true


## A cut ended ([param h], its program): moved into the step's file whole, or why not.
func _land_cut(step: String, h: Dictionary) -> String:
	var answer := _answered(h)
	if answer.has("error"):
		return String(answer["error"])
	var part := made.file_of(step) + ".part.png"
	if not FileAccess.file_exists(part):
		return "the cut wrote nothing"
	return "" if Files.put_in_place(part, made.file_of(step)).is_empty() else "the sticker could not be put in place"


## A local process making [param step] ended ([param h], its entry in `_hosts`): landed, made or failed.
func _land_host(step: String, h: Dictionary) -> void:
	if h.has("run"):
		var err := String((h["run"] as Object).get("error"))
		if err.is_empty():
			_hand(step)
			err = _keep(step, made.pipeline.told(made, step, {"what": _row(step, "lands", null)})["what"])
		_finish(step, err, _by(step))
		return
	if not bool(h["cut"]):
		_land_program(step, h)
		return
	var why := _land_cut(step, h)
	if why.is_empty():
		_made(step, _by(step))
		return
	# a painting that will not cut is painted again, as one that failed is, until it is out of tries
	push_warning("ghost: %s - %s" % [_job_label(step), why])
	Files.remove(made.painted_of(step))
	Files.remove(made.painted_of(step) + KEY_SIDE)
	if _out_of_tries(step):
		_errors[step] = why


## Whether [param step]'s host [param h] has ended: its process is gone, or what runs here is done. A show whose host is more than
## one process (phases, an agent's job between them) asks its own.
func _host_ended(_step: String, h: Dictionary) -> bool:
	if h.has("run"):
		(h["run"] as Object).call("pump")
		return not bool((h["run"] as Object).call("busy"))
	return not Subprocess.alive(int(h["pid"]))


## [param step]'s host [param h] stopped, as the run stops.
func _end_host(_step: String, h: Dictionary) -> void:
	if h.has("run"):
		(h["run"] as Object).call("stop")
		return
	Subprocess.stop(int(h["pid"]))


## Whether [param step], ready, may start now: a show that makes one step of a kind at a time says no while one is under way.
func _may_start(_step: String) -> bool:
	return true


## Whether this run was asked for [param step]: every step, or one of [member only].
func _requested(step: String) -> bool:
	return only.is_empty() or only.has(step)


## Whether a tick looks for what can start when nothing landed: every tick, unless the show knows nothing it reads has changed.
func _looks() -> bool:
	return true


## Goes on making [param step], whose job landed and whose making is owed more ([member _owed_more]).
func _go_on(step: String) -> void:
	if _is_cut(step):
		_start_cut(step)


## What is taken up as a person presses, before any step is made: each row's `opens` ([method Pipeline.told]), kept as that step.
## Whether the run may go on: one that cannot be taken (its `{error}`) stops it, said on its step.
func _opening() -> bool:
	for step: String in made.pipeline.rows if made.pipeline != null else {}:
		if not ((made.pipeline.rows[step] as Dictionary).get("with", {}) as Dictionary).has("opens"):
			continue
		_hand(step)
		_errors.erase(step)
		var got: Variant = _with(step, "opens")
		if got == null:
			continue
		var err := _keep(step, got)
		if not err.is_empty():
			_errors[step] = err
			return false
		_made(step, _by(step))
	return true


## What a job of [param step] is called in the queue.
func _job_label(step: String) -> String:
	return "%s %s" % [made.pipeline.key, step] if made.pipeline != null else step


## What is making [param step] now, and how far it is; "" while nothing is.
func activity_of(step: String) -> String:
	if _waiting.has(step):
		return String(_waiting[step])
	var h: Dictionary = _hosts.get(step, {})
	if h.has("run"):
		return String((h["run"] as Object).call("activity"))
	if h.has("program"):
		var last := FileAccess.get_file_as_string(String(h["log"])).strip_edges().get_slice("\n",
			FileAccess.get_file_as_string(String(h["log"])).strip_edges().count("\n")).strip_edges()
		var doing := String(BundledHosts.PROGRAMS[h["program"]]["doing"])
		return doing if last.is_empty() else "%s: %s" % [doing, last]
	if not _jobs.has(step):
		return ""
	var set: AgentToolset = (_tools.get(step, {}) as Dictionary).get("set")
	return AgentJobs.activity(String(_jobs[step])) + (set.so_far() if set != null else "")


## What a resumed draft of [param step] is checked against: each step it is made from, and what every agent is told of, by its
## digest.
func _resume_inputs(step: String) -> Dictionary:
	var out := {}
	for key: Variant in made.needs(step) + (made.pipeline.context.get("of", []) if made.pipeline != null else []):
		out[String(key)] = made.digest(String(key))
	return out


## The tools a draft of [param step] resumes with, its row's own made again over what the draft kept; null where it has none.
func _resume_tools(step: String) -> Object:
	_hand(step)
	made.given["keep"] = true
	return made.pipeline.told(made, step, {"set": _row(step, "tools", null)}).get("set")


# --- the run -----------------------------------------------------------------------------------

## Its holder is going: it goes on making what it was asked, for the next holder to take up, and stops if none has after
## [constant HANDOVER_S].
func hand_over() -> void:
	holder = null
	var tree := Engine.get_main_loop() as SceneTree
	if not (running or busy() or not again.is_empty()) or tree == null:
		stop()
		return
	tree.create_timer(HANDOVER_S).timeout.connect(unclaimed)


## Stops it if no holder has taken it up since it was handed over.
func unclaimed() -> void:
	if holder == null:
		stop()


func _forget_live() -> void:
	if _live.get(made.dir) == self:
		_live.erase(made.dir)


## Make what is missing: every step, or only [param steps] (and the local steps that follow them) - and, with [param remake],
## those steps again though they are made. Generate ([param steps] empty) makes what is missing and what is stale, unless it is
## kept ([method owed]). A person pressing is what starts it, so here an episode made before records gains them ([method
## KeptSteps.adopt]). [param follow]: [param steps] made again, and then everything made from them, as Generate makes what goes
## stale, in place of [param steps] alone. [param part]: of the one step made again, that part alone (from 1), where its maker
## can. A run under way takes the request in.
func begin(steps: Array = [], remake := false, note := "", follow := false, part := 0) -> void:
	if made.pipeline != null:
		# (which steps there are may follow from what the note hands)
		made.given = _given().duplicate()
		made.adopt()
		if not _opening():
			changed.emit()
			return
	if not (running or busy() or not again.is_empty()) or part > 0:
		_part = part
	if running or busy() or not again.is_empty():
		if steps.is_empty() or follow:
			only.clear()
			for step: Variant in _errors.keys():
				_errors.erase(step)
				_tries.erase(step)
				_sent_back.erase(step)
		elif not only.is_empty():
			for step: Variant in steps:
				if not only.has(step):
					only.append(step)
		for step: Variant in steps:
			if _jobs.has(step) or _hosts.has(step) or _waiting.has(step) or (again.has(step) and not _errors.has(step)):
				continue
			_errors.erase(step)
			_tries.erase(step)
			_sent_back.erase(step)
			if remake and not again.has(step):
				again.append(step)
			if not note.strip_edges().is_empty():
				asked[String(step)] = note.strip_edges()
		running = true
		_live[made.dir] = self
		tick()
		changed.emit()
		return
	_errors.clear()
	_tries.clear()
	only = [] if follow else steps.duplicate()
	again = steps.duplicate() if remake else []
	asked = {}
	if not note.strip_edges().is_empty():
		for s: Variant in steps:
			asked[String(s)] = note.strip_edges()
	made.adopt()
	running = true
	_live[made.dir] = self
	tick()
	changed.emit()


func stop() -> void:
	running = false
	again.clear()
	asked.clear()
	_forget_live()
	for step: Variant in _jobs:
		AgentJobs.cancel(String(_jobs[step]))
		AgentJobs.forget(String(_jobs[step]))
	_jobs.clear()
	for step: Variant in _hosts:
		_end_host(String(step), _hosts[step])
	_hosts.clear()
	_waiting.clear()
	_owed_more.clear()
	for step: Variant in _tools.keys():
		_close_tools(String(step))
	changed.emit()


func busy() -> bool:
	return not _jobs.is_empty() or not _hosts.is_empty()


## "ready", "running", "queued", "failed" or "missing". A step being made again is being made, and one that failed to be made
## again failed - what stands of it still plays.
func state_of(step: String) -> String:
	if _jobs.has(step):
		var st := AgentJobs.state(String(_jobs[step]))
		return "running" if st == "running" else "queued"
	if _hosts.has(step):
		return "running"
	if _waiting.has(step):
		return "queued"
	if _errors.has(step):
		return "failed"
	if again.has(step):
		return "queued"
	if made.has(step):
		return "ready"
	return "missing"


func error_of(step: String) -> String:
	return String(_errors.get(step, ""))


## Land what ended; start what can start.
func tick() -> void:
	var moved := false
	for step: Variant in _jobs.keys():
		var id := String(_jobs[step])
		var st := AgentJobs.state(id)
		if st != "done" and st != "failed":
			continue
		var res := AgentJobs.result(id)
		AgentJobs.forget(id)
		_jobs.erase(step)
		var landed := _land(String(step), res)
		# (...a step whose making goes on once its job lands is made when that is, not as its job ends; and an answer that did
		# not land - to be asked again - leaves the step as it was: what stood before is not made from what stands now)
		if landed and made.has(String(step)) and not _errors.has(step) and not _hosts.has(step) and not _owed_more.has(step):
			_made(String(step), _by(String(step)))
		moved = true
	for step: Variant in _hosts.keys():
		var h: Dictionary = _hosts[step]
		if not _host_ended(String(step), h):
			continue
		_hosts.erase(step)
		_land_host(String(step), h)
		moved = true
	if running and (moved or _looks()):
		# ...a step whose making goes on, and waited on something, tried again
		for s: Variant in _owed_more.keys():
			if not _hosts.has(s):
				_go_on(String(s))
				moved = moved or _hosts.has(s)
		for step: Variant in made.steps():
			var s := String(step)
			if _jobs.has(s) or _hosts.has(s) or _errors.has(s) or _owed_more.has(s) or passes_by(s) \
				or (made.has(s) and not owed(s)):
				continue
			# Generate must not silently erase an interrupted draft. Resume continues it; an explicit
			# row redo (again) starts over after the row has said what it will replace.
			if not again.has(s) and not _resume_info(s).is_empty():
				continue
			# ...once what it is made from is made, and not about to be made again: made now from what goes a version back, it
			# would only go stale
			if not (_requested(s) or _local(s)) or not waiting_on(s).is_empty() or not _may_start(s):
				continue
			_make(s)
			moved = true
		if _jobs.is_empty() and _hosts.is_empty() and _waiting.is_empty() and _owed_more.is_empty():
			running = false          # done, or stopped on a failure nothing else can get past
			if again.is_empty():
				_forget_live()
			moved = true
	if moved:
		changed.emit()


## Whether [param step], made, is to be made again in this run: asked for again ([member again]), or stale and not kept ([method
## KeptSteps.stale], [method KeptSteps.kept]) where Generate runs - or where it is a local step that follows what was asked.
func owed(step: String) -> bool:
	if again.has(step):
		return true
	return (only.is_empty() or _local(step)) and made.stale(step) and not made.kept(step)


## Whether Generate has work: requested remakes, missing outputs, or stale outputs that are not kept.
## This is read fresh: a changed input or lock leaves the episode's file listing unchanged.
func needs_work() -> bool:
	if not again.is_empty():
		return true
	for step: Variant in made.steps():
		var s := String(step)
		if not made.has(s):
			if not _optional(s):
				return true
		elif made.stale(s) and not made.kept(s):
			return true
	return false


## Inputs not made yet or waiting for an upstream remake, and active jobs still using this step's previous output.
func waiting_on(step: String) -> Array:
	var out: Array = []
	for need: Variant in made.needs(step):
		if not made.has(String(need)) or _input_pending(String(need), {}):
			out.append(String(need))
	for active: Variant in _jobs.keys() + _hosts.keys():
		if String(active) != step and not out.has(active) and _uses_input(String(active), step, {}):
			out.append(String(active))
	return out


func _uses_input(step: String, input: String, seen: Dictionary) -> bool:
	if seen.has(step):
		return false
	seen[step] = true
	for need: Variant in made.needs(step):
		if String(need) == input or _uses_input(String(need), input, seen):
			return true
	return false


func _input_pending(step: String, seen: Dictionary) -> bool:
	if seen.has(step):
		return false
	seen[step] = true
	if owed(step) or _jobs.has(step) or _hosts.has(step) or _waiting.has(step):
		return true
	for need: Variant in made.needs(step):
		if _input_pending(String(need), seen):
			return true
	return false


## Whether a row can be requested: its direct inputs exist or have already been requested.
func can_queue(step: String) -> bool:
	for need: Variant in made.needs(step):
		if not made.has(String(need)) and not again.has(need) and not _jobs.has(need) and not _hosts.has(need) \
			and not _waiting.has(need):
			return false
	return true


## Whether this run passes [param step] by, made or not: a kind of show's own say.
func passes_by(_step: String) -> bool:
	return false


# --- making one step -----------------------------------------------------------------------------

## [param step] landed, made by [param by]: recorded from what it was made from as its making began, and no longer owed.
func _made(step: String, by: String) -> void:
	var err := made.note_made(step, by, _from.get(step, {}))
	if not err.is_empty():
		push_warning("ghost: %s - its record was not kept: %s" % [_job_label(step), err])
	_from.erase(step)
	again.erase(step)
	asked.erase(step)
	AgentResume.finish(made.job_dir(step))
	_resume_cache.erase(step)
	_then(step, by)


## What follows [param step] once it is made ([param by] whom), its row's `then`, one read after another: files written `beside`
## it, steps made `again` (each made one a version back), or an `{error}` it is stopped on; a text is why nothing was done, and is
## said in the log.
func _then(step: String, by: String) -> void:
	for one: Variant in _row(step, "then", []):
		_hand(step)
		made.given["by"] = by
		for got: Variant in made.pipeline.gathered_from(made, step, [one]):
			if not got is Dictionary:
				if not String(got).is_empty():
					push_warning("ghost: %s - %s" % [_job_label(step), got])
				continue
			var does: Dictionary = got
			var err := String(does["error"]) if does.has("error") \
				else _write_beside(DataPath.record(does.get("beside")), made.dir)
			if not err.is_empty():
				_errors[step] = err
				return
			for s: String in does.get("again", []):
				made.keep_version(s, true)


## [param step] made by its maker ([method _make_step]), from what stands now.
func _make(step: String) -> void:
	AgentResume.finish(made.job_dir(step))
	_resume_cache.erase(step)
	if not _resumable(step).is_empty():
		# Mark a fresh attempt even if its writer takes no tools. Otherwise old tools.jsonl left
		# by a previous tool writer could be mistaken for a pre-checkpoint run after another crash.
		var err := AgentResume.write_json(made.job_dir(step).path_join(AgentResume.REQUEST), {
			"version": AgentResume.VERSION, "step": step, "fresh": true})
		if not err.is_empty():
			_errors[step] = err
			return
	_from[step] = made.made_from(step)
	_make_step(step)


## A local step's outcome: "" written, else why not. A step that says it succeeded and left no
## file failed all the same - a script error returns "" - and must say so, or the producer goes
## idle with the step still missing and nothing on screen saying why.
func _finish(step: String, err: String, by := "code") -> void:
	if err.is_empty() and not made.has(step):
		err = "it wrote nothing (see the log)"
	if not err.is_empty():
		_errors[step] = err
	else:
		_made(step, by)


## The tools [param step]'s agent worked with, closed and released.
func _close_tools(step: String) -> void:
	var t: Dictionary = _tools.get(step, {})
	if t.is_empty():
		return
	AgentTools.close(String(t["url"]))
	(t["set"] as Object).call("release")
	_tools.erase(step)


# --- what is sent, and what comes back ----------------------------------------------------------------

## [param system] (an agent's system prompt) with what every agent of the show is told after it ([method Pipeline.with_after]).
func with_direction(system: String, step := "") -> String:
	return made.pipeline.with_after(made, system, step) if made.pipeline != null else system


## [param prompt] for [param step], with the author's note where it was asked again with one ([member asked]).
func _with_asked(step: String, prompt: String) -> String:
	return prompt if not asked.has(step) else prompt + "\n\n" \
		+ Rules.say(String(made.pipeline.context["asked"]), {"note": String(asked[step])})


## Whether the writer picked, on the model picked for it, takes tools ([method AgentBackend.takes_tools]).
func _takes_tools() -> bool:
	return TextGen.make(String(spec.get("writer", "claude"))).takes_tools(String(spec.get("writer_model", "")))


## The tools [param step]'s last agent worked with closed, and what it handed in taken away: it is not this run's answer.
func _clear_tools(step: String) -> void:
	_close_tools(step)
	Files.remove(made.job_dir(step).path_join(AgentToolset.SUBMISSION))


## [param toolset] served to [param step]'s agent until it lands: what its job says of it (`{tools_url}`) - or {} where none can
## be served, and it is released.
func _serve(step: String, toolset: AgentToolset) -> Dictionary:
	var url := AgentTools.open(made.job_dir(step), toolset)
	if url.is_empty():
		toolset.release()
		return {}
	_tools[step] = {"url": url, "set": toolset}
	return {"tools_url": url}


## What [param step]'s agent handed in through its tools, "" for nothing.
func _handed_in(step: String) -> String:
	var path := made.job_dir(step).path_join(AgentToolset.SUBMISSION)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Agent job [param p] (`{system, prompt, images}`) sent for [param step] to a writer of [param tier], told what every agent is
## ([method with_direction]) and the author's note where it was asked again with one. [param extra]: more of the job's spec - the
## tools it works with ([method _serve]) and their timeout.
func _ask(step: String, p: Dictionary, tier: String, extra: Dictionary = {}) -> void:
	_tries[step] = int(_tries.get(step, 0)) + 1
	if not p.has("system") or not p.has("prompt"):
		_errors[step] = "its prompt could not be built (see the log)"
		_close_tools(step)
		return
	var job := {"kind": "text", "backend": String(spec.get("writer", "claude")),
		"tier": tier, "dir": made.job_dir(step), "system": with_direction(String(p["system"]), step),
		"prompt": _with_asked(step, String(p["prompt"])), "images": p.get("images", []), "label": _job_label(step),
		"model": String(spec.get("writer_model", "")), "effort": String(spec.get("writer_effort", ""))}
	job.merge(extra, true)
	var t: Dictionary = _tools.get(step, {})
	if not t.is_empty() and not AgentResume.fields(t["set"]).is_empty():
		var saved := job.duplicate(true)
		saved.erase("tools_url")
		var err := AgentResume.write_json(made.job_dir(step).path_join(AgentResume.REQUEST), {
			"version": AgentResume.VERSION, "step": step, "script": ((t["set"] as Object).get_script() as Script).resource_path,
			"job": saved, "spec": spec, "inputs": _resume_inputs(step), "from": _from.get(step, {}),
				"output": made.digest(step)})
		if not err.is_empty():
			_errors[step] = err
			_close_tools(step)
			return
	var id: String = _submit_job.call(job)
	if id.is_empty():
		_errors[step] = "this session cannot start agents (read-only)"
		_close_tools(step)
		return
	_jobs[step] = id


## Picture [param prompt] asked of the painter for [param step], beside [param refs]. [param target]: where it goes, the step's
## own file unless given.
func _paint(step: String, prompt: String, refs: Array, target := "") -> void:
	_tries[step] = int(_tries.get(step, 0)) + 1
	# (the painter writes its picture straight over the one there: that one a version back first)
	made.keep_version(step)
	var id := AgentJobs.submit({"kind": "image", "backend": String(spec.get("painter", "codex")),
		"dir": made.job_dir(step), "prompt": _with_asked(step, prompt), "refs": refs,
		"target": made.file_of(step) if target.is_empty() else target, "label": _job_label(step),
		"model": String(spec.get("painter_model", "")), "effort": String(spec.get("painter_effort", ""))})
	if id.is_empty():
		_errors[step] = "this session cannot start agents (read-only)"
		return
	_jobs[step] = id


## [param step]'s answer refused ([param err]), said in the log with what came back ([param res]), so a reply refused can be read
## once the step is asked again (which writes over it): failed once it is out of tries, or where its draft can be resumed.
func _refused(step: String, err: String, res: Dictionary) -> void:
	push_warning("ghost: %s - %s%s" % [_job_label(step), err, _replied(res)])
	if _out_of_tries(step) or not _resume_info(step).is_empty():
		_errors[step] = err


# The start of what job result [param res] said, on one line, as a warning quotes it: "" for nothing said.
static func _replied(res: Dictionary) -> String:
	var said := " ".join(String(res.get("text", "")).strip_edges().split("\n", false))
	if said.is_empty():
		return ""
	return " (it replied: \"%s\")" % (said if said.length() <= REPLY_QUOTED else said.left(REPLY_QUOTED) + "…")


# --- resuming a draft ----------------------------------------------------------------------------

func can_resume(step: String) -> bool:
	return not running and not busy() and not _resume_info(step).is_empty()


func _resume_info(step: String) -> Dictionary:
	var tools_script := _resumable(step)
	if tools_script.is_empty():
		return {}
	var dir := made.job_dir(step)
	if AgentTools.working(dir):
		return {}
	var stamp := ""
	for name: Variant in [AgentResume.REQUEST, AgentResume.CHECKPOINT, "tools.jsonl", "submitted.json"]:
		var path := dir.path_join(name)
		stamp += "%s:%d:%d|" % [name, FileAccess.get_modified_time(path), FileAccess.get_size(path)] \
			if FileAccess.file_exists(path) else name + "|"
	var cached: Dictionary = _resume_cache.get(step, {})
	if String(cached.get("stamp", "")) != stamp:
		var request := AgentResume.read_request(dir)
		var checkpoint := AgentResume.read_checkpoint(dir)
		var data := {"request": request, "checkpoint": checkpoint}
		cached = {"stamp": stamp, "data": data}
		_resume_cache[step] = cached
	var data: Dictionary = cached.get("data", {})
	var request: Dictionary = data.get("request", {})
	var checkpoint: Dictionary = data.get("checkpoint", {})
	if String(request.get("step", "")) != step or String(request.get("script", "")) != tools_script \
			or not (request.get("job") is Dictionary) or request.get("inputs") != _resume_inputs(step) \
			or String(request.get("output", "")) != made.digest(step):
		return {}
	var job: Dictionary = request["job"]
	if not (job.get("system") is String) or not (job.get("prompt") is String) \
			or not (job.get("images", []) is Array) or not (request.get("spec", {}) is Dictionary):
		return {}
	var backend := String(job.get("backend", ""))
	if not TextGen.has(backend) or not TextGen.make(backend).takes_tools(String(job.get("model", ""))):
		return {}
	if checkpoint.is_empty() or String(checkpoint.get("script", "")) != String(request["script"]):
		return {}
	if not AgentResume.compatible(load(tools_script), checkpoint):
		return {}
	var calls := int(checkpoint.get("calls", 0))
	if calls <= 0 or (calls >= AgentTools.MAX_CALLS and not FileAccess.file_exists(dir.path_join("submitted.json"))):
		return {}
	return data


## A person's Resume press. An already submitted draft lands locally; otherwise a fresh writer gets
## the original task and completed observations. No generation, preview or external check is replayed.
func resume(step: String) -> String:
	if AgentJobs.read_only():
		return "This session is read-only."
	if running or busy():
		return "Stop the current run before resuming another step."
	_resume_cache.erase(step)
	var data := _resume_info(step)
	if data.is_empty():
		return "No compatible saved progress remains for this step."
	var request: Dictionary = data["request"]
	var checkpoint: Dictionary = data["checkpoint"]
	spec = (request.get("spec", {}) as Dictionary).duplicate(true)
	var dir := made.job_dir(step)
	var toolset := _resume_tools(step)
	if toolset == null:
		return "This step's tools cannot be restored."
	if not AgentResume.restore(toolset, checkpoint):
		toolset.call("release")
		return "The saved checkpoint is damaged or incompatible."
	toolset.call("resumed")
	var err := AgentResume.archive(dir)
	if not err.is_empty():
		toolset.call("release")
		return err
	# Discard only the uncommitted tail, after archiving it with the previous attempt.
	var entries := AgentResume.history(dir, int(checkpoint.get("log_bytes", 0)))
	var notes := AgentResume.notes(dir)
	err = AgentResume.trim_history(dir, entries)
	if err.is_empty():
		err = AgentResume.save(dir, toolset, int(checkpoint["calls"]), int(checkpoint["images"]))
	if err.is_empty():
		err = AgentResume.write_json(dir.path_join(AgentResume.REQUEST), request)
	if not err.is_empty():
		toolset.call("release")
		return err
	var url := AgentTools.open(dir, toolset, checkpoint)
	if url.is_empty():
		toolset.call("release")
		return "The tools could not be served."
	_tools[step] = {"url": url, "set": toolset}
	_errors.erase(step)
	_tries[step] = 1
	_from[step] = request.get("from", {})
	only = [step]
	again = [step] if made.has(step) else []
	running = true
	_live[made.dir] = self
	if bool(toolset.get("submitted")) and FileAccess.file_exists(dir.path_join("submitted.json")):
		if _land(step, {"ok": true}) and not _errors.has(step) and made.has(step):
			_made(step, _by(step))
	else:
		var job: Dictionary = (request["job"] as Dictionary).duplicate(true)
		job.merge({"kind": "text", "dir": dir, "tools_url": url, "label": "%s (resumed)" % _job_label(step)}, true)
		job["prompt"] = String(job.get("prompt", "")) + "\n\n" \
			+ AgentResume.continuation(toolset, entries, int(checkpoint["calls"]))
		if not notes.is_empty():
			job["prompt"] += "\n\n" + Rules.say("agents/tools.resumed_notes", {"notes": notes})
		var more := String(toolset.call("resume_note"))
		if not more.is_empty():
			job["prompt"] += "\n\n" + more
		var images: Array = (job.get("images", []) as Array).duplicate(true)
		var recent: Array = []
		for entry: Variant in entries:
			for name: Variant in (entry as Dictionary).get("images", []):
				recent.append(String(name))
		for name: Variant in recent.slice(maxi(0, recent.size() - 2)):
			if FileAccess.file_exists(dir.path_join(String(name))):
				images.append({"path": dir.path_join(String(name)), "label": Rules.say("agents/tools.resumed_observation"),
					"flip": false})
		job["images"] = images
		var id: String = _submit_job.call(job)
		if id.is_empty():
			_errors[step] = "The resumed writer could not be queued."
			_close_tools(step)
			running = false
			_forget_live()
			return String(_errors[step])
		_jobs[step] = id
	changed.emit()
	return ""
