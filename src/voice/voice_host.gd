extends Node
class_name VoiceHost

## VoiceHost - Godot's end of the neural voice subprocess.
##
## Owns a Python process running `hosts/voice/host.py` and talks to it in newline-delimited JSON over
## stdio. Adding a model is a file in `hosts/voice/backends/` and a registry entry; nothing here changes
## (a subprocess, not a GDExtension, so there are no per-platform binaries).
##
## The environment is ghost's own (`voice_venv`, see [Provision]): built by uv the first time the voice is
## wanted. This waits for it, saying what the install is doing, then starts the host with that
## environment's Python and keeps it warm for the session. While the machine's `voice` / `gpu` setting is on
## ([method set_gpu]) it is `voice_gpu_venv`, onnxruntime's CUDA build, and the host runs with `--gpu`; where
## that environment cannot be had the voice runs from `voice_venv`, said on `progress`. Where the models run
## is the `device` of the capabilities reply ("gpu" or "cpu", with `device_why` when the card was asked for
## and not used).
##
## Nothing here blocks the frame. The wait is polled; synthesis is a request whose reply arrives on a
## later frame. The caller gets signals, not return values.
##
## Ghost Notes' own voice ([FormantVoice]) is made here rather than in the host: a request for it - said, or sung
## ([FormantSinging]) - runs on a worker, one at a time as the host makes them, and is answered on `synthesized` as the
## host's are; every listing of the voices carries its row. Morse ([MorseVoice]) is too, said only.
##
## A request whose params say `as` (an actor, [method VoiceConvert.asked_as]) is said by its voice as any is, then converted to
## that actor's ([VoiceConvert]) before it is answered; one that could not be is answered as it was said, with `unconverted`.

signal host_ready(backends: PackedStringArray)  # not `ready`: Node already has one
signal failed(stage: String, message: String)
signal progress(stage: String, message: String)
signal synthesized(request_id: int, result: Dictionary)
## A request the host could not make, said after `failed` with its id: what waits on that one take lets it go.
signal refused(request_id: int, message: String)

const ENV := "voice_venv"
const VENV_DIR := "user://voice_venv"
const GPU_ENV := "voice_gpu_venv"           # onnxruntime's CUDA build, while the setting below is on
const GPU_VENV_DIR := "user://voice_gpu_venv"
const GPU_SECTION := "voice"                # the machine's setting that puts the voice on the graphics card
const GPU_KEY := "gpu"
const HOST_REL := "hosts/voice/host.py"
const POLL_SEC := 0.25

static var _hosts: Array = []               # every host in the tree, moved together ([method _move_hosts])
static var _awaiting := false               # the hosts move when the graphics card's environment is installed

var _state := "idle"                 # idle | provisioning | starting | up | dead
var _pid := -1
var _stdio: FileAccess               # the host's stdin/stdout pair
var _pending := {}                   # request id -> metadata
var _next_id := 1
var _poll := 0.0
var _said := ""                      # the last progress line, so each is emitted once
var _rx := ""                        # partial line buffer
var _stderr: FileAccess              # the host's diagnostics
var _erx := ""
# requests for a voice made here waiting their turn: [{id, voice, out, params}], a sung one with op, words, style
var _here: Array = []
var _making: Making = null          # the one being made, null for none
var _env := ENV                      # the environment the host runs from, picked at each start
var _convert: VoiceConvert = null    # what says a take again in an actor's voice, there once one is asked
var _as := {}                        # request id -> the actor its take is converted to


## A request being made here: its id, its worker, the box the worker answers in, and what it asks (`synthesize`, `sing`).
class Making:
	var id := 0
	var task := -1
	var box := {}
	var op := ""


func _ready() -> void:
	set_process(false)


func _enter_tree() -> void:
	if not _hosts.has(self):
		_hosts.append(self)


## Whether the voice is asked to run on the graphics card: the machine's `voice` / `gpu` setting, off by default.
static func gpu() -> bool:
	var st := Files.settings()
	return bool(st.call("read", GPU_SECTION, GPU_KEY, false)) if st != null else false


## Put the voice on the graphics card ([param on]) or back on the processor: the setting written, and the hosts
## moved ([method _move_hosts]). The graphics card's environment is installed the first time (about 1.5 GB), the
## hosts reading on the processor meanwhile and moving when it is ready.
static func set_gpu(on: bool) -> void:
	var st := Files.settings()
	if st != null:
		st.call("write", GPU_SECTION, GPU_KEY, on)
	_move_hosts()


