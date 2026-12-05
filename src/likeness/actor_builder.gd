extends ShowProducer
class_name ActorBuilder

## ActorBuilder - the Actor's makers: makes whatever an actor is missing through the generic loop ([ShowProducer]), the steps
## and their order the walk's over [ActorSteps] ([method ActorFolder.steps], [method ActorFolder.needs]; next/likeness.md).
##
## Each [method tick] lands what ended and starts every step whose inputs exist and whose own output is missing (or stale, when
## asked) - each video's, the actor's and the chosen set's ([method ActorFolder.step_of]). Nothing runs on its own: [method
## start] is Generate or a step's ▶, since steps cost hours of CPU and agent quota. A step is a run of phases, a program or a
## writer each ([method _phase]), held in the loop's hosts until it lands ([method _host_ended]); it looks for what can start
## only once something moved ([method _looks]).
##
## Lanes, one step each at a time: the processor, a download, a quick step, an agent job, the graphics card ([method _may_start]).
##
## Their own voice (next/likeness.md): Hear, Utterances and Voice train a Piper voice, published
## where the voice host finds trained voices ([method publish_voice]); [signal voice_published] tells the card.
## A voice alone ([method ActorFolder.sound_only], the Voice training card) is Kokoro's: its own Utterances and Voice
## (hosts/voice/train/kokoro_voice.py) and its links fetched as sound, published by [method publish_kokoro].
## Each kind runs its own steps ([method ActorSteps.of_kind]).
##
## Two renderers ([member renderer], [constant ActorSteps.RENDERERS]): the 2D library, or a head of splats (Frames,
## Face rig and Avatar: hosts/avatar/, next/likeness.md). Where training is impossible ([method
## cannot_train]) the steps trained on the graphics card, and those made only for them, are left alone and their rows say why.
##
## A program's step writes its output under a temporary name and renames it into place, so a step whose output is
## newer than its start succeeded whatever its exit said, and a stopped one leaves nothing half made. A step whose
## environment is installing waits; [member waiting] says for what.
##
## What is the actor's is made from every video: their mouth shapes and head motion read every steady set's usable
## shots ([method shots_of]); a set's still, rig and library are the set's own, its library's mouths and eyes from any video.

## Their own voice was published, under the voice id [param voice] ([method voice_id]).
signal voice_published(voice: String)

## The lane each kind of step runs in.
const LANES := {"download": "net", "probe": "quick", "local": "quick", "python": "cpu", "agent": "agent", "train": "gpu"}
## An agent step's reply that is not what was asked is asked again this many times.
const RETRIES := 1
## A set is audited when it has at least this many usable minutes; a smaller one is kept as it is.
const AUDIT_LEAST := 2.0
## A download silent for this many seconds is stuck: stopped, and tried once more.
const STALL_S := 300
## The most contact sheets one audit job is shown.
const AUDIT_SHEETS := 14
## The file a program's step is judged by: written last, so newer than the run's start only when the step finished.
const MAIN := {"survey": "survey.bin", "shots": "shots.json", "sets": "sets.json", "transcribe": "transcript.json",
	"visemes": "visemes.json", "learn": "mouth_model.json",
	"motion": "motion.json", "stills": "stills.json", "rig": "rig.json", "library": "library.json",
	"head_frames": "head/frames.npz", "head_rig": "head/rig.npz", "head": "head/head.npz",
	"frames": "avatar/frames.npz", "face": "avatar/rig.npz", "avatar": "avatar/avatar.json", "fit": "avatar/fit.json",
	"hear": "speech.json", "utterances": "utterances.json", "voice": "voice/voice.onnx",
	"kokoro_utterances": "kokoro/sentences.json", "kokoro_voice": "kokoro/voice/voice.json"}
## The word a step's program says its last line with (`actor: <word>: ...`), where it is not the step's own name.
const SAYS := {"head_frames": "head frames", "frames": "head frames", "head_rig": "face", "avatar": "bake",
	"kokoro_utterances": "utterances", "kokoro_voice": "voice"}
## Candidate stills a set keeps; prototype mouths per sound and eyes per state its library keeps.
const STILLS := 12
const VARIANTS := 3
const EYE_VARIANTS := 2
## The most minutes of their head's motion kept.
const MOTION_MINUTES := 60.0
## Whisper's prompt for Hear: it makes Whisper write the ums and uhs, so a sentence's text matches what the voice is taught.
const HEAR_PROMPT := "Umm, let me think, like, hmm... Okay, uh, here is what I am, like, thinking."
## The eSpeak voice their speech is read in (the voice host reads a voice's own from its config).
const VOICE_ESPEAK := "en-us"
## Sentences a training batch holds (a 16 GB card).
const VOICE_BATCH := 16
## Where the voice host fetches Kokoro's graph (hosts/voice/backends/kokoro.py, FAMILIES "kokoro" `base`): a voice
## taught here is written into a copy of it.
const KOKORO_GRAPH := "https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX-timestamped/resolve/dd4401a9add81ac692d20e240d22ec9dda82cc29"
## Stretches a Kokoro lesson holds, and each one's length: eight of 1.5 s run a 16 GB card shared with the app out of memory.
const KOKORO_BATCH := 6
const KOKORO_SECONDS := 1.5
## Steps the body's splats are fitted to the still in.
const FIT_STEPS := 3000
## One head for every set (next/likeness.md): moments of each video the head is learned from (hosts/avatar/head_frames.py),
## moments of a set its room and body are fitted to, steps a set is fitted in (hosts/avatar/bake.py).
const HEAD_FRAMES := 300
const SET_FRAMES := 160
const BAKE_STEPS := 4000

## The actor it makes ([member ShowProducer.made], typed). [member ShowProducer.only] holds the steps a run was asked for by
## name ([method _requested]): every video's and set's step of each.
var actor: ActorFolder
## The renderer the note plays them with: a run makes its steps and the shared ones ([method
## ActorSteps.serves]).
var renderer := "2d"
## What the run waits to be installed, "" when nothing.
var waiting: String:
	get:
		return "" if _waiting.is_empty() else String(_waiting.values()[0])
## Who labels: `{agent, model, effort}`, the card's [AgentPick].
var writer := {"agent": "claude", "model": "", "effort": ""}
## A test's seam: when set, a step is made by calling it - `(step, scope) -> String`, "" once its outputs are
## written - instead of running its program or agent, and stamped as made. Order, waiting and staleness stay real.
var make_with: Callable

## A command-line tool's seam ([method allow_for_tool]): outside the app no Provisioner runs, so an
## environment whose Python is there is taken as it is.
static var _tool := false

var _listings := {}     # source index -> {pid, out, err, t0}
var _looked := -1       # the folders' version when it last looked for what can start ([method _looks])
var _at_once := false   # a step was made at once in this look ([method _start_step])


func _init(a: ActorFolder) -> void:
	actor = a
	made = a


## For a tool booted with `--script`, where no Provisioner installs anything: take ghost's environments
## as they are, when their Python is there (as [method AgentJobs.allow_for_tool] lets it start agents).
static func allow_for_tool() -> void:
	_tool = true


# --- what is asked ---------------------------------------------------------------------------------

## Generate ([param steps] empty) or a step's ▶ ([param steps] by name, each video's and set's of each): make what is missing
## and stale, and try again what failed ([method ShowProducer.begin]).
func start(steps: Array = []) -> void:
	_errors.clear()
	_tries.clear()
	if not running and _hosts.is_empty():
		only = steps.duplicate()
	_looked = -1
	begin(steps)


## ⟳: [param step]'s outputs moved one back over every scope ([method ActorFolder.drop]; [method put_back] brings them
## back) and made again; what is made from it is stale once it is.
func redo(step: String) -> void:
	for sc: Variant in actor.scopes_of(step):
		if not _hosts.has(_key(step, String(sc))):
			actor.drop(step, String(sc))
	if step == "audit":
		Actors._remove_tree(actor.dir.path_join("audit.parts"))
	start([step])


## Puts back what [param step] made before its last ⟳ over every scope that kept one ([method ActorFolder.put_back]);
## what is made from it is stale where it was made from what stood. "" done, else why not.
func put_back(step: String) -> String:
	if not _hosts.is_empty():
		return "wait for what is being made to end"
	var any := false
	for sc: Variant in actor.scopes_of(step):
		if actor.kept_back(step, String(sc)):
			var err := actor.put_back(step, String(sc))
			if not err.is_empty():
				return err
			any = true
	changed.emit()
	return "" if any else "nothing %s made before is kept" % step


