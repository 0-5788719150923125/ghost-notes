extends SceneTree

## warm - one Godot kept open that runs units over and over (scripts/warm.py starts it, asks it and ends it): the scripts a unit
## names are compiled once, and an edited one is compiled again in place, so a unit answers in about its own time.
##
## It listens on this machine alone and is asked one line of JSON at a time: `{units: [paths], changed: [paths],
## scripts: [every path], allowed: {unit: errors it makes on purpose}}`. It answers in
## lines of JSON: `{line}` for what is printed as it runs, then `{done, units, errors, restart}`.
##
## WHAT MAY BE COMPILED AGAIN IN PLACE IS THE INSIDE OF A FUNCTION ([method why_not]). A script compiled earlier holds copies of
## another's constants, its types and the places of its variables, so an edit that touches any of those, or takes something away,
## asks for a new process (`restart`, the reason): a warm answer is the one a cold run gives, or it is none.
##
## A `SCRIPT ERROR` behind a pass fails the unit, as in scripts/check.sh. Statics live on from unit to unit, as they do in a
## folder's runner (tests/run_units.gd).
##
## Test: `python3 scripts/warm.py --selftest`.

const RunUnits := preload("res://tests/run_units.gd")
## How long nobody asks before it ends (seconds), and the memory past which it asks to be begun again (bytes).
const IDLE := 1200.0
const MEMORY_MOST := 3_000_000_000
## How many frames a unit that erred may go on without ending.
const STUNNED := 200

var _server := TCPServer.new()
var _peer: StreamPeerTCP = null
var _heard := ""
var _busy := false
var _asked := 0.0
var _said := Said.new()
var _broken := {}                    # a script that did not compile -> true, until it does
var _held := {}                      # path -> GDScript: every script compiled here, or it is let go with its unit


## What is printed and what goes wrong while units run, from any thread.
class Said extends Logger:
	var _lock := Mutex.new()
	var _lines := PackedStringArray()
	var _errors := 0

	func _log_message(message: String, _error: bool) -> void:
		_lock.lock()
		_lines.append(message.strip_edges(false, true))
		_lock.unlock()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		if type == ERROR_TYPE_SCRIPT:
			_errors += 1
		_lines.append("%s: %s (%s, %s:%d)" % ["SCRIPT ERROR" if type == ERROR_TYPE_SCRIPT
			else ("WARNING" if type == ERROR_TYPE_WARNING else "ERROR"), rationale if not rationale.is_empty() else code,
				function, file, line])
		_lock.unlock()

	func taken() -> PackedStringArray:
		_lock.lock()
		var out := _lines
		_lines = PackedStringArray()
		_lock.unlock()
		return out

	func errors() -> int:
		_lock.lock()
		var n := _errors
		_lock.unlock()
		return n


func _initialize() -> void:
	OS.add_logger(_said)
	if _server.listen(0, "127.0.0.1") != OK:
		quit(1)
		return
	print("warm: listening on %d" % _server.get_local_port())
	_asked = Time.get_unix_time_from_system()


func _process(_delta: float) -> bool:
	if _busy:
		_tell()
		return false
	if _peer == null:
		if _server.is_connection_available():
			_peer = _server.take_connection()
			_heard = ""
		elif Time.get_unix_time_from_system() - _asked > IDLE:
			return true
		else:
			OS.delay_msec(15)
		return false
	_peer.poll()
	if _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_peer = null
		return false
	if _peer.get_available_bytes() > 0:
		_heard += _peer.get_utf8_string(_peer.get_available_bytes())
	if _heard.contains("\n"):
		var asked: Variant = JSON.parse_string(_heard.get_slice("\n", 0))
		_heard = ""
		_busy = true
		_run(asked if asked is Dictionary else {})
	return false


func _send(d: Dictionary) -> void:
	if _peer != null:
		_peer.put_data((JSON.stringify(d) + "\n").to_utf8_buffer())


func _tell() -> void:
	for l in _said.taken():
		_send({"line": l})