## Every host running or on its way up from another environment than the setting now names, stopped (its process
## by its pid) and started again from that one, so its owner hears `host_ready` and asks for the capabilities and
## the voices again. What a moved host was still making is dropped, unanswered.
static func _move_hosts() -> void:
	for h: VoiceHost in _hosts.duplicate():
		if h._state in ["up", "starting", "provisioning"] and h._env != h._wanted_env(false):
			h.stop()
			h.start()


## The hosts moved once the graphics card's environment has installed (Provisioner's `finished`), connected once.
static func _await_gpu_env() -> void:
	var agent := Provision.agent()
	if _awaiting or agent == null or not agent.has_signal("finished"):
		return
	_awaiting = true
	agent.connect("finished", func(key: String, ok: bool, _message: String) -> void:
		if key == GPU_ENV and ok:
			_move_hosts())


## Bring the host up, waiting for its environment if this is the first use.
## Emits `host_ready` or `failed`; safe to call again after a failure.
func start() -> void:
	if _state in ["up", "starting", "provisioning"]:
		return
	_env = _wanted_env(true)
	var why := Provision.unsupported(ENV)
	if not why.is_empty():
		failed.emit("deps", "the neural voice is not available on this machine: " + why)
		return
	_state = "provisioning"
	_said = ""
	set_process(true)
	_wait_for_env()


func stop() -> void:
	_here.clear()
	_finish_here()
	# Only ask a host that is actually there: on the way out `Boot` has already reaped the registry
	# when this runs from `_exit_tree`, and the polite shutdown would write into a dead process.
	if _state == "up" and Subprocess.alive(_pid):
		_send({"op": "shutdown"})
	if _pid > 0:
		Subprocess.let_go(_pid)
		_pid = -1
	_pending.clear()                 # a stopped host answers nothing
	_as.clear()
	if _convert != null:
		_convert.stop()
	Provision.release(_env, "voice host")
	_state = "idle"
	set_process(false)


func _exit_tree() -> void:
	stop()
	_hosts.erase(self)


## Synthesize. Returns the request id immediately; the audio arrives later on
## `synthesized`. `out_path` is where the WAV lands - the host writes the file
## and returns its path rather than shipping megabytes back through the pipe.
func request(text: String, voice: String, out_path: String,
		params: Dictionary = {}, phonemes: Variant = null) -> int:
	var id := _next_id
	_next_id += 1
	if params.has("as"):
		_as[id] = params["as"]
		params = params.duplicate()
		params.erase("as")
	if MADE_HERE.has(voice) or params.has("still"):
		_here.append({"id": id, "voice": voice, "out": ProjectSettings.globalize_path(out_path),
			"params": params.duplicate(true)})
		_make_next_here()
		return id
	var req := {"id": id, "op": "synthesize", "text": text, "voice": voice,
		"out": ProjectSettings.globalize_path(out_path), "params": params}
	if phonemes != null:
		req["phonemes"] = phonemes
	_pending[id] = {"voice": voice}
	_send(req)
	return id


## A phrase sung on its notes (the host's `sing`): [param words] `[{text, notes: [{t,
## len, midi}]}]`, times in seconds from the phrase's start; [param params] the reader (`speaker`) or `blend`;
## [param style] how it is sung (`tune`, `vibrato`, ...). Returns the request id; the take arrives on `synthesized`
## with `start`, where its first sample falls in the phrase's seconds. A failure is `failed("sing", why)`. The formant voice
## sings here, on a worker ([FormantSinging]; [param params] its `formant` and the Tone's `semis`).
func sing(words: Array, voice: String, out_path: String, params := {}, style := {}) -> int:
	var id := _next_id
	_next_id += 1
	if voice == FormantVoice.ID:
		_here.append({"id": id, "op": "sing", "out": ProjectSettings.globalize_path(out_path), "params": params.duplicate(true),
			"words": words.duplicate(true), "style": style.duplicate(true)})
		_make_next_here()
		return id
	_pending[id] = {"op": "sing", "voice": voice}
	_send({"id": id, "op": "sing", "voice": voice, "out": ProjectSettings.globalize_path(out_path), "words": words,
		"params": params, "style": style})
	return id


