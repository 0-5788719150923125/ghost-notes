extends RefCounted
class_name PuppetHost

## PuppetHost - the program that cuts drawings off their paper, sets one onto another and builds what moves out of them
## (`hosts/puppet/rig.py`, on its own environment, [constant VENV]): a step run on a spec in JSON, waited for frame by frame, so
## nothing heavy is on the app's thread. Why it gave no answer is said in rules/cartoon/rigger.md's words (`host_error`).

const VENV := "user://puppet_venv"
const HOST := "res://hosts/puppet/rig.py"
## The longest one run may take (s), unless its caller gives it longer for its work ([method run]'s `most`).
const RUN_MOST := 180.0
const RULES := "cartoon/rigger"

## The Python it runs on where one is named (a command-line run with the environment elsewhere); its environment's otherwise.
static var python := ""


## Its [param step] (cut, build) run on [param spec] (JSON, written in [param dir]), waited for frame by frame for
## at most [param most] seconds: what it answered (`done.json`: `{ok, ...}` or `{ok: false, error}`).
static func run(step: String, spec: Dictionary, dir: String, most := RUN_MOST) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(dir)
	if python.is_empty() and not Provision.ensure("puppet_venv"):
		return {"ok": false,
			"error": _error("installing", {"size": String(Deps.entry("puppet_venv").get("size", ""))})}
	var py := python if not python.is_empty() else Deps.venv_bin(VENV, "python")
	var script := BundledHosts.path(HOST)
	if not FileAccess.file_exists(py) or script.is_empty():
		return {"ok": false, "error": _error("uninstalled")}
	var spec_path := dir.path_join("%s_spec.json" % step)
	if not Files.write_text(spec_path, JSON.stringify(spec)).is_empty():
		return {"ok": false, "error": _error("unwritten", {"dir": dir})}
	var done := String(spec.get("dir", dir)).path_join("done.json")
	if FileAccess.file_exists(done):
		Files.remove(done)
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", script, step, spec_path]), dir.path_join("%s.log" % step),
		"puppet " + step)
	if pid <= 0:
		return {"ok": false, "error": _error("unstarted")}
	var tree := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while Subprocess.alive(pid):
		if Time.get_ticks_msec() - t0 > int(most * 1000.0):
			Subprocess.stop(pid)
			return {"ok": false, "error": _error("overdue", {"most": int(most)})}
		await tree.process_frame
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(done)) if FileAccess.file_exists(done) else null
	return got if got is Dictionary \
		else {"ok": false, "error": _error("silent", {"log": dir.path_join("%s.log" % step)})}


## Why it gave no answer, in words: `host_error` said for [param why], [param vars] filled in.
static func _error(why: String, vars: Dictionary = {}) -> String:
	return Rules.say("%s.host_error" % RULES, vars.merged({why: true}))
