extends RefCounted
class_name AgentJobs

## AgentJobs - every piece of writing and painting ghost asks an AI for, in one queue.
##
## A job is one run of a [TextGen] writer or an [ImageGen] painter. Whoever wants the work submits it and
## keeps the id; this file starts it when there is room, notices when it ends, and holds the outcome
## until it is asked for. It knows nothing about what the words or pictures are for.
##
## Lanes: a job may name a lane, and jobs in one lane run one at a time in submission order (a chain of
## pictures that reference each other, a writer continuing its own earlier replies). Jobs in different
## lanes, or none, run side by side up to [constant LIMITS] per kind.
##
## The job's directory is the caller's, not this file's: it holds the prompt exactly as sent, the reply
## and the log, and is kept, so the record of what a writer was shown lives beside what it wrote.
##
## A backend may work in steps: when a step's process ends, its `advance(job)` may start the next one and return that pid, and the
## job runs on (a writer that looks its route up before writing). A one-step backend's `advance` returns 0. The timeout counts
## from the first step. A step done inside the app (a tool a writer called, which may take frames) marks the job `away` until it
## is done, and `advance` is asked again then; a job cancelled or timed out meanwhile is marked `ended`, so what was away does not
## go on.
##
## A job may work with tools ghost serves ([AgentTools], a text job's `tools_url`): it then runs as a loop
## of calls, takes as long as the loop does, and may name its own `timeout`. The tool server is polled
## from [method pump] with everything else.
##
## Polled from `main._process`, the [Films] / [Illustrations] rule: something with a frame has to see a
## subprocess end. Nothing starts on its own (a person pressed something), and a read-only process (a
## render, a probe) refuses every submission, so a render never spends the author's quota.

## How many runs of each kind at once. Each mostly waits on a network round trip; what depends on another waits for it in its
## own queue (a lane, a step's needs), so these are only the burst against the author's quota.
const LIMITS := {"text": 6, "image": 8, "aside": 4}
## A job another job is waiting on ([method answers]: a player asked what they do while the game master's job
## runs) takes a `slot` of its own, so a parent waiting on its children does not hold the place they would
## start in.
## No run has a time limit by default: a writer still running is still working. The person ends a run with
## [method cancel]; a caller that wants a limit asks for one with `timeout`.

## id -> the job as submitted, while it waits: [{id, kind, ...}], in submission order.
static var _queue: Array = []
## id -> the running job (with its backend and pid).
static var _running := {}
## id -> {ok, text, path, error, kind, label}, once ended, until forgotten.
static var _ended := {}
static var _seq := 0

## Who a job is for where its spec names no `role`, by its kind: a role of [NoteAgents].
const KIND_ROLE := {"text": "writer", "image": "painter"}
## How many ended jobs are remembered ([method lately]), and how much of what one said.
const LATELY := 40
const SAID_MOST := 600
## Where they are kept, so a restart still says what was done: `{jobs: [Job.to_dict, ...]}`, newest first.
const LATELY_PATH := "user://agents_lately.json"
static var lately_path := LATELY_PATH
static var _lately: Array[Job] = []
static var _lately_read := ""    # the file [member _lately] was read from


## One job as a person is told of it ([method going], [method lately]).
class Job:
	extends RefCounted
	var id := ""
	## Its role, a key of [constant NoteAgents.ROLES].
	var role := "writer"
	var label := ""
	var agent := ""
	var model := ""
	var effort := ""
	## "queued", "running", "done" or "failed".
	var state := ""
	## When its run began and ended, unix seconds; 0 for not yet.
	var started := 0
	var ended := 0
	var error := ""
	## What its agent said between its tool calls, and where it said nothing, how its answer began.
	var said := ""
	## The picture it made, "" for none.
	var picture := ""
	## What it told the author it could not do ([method reports_said]).
	var reports := ""

	func to_dict() -> Dictionary:
		return {"id": id, "role": role, "label": label, "agent": agent, "model": model, "effort": effort, "state": state,
			"started": started, "ended": ended, "error": error, "said": said, "picture": picture, "reports": reports}

	static func from_dict(d: Dictionary) -> Job:
		var j := Job.new()
		for k: String in j.to_dict():
			if typeof(d.get(k)) == TYPE_FLOAT and k in ["started", "ended"]:
				j.set(k, int(d[k]))
			elif d.get(k) is String and not k in ["started", "ended"]:
				j.set(k, d[k])
		return j
## The test/tool seam: -1 = ask Settings, 0 = writable, 1 = read-only.
static var _forced_read_only := -1


