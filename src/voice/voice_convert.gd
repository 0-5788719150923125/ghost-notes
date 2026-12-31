class_name VoiceConvert
extends Node

## VoiceConvert - a reader's take said again in an actor's voice: Godot's end of `hosts/voice/convert.py` (Kanade, a voice
## conversion model), a part of [VoiceHost]. A request whose params carry [method asked_as]'s `as` is said by its reader as any
## is, then handed here ([method take]) and answered under the same id, its sound converted in the file it came in: the take's
## length and every word's time are the reader's own, so what is told of the take stands.
##
## The actor is heard from their bank ([SampleBank]): the host picks a few clean seconds of it once and keeps them beside the
## bank ([method reference_of]), under a digest of its lines, so a bank grown is heard again.
##
## The environment is its own (`voice_convert_venv`), installed the first time a take asks; the host starts with the first take
## and goes after [constant IDLE] seconds with none, as its model is large. It runs on the processor, and on the graphics card
## while [method VoiceHost.gpu] says the voices do. A take that cannot be converted is answered as its reader said it,
## `unconverted` saying why, and is never kept ([method TakeCache.put]).
##
## Test: tests/voice/voice_convert_unit.gd; heard by tests/reading/actor_voice_probe.gd.

## Take [param id] is done: [param result] is the reply it came with, converted, or with `unconverted`.
signal made(id: int, result: Dictionary)
signal progress(message: String)

const ENV := "voice_convert_venv"
const HOST := "res://hosts/voice/convert.py"
## How a take is converted, as a take's key counts it: a change to the model, the reference's picking or the host raises it.
const MADE := 2
## How long the host stands with nothing to convert before it is let go (seconds).
const IDLE := 240.0

## A take waiting to be converted: its reply, and who it is converted to.
class Waiting:
	var result := {}
	var who := {}

var _waiting := {}                   # id -> Waiting, in the order they came
var _sent := {}                      # id -> true, those the host has
var _pid := -1
var _up := false
var _stdio: FileAccess
var _stderr: FileAccess
var _rx := ""
var _erx := ""
var _on_card := false
var _idle := 0.0
var _said := ""


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	stop()


# --- what is asked ------------------------------------------------------------------------------


## What a request carries to be said as [param actor]: `{actor, bank, make}`, the bank as a digest ([method SampleBank.digest]);
## {} where the actor has no bank.
static func asked_as(actor: String) -> Dictionary:
	var bank := SampleBank.digest(actor)
	return {} if bank.is_empty() else {"actor": Manuscript.slug(actor), "bank": bank, "make": MADE}


## The file [param who] ([method asked_as]) is heard from, beside the banks; a process that may not write there keeps its own.
static func reference_of(who: Dictionary) -> String:
	var name := "voice-%s-%d.wav" % [String(who["bank"]), int(who["make"])]
	var kept := Library.shelf(SampleBank.SHELF).path_join(".heard").path_join(name)
	if FileAccess.file_exists(kept) or Library.writable() or Files.made_writable():
		return kept
	return OS.get_temp_dir().path_join("ghost-" + name)


## The lines of [param actor]'s bank whose recordings are kept here, as the host picks a reference from them: `[{wav, t0, t1}]`.
static func lines_for(actor: String) -> Array:
	var out: Array = []
	var kept := {}
	for l: Dictionary in SampleBank.lines_of(SampleBank.shelf.find(actor, false)):
		var from := String(l["source"])
		if not kept.has(from):
			kept[from] = MediaFeed.kept(from)
		if not String(kept[from]).is_empty():
			out.append({"wav": kept[from], "t0": l["t0"], "t1": l["t1"]})
	return out


## Reply [param result] (its `wav` a file of its own) converted to [param who], answered on [signal made] under [param id].
func take(id: int, result: Dictionary, who: Dictionary) -> void:
	var w := Waiting.new()
	w.result = result
	w.who = who
	_waiting[id] = w
	_idle = 0.0
	set_process(true)
	if _up:
		_ask(id)


## Takes [param ids] are not wanted: never answered, and those the host has not begun never made.
func cancel(ids: Array) -> void:
	var gone: Array = ids.filter(func(id: Variant) -> bool: return _sent.has(int(id)))
	for id: Variant in ids:
		_waiting.erase(int(id))
		_sent.erase(int(id))
	if not gone.is_empty() and _up:
		_send({"op": "cancel", "ids": gone})


func stop() -> void:
	_waiting = {}
	_let_host_go()
	set_process(false)


# --- the host -----------------------------------------------------------------------------------


