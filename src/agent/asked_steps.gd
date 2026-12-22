extends StepAsker
class_name AskedSteps

## AskedSteps - the steps of a show ([ShowProducer]) an agent makes: what its writer or its painter is asked, the tools it works
## with until it hands its work in ([AgentTools]), and a draft it stopped part way through, taken up again from its checkpoint
## ([AgentResume]) - only against the same inputs, never replaying what it looked at. What comes back is kept by the step's row,
## as a file written by hand is ([method ShowProducer._lands]).
##
## Test: tests/note/producer_resume_check.gd.

## The scripts a draft is taken up again with, by the gatherer that hands them ([constant Pipeline.ASKS]).
const SCRIPTS := {"draft_tools": "res://src/agent/draft_tools.gd"}

var _unkept := {}      # step -> {reply, why}: an answer that could not be kept, handed back to the next try
var _tools := {}       # step -> {url, set}: the tools a step's agent is working with, until it lands
## Disk checkpoints are read only when they change; a card asks four times a second.
var _resume_cache := {}
## Queue seam for gates: resuming must be testable without asking a real writer.
var _submit_job: Callable = func(job: Dictionary) -> String: return Asking.jobs().submit(job)


func takes() -> bool:
	return true


func left_at(step: String) -> String:
	return AgentJobs.paint_target(show.made.job_dir(step))


func activity(step: String) -> String:
	var set: AgentToolset = (_tools.get(step, {}) as Dictionary).get("set")
	return AgentJobs.activity(String(show._jobs[step])) + (set.so_far() if set != null else "")


func begins(step: String) -> String:
	ended(step)
	# Mark a fresh attempt even if its writer takes no tools. Otherwise old tools.jsonl left by a previous tool writer could be
	# mistaken for a pre-checkpoint run after another crash.
	return "" if resumable(step).is_empty() else AgentResume.write_json(show.made.job_dir(step).path_join(AgentResume.REQUEST),
		{"version": AgentResume.VERSION, "step": step, "fresh": true})


func ended(step: String) -> void:
	AgentResume.finish(show.made.job_dir(step))
	_resume_cache.erase(step)


func stop() -> void:
	for step: Variant in _tools.keys():
		close_tools(String(step))


## The one [param producer] asks by, made now where nobody was registered as it was made.
static func of(producer: ShowProducer) -> AskedSteps:
	if not (producer.asker is AskedSteps):
		producer.asker = AskedSteps.new(producer)
	return producer.asker


## What [param step]'s agent is asked, as `{system, prompt, images}`, asking nobody: what every agent is told, then its rules'
## `line` filled from its row and what its row `adds`, and the pictures it `shows` - told of [param toolset] as it is served with
## it (handed `tools`).
func question(step: String, toolset: AgentToolset = null) -> Dictionary:
	show._hand(step)
	show.made.given["tools"] = toolset
	var p := show.made.pipeline
	var who := String(show._row(step, "who", ""))
	var system := PackedStringArray([Rules.say(who)] if not who.is_empty() else [])
	if who.is_empty() or bool(show._row(step, "knows", false)):
		system.append(Rules.say(String(p.context["says"]), p.told(show.made, step, p.context["told"])))
	var out := {"system": "\n\n".join(system),
		"prompt": p.prompt(show.made, step), "images": p.shown_to(show.made, step)}
	show.made.given.erase("tools")
	return out


## What [param step]'s agent is asked to change of it as [param words] say ([method reworked]): `{system, prompt, images}`.
func change_asked(step: String, words: String) -> Dictionary:
	show._changing = words
	var out := question(step)
	show._changing = ""
	show.made.given.erase("changing")
	return out


## What it answered, [param text], to the change [param words] kept as a hand's version of [param step]: made as it stands, never
## locked (the lock is the author's), the one before it a version back, and what its agent made first kept ([method
## Episode.keep_first]). "" kept, else why not.
func change_landed(step: String, words: String, text: String) -> String:
	show._changing = words
	show._hand(step)
	show.made.given["reply"] = text
	var got: Variant = show.made.pipeline.told(show.made, step, {"what": show._row(step, "lands", null)}).get("what")
	show._changing = ""
	show.made.given.erase("changing")
	if got is Dictionary and (got as Dictionary).has("error"):
		return String(got["error"])
	var err := show.made.keep_first(step)
	if err.is_empty():
		err = show._keep(step, got)
	return err if not err.is_empty() else show.made.note_made(step, "hand")