## For a test or a command-line tool booted with `--script`, where no [Settings] autoload exists (which
## [method read_only] would otherwise take as read-only).
static func allow_for_tool(writable := true) -> void:
	_forced_read_only = 0 if writable else 1


static func read_only() -> bool:
	if _forced_read_only >= 0:
		return _forced_read_only == 1
	return not Files.authors_writable()


## Where a painter is told to save its picture: inside the job's own directory, never at the caller's
## target, since a file appearing at the target reads as a finished picture.
static func paint_target(dir: String) -> String:
	return dir.path_join("image.png")


## A job directory is reused (a redo runs in the folder its first run left), so whatever that run wrote
## must be gone before this one starts, or a run that ends without writing would hand back the old output
## as its own. The prompt, system prompt and log are rewritten by the run itself. "" when clear, else why not.
static func clear_outputs(job: Dictionary) -> String:
	var dir := String(job.get("dir", ""))
	var outs: Array = []
	if String(job.get("kind", "")) == "image":
		outs.append(paint_target(dir))
	else:
		var p := TextGen.Backend.paths(job)
		outs.append_array([String(p["reply"]), String(p["last"])])
	for f: Variant in outs:
		if not Files.remove(String(f)).is_empty():
			return "could not clear the last run's output (%s)" % String(f).get_file()
	return ""


## Queue a job; its id, or "" when it was refused (read-only, unknown kind, no directory).
##
## [param spec] keys:
##   kind     - "text" or "image"
##   backend  - a [TextGen] / [ImageGen] registry key
##   dir      - the job's own directory, absolute; created if missing
##   prompt   - the prompt, verbatim
##   system   - text only: the system prompt
##   tier     - text only: one of [constant TextGen.TIERS]
##   refs     - image only: reference images, absolute paths, in the order the prompt names them
##   target   - image only: where the finished PNG goes. The painter is not told this path: it paints
##              into its job directory ([method paint_target]) and the picture is moved here whole
##   lane     - optional: jobs sharing a lane run one at a time, in order
##   label    - optional: a few words for logs and status lines
##   role     - optional: the note's role that does it ([NoteAgents]); by its kind where it is not said ([constant KIND_ROLE])
##   tools_url - text only, optional: the [AgentTools] endpoint whose tools the writer may call
##   session  - text only, optional: `{id, resume}`, the CLI conversation the run keeps ([TextGen]); its outcome
##              then names the session (`session`) and what it cost (`usage`)
##   cwd      - optional: the folder the CLI starts in, shared by a conversation's runs; `dir` by default
##   timeout  - optional: seconds before the run is abandoned; none by default
static func submit(spec: Dictionary) -> String:
	if read_only():
		return ""
	var kind := String(spec.get("kind", ""))
	if not LIMITS.has(kind) or String(spec.get("dir", "")).is_empty():
		push_warning("ghost: AgentJobs refused a job with kind '%s' and no directory" % kind)
		return ""
	_seq += 1
	var id := "%s-%d-%d" % [kind, Time.get_ticks_msec(), _seq]
	var job := spec.duplicate(true)
	job["id"] = id
	if kind == "image":
		job["dest"] = String(spec.get("target", ""))
		job["target"] = paint_target(String(spec["dir"]))
	_queue.append(job)
	WorkWatch.moved()
	pump()
	return id


## "queued", "running", "done", "failed", or "" for an id this queue does not hold.
static func state(id: String) -> String:
	if _running.has(id):
		return "running"
	if _ended.has(id):
		return "done" if bool((_ended[id] as Dictionary)["ok"]) else "failed"
	for q: Variant in _queue:
		if String((q as Dictionary)["id"]) == id:
			return "queued"
	return ""


## The outcome of an ended job: {ok, text (text jobs), path (image jobs), error}. Empty while it has not ended.
static func result(id: String) -> Dictionary:
	return (_ended.get(id, {}) as Dictionary).duplicate()


## What a job's agent is doing now, as a status line ("thinking (~11K tokens) · 6:30"), read off its run's
## own stream ([method TextGen.status_of]); "waiting its turn" while queued; "" for a job this queue does
## not hold.
static func activity(id: String) -> String:
	if _running.has(id):
		return TextGen.status_of(_running[id])
	for q: Variant in _queue:
		if String((q as Dictionary)["id"]) == id:
			return "waiting its turn"
	return ""