## What the takes at [param wavs] sound like as numbers (the host's `measure`, hosts/voice/measure.py): the reply on `synthesized`
## carries `measured` - `{takes: [{seconds, voiced, pitch, pitch_low, pitch_high, spread, level, pitch_tenths, level_tenths}],
## all}`.
func measure(wavs: Array) -> int:
	var id := _next_id
	_next_id += 1
	_pending[id] = {"op": "measure"}
	_send({"id": id, "op": "measure", "wavs": wavs.map(func(p: Variant) -> String: return ProjectSettings.globalize_path(String(p)))})
	return id


func capabilities() -> int:
	var id := _next_id
	_next_id += 1
	_pending[id] = {"op": "capabilities"}
	_send({"id": id, "op": "capabilities"})
	return id


func list_voices() -> int:
	var id := _next_id
	_next_id += 1
	_pending[id] = {"op": "voices"}
	_send({"id": id, "op": "voices"})
	return id


## Prepare [param voice] without synthesizing (the host's `ensure`): fetched if it is missing, and a
## model the host keeps warm (kokoro's graph, 325 MB) opened - so the first Play of a reading does not
## wait seconds on it. The reply carries no audio and nothing reads it.
func ensure(voice: String) -> int:
	var id := _next_id
	_next_id += 1
	_pending[id] = {"op": "ensure"}
	_send({"id": id, "op": "ensure", "voice": voice})
	return id


## Take requests [param ids] out of the host's line: each one still waiting is answered `cancelled`
## and never made, and the one being made finishes. Neither answer is signaled.
func cancel(ids: Array) -> void:
	_here = _here.filter(func(r: Dictionary) -> bool: return not ids.has(int(r["id"])))
	for id: Variant in ids:
		_as.erase(int(id))
	if _convert != null:
		_convert.cancel(ids)
	if ids.is_empty() or _state != "up":
		return
	var id := _next_id
	_next_id += 1
	_pending[id] = {"op": "cancel"}
	_send({"id": id, "op": "cancel", "ids": ids})


## Take [param result] of request [param id] answered: at once, or once it is converted to the actor it was asked `as`.
func _answer(id: int, result: Dictionary) -> void:
	var who: Dictionary = _as.get(id, {})
	_as.erase(id)
	if who.is_empty() or String(result.get("wav", "")).is_empty():
		synthesized.emit(id, result)
		return
	if _convert == null:
		_convert = VoiceConvert.new()
		add_child(_convert)
		_convert.progress.connect(func(message: String) -> void: progress.emit("actor", message))
		_convert.made.connect(func(done: int, said: Dictionary) -> void:
			if said.has("unconverted"):
				progress.emit("actor", "Left in the reader's own voice: " + String(said["unconverted"]))
			synthesized.emit(done, said))
	_convert.take(id, result, who)


func is_up() -> bool:
	return _state == "up"


## Whether it is on its way up: its environment being fetched, or its models loading.
func is_starting() -> bool:
	return _state in ["starting", "provisioning"]


# --- the environment -----------------------------------------------------------


## The environment's OWN interpreter - `bin/python` on Unix, `Scripts\python.exe` on
## Windows, which is why this asks [Deps] rather than joining "bin" itself.
func _venv_python() -> String:
	var p := Deps.venv_bin(GPU_VENV_DIR if _env == GPU_ENV else VENV_DIR, "python")
	return p if FileAccess.file_exists(p) else ""


## The environment a start runs the host from: the graphics card's while [method gpu] asks for it and it is
## installed, else the processor's - its install started where it can be, and the reason said on `progress` when
## [param say].
func _wanted_env(say: bool) -> String:
	if not gpu():
		return ENV
	var why := Provision.unsupported(GPU_ENV)
	if why.is_empty():
		if Provision.ensure(GPU_ENV):
			return GPU_ENV
		_await_gpu_env()
		var s := Provision.state(GPU_ENV)
		why = "its environment could not be installed: %s" % s["error"] if s.has("error") \
			else "its environment is being installed" if bool(s.get("running", false)) else Provision.hint(GPU_ENV)
	if say:
		progress.emit("deps", "The voice runs on the processor - the graphics card is not used: " + why)
	return ENV


func _host_script() -> String:
	return BundledHosts.path("res://" + HOST_REL)