## Whether [param step] has what it made before its last ⟳ kept, in any scope.
func kept_back(step: String) -> bool:
	for sc: Variant in actor.scopes_of(step):
		if actor.kept_back(step, String(sc)):
			return true
	return false


## Stop: every run ends now ([method _end_host]); what each finished is kept.
func stop() -> void:
	for si: Variant in _listings.keys():
		Subprocess.stop(int((_listings[si] as Dictionary)["pid"]))
	_listings.clear()
	super.stop()


func busy() -> bool:
	return super.busy() or not _listings.is_empty()


## The step [param step] makes over [param scope], as the loop names it ([method ActorFolder.step_of]).
static func _key(step: String, scope: String) -> String:
	return ActorFolder.step_of(step, scope)


## The lane [param step] runs in ([constant LANES]).
static func _lane(step: String) -> String:
	return String(LANES.get(String(Registry.field(ActorSteps.REGISTRY, step, "runs", "local")), "quick"))


# --- what the card reads --------------------------------------------------------------------------

## "running", "failed", or the actor's own: "made", "stale", "missing".
func _scope_state(step: String, scope: String) -> String:
	var key := _key(step, scope)
	if _hosts.has(key):
		return "running"
	if _errors.has(key):
		return "failed"
	return actor.state_of(step, scope)


## Every step over its scopes as [param folder] holds it, read from its files alone - no run, no error: `{step:
## {scopes, states: {scope: state}, moot: {scope: true}, summary}}`, what [method row_of] is made of but the runs.
## Safe to work out on a worker with a folder of its own; [method row_of] lays the runs over it.
static func states_of(folder: ActorFolder) -> Dictionary:
	var out := {}
	for step: Variant in ActorSteps.ORDER:
		var scopes := folder.scopes_of(String(step))
		var states := {}
		var moot := {}
		for sc: Variant in scopes:
			if folder.moot(String(step), String(sc)):
				moot[String(sc)] = true
			states[String(sc)] = folder.state_of(String(step), String(sc))
		out[String(step)] = {"scopes": scopes, "states": states, "moot": moot,
			"summary": folder.summary_of(String(step), String(scopes[0])) if scopes.size() == 1 else ""}
	return out


## [param step] over all its scopes, for its row: `{state, made, total, progress, said, error}` - the
## row's state the worst of its scopes' (running first), `said` what the running one is doing; "moot"
## when it has nothing to do for any (a folder's videos are not fetched), and its moot scopes counted out.
## With [param held] ([method states_of], worked out elsewhere) the folder is not read: only the runs are laid
## over it.
func row_of(step: String, held := {}) -> Dictionary:
	var at: Dictionary = held.get(step, {})
	var scopes: Array = at.get("scopes", []) if not at.is_empty() else actor.scopes_of(step)
	var out := {"state": "missing", "made": 0, "total": scopes.size(), "progress": -1.0, "said": "", "error": ""}
	if scopes.is_empty():
		out["state"] = "waiting"
		return out
	if ActorSteps.trains(step) and not make_with.is_valid() and not cannot_train().is_empty():
		out["state"] = "unavailable"
		out["said"] = cannot_train()
		return out
	var states := {}
	var moot := 0
	for sc: Variant in scopes:
		var key := _key(step, String(sc))
		var is_moot: bool = (at["moot"] as Dictionary).has(String(sc)) if not at.is_empty() else actor.moot(step, String(sc))
		if is_moot and not _hosts.has(key):
			moot += 1
			continue
		var st := _scope_state(step, String(sc)) if at.is_empty() else _laid_over(step, String(sc), at)
		states[st] = true
		if st == "made" or st == "stale":
			out["made"] = int(out["made"]) + 1
		if st == "running":
			var run: Dictionary = _hosts[key]
			out["progress"] = _progress_of(run)
			out["said"] = String(run.get("said", ""))
		if st == "failed" and String(out["error"]).is_empty():
			out["error"] = error_of(key)
		# nothing to do for any of them: a folder's videos are not fetched, and need no captions link
	if moot == scopes.size():
		out["state"] = "moot"
		return out
	out["total"] = scopes.size() - moot
	for st: Variant in ["running", "failed", "missing", "stale", "made"]:
		if states.has(st):
			out["state"] = st
			break
	if out["state"] == "made" or out["state"] == "stale":
		var one := String(scopes[0])
		if not at.is_empty():
			out["said"] = String(at.get("summary", ""))
		else:
			out["said"] = actor.summary_of(step, one) if scopes.size() == 1 else ""
	return out


## A scope's state from [param at] (a step's [method states_of]), the runs laid over it.
func _laid_over(step: String, scope: String, at: Dictionary) -> String:
	var key := _key(step, scope)
	if _hosts.has(key):
		return "running"
	if _errors.has(key):
		return "failed"
	return String((at["states"] as Dictionary).get(scope, "missing"))


## How far [param run] is (0-1), -1 where it does not say: its program's progress file as last read ([method _run_file_changed]),
## or the share it keeps itself.
func _progress_of(run: Dictionary) -> float:
	return float(run.get("share", -1.0))


## A running step's file changed on the disk ([FileWatch]; [param key] the run's): its progress file read, once, into its `share`;
## its log grown, the moment kept (`log_at`, [method _stalled]).
func _run_file_changed(path: String, key: String) -> void:
	var run: Dictionary = _hosts.get(key, {})
	if run.is_empty():
		return
	if path == ProjectSettings.globalize_path(String(run.get("progress", ""))):
		var t := FileAccess.get_file_as_string(path).strip_edges()
		if t.is_valid_float():
			run["share"] = clampf(t.to_float(), 0.0, 1.0)
	elif path == ProjectSettings.globalize_path(String(run.get("log", ""))):
		run["log_at"] = Time.get_ticks_msec()


# --- the loop's answers ([ShowProducer]) -------------------------------------------------------------

## Land what ended; start what can start ([method ShowProducer.tick]). Idle, it does nothing; a link's listing that ended lands
## first. A look that made a step at once looks again before the run ends: what it made may be new steps (the sets made, the
## chosen set's steps).
func tick() -> void:
	if not running and _hosts.is_empty() and _listings.is_empty():
		return
	for si: Variant in _listings.keys():
		if _poll_listing(int(si)):
			actor.forget()
			changed.emit()
	for i in ActorSteps.ORDER.size():
		var asked := running
		_at_once = false
		super.tick()
		if not (asked and _at_once):
			break
		running = true
		_live[made.dir] = self
	# what it started is no change of the folder's: the next look waits for one
	_looked = ActorFolder.version()


## A look for what can start, when nothing landed: only once the folders changed ([method ActorFolder.version]) - a run landed,
## a setting saved, [method start] - or while something a step needs is being installed.
func _looks() -> bool:
	if _waiting.is_empty() and ActorFolder.version() == _looked:
		return false
	_waiting.clear()
	return true


## Every step is a run of its phases ([method _start_step]).
func _maker(step: String) -> Dictionary:
	return {"method": "_start_step", "args": [step], "finish": false}


## A step of a row the run was asked for, by name.
func _requested(step: String) -> bool:
	return only.is_empty() or only.has(step.get_slice(":", 0))


## Made again in this run where it is stale and asked for (an actor's step is never kept back).
func owed(step: String) -> bool:
	return again.has(step) or (_requested(step) and made.stale(step))


## What this run passes by: a step the note's renderer is not played from, one not of this kind of person (a voice alone's are
## its voice's chain), one trained where this machine cannot train, and one with nothing to do ([method ActorFolder.moot]).
func passes_by(step: String) -> bool:
	var at := ActorFolder.split(step)
	var row := String(at[0])
	if not ActorSteps.serves(row, renderer) or not ActorSteps.of_kind(row, actor.kind()):
		return true
	if actor.sound_only() and not ActorSteps.voice_chain().has(row):
		return true
	if ActorSteps.trains(row) and not make_with.is_valid() and not cannot_train().is_empty():
		return true
	return actor.moot(row, String(at[1]))