## What a running job's writer has said between its tool calls so far ([method TextGen.note_said]), oldest first; read off
## its stream at most once a second, or now when [param fresh] (a tool call arriving, so what was said before it shows
## before it). Empty for a job not running: its outcome carries the rest (`said`).
static func said(id: String, fresh := false) -> Array:
	if not _running.has(id):
		return []
	var job: Dictionary = _running[id]
	if fresh and job.get("gen") is Object and (job["gen"] as Object).has_method("activity"):
		(job["gen"] as AgentBackend).activity(job)
	var now: Variant = job.get("_now")
	return ((now as Dictionary).get("said", []) as Array).duplicate() if now is Dictionary else []


# --- a job run under a name ---------------------------------------------------------------------

## Why a job was not started where none may be ([method read_only]).
const NOT_HERE := "this session cannot start agents"

static var _named := {}          # key -> {id, line, error}


## Job [param spec] run under [param key] to its end, whoever lets go of it: its outcome ([method result]), its `error` said where
## it has none of its own words. One at a time a key. [param tools] (an [AgentToolset]) is served with it, and what its `doing`
## says is told in place of the job's own activity; [param said] (`(line, id) -> void`) hears that each frame. What it is doing,
## and why it failed, is asked by the key meanwhile and after ([method line_of], [method error_of]).
static func run(key: String, spec: Dictionary, tools: Object = null, said := Callable()) -> Dictionary:
	if at_work(key):
		return {"ok": false, "error": "an agent is at it already", "text": ""}
	var told := spec.duplicate()
	if tools != null:
		told["tools_url"] = AgentTools.open(String(spec["dir"]), tools)
	var id := submit(told) if tools == null or not String(told["tools_url"]).is_empty() else ""
	if id.is_empty():
		if tools != null:
			AgentTools.close(String(told["tools_url"]))
		_named[key] = {"id": "", "line": "", "error": NOT_HERE}
		return {"ok": false, "error": NOT_HERE, "text": ""}
	var r := {"id": id, "line": "starting", "error": ""}
	_named[key] = r
	while state(id) in ["queued", "running"]:
		var doing := String(tools.get("doing")) if tools != null and tools.get("doing") is String else ""
		r["line"] = doing if not doing.is_empty() else activity(id)
		if said.is_valid():
			said.call(String(r["line"]), id)
		await (Engine.get_main_loop() as SceneTree).process_frame
	var out := result(id)
	forget(id)
	if tools != null:
		AgentTools.close(String(told["tools_url"]))
	if not bool(out.get("ok", false)) and String(out.get("error", "")).is_empty():
		out["error"] = "the agent gave no answer"
	r.merge({"id": "", "error": "" if bool(out.get("ok", false)) else String(out["error"]),
		"line": String(out.get("text", "")).strip_edges().left(240) if bool(out.get("ok", false)) else ""}, true)
	return out


## Whether a job runs under [param key] now.
static func at_work(key: String) -> bool:
	return not String((_named.get(key, {}) as Dictionary).get("id", "")).is_empty()


## What the one under [param key] is doing, or how its answer began once it ended; "" for none.
static func line_of(key: String) -> String:
	return String((_named.get(key, {}) as Dictionary).get("line", ""))


## Why the last one under [param key] failed, "" where it did not.
static func error_of(key: String) -> String:
	return String((_named.get(key, {}) as Dictionary).get("error", ""))


## The one under [param key] given up: it ends "cancelled".
static func give_up(key: String) -> void:
	if at_work(key):
		cancel(String((_named[key] as Dictionary)["id"]))


## A test's seam: `(spec) -> String`, who answers in an agent's place ([method answers]).
static var stand_in := Callable()


## What each of [param specs] answers, run beside one another for whoever waits on them all: its words, "" for one that had none
## within [param most] ms of the one before it, null for one that could not be started. Once [param goes_on] says false, nobody
## waits any more: the rest are given up.
static func answers(specs: Array, most: int, goes_on := Callable()) -> Array:
	if stand_in.is_valid():
		return specs.map(func(spec: Dictionary) -> String: return String(stand_in.call(spec)).strip_edges())
	var ids := PackedStringArray()
	for spec: Dictionary in specs:
		DirAccess.make_dir_recursive_absolute(String(spec["dir"]))
		ids.append(submit(spec))
	var out: Array = []
	for id in ids:
		var began := Time.get_ticks_msec()
		while state(id) in ["queued", "running"]:
			if Time.get_ticks_msec() - began > most or goes_on.is_valid() and not goes_on.call():
				cancel(id)
				break
			await (Engine.get_main_loop() as SceneTree).process_frame
		out.append(String(result(id).get("text", "")).strip_edges() if not id.is_empty() else null)
		forget(id)
	return out


## Drop an ended job's outcome once the caller has taken it.
static func forget(id: String) -> void:
	_ended.erase(id)