## Start the host once the environment is ready; until then, say what its install is
## doing (every change, once), and fail with the install's own reason if it stops.
func _wait_for_env() -> void:
	if Provision.ensure(_env):
		_spawn_host()
		return
	if not Provision.running(_env):
		var why := Provision.failed(_env)
		if not why.is_empty():
			_fail("deps", "the voice environment could not be installed: %s" % why)
			return
		if not Provision.can_install():
			_fail("deps", Provision.hint(ENV))
			return
	var line := "Preparing the voice - " + Provision.describe(_env)
	if line != _said:
		_said = line
		progress.emit("deps", line)


func _spawn_host() -> void:
	_state = "starting"
	Provision.hold(_env, "voice host")
	var py := _venv_python()
	var args := PackedStringArray(["-u", _host_script()])
	if _env == GPU_ENV:
		args.append("--gpu")
	# blocking=false gives a FileAccess over the child's stdio pair. Through [Subprocess] so the host
	# dies with ghost and does not outlive it holding the model.
	var piped := Subprocess.start_piped(py, args, "voice host")
	if piped == null:
		_fail("host", "could not start the voice host process")
		return
	_pid = piped.pid
	_stdio = piped.stdio
	# The child's stderr is a separate pipe: it is drained every frame and echoed with print(), so
	# diagnostics reach the app's log and console (`>_`) and the child never blocks on a full pipe.
	_stderr = piped.stderr
	_rx = ""
	_erx = ""


func _fail(stage: String, msg: String) -> void:
	print("ghost/voice: FAILED at %s - %s" % [stage, msg])
	Provision.release(_env, "voice host")
	_state = "dead"
	set_process(_making != null)    # a sentence made here still comes back
	failed.emit(stage, msg)


# --- pump --------------------------------------------------------------------


func _process(delta: float) -> void:
	_pump_here()
	_poll += delta
	if _poll < POLL_SEC and _state == "provisioning":
		return
	_poll = 0.0

	match _state:
		"provisioning":
			_wait_for_env()
		"starting", "up":
			_drain()
			_drain_stderr()
			# stopped by ghost closing is not a failure, and nobody is left to tell
			# ([method Subprocess.closing])
			if Subprocess.closing():
				set_process(false)
				return
			if _pid > 0 and not Subprocess.alive(_pid):
				_drain_stderr()          # whatever it managed to say on the way out
				_fail("host", "the voice host exited unexpectedly - see the "
					+ "ghost/voice lines above in the console")


# --- the voices made here ([constant MADE_HERE]) ---------------------------------------


## The next request for the voice made here onto a worker, when none is being made.
func _make_next_here() -> void:
	if _making != null or _here.is_empty():
		return
	var r: Dictionary = _here.pop_front()
	var params: Dictionary = r["params"]
	var out := String(r["out"])
	var box := {}
	var task := -1
	if params.has("still"):
		task = WorkerThreadPool.add_task(func() -> void:
			box["result"] = _stillness(float(params["still"]), out))
	elif String(r.get("op", "")) == "sing":
		var words: Array = r["words"]
		var style: Dictionary = r["style"]
		task = WorkerThreadPool.add_task(func() -> void:
			box["result"] = FormantSinging.sing(words, params, style, out))
	elif String(r.get("voice", "")) == MorseVoice.ID:
		task = WorkerThreadPool.add_task(func() -> void:
			box["result"] = MorseVoice.say(params.get("tokens", []) as Array, params, out))
	else:
		task = WorkerThreadPool.add_task(func() -> void:
			box["result"] = FormantVoice.say(params.get("tokens", []) as Array, params.get("formant", {}) as Dictionary,
				params, out))
	_making = Making.new()
	_making.id = int(r["id"])
	_making.task = task
	_making.box = box
	_making.op = String(r.get("op", "synthesize"))
	set_process(true)


## The voices made in the app, with no host: Ghost Notes' own, and Morse.
const MADE_HERE := [FormantVoice.ID, MorseVoice.ID]
## The rate a stretch nobody speaks in is written at: what the voices are handed on at (kokoro.py, OUT_RATE).
const STILL_RATE := 22050


## [param seconds] of nothing heard, written to [param out] and answered as a take is. A worker's.
static func _stillness(seconds: float, out: String) -> Dictionary:
	var frames := PackedVector2Array()
	frames.resize(maxi(1, int(seconds * STILL_RATE)))
	var wav := Splice.write_wav(out, frames, 1, STILL_RATE)
	if wav.is_empty():
		return {"ok": false, "error": "could not write " + out}
	return {"ok": true, "wav": wav, "sample_rate": STILL_RATE, "duration": seconds, "tokens": [], "phones": [], "aligned": false}