## What [param step] waits on: each step it reads that is being made, missing, or stale and about to be made again in this run -
## one step deep, as each step's stamp says what it read.
func waiting_on(step: String) -> Array:
	var out: Array = []
	for n: Variant in made.needs(step):
		var need := String(n)
		if _hosts.has(need):
			out.append(need)
			continue
		var at := ActorFolder.split(need)
		var row := String(at[0])
		var sc := String(at[1])
		# captions that could not be fetched are no captions, and a video whose moments could not be read is left out of their
		# head: the words and the other videos go on without them
		if (row == "captions" or row == "head_frames") and _errors.has(need):
			continue
		if actor.moot(row, sc):
			if row == "fetch" and actor.video_path(sc.substr(2)).is_empty():
				out.append(need)
			continue
		var st := actor.state_of(row, sc)
		if st == "missing" or (st == "stale" and _requested(need) and not _errors.has(need)):
			out.append(need)
	return out


## One step of a kind at a time: [param step]'s lane is free.
func _may_start(step: String) -> bool:
	var lane := _lane(step.get_slice(":", 0))
	for k: Variant in _hosts:
		if String((_hosts[k] as Dictionary).get("lane", "")) == lane:
			return false
	return true


## [param step]'s run ended - landed, or failed ([method _after]).
func _host_ended(_step: String, h: Dictionary) -> bool:
	return _poll(h)


func _land_host(step: String, _h: Dictionary) -> void:
	actor.forget()
	if not _errors.has(step):
		_landed(step)


func _end_host(_step: String, h: Dictionary) -> void:
	_end_run(h)


## [param step] landed: recorded as made where its landing stamped it. Whether it was.
func _landed(step: String) -> bool:
	var at := ActorFolder.split(step)
	if actor.state_of(String(at[0]), String(at[1])) != "made":
		return false
	_made(step, "code")
	return true


## What [param step] runs on that is not installed yet - asked to be installed, and named - or "".
func _lacks(step: String) -> String:
	var names := PackedStringArray()
	for k: Variant in Registry.field(ActorSteps.REGISTRY, step, "env", []) as Array:
		var row := Deps.entry(String(k))
		if _tool and row.has("path") and FileAccess.file_exists(Deps.venv_bin(String(row["path"]), "python")):
			continue
		if not Provision.ensure(String(k)):
			names.append(String(row.get("name", k)))
	if String(Registry.field(ActorSteps.REGISTRY, step, "runs", "")) == "agent":
		if not TextGen.has(String(writer["agent"])):
			names.append("a writer")
	return "" if names.is_empty() else "installing %s" % " and ".join(names)


# --- running a step --------------------------------------------------------------------------------

func _ffmpeg() -> String:
	return Provision.tool_path("ffmpeg", "ffmpeg")


func _logs() -> String:
	var d := actor.dir.path_join("logs")
	DirAccess.make_dir_recursive_absolute(d)
	return d


## Start [param step] (as the loop names it) as a run of its phases in its lane - or made by the test's [member make_with] and
## stamped - unless what it runs on is being installed: that is [member waiting].
func _start_step(step: String) -> void:
	var at := ActorFolder.split(step)
	var row := String(at[0])
	var scope := String(at[1])
	var err := ""
	if make_with.is_valid():
		err = String(make_with.call(row, scope))
		if err.is_empty():
			actor.put_stamp(row, scope, "made by a gate")
			_at_once = _landed(step) or _at_once
			return
	else:
		_waiting.erase(step)
		var lacks := _lacks(row)
		if not lacks.is_empty():
			_waiting[step] = lacks
			return
		var run := {"step": row, "scope": scope, "lane": _lane(row), "phase": 0, "pid": -1, "job": "",
			"t0": int(Time.get_unix_time_from_system()), "tries": 0, "said": "", "state": {}}
		err = _phase(run)
		if err.is_empty():
			_hosts[step] = run
			return
		if err == "done":
			_at_once = _landed(step) or _at_once
			return
	_errors[step] = err
	push_warning("ghost: actor %s %s - %s" % [row, scope, err])