## Withdraw a queued job or stop a running one. Its outcome is a failure reading "cancelled".
static func cancel(id: String) -> void:
	WorkWatch.moved()
	for i in _queue.size():
		if String((_queue[i] as Dictionary)["id"]) == id:
			_queue.remove_at(i)
			_end(id, {}, {"ok": false, "error": "cancelled", "text": "", "path": ""})
			return
	if _running.has(id):
		var job: Dictionary = _running[id]
		Subprocess.stop(int(job["pid"]))
		job["ended"] = true
		_running.erase(id)
		_end(id, job, {"ok": false, "error": "cancelled", "text": "", "path": ""})


## Jobs waiting or running.
static func busy() -> int:
	return _queue.size() + _running.size()


# --- what a person is told of them ----------------------------------------------------------------

## The jobs running, oldest first, then those waiting, in their order.
static func going() -> Array[Job]:
	var out: Array[Job] = []
	for job: Dictionary in _running.values():
		out.append(_told(job, "running"))
	for job: Dictionary in _queue:
		out.append(_told(job, "queued"))
	return out


## The jobs that ended, newest first, the last [constant LATELY] of them: this session's and those before it. One withdrawn while
## it waited did nothing, and is none of them.
static func lately() -> Array[Job]:
	if _lately_read != lately_path:
		_lately_read = lately_path
		_lately = []
		var kept: Variant = Files.json(lately_path)
		var rows: Variant = (kept as Dictionary).get("jobs") if kept is Dictionary else null
		if rows is Array:
			for d: Variant in rows:
				if d is Dictionary:
					_lately.append(Job.from_dict(d))
	return _lately


static func _told(job: Dictionary, as_state: String) -> Job:
	var j := Job.new()
	j.id = String(job.get("id", ""))
	j.role = String(job.get("role", KIND_ROLE.get(String(job.get("kind", "")), "writer")))
	j.label = String(job.get("label", ""))
	j.agent = String(job.get("backend", ""))
	j.model = String(job.get("model", ""))
	j.effort = String(job.get("effort", ""))
	j.state = as_state
	j.started = int(job.get("started", 0))
	return j


# Job [param id] over with [param out] as its outcome, remembered where it ran ([param job]; {} for one that never did).
static func _end(id: String, job: Dictionary, out: Dictionary) -> void:
	_ended[id] = out
	if job.is_empty():
		return
	var j := _told(job, "done" if bool(out["ok"]) else "failed")
	j.ended = int(Time.get_unix_time_from_system())
	j.error = String(out.get("error", ""))
	j.picture = String(out.get("path", ""))
	j.reports = reports_said(out.get("reports", []) as Array)
	var now: Variant = job.get("_now")
	var lines: Array = (now as Dictionary).get("said", []) if now is Dictionary else []
	j.said = _opening("\n".join(PackedStringArray(lines)), String(out.get("text", "")))
	var all := lately()
	all.push_front(j)
	if all.size() > LATELY:
		all.resize(LATELY)
	if Files.authors_writable() or lately_path != LATELY_PATH:      # (a test's own file)
		Files.write_json(lately_path, {"jobs": all.map(func(a: Job) -> Dictionary: return a.to_dict())})


# What a job said, [param between] its calls or else its [param answer] where that is words rather than data, to
# [constant SAID_MOST].
static func _opening(between: String, answer: String) -> String:
	var t := between.strip_edges()
	if t.is_empty():
		t = answer.strip_edges()
		if t.left(1) in ["{", "[", "`", "<"] or t.begins_with("---"):
			return ""
	return t if t.length() <= SAID_MOST else t.left(SAID_MOST).strip_edges() + "…"


## Notice what ended, start what fits - and answer the tools jobs are calling.
static func pump() -> void:
	AgentTools.poll()
	for id: Variant in _running.keys():
		var job: Dictionary = _running[id]
		var pid := int(job["pid"])
		if Subprocess.alive(pid) or bool(job.get("away", false)):
			var limit := int(job.get("timeout", 0))
			if limit > 0 and int(Time.get_unix_time_from_system()) - int(job["started"]) > limit:
				Subprocess.stop(pid)
				job["ended"] = true
				_running.erase(id)
				_end(id, job, {"ok": false, "text": "", "path": "", "label": job.get("label", ""),
					"error": "timed out after %d s" % limit})
			continue
		Subprocess.forget(pid)
		var next := int((job["gen"] as AgentBackend).advance(job))
		if next > 0 or bool(job.get("away", false)):
			job["pid"] = next
			continue
		_running.erase(id)
		_end(id, job, _land(job))
	if read_only():
		return
	while true:
		var i := _next_startable()
		if i < 0:
			break
		_start(_queue.pop_at(i))