## A request made here that has finished, answered as the host answers one; then the next.
func _pump_here() -> void:
	if _making == null or not WorkerThreadPool.is_task_completed(_making.task):
		return
	var id := _making.id
	var op := _making.op
	var result: Dictionary = _finish_here()
	_make_next_here()
	if not bool(result.get("ok", false)):
		var err := String(result.get("error", "the voice made nothing"))
		print("ghost/voice: request %d failed: %s" % [id, err])
		_as.erase(id)
		failed.emit(op, err)
		refused.emit(id, err)
		return
	_answer(id, result)


## The worker of the request being made, waited for: its result, {} when none was being made.
func _finish_here() -> Dictionary:
	if _making == null:
		return {}
	WorkerThreadPool.wait_for_task_completion(_making.task)
	var result: Dictionary = _making.box.get("result", {})
	_making = null
	return result


## Read whatever the host has written and dispatch complete lines. Partial lines
## are held: a JSON object split across two reads is normal on a pipe.
func _drain() -> void:
	if _stdio == null:
		return
	# read whatever is buffered; get_as_text() has no skip-cr parameter in 4.x
	if _stdio.get_length() > _stdio.get_position():
		_rx += _stdio.get_as_text()
	while true:
		var nl := _rx.find("\n")
		if nl < 0:
			break
		var line := _rx.substr(0, nl).strip_edges()
		_rx = _rx.substr(nl + 1)
		if not line.is_empty():
			_handle(line)


## Echo the host's stderr to the terminal, line by line (print() goes to the launching shell's stdout).
func _drain_stderr() -> void:
	if _stderr == null:
		return
	if _stderr.get_length() > _stderr.get_position():
		_erx += _stderr.get_as_text()
	while true:
		var nl := _erx.find("\n")
		if nl < 0:
			break
		var line := _erx.substr(0, nl)
		_erx = _erx.substr(nl + 1)
		if not line.strip_edges().is_empty():
			print("ghost/voice: " + line)


func _handle(line: String) -> void:
	var parsed: Variant = JSON.parse_string(line)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("ghost/voice: unparseable host line: " + line.substr(0, 120))
		return
	var msg: Dictionary = parsed

	if msg.has("event"):
		match String(msg.event):
			"ready":
				_state = "up"
				host_ready.emit(PackedStringArray(msg.get("backends", [])))
			"backend_unavailable":
				# reportable, not fatal: the other backends still work
				progress.emit("backend", "%s unavailable: %s"
					% [msg.get("backend", "?"), msg.get("error", "")])
			"download":
				_on_download(msg)
		return

	var id := int(msg.get("id", -1))
	var meta: Dictionary = _pending.get(id, {})
	_pending.erase(id)
	if bool(msg.get("cancelled", false)) or String(meta.get("op", "")) == "cancel":
		return
	if msg.get("voices") is Array:
		msg["voices"] = (msg["voices"] as Array) + [FormantVoice.ROW.duplicate(), MorseVoice.ROW.duplicate()]
	if not bool(msg.get("ok", false)):
		var err := String(msg.get("error", "unknown error"))
		print("ghost/voice: request %d failed: %s" % [id, err])
		_as.erase(id)
		# a failed `ensure` or listing is not a chunk the reading is waiting on
		failed.emit(String(meta.get("op", "synthesize")), err)
		refused.emit(id, err)
		return
	_answer(id, msg)


## The host fetching something it needs (a voice model, the tagger's data), shown beside
## ghost's own installs so the wait on a first Play is never a blank one.
func _on_download(msg: Dictionary) -> void:
	var what := String(msg.get("name", "a voice"))
	if bool(msg.get("finished", false)):
		Provision.report_done("voices", bool(msg.get("ok", true)),
			String(msg.get("error", "downloaded " + what)))
		return
	var done := int(msg.get("done", 0))
	var total := int(msg.get("total", 0))
	Provision.report("voices", "downloading " + what,
		float(done) / float(total) if total > 0 else -1.0, done, total)


func _send(payload: Dictionary) -> void:
	if _stdio == null:
		push_warning("ghost/voice: host is not running")
		return
	_stdio.store_string(JSON.stringify(payload) + "\n")
	_stdio.flush()