## Start what [param run] does next: "" when it is under way, "done" when the step is made, else why
## it failed.
func _phase(run: Dictionary) -> String:
	var step := String(run["step"])
	var scope := String(run["scope"])
	var vid := scope.substr(2) if scope.begins_with("v:") else ""
	var sid := scope.substr(2) if scope.begins_with("s:") else ""
	var out := actor.scope_dir(scope)
	DirAccess.make_dir_recursive_absolute(out)
	var ff := _ffmpeg()
	match step:
		"fetch":
			return _fetch(run, vid, false)
		"captions":
			return _fetch(run, vid, true)
		"probe":
			var probe := Provision.tool_path("ffmpeg", "ffprobe")
			if probe.is_empty():
				return "FFmpeg's ffprobe is not installed"
			run["json"] = _logs().path_join("probe_%s.json" % vid)
			return _spawn_redirected(run, probe, PackedStringArray(["-v", "error", "-select_streams", "v:0",
				"-show_entries", "stream=width,height,avg_frame_rate,r_frame_rate:format=duration", "-of", "json",
				actor.video_path(vid)]), String(run["json"]))
		"survey":
			var s := actor.settings()
			return _spawn_py(run, ["survey", "--ffmpeg", ff, "--face-model", Provision.file_path("face_model"),
				"--pose-model", Provision.file_path("pose_model"), "--video", actor.video_path(vid),
				"--out", out.path_join("survey.bin"), "--interval", str(s["survey_interval"])], "surveying")
		"shots":
			return _spawn_py(run, ["shots", "--ffmpeg", ff, "--video", actor.video_path(vid), "--survey",
				out.path_join("survey.bin"), "--out", out.path_join("shots.json"), "--min-shot",
				str(actor.settings()["shortest_shot"])], "finding cuts")
		"transcribe":
			var spans: Array = []
			var heard := 0.0
			var most := float(actor.settings()["listen_minutes"]) * 60.0
			for sh: Variant in shots_of(actor):
				var d: Dictionary = sh
				if String(d["vid"]) != vid or heard >= most:
					continue
				var t1 := minf(float(d["end"]), float(d["start"]) + most - heard)
				spans.append([float(d["start"]), t1])
				heard += t1 - float(d["start"])
			if spans.is_empty():
				var e := ActorFolder.write_file(out.path_join("transcript.json"), JSON.stringify({"words": [], "seconds": 0}))
				if not e.is_empty():
					return e
				actor.put_stamp(step, scope, "nothing usable to hear")
				return "done"
			var spec := out.path_join("transcribe.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"video": actor.video_path(vid), "spans": spans,
				"out": out.path_join("transcript.json")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://speech_venv", "res://hosts/speech/transcribe.py", ["--ffmpeg", ff, "--model",
				Provision.file_path("whisper_model").get_base_dir(), "--spec", spec], "listening")
		"words":
			return _make_words(vid)
		"sets":
			var vids: Array = []
			for v: Variant in actor.ticked():
				var p := actor.video_path(String(v))
				if p.is_empty():
					continue
				vids.append({"vid": v, "path": p, "label": String(actor.video(String(v)).get("title", v)).substr(0, 40),
					"survey": actor.video_dir(String(v)).path_join("survey.bin"),
					"shots": actor.video_dir(String(v)).path_join("shots.json")})
			var spec := actor.dir.path_join("sets.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": vids}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["sets", "--ffmpeg", ff, "--spec", spec, "--out", actor.dir.path_join("sets.json"),
				"--sheets", actor.sheets_dir(), "--threshold", str(actor.settings()["set_threshold"])], "grouping shots")
		"audit":
			return _audit_next(run)
		"visemes":
			var shots := shots_of(actor)
			var spec := actor.dir.path_join("visemes.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": videos_spec(), "shots": shots,
				"phones": phones_of(actor, shots), "classes": Visemes.ranges(), "least": 30}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["visemes", "--spec", spec, "--out", out.path_join("visemes.json")], "learning their mouth")
		"learn":
			var shots := shots_of(actor)
			var spec := actor.dir.path_join("learn.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": videos_spec(), "shots": shots,
				"phones": phones_of(actor, shots), "classes": Visemes.REGISTRY.keys()}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["learn", "--spec", spec, "--out", out.path_join("mouth_model.json")], "learning their mouth")
		"motion":
			var spec := actor.dir.path_join("motion.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": videos_spec(), "shots": shots_of(actor),
				"rate": 1.0 / float(actor.settings()["survey_interval"]), "most_minutes": MOTION_MINUTES}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["motion", "--spec", spec, "--out", out.path_join("motion.json")], "learning their motion")
		"stills":
			var spec := out.path_join("stills.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": videos_spec(), "shots": shots_of(actor, sid),
				"count": STILLS, "out": out.path_join("stills"), "index": out.path_join("stills.json")}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["stills", "--ffmpeg", ff, "--face-model", Provision.file_path("face_model"),
				"--pose-model", Provision.file_path("pose_model"), "--spec", spec], "finding their stills")
		"rest":
			return _rest(run, sid, out)
		"hear":
			var spec := out.path_join("hear.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"video": actor.video_path(vid),
				"spans": [[0.0, float(actor.video(vid).get("duration", 0.0))]], "out": out.path_join("speech.json"),
				"prompt": HEAR_PROMPT, "step": "hear"}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://speech_venv", "res://hosts/speech/transcribe.py", ["--ffmpeg", ff, "--model",
				Provision.file_path("whisper_model").get_base_dir(), "--spec", spec], "listening for their voice")
		"utterances":
			var vids: Array = []
			for v: Variant in actor.ticked():
				var p := actor.video_path(String(v))
				if not p.is_empty():
					vids.append({"vid": v, "path": p, "words": actor.video_dir(String(v)).path_join("speech.json")})
			var spec := actor.dir.path_join("utterances.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": vids, "espeak": VOICE_ESPEAK,
				"config": Provision.file_path("voice_base_config"), "out": actor.dir.path_join("utterances"),
				"index": actor.dir.path_join("utterances.json")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_venv", "res://hosts/voice/utterances.py", ["--ffmpeg", ff, "--spec", spec],
				"cutting their sentences")
		"voice":
			var spec := actor.dir.path_join("voice.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"data": actor.dir.path_join("utterances"),
				"base": Provision.file_path("voice_base"), "work": actor.dir.path_join("voice").path_join("train"),
				"out": actor.dir.path_join("voice").path_join("voice.onnx"), "name": actor.name(),
				"espeak": VOICE_ESPEAK, "steps": int(actor.settings()["voice_steps"]), "batch": VOICE_BATCH}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_train_venv", "res://hosts/voice/train/train.py", ["--spec", spec],
				"teaching their voice")
		"kokoro_utterances":
			return _kokoro_utterances(run, ff)
		"kokoro_voice":
			var kdir := actor.dir.path_join("kokoro")
			var spec := kdir.path_join("voice.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"utterances": kdir.path_join("sentences"),
				"model": Provision.file_path("kokoro_model"), "config": Provision.file_path("kokoro_config"),
				"base": Provision.file_path("kokoro_base"),
				"graph": Deps.data_dir().path_join("voices").path_join("kokoro").path_join("model.onnx"),
				"graph_url": KOKORO_GRAPH, "work": kdir.path_join("work"), "out": kdir.path_join("voice"),
				"name": voice_name(actor), "british": false, "steps": int(actor.settings()["kokoro_steps"]),
				"batch": KOKORO_BATCH, "seconds": KOKORO_SECONDS}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_train_venv", "res://hosts/voice/train/kokoro_voice.py", ["--spec", spec],
				"teaching Kokoro their voice")
		"rig":
			return _spawn_py(run, ["rig", "--stills", out.path_join("stills.json"), "--out", out.path_join("rig.json")],
				"building the rig")
		"head_frames":
			var shots := actor.head_shots(vid)
			if shots.is_empty():
				return "no usable shot of theirs in this video"
			var spec := out.path_join("head.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"video": actor.video_path(vid),
				"survey": out.path_join("survey.bin"), "shots": shots, "count": HEAD_FRAMES,
				"face_model": Provision.file_path("face_model"), "pose_model": Provision.file_path("pose_model"),
				"out": out.path_join("head")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://face_venv", "res://hosts/avatar/head_frames.py", ["--ffmpeg", ff, "--spec", spec],
				"reading their moments")
		"head_rig":
			var vids := head_videos()
			if vids.is_empty():
				return "no video's moments of theirs are read yet"
			var args: Array = []
			for v: Variant in vids:
				args.append_array(["--frames", actor.video_dir(String(v)).path_join("head")])
			var dir := out.path_join("head")
			DirAccess.make_dir_recursive_absolute(dir)
				# the order the rig holds them in: a set finds its video's look by it (bake.py's `video`)
			var e := ActorFolder.write_file(dir.path_join("videos.json"), JSON.stringify(vids))
			if not e.is_empty():
				return e
			args.append_array(["--out", dir.path_join("rig.npz"), "--poses", dir.path_join("poses.json")])
			return _spawn(run, "user://face_venv", "res://hosts/avatar/rig.py", args, "learning their face from every video")
		"head":
			var dir := out.path_join("head")
			var spec := dir.path_join("head.spec.json")
				# the head's videos, each its Head steps (head.py); all of them when none is chosen (no audit)
			var vids := actor.head_videos(int(actor.settings()["head_videos"]))
			var many := vids.size() if not vids.is_empty() else actor.ticked().size()
			var e := ActorFolder.write_file(spec, JSON.stringify({"rig": dir.path_join("rig.npz"),
				"out": dir.path_join("head.npz"), "steps": int(actor.settings()["head_steps"]) * maxi(1, many),
				"videos": vids, "preview": dir.path_join("preview")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_train_venv", "res://hosts/avatar/head.py", ["--spec", spec],
				"learning their head from their videos")
		"frames":
			var main := set_video(actor, sid)
			if main.is_empty():
				return "the set has no shot to read"
			var stills: Array = []
			for k in actor.stills_of(sid).size():
				stills.append(out.path_join("stills").path_join("still_%d.jpg" % k))
			var spec := out.path_join("frames.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"video": actor.video_path(String(main["vid"])),
				"survey": actor.video_dir(String(main["vid"])).path_join("survey.bin"), "shots": main["shots"],
				"count": SET_FRAMES, "face_model": Provision.file_path("face_model"),
				"pose_model": Provision.file_path("pose_model"), "stills": stills, "out": out.path_join("avatar")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://face_venv", "res://hosts/avatar/head_frames.py", ["--ffmpeg", ff, "--spec", spec],
				"reading the set's moments")
		"face":
			var dir := out.path_join("avatar")
			return _spawn(run, "user://face_venv", "res://hosts/avatar/rig.py", ["--frames", dir, "--shared",
				actor.dir.path_join("head").path_join("rig.npz"), "--out", dir.path_join("rig.npz"), "--poses",
				dir.path_join("poses.json"), "--visemes", actor.dir.path_join("visemes.json")],
				"posing the set against their face")
		"avatar":
			var dir := out.path_join("avatar")
			var still := actor.still_of(sid)
			var spec := out.path_join("avatar.spec.json")
			var vids: Variant = ActorFolder.json_at(actor.dir.path_join("head").path_join("videos.json"))
			var main := set_video(actor, sid)
			var at := (vids as Array).find(String(main.get("vid", ""))) if vids is Array else -1
			var e := ActorFolder.write_file(spec, JSON.stringify({"frames": dir, "rig": dir.path_join("rig.npz"),
				"front": still_layers(actor, sid, still)["front"], "span": [0.0, 1e9],
				"head": actor.dir.path_join("head").path_join("head.npz"), "video": at,
				"out": dir.path_join("avatar.npz"), "steps": BAKE_STEPS, "preview": dir.path_join("preview")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_train_venv", "res://hosts/avatar/bake.py", ["--spec", spec],
				"making the set's avatar from their head")
		"fit":
				# the body fitted to the still they are played from: its picture, matte and what stands before them
				# (hosts/avatar/fit.py)
			var dir := out.path_join("avatar")
			var still := actor.still_of(sid)
			var st := out.path_join("stills")
			var layers := still_layers(actor, sid, still)
			var spec := out.path_join("fit.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"frames": dir, "rig": dir.path_join("rig.npz"),
				"front": layers["front"],
				"span": [0.0, 1e9], "poses": dir.path_join("poses.json"),
				"avatar": dir.path_join("avatar.npz"), "still": still, "picture": layers["picture"],
				"matte": st.path_join("matte_%d.png" % still), "out": dir.path_join("fit.npz"), "steps": FIT_STEPS}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_train_venv", "res://hosts/avatar/fit.py", ["--spec", spec],
				"fitting their body to the still")
		"library":
			var spec := out.path_join("library.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"rig": out.path_join("rig.json"),
				"stills": out.path_join("stills.json"), "visemes": actor.dir.path_join("visemes.json"),
				"videos": videos_spec(), "shots": shots_of(actor), "set": sid,
				"articulation": actor.settings()["articulation"], "variants": VARIANTS, "eye_variants": EYE_VARIANTS,
				"out": out.path_join("library"), "index": out.path_join("library.json")}))
			if not e.is_empty():
				return e
			return _spawn_py(run, ["library", "--ffmpeg", ff, "--face-model", Provision.file_path("face_model"),
				"--pose-model", Provision.file_path("pose_model"), "--spec", spec], "keeping their mouths and eyes")
	return "no such step"


## Start a program of the face environment: actor.py [param args].
func _spawn_py(run: Dictionary, args: Array, said: String) -> String:
	return _spawn(run, "user://face_venv", "res://hosts/face/actor.py", args, said)


## Start [param host] (a script of ghost's) on the Python of the environment at [param venv].
func _spawn(run: Dictionary, venv: String, host_path: String, args: Array, said: String) -> String:
	var py := Deps.venv_bin(venv, "python")
	var host := BundledHosts.path(host_path)
	if host.is_empty() or not FileAccess.file_exists(py):
		return "the %s environment is missing" % venv.get_file().trim_suffix("_venv")
	var tag := "%s_%s" % [run["step"], String(run["scope"]).replace(":", "_")]
	run["log"] = _logs().path_join(tag + ".log")
	run["progress"] = _logs().path_join(tag + ".progress")
	DirAccess.remove_absolute(String(run["progress"]))
	var argv := PackedStringArray(["-I", host])
	for a: Variant in args:
		argv.append(str(a))
	argv.append_array(PackedStringArray(["--progress", String(run["progress"])]))
	Provision.hold(venv.get_file(), "actor")
	run["held"] = venv.get_file()
	run["pid"] = Subprocess.start_logged(py, argv, String(run["log"]), "actor " + String(run["step"]))
	run["kind"] = "process"
	run["said"] = said
	run["log_at"] = Time.get_ticks_msec()
	run.erase("share")
	_watch_run(run)
	return "" if int(run["pid"]) > 0 else "actor.py could not start"


## [param run]'s log and progress file watched ([FileWatch], [method _run_file_changed]) until it is released ([method _release]):
## a method bound to its key, never a lambda, which would hold the builder.
func _watch_run(run: Dictionary) -> void:
	var on := _run_file_changed.bind(_key(String(run["step"]), String(run["scope"])))
	for k: Variant in ["log", "progress"]:
		var path := String(run.get(k, ""))
		if not path.is_empty():
			FileWatch.unwatch(path, self)
			FileWatch.watch(path, self, on)


func _spawn_redirected(run: Dictionary, prog: String, args: PackedStringArray, out: String) -> String:
	var err := out + ".err"
	DirAccess.remove_absolute(out)
	run["pid"] = Subprocess.start_redirected(prog, args, {"out": out, "err": err}, "actor " + String(run["step"]))
	run["kind"] = "process"
	return "" if int(run["pid"]) > 0 else "%s could not start" % prog.get_file()


## Has [param run] ended? Lands it when it has.
func _poll(run: Dictionary) -> bool:
	match String(run.get("kind", "")):
		"wait_env":
			if not Provision.ensure(String(run["env"])) and not _tool:
				run["said"] = "updating " + String(Deps.entry(String(run["env"])).get("name", run["env"]))
				return false
			return _after(run, "")
		"process":
			if Subprocess.alive(int(run["pid"])):
				if String(run["lane"]) == "net" and _stalled(run):
					Subprocess.stop(int(run["pid"]))
					return _after(run, _land_process(run))
				return false
			if Subprocess.closing():
				return true
			return _after(run, _land_process(run))
		"agent":
			var id := String(run["job"])
			var st := AgentJobs.state(id)
			if st != "done" and st != "failed":
				run["said"] = AgentJobs.activity(id)
				return false
			var res := AgentJobs.result(id)
			AgentJobs.forget(id)
			run["job"] = ""
			return _after(run, _land_agent(run, res))
	return true


## What landing [param run] said: "" moves it to its next phase, "done" makes it, else it failed.
## True when the run is over.
func _after(run: Dictionary, said: String) -> bool:
	_release(run)
	if said == "wait":
		return false
	if said.is_empty():
		var nxt := _phase(run)
		if nxt.is_empty():
			return false
		said = nxt
	if said == "done":
		return true
	_errors[_key(String(run["step"]), String(run["scope"]))] = said
	push_warning("ghost: actor %s %s - %s" % [run["step"], run["scope"], said])
	return true


func _release(run: Dictionary) -> void:
	for k: Variant in ["log", "progress"]:
		if not String(run.get(k, "")).is_empty():
			FileWatch.unwatch(String(run[k]), self)
	if run.has("held"):
		Provision.release(String(run["held"]), "actor")
		run.erase("held")


func _end_run(run: Dictionary) -> void:
	if String(run.get("kind", "")) == "process":
		Subprocess.stop(int(run["pid"]))
	elif String(run.get("kind", "")) == "agent" and not String(run.get("job", "")).is_empty():
		AgentJobs.cancel(String(run["job"]))
		AgentJobs.forget(String(run["job"]))
	_release(run)


## Has [param run]'s log stood still for [constant STALL_S]? (When it last grew is told by [FileWatch], [method
## _run_file_changed].)
func _stalled(run: Dictionary) -> bool:
	var now := Time.get_ticks_msec()
	return now - int(run.get("log_at", now)) > STALL_S * 1000


## Is [param path] newer than [param run]'s start: made by it?
static func _made_by(path: String, run: Dictionary) -> bool:
	return (FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)) \
		and FileAccess.get_modified_time(path) >= int(run["t0"])