func _process(delta: float) -> void:
	if Subprocess.closing():
		set_process(false)
		return
	if _pid <= 0:
		if _waiting.is_empty():
			set_process(false)
		else:
			_bring_up()
		return
	_drain()
	if _pid > 0 and not Subprocess.alive(_pid):
		_drain()
		_give_up("the voice conversion host stopped (see the ghost/convert lines in the log)")
		return
	_idle = _idle + delta if _waiting.is_empty() else 0.0
	if _idle > IDLE or (_waiting.is_empty() and _on_card != VoiceHost.gpu()):
		_let_host_go()


## The host started once its environment is there; until then what the install is doing is said, and one that fails gives up.
func _bring_up() -> void:
	var why := Provision.unsupported(ENV)
	if not why.is_empty():
		_give_up("voices are not converted on this machine: " + why)
		return
	if not Provision.ensure(ENV):
		if not Provision.running(ENV):
			why = Provision.failed(ENV)
			if not why.is_empty() or not Provision.can_install():
				_give_up("the voice conversion environment is not installed: "
					+ (why if not why.is_empty() else Provision.hint(ENV)))
				return
		_say("Preparing the actor's voice - " + Provision.describe(ENV))
		return
	_on_card = VoiceHost.gpu()
	var args := PackedStringArray(["-u", BundledHosts.path(HOST), "--models", Provision.models_dir()])
	if _on_card:
		args.append("--gpu")
	var piped := Subprocess.start_piped(Deps.venv_bin(String(Deps.entry(ENV)["path"]), "python"), args, "voice conversion host")
	if piped == null:
		_give_up("the voice conversion host could not be started")
		return
	Provision.hold(ENV, "voice conversion host")
	_pid = piped.pid
	_stdio = piped.stdio
	_stderr = piped.stderr
	_rx = ""
	_erx = ""
	_say("Preparing the actor's voice - loading its model")


func _let_host_go() -> void:
	if _pid > 0:
		if _up and Subprocess.alive(_pid):
			_send({"op": "shutdown"})
		Subprocess.let_go(_pid)
		Provision.release(ENV, "voice conversion host")
	_pid = -1
	_up = false
	_stdio = null
	_stderr = null
	_sent = {}
	_idle = 0.0


## Every take waiting answered as its reader said it, and the host let go: the next take asks for it anew.
func _give_up(why: String) -> void:
	_let_host_go()
	var left := _waiting
	_waiting = {}
	for id: Variant in left:
		made.emit(int(id), unconverted((left[id] as Waiting).result, why))


## Whether a take some of whose lines were left in their reader's voice for [param why] is to be made again: where this machine
## can convert at all.
static func owed(why: String) -> bool:
	return not why.is_empty() and Provision.unsupported(ENV).is_empty()


## Reply [param result] as it was said, with why it was not converted.
static func unconverted(result: Dictionary, why: String) -> Dictionary:
	return result.merged({"unconverted": why}, true)


func _ask(id: int) -> void:
	var w := _waiting[id] as Waiting
	var wav := ProjectSettings.globalize_path(String(w.result.get("wav", "")))
	var ref := reference_of(w.who)
	var req := {"id": id, "op": "convert", "wav": wav, "out": wav, "reference": ref}
	if not FileAccess.file_exists(ref):
		req["lines"] = lines_for(String(w.who["actor"]))
	_sent[id] = true
	_send(req)


func _drain() -> void:
	if _stdio != null and _stdio.get_length() > _stdio.get_position():
		_rx += _stdio.get_as_text()
	if _stderr != null and _stderr.get_length() > _stderr.get_position():
		_erx += _stderr.get_as_text()
	var log_lines := _erx.split("\n")
	_erx = log_lines[-1]
	for i in log_lines.size() - 1:
		if not log_lines[i].strip_edges().is_empty():
			print("ghost/convert: " + log_lines[i])
	var lines := _rx.split("\n")
	_rx = lines[-1]
	for i in lines.size() - 1:
		var msg: Variant = JSON.parse_string(lines[i]) if not lines[i].strip_edges().is_empty() else null
		if msg is Dictionary:
			_handle(msg)


func _handle(msg: Dictionary) -> void:
	if String(msg.get("event", "")) == "ready":
		_up = true
		if not String(msg.get("device_why", "")).is_empty():
			_say("The actor's voice is made on the processor: " + String(msg["device_why"]))
		for id: Variant in _waiting:
			_ask(int(id))
		return
	var id := int(msg.get("id", -1))
	_sent.erase(id)
	if not _waiting.has(id):
		return
	var w := _waiting[id] as Waiting
	_waiting.erase(id)
	made.emit(id, w.result if bool(msg.get("ok", false)) else unconverted(w.result, String(msg.get("error", "no reason given"))))


func _say(line: String) -> void:
	if line != _said:
		_said = line
		progress.emit(line)


func _send(payload: Dictionary) -> void:
	if _stdio != null:
		_stdio.store_string(JSON.stringify(payload) + "\n")
		_stdio.flush()