## [param step], made already, changed by an agent as [param words] say and nowhere else, as the way of its row asked for while
## something is `changing` tells it: by who [param pick] chooses (`{agent, model, effort}`, [AgentPick]), whether or not whoever
## asked stays; [param said] (`(line, id)`) hears what it is doing, and [method AgentJobs.give_up] of [method changing_key] ends
## it. "" kept, else why not.
func reworked(step: String, words: String, pick: Dictionary, said := Callable()) -> String:
	var words_for := change_asked(step, words)
	var res := await AgentJobs.run(ShowProducer.changing_key(show.made, step),
		{"kind": "text", "backend": String(pick.get("agent", "claude")), "tier": "best",
		"dir": show.made.dir.path_join("jobs").path_join("%s_refine_%d"
			% [step.replace(":", "_"), int(Time.get_unix_time_from_system())]),
		"label": "%s refine" % step, "model": String(pick.get("model", "")),
			"effort": String(pick.get("effort", ""))}.merged(words_for, true), null, said)
	return change_landed(step, words, String(res.get("text", ""))) if bool(res.get("ok", false)) else String(res["error"])


## [param step] asked of an agent ([method question]). Where its row says what `stands` in its place, that is kept, made by
## `from`, and nothing is asked. It works with its row's `tools`, where its writer takes them.
func ask_for(step: String) -> void:
	show._hand(step)
	show._waiting.erase(step)
	if show._stood(step):
		return
	var lacks := show._lacking(DataPath.strings(show._with(step, "installs")))
	if not lacks.is_empty():
		show._waiting[step] = lacks
		return
	clear_tools(step)
	var served := {}
	var toolset: AgentToolset = null
	if show._row(step, "tools", null) != null:
		if _takes_tools():
			toolset = show.made.pipeline.told(show.made, step, {"set": show._row(step, "tools", null)})["set"]
			served = _serve(step, toolset)
		if served.is_empty():
			toolset = null
			if bool(show._row(step, "must", false)):
				show._errors[step] = "no tools can be served here" if _takes_tools() \
					else "its writer cannot use tools, and it is made with them: pick another"
				return
	var long: Variant = show._with(step, "timeout")
	_ask(step, question(step, toolset), String(show._row(step, "tier", "best")), served if long == null
		else served.merged({"timeout": long}))


## What [param step]'s agent handed in through its tools, "" for nothing.
func _handed_in(step: String) -> String:
	var path := show.made.job_dir(step).path_join(AgentToolset.SUBMISSION)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## The tools [param step]'s last agent worked with closed, and what it handed in taken away: it is not this run's answer.
func clear_tools(step: String) -> void:
	close_tools(step)
	Files.remove(show.made.job_dir(step).path_join(AgentToolset.SUBMISSION))


## [param toolset] served to [param step]'s agent until it lands: what its job says of it (`{tools_url}`) - or {} where none can
## be served, and it is released.
func _serve(step: String, toolset: AgentToolset) -> Dictionary:
	var url := AgentTools.open(show.made.job_dir(step), toolset)
	if url.is_empty():
		toolset.release()
		return {}
	_tools[step] = {"url": url, "set": toolset}
	return {"tools_url": url}


## Whether the writer picked, on the model picked for it, takes tools ([method AgentBackend.takes_tools]).
func _takes_tools() -> bool:
	return TextGen.make(String(show.spec.get("writer", "claude"))).takes_tools(String(show.spec.get("writer_model", "")))