## The last thing actor.py said of its step ("survey: 15201 samples ..."), for the row.
static func _said_by(log: String, step: String) -> String:
	var text := FileAccess.get_file_as_string(log)
	var said := ""
	var word := String(SAYS.get(step, step))
	for line in text.split("\n"):
		var at := line.find("actor: %s: " % word)
		if at >= 0:
			said = line.substr(at + 9 + word.length()).strip_edges()
	return said


static func _tail(log: String) -> String:
	var lines := FileAccess.get_file_as_string(log).strip_edges().split("\n")
	for i in range(lines.size() - 1, -1, -1):
		var l := String(lines[i]).strip_edges()
		if not l.is_empty() and not l.begins_with("W0000") and not l.begins_with("I0000"):
			return l.substr(0, 200)
	return "it ended without a word (see %s)" % log.get_file()


# --- the stills at rest ------------------------------------------------------------------------------

## Which of set [param sid]'s stills show them at rest: the writer shown their sheet, or, once its answer is kept, made.
func _rest(run: Dictionary, sid: String, out: String) -> String:
	var count := actor.stills_of(sid).size()
	if bool((run["state"] as Dictionary).get("landed", false)):
		var d: Variant = ActorFolder.json_at(out.path_join("rest.json"))
		var n := ((d as Dictionary).get("rest", []) as Array).size() if d is Dictionary else 0
		actor.put_stamp("rest", run["scope"], "%d of %d at rest" % [n, count] if n > 0 else "none of %d at rest" % count)
		return "done"
	var sheet := out.path_join("stills").path_join("sheet.jpg")
	if count == 0 or not FileAccess.file_exists(sheet):
		return "the stills have no sheet: Generate makes them again"
	# their hands, closer, numbered alike (the Stills step's `hands.jpg`)
	var hands := out.path_join("stills").path_join("hands.jpg")
	var has_hands := FileAccess.file_exists(hands)
	var p := ActorPrompts.rest(actor.name(), count, has_hands)
	p["images"] = [{"path": sheet, "label": "The stills, numbered:"}]
	if has_hands:
		(p["images"] as Array).append({"path": hands, "label": "Their hands in each, numbered alike:"})
	run["said"] = "looking for them at rest"
	return _submit(run, p, "at rest " + sid)


