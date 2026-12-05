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
## What a show hands it, as a subclass: the episode ([member made]), and for each step its row's facts - how it is made
## ([method _maker]: a method of the show, called by name), who makes it ([method _by]), whether it is made here with no agent
## ([method _local]) and the tools script a draft of it resumes with ([method _resumable]) - and how a job's end lands
## ([method _land], [method _land_host]). A local step is made on its own wherever what it follows was asked for; nothing else
## runs until a person asks ([method begin]), because every agent step spends the author's quota. A show whose host is more than
## one process says when it has ended ([method _host_ended], [method _end_host]), one that makes a kind of step one at a time
## holds the next back ([method _may_start]), and one that knows when nothing it reads has changed spares the look ([method
## _looks]).
##
## One producer per episode while it has work: [member _live] holds it by the episode's folder, for the card that takes it up.
## A step whose agent works with tools ([AgentTools]) and stops part way resumes from its checkpoint ([method resume],
## [AgentResume]): only against the same inputs, never replaying what it looked at.

signal changed

## How long a producer handed over waits for a holder to take it up before it stops ([method hand_over]).
const HANDOVER_S := 10.0

## The episode it makes. A show keeps its own typed reference beside this one.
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
## A try handed back for what it wrote: step -> why, told on its next try.
var _sent_back := {}

## Episode folder -> the producer making it, while it has work under way.
static var _live := {}
## Disk checkpoints are read only when they change; a card asks four times a second.
var _resume_cache := {}
## Queue seam for gates: resuming must be testable without asking a real writer.
var _submit_job: Callable = AgentJobs.submit


# --- what a show answers ---------------------------------------------------------------------

## How [param step] is made: `{method, args, finish}` - a method of the show called with `args`, whose returned error finishes the
## step where `finish` holds; {} for none.
func _maker(_step: String) -> Dictionary:
	return {}


## Who makes [param step], as its record names them.
func _by(_step: String) -> String:
	return "agent"


## Whether [param step] is made here with no agent: made on its own wherever what it follows was asked for.
func _local(_step: String) -> bool:
	return false


## The tools script a draft of [param step] resumes with; "" where it does not resume.
func _resumable(_step: String) -> String:
	return ""


## Whether [param step] may stay missing once made, so Generate has no work for it ([method needs_work]).
func _optional(_step: String) -> bool:
	return false


## A job of [param step] ended with [param res]: checked and written into the episode. Whether it landed.
func _land(_step: String, _res: Dictionary) -> bool:
	return false


## A local process making [param step] ended ([param h], its entry in `_hosts`): landed, made or failed.
func _land_host(_step: String, _h: Dictionary) -> void:
	pass


## Whether [param step]'s host [param h] has ended: its process is gone. A show whose host is more than one process (phases, an
## agent's job between them) asks its own.
func _host_ended(_step: String, h: Dictionary) -> bool:
	return not Subprocess.alive(int(h["pid"]))


## [param step]'s host [param h] stopped, as the run stops.
func _end_host(_step: String, h: Dictionary) -> void:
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
func _go_on(_step: String) -> void:
	pass


## What a fresh run does first, once the episode has its records.
func _opening() -> void:
	pass


## What a job of [param step] is called in the queue.
func _job_label(step: String) -> String:
	return step


## What a resumed draft of [param step] is checked against: each step it is made from, by its digest.
func _resume_inputs(step: String) -> Dictionary:
	var out := {}
	for key: Variant in made.needs(step):
		out[String(key)] = made.digest(String(key))
	return out


## A draft of [param step] begun before checkpoints, from its job folder [param dir]; {} for none.
func _legacy_resume(_step: String, _dir: String) -> Dictionary:
	return {}


## The tools a draft of [param step] resumes with, made from the spec it was started with; null where they cannot be.
func _resume_tools(_step: String, _saved_spec: Dictionary) -> Object:
	return null


## [param toolset], restored for [param step], squared with what its run left behind.
func _resumed(_step: String, _toolset: Object) -> void:
	pass


## More words for a resumed [param step]'s writer; "" for none.
func _resume_note(_step: String) -> String:
	return ""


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
## stale, in place of [param steps] alone. A run under way takes the request in.
func begin(steps: Array = [], remake := false, note := "", follow := false) -> void:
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
	_opening()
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
		if made.by_hand(s):
			continue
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


## Whether Generate passes [param step] by, made or not: it is made by hand ([method KeptSteps.by_hand]) and nobody asked for
## it by name (a row's ⟳ hands it to its agent).
func passes_by(step: String) -> bool:
	return made.by_hand(step) and not again.has(step) and not only.has(step)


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


## [param step] made by its row's maker ([method _maker]), from what stands now.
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
	var m := _maker(step)
	if m.is_empty():
		return
	var got: Variant = callv(String(m["method"]), m["args"])
	if bool(m["finish"]):
		_finish(step, String(got))


## A local step's outcome: "" written, else why not. A step that says it succeeded and left no
## file failed all the same - a script error returns "" - and must say so, or the producer goes
## idle with the step still missing and nothing on screen saying why.
func _finish(step: String, err: String) -> void:
	if err.is_empty() and not made.has(step):
		err = "it wrote nothing (see the log)"
	if not err.is_empty():
		_errors[step] = err
	else:
		_made(step, "code")


## The tools [param step]'s agent worked with, closed and released.
func _close_tools(step: String) -> void:
	var t: Dictionary = _tools.get(step, {})
	if t.is_empty():
		return
	AgentTools.close(String(t["url"]))
	(t["set"] as Object).call("release")
	_tools.erase(step)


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
		if request.is_empty() and not FileAccess.file_exists(dir.path_join(AgentResume.REQUEST)):
			var legacy := _legacy_resume(step, dir)
			if not legacy.is_empty():
				data = legacy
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
	if not bool(data.get("legacy", false)) \
		and (checkpoint.is_empty() or String(checkpoint.get("script", "")) != String(request["script"])):
		return {}
	if not bool(data.get("legacy", false)) and not AgentResume.compatible(load(tools_script), checkpoint):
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
	var toolset := _resume_tools(step, request.get("spec", {}))
	if toolset == null:
		return "This step's tools cannot be restored."
	if bool(data.get("legacy", false)):
		toolset.call("recover", data["entries"])
	else:
		if not AgentResume.restore(toolset, checkpoint):
			toolset.call("release")
			return "The saved checkpoint is damaged or incompatible."
	_resumed(step, toolset)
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
		var more := _resume_note(step)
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