## Agent job [param p] (`{system, prompt, images}`) sent for [param step] to a writer of [param tier], told what every agent is
## ([method with_direction]) and the author's note where it was asked again with one. [param extra]: more of the job's spec - the
## tools it works with ([method _serve]) and their timeout.
func _ask(step: String, p: Dictionary, tier: String, extra: Dictionary = {}) -> void:
	show._tries[step] = int(show._tries.get(step, 0)) + 1
	if not p.has("system") or not p.has("prompt"):
		show._errors[step] = "its prompt could not be built (see the log)"
		close_tools(step)
		return
	var job := {"kind": "text", "backend": String(show.spec.get("writer", "claude")),
		"tier": tier, "dir": show.made.job_dir(step), "system": with_direction(String(p["system"]), step),
		"prompt": _with_unkept(step, _with_asked(step, _with_standing(step, String(p["prompt"])))), "images": p.get("images", []),
			"label": show._job_label(step),
		"model": String(show.spec.get("writer_model", "")), "effort": String(show.spec.get("writer_effort", ""))}
	job.merge(extra, true)
	var t: Dictionary = _tools.get(step, {})
	if not t.is_empty() and not AgentResume.fields(t["set"]).is_empty():
		var saved := job.duplicate(true)
		saved.erase("tools_url")
		var err := AgentResume.write_json(show.made.job_dir(step).path_join(AgentResume.REQUEST), {
			"version": AgentResume.VERSION, "step": step, "script": ((t["set"] as Object).get_script() as Script).resource_path,
			"job": saved, "spec": show.spec, "inputs": _resume_inputs(step), "from": show._from.get(step, {}),
				"output": show.made.digest(step)})
		if not err.is_empty():
			show._errors[step] = err
			close_tools(step)
			return
	var id: String = _submit_job.call(job)
	if id.is_empty():
		show._errors[step] = "this session cannot start agents (read-only)"
		close_tools(step)
		return
	show._jobs[step] = id


## Picture [param prompt] asked of the painter for [param step], beside [param refs]. [param target]: where it goes, the step's
## own file unless given.
func paint(step: String, prompt: String, refs: Array, target := "") -> void:
	show._tries[step] = int(show._tries.get(step, 0)) + 1
	# (the painter writes its picture straight over the one there: that one a version back first)
	show.made.keep_version(step)
	var id := Asking.jobs().submit({"kind": "image", "backend": String(show.spec.get("painter", "codex")),
		"dir": show.made.job_dir(step), "prompt": _with_asked(step, prompt), "refs": refs,
		"target": show.made.file_of(step) if target.is_empty() else target, "label": show._job_label(step),
		"model": String(show.spec.get("painter_model", "")), "effort": String(show.spec.get("painter_effort", ""))})
	if id.is_empty():
		show._errors[step] = "this session cannot start agents (read-only)"
		return
	show._jobs[step] = id


func can_resume(step: String) -> bool:
	return not show.running and not show.busy() and not resumes(step).is_empty()


func resumes(step: String) -> Dictionary:
	var tools_script := resumable(step)
	if tools_script.is_empty():
		return {}
	var dir := show.made.job_dir(step)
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
	if String(request.get("step", "")) != step or String(request.get("script", "")).get_file() != tools_script.get_file() \
			or not (request.get("job") is Dictionary) or request.get("inputs") != _resume_inputs(step) \
			or String(request.get("output", "")) != show.made.digest(step):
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
	if show.running or show.busy():
		return "Stop the current run before resuming another step."
	_resume_cache.erase(step)
	var data := resumes(step)
	if data.is_empty():
		return "No compatible saved progress remains for this step."
	var request: Dictionary = data["request"]
	var checkpoint: Dictionary = data["checkpoint"]
	show.spec = (request.get("spec", {}) as Dictionary).duplicate(true)
	var dir := show.made.job_dir(step)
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
	show._errors.erase(step)
	show._tries[step] = 1
	show._from[step] = request.get("from", {})
	show.only = [step]
	show.again = [step] if show.made.has(step) else []
	show.running = true
	ShowProducer._live[show.made.dir] = show
	if bool(toolset.get("submitted")) and FileAccess.file_exists(dir.path_join("submitted.json")):
		if land(step, {"ok": true}) and not show._errors.has(step) and show.made.has(step):
			show._made(step, show._by(step))
	else:
		var job: Dictionary = (request["job"] as Dictionary).duplicate(true)
		job.merge({"kind": "text", "dir": dir, "tools_url": url, "label": "%s (resumed)" % show._job_label(step)}, true)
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
			show._errors[step] = "The resumed writer could not be queued."
			close_tools(step)
			show.running = false
			show._forget_live()
			return String(show._errors[step])
		show._jobs[step] = id
	show.changed.emit()
	return ""


## The tools [param step]'s agent worked with, closed and released.
func close_tools(step: String) -> void:
	var t: Dictionary = _tools.get(step, {})
	if t.is_empty():
		return
	AgentTools.close(String(t["url"]))
	(t["set"] as Object).call("release")
	_tools.erase(step)


## How many pictures the agent making [param step] with its tools has taken, and may in all: `[used, most]` - or `[]` while it has
## no tools open, or they take none.
func looks_of(step: String) -> Array:
	var set: AgentToolset = (_tools.get(step, {}) as Dictionary).get("set")
	var most := AgentToolset.looks_of(set)
	return [set.looks_used(), most] if most > 0 else []