## The writer's answer, kept as `rest.json`: `{rest: [still index, ...]}`, most at ease first.
func _land_rest(run: Dictionary, text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the answer was not JSON"
	var sid := String(run["scope"]).substr(2)
	var got := ActorPrompts.land_rest(d as Dictionary, actor.stills_of(sid).size())
	if got.has("error"):
		return String(got["error"])
	var e := ActorFolder.write_file(actor.set_dir(sid).path_join("rest.json"), JSON.stringify(got))
	if not e.is_empty():
		return e
	run["state"]["landed"] = true
	return ""


## Kokoro's utterances, in three phases: their sentences cut as an actor's are (utterances.py, in Kokoro's rate and ids);
## each heard again alone by Whisper medium.en (hosts/speech/agree.py) and cut to the words its sound says; the agreed
## cuts written as the sentences it is taught on (utterances.py's `agreed`), their ids made again.
func _kokoro_utterances(run: Dictionary, ff: String) -> String:
	var kdir := actor.dir.path_join("kokoro")
	DirAccess.make_dir_recursive_absolute(kdir)
	match int(run["phase"]):
		0:
			var vids: Array = []
			for v: Variant in actor.ticked():
				var p := actor.video_path(String(v))
				if not p.is_empty():
					vids.append({"vid": v, "path": p, "words": actor.video_dir(String(v)).path_join("speech.json")})
			var spec := kdir.path_join("utterances.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"videos": vids, "espeak": VOICE_ESPEAK, "engine": "kokoro",
				"family": "kokoro", "british": false, "out": kdir.path_join("utterances"),
					"index": kdir.path_join("utterances.json")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://voice_venv", "res://hosts/voice/utterances.py", ["--ffmpeg", ff, "--spec", spec],
				"cutting their sentences")
		1:
			var spec := kdir.path_join("agree.spec.json")
			var e := ActorFolder.write_file(spec, JSON.stringify({"utterances": kdir.path_join("utterances"),
				"model": Provision.file_path("whisper_medium").get_base_dir(), "out": kdir.path_join("agreed.json")}))
			if not e.is_empty():
				return e
			return _spawn(run, "user://speech_venv", "res://hosts/speech/agree.py", ["--spec", spec],
				"hearing each sentence again")
	var spec := kdir.path_join("sentences.spec.json")
	var e := ActorFolder.write_file(spec,
		JSON.stringify({"from": kdir.path_join("utterances"), "agreed": kdir.path_join("agreed.json"),
		"out": kdir.path_join("sentences"), "index": kdir.path_join("sentences.json"), "engine": "kokoro", "family": "kokoro",
		"british": false}))
	if not e.is_empty():
		return e
	return _spawn(run, "user://voice_venv", "res://hosts/voice/utterances.py", ["--ffmpeg", ff, "--spec", spec],
		"keeping the words they say")


# --- landing a program's step ----------------------------------------------------------------------

func _land_process(run: Dictionary) -> String:
	var step := String(run["step"])
	var scope := String(run["scope"])
	var vid := scope.substr(2) if scope.begins_with("v:") else ""
	var out := actor.scope_dir(scope)
	match step:
		"fetch", "captions":
			return _land_fetch(run, vid, step == "captions")
		"probe":
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(run["json"])))
			if not (d is Dictionary):
				return "ffprobe could not read the video"
			var info := probe_of(d as Dictionary)
			if float(info["duration"]) <= 0.0:
				return "ffprobe found no video in it"
			# captions beside a folder video (`<name>.en*.json3`) are its own
			var path := actor.video_path(vid)
			var v := actor.video(vid)
			if String(v.get("captions", "")).is_empty():
				var beside := _captions_beside(path)
				if not beside.is_empty():
					v["captions"] = beside
					actor.save()
			info["captions"] = FileAccess.file_exists(String(v.get("captions", "")))
			var e := ActorFolder.write_file(out.path_join("probe.json"), JSON.stringify(info))
			if not e.is_empty():
				return e
			v["duration"] = info["duration"]
			actor.save()
			# a recording with no picture (a voice alone's sound file) has no frame rate to name
			actor.put_stamp(step, scope, ("%s, %d fps" % [Clock.text(float(info["duration"])), roundi(float(info["fps"]))])
				if int(info["width"]) > 0 else "%s, sound" % Clock.text(float(info["duration"])))
			return "done"
		"kokoro_utterances":
			# the first two phases' files, each judged as a step's main file is, then the next phase
			var wrote: String = ["utterances.json", "agreed.json", "sentences.json"][int(run["phase"])]
			if not _made_by(actor.dir.path_join("kokoro").path_join(wrote), run):
				return _tail(String(run["log"]))
			if int(run["phase"]) < 2:
				run["phase"] = int(run["phase"]) + 1
				return ""
			actor.put_stamp(step, scope, _said_by(String(run["log"]), step))
			return "done"
		_:
			# every step a program makes is judged by its main file and stamped
			if not MAIN.has(step):
				return "done"
			if not _made_by(out.path_join(String(MAIN[step])), run):
				return _tail(String(run["log"]))
			var said := _said_by(String(run["log"]), step)
			if step == "voice" or step == "kokoro_voice":
				var e := publish_voice(actor) if step == "voice" else publish_kokoro(actor)
				if not e.is_empty():
					return e
				said = "%s; on the Voice card as \"%s\"" % [said, voice_name(actor)]
			actor.put_stamp(step, scope, said)
			if step == "voice" or step == "kokoro_voice":
				voice_published.emit(voice_id(actor))
			return "done"
	return "done"


## ffprobe's JSON as `{duration, fps, width, height}`.
static func probe_of(d: Dictionary) -> Dictionary:
	var st: Dictionary = (d.get("streams", [{}]) as Array)[0] if not (d.get("streams", []) as Array).is_empty() else {}
	var fps := _rate(String(st.get("avg_frame_rate", "")))
	if fps <= 0.0:
		fps = _rate(String(st.get("r_frame_rate", "")))
	return {"duration": float((d.get("format", {}) as Dictionary).get("duration", 0.0)), "fps": fps if fps > 0.0 else 30.0,
		"width": int(st.get("width", 0)), "height": int(st.get("height", 0))}


static func _rate(s: String) -> float:
	var p := s.split("/")
	if p.size() == 2 and float(p[1]) != 0.0:
		return float(p[0]) / float(p[1])
	return float(s) if s.is_valid_float() else 0.0


static func _captions_beside(path: String) -> String:
	if path.is_empty():
		return ""
	var stem := path.get_basename().get_file()
	var d := DirAccess.open(path.get_base_dir())
	if d == null:
		return ""
	for f in d.get_files():
		if f.begins_with(stem + ".en") and f.ends_with(".json3"):
			return path.get_base_dir().path_join(f)
	return ""


# --- fetching ---------------------------------------------------------------------------------------

func _yt_python() -> String:
	return Deps.venv_bin("user://ytdlp_venv", "python")


func _deno() -> String:
	return Deps.venv_bin("user://ytdlp_venv", "deno")


## A linked video fetched (or a folder video's captions): yt-dlp, its output in the log.
func _fetch(run: Dictionary, vid: String, captions_only: bool) -> String:
	var v := actor.video(vid)
	var url := String(v.get("captions_url" if captions_only else "url", ""))
	if url.is_empty():
		return "done"
	DirAccess.make_dir_recursive_absolute(actor.footage_dir())
	run["log"] = _logs().path_join("%s_%s.log" % [run["step"], vid])
	run["kind"] = "process"
	Provision.hold("ytdlp_venv", "actor")
	run["held"] = "ytdlp_venv"
	run["pid"] = Subprocess.start_logged(_yt_python(), ActorSources.fetch_args(url, actor.footage_dir(), captions_only, _deno(),
		actor.sound_only()), String(run["log"]), "actor fetch")
	run["said"] = "fetching captions" if captions_only else "downloading its sound" if actor.sound_only() else "downloading"
	return "" if int(run["pid"]) > 0 else "yt-dlp could not start"


func _land_fetch(run: Dictionary, vid: String, captions_only: bool) -> String:
	var v := actor.video(vid)
	var entry := String(v.get("captions_id" if captions_only else "entry", ""))
	var got := ActorSources.fetched(actor.footage_dir(), entry)
	# a video with no captions on the site is not a failed fetch: its details came, and its words are none
	var ok := not String(got["info"]).is_empty() if captions_only else not String(got["video"]).is_empty()
	if not ok:
		# an old yt-dlp broken by YouTube is the usual failure: update it once, and go again
		if int(run["tries"]) == 0:
			run["tries"] = 1
			Provision.update("ytdlp_venv")
			run["kind"] = "wait_env"
			run["env"] = "ytdlp_venv"
			return "wait"
		return "the download failed: %s" % _tail(String(run["log"]))
	if not captions_only:
		v["path"] = String(got["video"])
	if not String(got["captions"]).is_empty():
		v["captions"] = String(got["captions"])
	var info: Variant = ActorFolder.json_at(String(got["info"]))
	if info is Dictionary and not captions_only:
		v["title"] = String((info as Dictionary).get("title", v.get("title", "")))
	actor.save()
	actor.put_stamp(String(run["step"]), String(run["scope"]), "its sound" if actor.sound_only()
		else "with captions" if not String(got["captions"]).is_empty() else "no captions on the site")
	return "done"


