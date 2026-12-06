extends AgentToolset
class_name RiggerTools

## RiggerTools - the rigger's tools: a drawing cut off its paper, its skeleton, jaw,
## eyes and parts built into a puppet, each answered with the picture the puppet host draws of it, and the puppet handed in.
## Served over ghost's MCP server ([AgentTools]) to a writer that takes tools.
##
## The host is `hosts/puppet/rig.py` on its own environment ([constant VENV]): `cut` and `build`, a spec in JSON each, the rig
## written straight into the puppet's folder on the library's `puppets` shelf ([method PuppetRig.folder_of]), so what is handed in
## is what a show plays. A tool waits for its run, frame by frame; nothing heavy is on the app's thread. What the rigger reads of
## its tools and their answers, and why the host gave none, is rules/cartoon/rigger.yaml's.

const RULES := "cartoon/rigger"
const VENV := "user://puppet_venv"
const HOST := "res://hosts/puppet/rig.py"
## The longest one host run may take (s), unless its caller gives it longer for its work ([method host]'s `most`).
const RUN_MOST := 180.0

const TOOLS := {
	"cut": {"args": {"holes": {"type": "array", "items": {"type": "integer"}},
			"keep": {"type": "array", "items": {"type": "integer"}},
			"erase": {"type": "array", "items": {}}},
		"writes": "library", "by": "_cut_off"},
	"rig": {"args": {"bones": {"type": "array", "items": {"type": "object"}},
			"jaw": {"type": "object"}, "eyes": {"type": "array", "items": {"type": "object"}},
			"behind": {"type": "array", "items": {"type": "object"}}, "parts": {"type": "array", "items": {"type": "object"}},
			"faces": {"type": "string"}, "ground": {"type": "number"}, "poses": {"type": "object"}, "about": {"type": "string"}},
		"required": ["bones"], "writes": "library", "by": "_rig"},
	"submit": {"writes": "nothing", "by": "_submit"},
}
## The Python the host runs on where one is named (a command-line run with the environment elsewhere); its environment's
## otherwise.
static var python := ""

## Where the puppet is made, and the drawing it is made from.
var folder := ""
var source := ""
## The folder of the drawing this one is set onto ([method PuppetSheet.REGISTRY] `from`), "" for none: a cut is aligned to it
## again.
var base := ""
var submitted := false
## How many pictures it may look at.
var looks := 16

var _looked := 0
var _cut := false
var _built := false


func _init(puppet_folder: String, drawing: String, most_looks := 16) -> void:
	folder = puppet_folder
	source = drawing
	looks = most_looks
	DirAccess.make_dir_recursive_absolute(folder)


## Its tools let go (the job ended): a call still waiting answers that they are closed.
func release() -> void:
	_released = true


func instructions() -> String:
	return say("instructions")


func _one_at_a_time() -> bool:
	return true


func _refuse(_name: String) -> Dictionary:
	if _released:
		return {"text": reply("closed"), "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": reply("no_tool", {"name": name}), "error": true}


func _cut_off(args: Dictionary) -> Dictionary:
	var spec := {"src": source, "dir": folder}
	for k: Variant in ["holes", "keep", "erase"]:
		if args.has(k):
			spec[k] = args[k]
	var out: Dictionary = await _run("cut", spec, "cut_look.png")
	_cut = _cut or not bool(out.get("error", false))
	if _cut and not base.is_empty():
		Files.remove(folder.path_join("cut_raw.png"))
		await RiggerTools.host("align", {"dir": folder, "base": base}, folder.path_join("job"))
	return out


func _rig(args: Dictionary) -> Dictionary:
	if not _cut and not FileAccess.file_exists(folder.path_join("cut.png")):
		return {"text": reply("uncut"), "error": true}
	var spec := args.duplicate(true)
	spec["dir"] = folder
	var out: Dictionary = await _run("build", spec, "look.png")
	_built = not bool(out.get("error", false))
	return out


func _submit() -> Dictionary:
	if not _built or not FileAccess.file_exists(folder.path_join(PuppetRig.FILE)):
		return {"text": reply("unbuilt"), "error": true}
	submitted = true
	return {"text": reply("handed_in")}


## The host's [param step] run on [param spec], waited for: its answer as words, and the picture [param look] it drew where looks
## are left.
func _run(step: String, spec: Dictionary, look: String) -> Dictionary:
	var got := await RiggerTools.host(step, spec, folder.path_join("job"))
	if not bool(got.get("ok", false)):
		return {"text": reply("failed", {"why": String(got["error"]) if got.has("error") else reply("host_stopped")}),
			"error": true}
	var said := got.duplicate()
	said.erase("ok")
	said.erase("trace")
	var text := JSON.stringify(said)
	var images: Array = []
	if _looked < looks:
		var img := Image.load_from_file(folder.path_join(look))
		if img != null:
			_looked += 1
			images.append(img)
			text += "\n" + reply("looks_used", {"looked": _looked, "looks": looks})
	else:
		text += "\n" + reply("no_looks")
	return {"text": text, "images": images}


## The puppet host's [param step] (cut, build) run on [param spec] (JSON, written in [param dir]), waited for frame by frame for
## at most [param most] seconds: what it answered (`done.json`: `{ok, ...}` or `{ok: false, error}`).
static func host(step: String, spec: Dictionary, dir: String, most := RUN_MOST) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(dir)
	if python.is_empty() and not Provision.ensure("puppet_venv"):
		return {"ok": false,
			"error": RiggerTools._host_error("installing", {"size": String(Deps.entry("puppet_venv").get("size", ""))})}
	var py := python if not python.is_empty() else Deps.venv_bin(VENV, "python")
	var script := BundledHosts.path(HOST)
	if not FileAccess.file_exists(py) or script.is_empty():
		return {"ok": false, "error": RiggerTools._host_error("uninstalled")}
	var spec_path := dir.path_join("%s_spec.json" % step)
	if not Files.write_text(spec_path, JSON.stringify(spec)).is_empty():
		return {"ok": false, "error": RiggerTools._host_error("unwritten", {"dir": dir})}
	var done := String(spec.get("dir", dir)).path_join("done.json")
	if FileAccess.file_exists(done):
		Files.remove(done)
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", script, step, spec_path]), dir.path_join("%s.log" % step),
		"puppet " + step)
	if pid <= 0:
		return {"ok": false, "error": RiggerTools._host_error("unstarted")}
	var tree := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while Subprocess.alive(pid):
		if Time.get_ticks_msec() - t0 > int(most * 1000.0):
			Subprocess.stop(pid)
			return {"ok": false, "error": RiggerTools._host_error("overdue", {"most": int(most)})}
		await tree.process_frame
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(done)) if FileAccess.file_exists(done) else null
	return got if got is Dictionary \
		else {"ok": false, "error": RiggerTools._host_error("silent", {"log": dir.path_join("%s.log" % step)})}


## Why the puppet host gave no answer, in words: its rules' `host_error` said for [param why], [param vars] filled in.
static func _host_error(why: String, vars: Dictionary = {}) -> String:
	return Rules.say("%s.host_error" % RULES, vars.merged({why: true}))