func _run(asked: Dictionary) -> void:
	_said.taken()
	var why := _again(PackedStringArray(asked.get("changed", [])))
	if why.is_empty() and OS.get_static_memory_usage() > MEMORY_MOST:
		why = "it holds %d MB" % (OS.get_static_memory_usage() / 1_000_000)
	var units: Array = []
	var allowed: Dictionary = asked.get("allowed", {})
	if why.is_empty() and _broken.is_empty():
		for path: String in asked.get("units", []):
			var before := _said.errors()
			var t0 := Time.get_ticks_msec()
			var code := 1
			var script := load(path) as GDScript if path.begins_with("res://tests/") and path.ends_with("_unit.gd") else null
			if script != null and script.can_instantiate():
				code = await _ended(script.new() as Object, before + int(allowed.get(path, 0)))
			_hold(asked.get("scripts", []))
			units.append({"unit": path.get_file().get_basename(), "code": code, "errors": _said.errors() - before,
				"ms": Time.get_ticks_msec() - t0})
	_tell()
	_send({"done": true, "units": units, "broken": _broken.keys(), "restart": why})
	_asked = Time.get_unix_time_from_system()
	_busy = false


## What unit [param unit] ended with, -1 where it never does: one that has made more than [param most] script errors in all and
## says nothing for [constant STUNNED] frames has stopped where it erred.
func _ended(unit: Object, most: int) -> int:
	if unit.has_method("_initialize") and int(unit.get("exit_code")) < 0:
		unit.call("_initialize")
	var frames := 0
	var stunned := 0
	while int(unit.get("exit_code")) < 0 and frames < RunUnits.MOST_FRAMES and stunned < STUNNED:
		await process_frame
		frames += 1
		stunned += int(_said.errors() > most)
	return int(unit.get("exit_code"))


## Those of the scripts at [param paths] that are compiled by now, kept so.
func _hold(paths: Array) -> void:
	for path: String in paths:
		if not _held.has(path) and ResourceLoader.has_cached(path):
			_held[path] = load(path)


## The scripts at [param paths] already compiled here and since edited, compiled again: "" when all were, else why this process
## cannot. One that does not compile is told of as broken.
func _again(paths: PackedStringArray) -> String:
	var edited: Array[GDScript] = []
	var texts := PackedStringArray()
	for path in paths:
		if not ResourceLoader.has_cached(path):
			continue
		var script := load(path) as GDScript
		var text := FileAccess.get_file_as_string(path)
		if script == null or text == script.source_code and not _broken.has(path):
			continue
		var why := why_not(script.source_code, text) if not _broken.has(path) else "it did not compile before"
		if not why.is_empty():
			return "%s: %s" % [path.trim_prefix("res://"), why]
		edited.append(script)
		texts.append(text)
	for i in edited.size():
		edited[i].source_code = texts[i]
		if edited[i].reload(true) != OK:
			_broken[edited[i].resource_path] = true
	return ""


## Why a script written [param was] cannot be compiled again in place as [param now], "" where it can: everything it declares is
## still declared the same, and what is new is a function or a constant.
static func why_not(was: String, now: String) -> String:
	var a := declared(was)
	var b := declared(now)
	for k: String in a:
		if not b.has(k):
			return "%s is gone" % k
		if a[k] != b[k]:
			return "%s is declared another way" % k
	for k: String in b:
		if not a.has(k) and not (k.begins_with("func ") or k.begins_with("static func ") or k.begins_with("const ")):
			return "%s is new" % k
	return ""


## What script [param text] declares, `{kind and name: its words}`: a function by its first lines alone, anything else whole.
static func declared(text: String) -> Dictionary:
	var out := {}
	var key := ""
	var signing := false
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		if line.is_empty() or line.strip_edges().begins_with("#"):
			continue
		if not (line[0] == "\t" or line[0] == " " or line[0] in ["}", "]", ")"]):
			var words := line.split(" ", false)
			var at := 0
			while at < words.size() - 1 \
				and (words[at] in ["static", "const", "var", "func", "enum", "class", "signal"] or words[at][0] == "@"):
				at += 1
			key = " ".join(words.slice(0, at)) + " " + words[at].get_slice("(", 0).get_slice(":", 0)
			key = key.strip_edges()
			signing = key.begins_with("func ") or key.begins_with("static func ")
			out[key] = ""
		elif key.begins_with("func ") or key.begins_with("static func "):
			if not signing:
				continue
		out[key] = String(out.get(key, "")) + line.strip_edges() + "\n"
		if signing and line.ends_with(":"):
			signing = false
	return out