## List a link: its entries come back as JSON (a video, a playlist, a channel), and land as rows.
func list_link(source: int) -> String:
	if _listings.has(source):
		return ""
	if not Provision.ensure("ytdlp_venv") and not (_tool and FileAccess.file_exists(_yt_python())):
		return "waiting for the download environment to install"
	var s: Dictionary = actor.data["sources"][source]
	var out := _logs().path_join("list_%d.json" % source)
	var err := out + ".err"
	DirAccess.remove_absolute(out)
	var pid := Subprocess.start_redirected(_yt_python(), ActorSources.list_args(String(s["url"]), _deno()),
		{"out": out, "err": err}, "actor list")
	if pid <= 0:
		return "yt-dlp could not start"
	_listings[source] = {"pid": pid, "out": out, "err": err}
	changed.emit()
	return ""


## Is a listing under way for [param source]?
func listing(source: int) -> bool:
	return _listings.has(source)


func _poll_listing(source: int) -> bool:
	var l: Dictionary = _listings[source]
	if Subprocess.alive(int(l["pid"])):
		return false
	_listings.erase(source)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(l["out"])))
	var s: Dictionary = actor.data["sources"][source]
	if not (d is Dictionary):
		s["error"] = _tail(String(l["err"]))
		actor.save()
		return true
	var got := ActorSources.land_listing(actor, source, ActorSources.entries_of(d))
	s.erase("error")
	s["title"] = String((d as Dictionary).get("title", ""))
	s["landed"] = got
	actor.save()
	return true


# --- words, from captions ----------------------------------------------------------------------------

## A video's words: its captions', or, where it has none, what Transcribe heard.
func _make_words(vid: String) -> String:
	var cap := String(actor.video(vid).get("captions", ""))
	var words: Array = []
	var from := "captions"
	if FileAccess.file_exists(cap):
		words = ActorSources.words_of_json3(FileAccess.get_file_as_string(cap))
	else:
		from = "heard"
		var t: Variant = ActorFolder.json_at(actor.video_dir(vid).path_join("transcript.json"))
		for w: Variant in ((t as Dictionary).get("words", []) if t is Dictionary else []):
			words.append({"text": String(w["text"]), "t0": float(w["t0"]), "t1": float(w["t1"])})
	var e := ActorFolder.write_file(actor.video_dir(vid).path_join("words.json"), JSON.stringify({"vid": vid, "words": words}))
	if not e.is_empty():
		return e
	actor.put_stamp("words", "v:" + vid, ("%d words, %s" % [words.size(), from]) if not words.is_empty() else "no words")
	return "done"


# --- the audit ---------------------------------------------------------------------------------------

func _audit_parts() -> String:
	return actor.dir.path_join("audit.parts")


## The next set to audit, or the audit made from every set's answer.
func _audit_next(run: Dictionary) -> String:
	var st: Variant = ActorFolder.json_at(actor.dir.path_join("sets.json"))
	var all: Array = (st as Dictionary).get("sets", []) if st is Dictionary else []
	DirAccess.make_dir_recursive_absolute(_audit_parts())
	var todo: Array = []
	for s: Variant in all:
		var d: Dictionary = s
		if float(d.get("usable", 0.0)) >= AUDIT_LEAST \
			and not FileAccess.file_exists(_audit_parts().path_join(String(d["id"]) + ".json")):
			todo.append(d)
	var count := 0
	for s: Variant in all:
		if float((s as Dictionary).get("usable", 0.0)) >= AUDIT_LEAST:
			count += 1
	if todo.is_empty():
		return _land_audit(all)
	var set_d: Dictionary = todo[0]
	run["state"]["set"] = set_d
	run["share"] = float(count - todo.size()) / float(maxi(1, count))
	var images: Array = [{"path": String(set_d.get("sheet", "")), "label": "THE SET - 16 frames across all of it:"}]
	for p: Variant in (set_d.get("shot_sheets", []) as Array).slice(0, AUDIT_SHEETS - 1):
		images.append({"path": String(p), "label": "Its shots, one frame from the middle of each, numbered:"})
	var p := ActorPrompts.audit(actor.name(), set_d, (set_d.get("shot_sheets", []) as Array).size() > AUDIT_SHEETS - 1)
	p["images"] = images
	run["said"] = "auditing set %d of %d" % [count - todo.size() + 1, count]
	return _submit(run, p, "audit " + String(set_d["id"]))


func _submit(run: Dictionary, p: Dictionary, label: String) -> String:
	var dir := actor.dir.path_join("jobs").path_join(String(run["step"])).path_join(
		str(Time.get_unix_time_from_system()).replace(".", "_"))
	var id := AgentJobs.submit({"kind": "text", "backend": String(writer["agent"]), "tier": "best", "dir": dir,
		"system": String(p.get("system", "")), "prompt": String(p.get("prompt", "")), "images": p.get("images", []),
		"label": "likeness " + label, "model": String(writer["model"]), "effort": String(writer["effort"])})
	if id.is_empty():
		return "this session cannot start agents (read-only)"
	run["job"] = id
	run["kind"] = "agent"
	return ""


func _land_agent(run: Dictionary, res: Dictionary) -> String:
	var step := String(run["step"])
	if not bool(res.get("ok", false)):
		return "the writer stopped: %s" % String(res.get("error", "its run failed"))
	var text := String(res.get("text", ""))
	var err := ""
	match step:
		"audit":
			err = _land_audit_part(run["state"]["set"], text)
		"rest":
			err = _land_rest(run, text)
	if err.is_empty():
		run["tries"] = 0
		return ""
	if int(run["tries"]) < RETRIES:
		run["tries"] = int(run["tries"]) + 1
		push_warning("ghost: actor %s - %s; asking again" % [step, err])
		return ""
	return err


## One set's answer, kept: `{look, unusable: [{shot, why}], other: {shots, look}}`.
func _land_audit_part(set_d: Dictionary, text: String) -> String:
	var d: Variant = TextGen.extract_json(text)
	if not (d is Dictionary):
		return "the audit's answer was not JSON"
	var got := ActorPrompts.land_audit(d as Dictionary, (set_d.get("shots", []) as Array).size())
	if got.has("error"):
		return String(got["error"])
	return ActorFolder.write_file(_audit_parts().path_join(String(set_d["id"]) + ".json"), JSON.stringify(got))


## The audit, whole: every set with its look, a set split where shots of another look were found,
## the unusable shots out of its usable minutes.
func _land_audit(all: Array) -> String:
	var sets: Array = []
	for s: Variant in all:
		var d: Dictionary = (s as Dictionary).duplicate(true)
		var part: Variant = ActorFolder.json_at(_audit_parts().path_join(String(d["id"]) + ".json"))
		if not (part is Dictionary):
			d["look"] = ""
			d["audited"] = false
			sets.append(d)
			continue
		sets.append_array(ActorPrompts.apply_audit(d, part as Dictionary))
	sets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["usable"]) > float(b["usable"]))
	var e := ActorFolder.write_file(actor.dir.path_join("audit.json"), JSON.stringify({"sets": sets}, "\t"))
	if not e.is_empty():
		return e
	var looked := sets.filter(func(x: Dictionary) -> bool: return bool(x.get("audited", false))).size()
	actor.put_stamp("audit", "", "%d set%s, %d looked at" % [sets.size(), "" if sets.size() == 1 else "s", looked])
	return "done"


# --- their own voice ---------------------------------------------------------------------------------

## Why this machine cannot train their voice or a head of splats, "" when it can: the training environment
## has no build here, or there is no NVIDIA graphics card.
static func cannot_train() -> String:
	var why := Provision.unsupported("voice_train_venv")
	if not why.is_empty():
		return "not on this computer: " + why
	var vendor := RenderingServer.get_video_adapter_vendor()
	if not FileAccess.file_exists("/proc/driver/nvidia/version") and not vendor.to_lower().contains("nvidia"):
		return "not on this computer: it is trained on an NVIDIA graphics card, and it has none"
	return ""


## The voice host's id for [param a]'s voice: stable across trainings - a voice alone's Kokoro's, an actor's Piper's.
static func voice_id(a: ActorFolder) -> String:
	return ("kokoro-" if a.sound_only() else "actor-") + a.id


## Their voice's name on the Voice card.
static func voice_name(a: ActorFolder) -> String:
	return "%s (their own voice)" % a.name()


## Where the voice host finds the voices trained here (hosts/voice/backends/piper.py, `TRAINED`).
static func trained_voices_dir() -> String:
	return Deps.data_dir().path_join("voices").path_join("piper").path_join("trained")