## The tools script a draft of [param step] resumes with; "" where it does not resume.
func resumable(step: String) -> String:
	return String(SCRIPTS.get(show.made.pipeline.resumed_by(show.made, step), "")) if show.made.pipeline != null else ""


## What a resumed draft of [param step] is checked against: each step it is made from, and what every agent is told of, by its
## digest.
func _resume_inputs(step: String) -> Dictionary:
	var out := {}
	for key: Variant in show.made.needs(step) + (show.made.pipeline.context.get("of", []) if show.made.pipeline != null else []):
		out[String(key)] = show.made.digest(String(key))
	return out


## The tools a draft of [param step] resumes with, its row's own made again over what the draft kept; null where it has none.
func _resume_tools(step: String) -> Object:
	show._hand(step)
	show.made.given["keep"] = true
	return show.made.pipeline.told(show.made, step, {"set": show._row(step, "tools", null)}).get("set")


## [param system] (an agent's system prompt) with what every agent of the show is told after it ([method Pipeline.with_after]).
func with_direction(system: String, step := "") -> String:
	return show.made.pipeline.with_after(show.made, system, step) if show.made.pipeline != null else system


## [param prompt] for [param step], where it is brought up to date ([method KeptSteps.updates]): with it as it stands, a hand's
## changes in it, and what it is made from that changed since, so its agent changes only what those need.
func _with_standing(step: String, prompt: String) -> String:
	if not show.made.updates(step):
		return prompt
	var changed := PackedStringArray()
	var was: Dictionary = DataPath.record(show.made.record(step).get("from"))
	var now := show.made.made_from(step)
	for need: Variant in now:
		if String(was.get(need, "")) != String(now[need]):
			changed.append(String(show.made.pipeline.row(show.made, String(need)).get("label", need)) if show.made.pipeline
				!= null
				else String(need))
	return prompt + "\n\n" + Rules.say("agents/episode.standing", {"standing":
		FileAccess.get_file_as_string(show.made.file_of(step)), "changed": ", ".join(changed)})


## [param prompt] for [param step], with the author's note where it was asked again with one ([member asked]).
func _with_asked(step: String, prompt: String) -> String:
	return prompt if not show.asked.has(step) else prompt + "\n\n" \
		+ Rules.say(String(show.made.pipeline.context["asked"]), {"note": String(show.asked[step])})


## [param prompt] for [param step], where this is another try at it, with the answer that could not be kept and why, so that what
## was right in it stands. A step whose row hands its writer that itself (its `again`) is told there.
func _with_unkept(step: String, prompt: String) -> String:
	if not _unkept.has(step):
		return prompt
	var last: Dictionary = _unkept[step]
	_unkept.erase(step)
	if int(show._tries.get(step, 0)) < 2 or show._sent_back.has(step):
		return prompt
	return prompt + "\n\n" + Rules.say("agents/episode.unkept", last)


## A job of [param step] ended with [param res]: what its agent handed in, else what it said, kept by its row's `lands` ([method
## _lands]). Whether it landed.
func land(step: String, res: Dictionary) -> bool:
	if String(show._row(step, "makes", "")) == "painter":
		return show._land_painted(step, res)
	var had := _tools.has(step)
	var toolset: Variant = (_tools.get(step, {}) as Dictionary).get("set")
	var handed := _handed_in(step) if had else ""
	close_tools(step)
	var err := ""
	if handed.is_empty() and not bool(res.get("ok", false)):
		err = String(res.get("error", "the job failed"))
	elif handed.is_empty() and had and bool(show._row(step, "must", false)):
		err = "it stopped without handing its work in"
	else:
		err = show._lands(step, handed if not handed.is_empty() else String(res.get("text", "")), toolset)
		if not err.is_empty() and had and handed.is_empty():
			err = "the %s stopped without handing its work in" % show._by(step)
	if not err.is_empty() and handed.is_empty() and show._out_of_tries(step) and resumes(step).is_empty():
		show._hand(step)
		show.made.given.merge({"why": err, "tools": toolset}, true)
		var left: Variant = show._with(step, "gives_up")
		if left != null:
			err = show._keep(step, left)
	if err.is_empty():
		show._errors.erase(step)
		return true
	if not had and bool(res.get("ok", false)):
		_unkept[step] = {"reply": String(res.get("text", "")).strip_edges(), "why": err}
	show._refused(step, err, res)
	return false