## The first queued job that may start now: its kind has a free slot, and nothing ahead of it in its lane
## is waiting or running.
static func _next_startable() -> int:
	var counts := {}
	var busy_lanes := {}
	for j: Variant in _running.values():
		var k := String((j as Dictionary).get("slot", (j as Dictionary)["kind"]))
		counts[k] = int(counts.get(k, 0)) + 1
		var lane := String((j as Dictionary).get("lane", ""))
		if not lane.is_empty():
			busy_lanes[lane] = true
	for i in _queue.size():
		var q: Dictionary = _queue[i]
		var lane := String(q.get("lane", ""))
		var blocked := not lane.is_empty() and busy_lanes.has(lane)
		if not lane.is_empty():
			busy_lanes[lane] = true          # later jobs in this lane wait behind this one
		if blocked:
			continue
		var slot := String(q.get("slot", q["kind"]))
		if int(counts.get(slot, 0)) >= int(LIMITS[slot]):
			continue
		return i
	return -1


static func _start(job: Dictionary) -> void:
	var id := String(job["id"])
	var dir := String(job["dir"])
	DirAccess.make_dir_recursive_absolute(dir)
	job["started"] = int(Time.get_unix_time_from_system()) - 1
	var stale := clear_outputs(job)
	if not stale.is_empty():
		_end(id, job, {"ok": false, "text": "", "path": "", "label": job.get("label", ""), "error": stale})
		return
	var gen: AgentBackend = null
	if String(job["kind"]) == "text":
		gen = TextGen.make(String(job.get("backend", "")))
	else:
		gen = ImageGen.make(String(job.get("backend", "")))
	job["gen"] = gen
	var pid: int = gen.start(job)
	if pid <= 0:
		_end(id, job, {"ok": false, "text": "", "path": "", "label": job.get("label", ""),
			"error": String(gen.failure(job))})
		return
	job["pid"] = pid
	_running[id] = job
	print("ghost: agent job %s started (%s)" % [String(job.get("label", id)), String(job["kind"])])


## A job ended: take its output, or record why there is none.
## Feedback records [param reports] (their numbers) as a person reads them: "2 feedback reports (#0121, #0122)", "" for none.
static func reports_said(reports: Array) -> String:
	if reports.is_empty():
		return ""
	var nums := PackedStringArray()
	for n: Variant in reports:
		nums.append("#%04d" % int(n))
	return "%d feedback report%s (%s)" % [reports.size(), "" if reports.size() == 1 else "s", ", ".join(nums)]


static func _land(job: Dictionary) -> Dictionary:
	var gen: AgentBackend = job["gen"]
	var out := {"ok": false, "text": "", "path": "", "error": "", "label": job.get("label", "")}
	if String(job["kind"]) == "text":
		var text: String = gen.resolve(job)
		if text.is_empty():
			out["error"] = String(gen.failure(job))
		else:
			out["ok"] = true
			out["text"] = text
		if not TextGen.session_in(job).is_empty():
			out["session"] = String(gen.session_of(job))
			out["usage"] = gen.usage_of(job)
			gen.activity(job)
			out["said"] = (TextGen.now_of(job).get("said", []) as Array).duplicate()
	else:
		var made: String = gen.resolve(job)
		var img := Image.new()
		if made.is_empty() or img.load(made) != OK or img.is_empty():
			out["error"] = String(gen.failure(job))
		else:
		#Re-encoded, never copied: image tools sometimes write a JPEG named .png, and the caller is handed a
		#real picture of the kind its name says, kept whole ([Files]), so it appears there whole or not at all.
			var target := String(job.get("dest", ""))
			if target.is_empty():
				target = String(job["dir"]).path_join("final.png")
			if not Files.save_image(img, target).is_empty():
				out["error"] = "could not write " + target
			else:
				out["ok"] = true
				out["path"] = target
	# (what its agent reported it could not do, kept as feedback: said where the job ends)
	out["reports"] = AgentTools.take_reports(String(job["dir"])) if job.has("dir") else []
	if not (out["reports"] as Array).is_empty():
		print("ghost: agent job %s made %s" % [String(job.get("label", job["id"])), AgentJobs.reports_said(out["reports"])])
	if bool(out["ok"]):
		print("ghost: agent job %s done" % String(job.get("label", job["id"])))
	else:
		push_warning("ghost: agent job %s failed - %s" % [String(job.get("label", job["id"])),
			String(out["error"])])
	return out