## Publishes their voice: the Voice step's voice and config copied (each under another name, then renamed into place)
## to where the voice host lists trained voices, a description beside them, and `voice.json` in the actor's folder.
## A voice trained again replaces it, and the vowel probe the host kept of the old one goes with it.
static func publish_voice(a: ActorFolder) -> String:
	var src := a.dir.path_join("voice").path_join("voice.onnx")
	var dest := trained_voices_dir()
	DirAccess.make_dir_recursive_absolute(dest)
	var vid := voice_id(a)
	for pair: Variant in [[src, vid + ".onnx"], [src + ".json", vid + ".onnx.json"]]:
		var err := Files.copy(String(pair[0]), dest.path_join(String(pair[1])))
		if not err.is_empty():
			return "their voice could not be put where the voice host finds it (%s)" % err
	DirAccess.remove_absolute(dest.get_base_dir().path_join(vid + ".probe.json"))
	var meta := {"name": voice_name(a), "actor": a.id, "license": "Their own voice",
		"chain": "fine-tuned from John (LibriVox, public domain) on their own speech"}
	var e := ActorFolder.write_file(dest.path_join(vid + ".voice.json"), JSON.stringify(meta, "\t"))
	if not e.is_empty():
		return e
	return ActorFolder.write_file(a.dir.path_join("voice.json"), JSON.stringify({"voice": vid, "name": voice_name(a),
		"published": dest.path_join(vid + ".onnx"), "at": int(Time.get_unix_time_from_system())}, "\t"))


## Where the voice host finds the Kokoro voices taught here (hosts/voice/backends/kokoro.py, `TRAINED`).
static func trained_kokoro_dir() -> String:
	return Deps.data_dir().path_join("voices").path_join("kokoro").path_join("trained")


## Publishes a voice alone: the Voice step's voice folder (graph, tokenizer, pack, description) moved whole to where the
## voice host lists Kokoro voices, the old one removed first, and `kokoro/published.json` written in their folder.
## The graph is 325 MB: it is moved, never copied.
static func publish_kokoro(a: ActorFolder) -> String:
	var src := a.dir.path_join("kokoro").path_join("voice")
	if not FileAccess.file_exists(src.path_join("model.onnx")):
		return "their voice was not made"
	var dest := trained_kokoro_dir().path_join(voice_id(a))
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	if DirAccess.dir_exists_absolute(dest):
		Actors._remove_tree(dest)
	if DirAccess.rename_absolute(src, dest) != OK:
		return "their voice could not be put where the voice host finds it"
	return ActorFolder.write_file(a.dir.path_join("kokoro").path_join("published.json"), JSON.stringify({
		"voice": voice_id(a), "name": voice_name(a), "published": dest, "at": int(Time.get_unix_time_from_system())}, "\t"))


# --- what is made from what ------------------------------------------------------------------------

## Every ticked video's file, survey and size, as actor.py reads them: `{vid: {path, survey, size}}`.
func videos_spec() -> Dictionary:
	var out := {}
	for v: Variant in actor.ticked():
		var vid := String(v)
		var path := actor.video_path(vid)
		if path.is_empty():
			continue
		var pr: Variant = ActorFolder.json_at(actor.video_dir(vid).path_join("probe.json"))
		var w := int((pr as Dictionary).get("width", 1920)) if pr is Dictionary else 1920
		var h := int((pr as Dictionary).get("height", 1080)) if pr is Dictionary else 1080
		out[vid] = {"path": path, "survey": actor.video_dir(vid).path_join("survey.bin"), "size": [w, h]}
	return out


## The layers of set [param sid]'s still [param k] the trainers read, as `stills.json` names them: what stands before them
## (`front`, "" when nothing does) and their picture under it (`picture`: filled from round the front, else the still itself).
static func still_layers(a: ActorFolder, sid: String, k: int) -> Dictionary:
	var st := a.set_dir(sid).path_join("stills")
	var all := a.stills_of(sid)
	var row: Dictionary = all[k] if k >= 0 and k < all.size() and all[k] is Dictionary else {}
	return {"front": st.path_join(String(row["front"])) if row.has("front") else "",
		"picture": st.path_join(String(row.get("body", row.get("file", "still_%d.jpg" % k))))}


## The video set [param sid] is read from, as their splats: the ticked video it holds most of, and its usable shots
## there (one camera placement, the set's room learned whole). `{vid, shots: [[start, end], ...]}`, {} for none.
static func set_video(a: ActorFolder, sid: String) -> Dictionary:
	var by := {}
	for s: Variant in a.sets():
		var d: Dictionary = s
		if String(d.get("id", "")) != sid:
			continue
		for sh: Variant in d.get("shots", []):
			var x: Dictionary = sh
			var vid := String(x.get("vid", ""))
			if bool(x.get("unusable", false)) or not a.ticked().has(vid):
				continue
			if not by.has(vid):
				by[vid] = {"vid": vid, "shots": [], "usable": 0.0}
			(by[vid]["shots"] as Array).append([float(x.get("start", 0.0)), float(x.get("end", 0.0))])
			by[vid]["usable"] = float(by[vid]["usable"]) + float(x.get("usable", 0.0))
	var best := {}
	for vid: Variant in by:
		if best.is_empty() or float(by[vid]["usable"]) > float(best["usable"]):
			best = by[vid]
	return {} if best.is_empty() else {"vid": best["vid"], "shots": best["shots"]}


## The videos their head is learned from: every ticked one whose moments are read (its Head frames made, not moot),
## in the order the actor holds them.
func head_videos() -> Array:
	var out: Array = []
	for v: Variant in actor.ticked():
		var scope := "v:" + String(v)
		if not actor.moot("head_frames", scope) and actor.state_of("head_frames", scope) != "missing":
			out.append(String(v))
	return out


## The usable shots of set [param sid], or with none of every steady set (a handheld one moves with the camera, not
## with them): `[{vid, start, end, set}]`, of ticked videos only.
static func shots_of(a: ActorFolder, sid := "") -> Array:
	var ticked := a.ticked()
	var out: Array = []
	for s: Variant in a.sets():
		var d: Dictionary = s
		if (not sid.is_empty() and String(d.get("id", "")) != sid) or (sid.is_empty() and bool(d.get("handheld", false))):
			continue
		for sh: Variant in d.get("shots", []):
			var x: Dictionary = sh
			if bool(x.get("unusable", false)) or not ticked.has(String(x.get("vid", ""))):
				continue
			out.append({"vid": String(x["vid"]), "start": float(x["start"]), "end": float(x["end"]), "set": String(d["id"])})
	return out


## The phones they said in [param shots], from their videos' caption words: each word's sounds ([Phonemes]), its time
## shared among them by how long each kind of sound usually lasts. `[{vid, p, t0, t1, class}]`.
static func phones_of(a: ActorFolder, shots: Array) -> Array:
	var spans := {}
	for s: Variant in shots:
		var d: Dictionary = s
		(spans.get_or_add(String(d["vid"]), []) as Array).append([float(d["start"]), float(d["end"])])
	var out: Array = []
	for vid: Variant in spans:
		var w: Variant = ActorFolder.json_at(a.video_dir(String(vid)).path_join("words.json"))
		if not (w is Dictionary):
			continue
		for word: Variant in (w as Dictionary).get("words", []):
			var t0 := float(word["t0"])
			var t1 := float(word["t1"])
			var inside := false
			for sp: Variant in spans[vid]:
				if t0 >= float(sp[0]) and t1 <= float(sp[1]):
					inside = true
					break
			if not inside:
				continue
			var bare := String(word["text"]).to_lower().strip_edges().lstrip("\"'([").rstrip(".,!?;:\"')]")
			if bare.is_empty():
				continue
			var ph := Phonemes.word_to_phones(bare)
			if ph.is_empty():
				continue
			var weights := PackedFloat32Array()
			var sum := 0.0
			for p: Variant in ph:
				var c := Visemes.class_of(String(p))
				var wt := 1.5 if ["open", "mid", "spread", "round"].has(c) else (0.7 if ["tdnl", "kg", "pbm"].has(c) else 1.0)
				weights.append(wt)
				sum += wt
			var at := t0
			for i in ph.size():
				var dur := (t1 - t0) * weights[i] / maxf(sum, 1e-6)
				out.append({"vid": vid, "p": String(ph[i]), "t0": snappedf(at, 0.001), "t1": snappedf(at + dur, 0.001),
					"class": Visemes.class_of(String(ph[i]))})
				at += dur
	return out
