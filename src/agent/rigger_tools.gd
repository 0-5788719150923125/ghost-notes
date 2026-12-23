extends AgentToolset
class_name RiggerTools

## RiggerTools - the rigger's tools: a drawing cut off its paper, its skeleton, jaw,
## eyes and parts built into a puppet, each answered with the picture the puppet host draws of it, and the puppet handed in.
## Served over ghost's MCP server ([AgentTools]) to a writer that takes tools.
##
## The host is `hosts/puppet/rig.py` on its own environment ([PuppetHost]): `cut` and `build`, a spec in JSON each, the rig
## written straight into the puppet's folder on the library's `puppets` shelf ([method PuppetRig.folder_of]), so what is handed in
## is what a show plays. A tool waits for its run, frame by frame; nothing heavy is on the app's thread. What the rigger reads of
## its tools and their answers, and why the host gave none, is rules/cartoon/rigger.md's.

const RULES := "cartoon/rigger"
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
## Where the puppet is made, and the drawing it is made from.
var folder := ""
var source := ""
## The folder of the drawing this one is set onto ([method PuppetSheet.REGISTRY] `from`), "" for none: a cut is aligned to it
## again.
var base := ""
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


func _one_at_a_time() -> bool:
	return true


func _cut_off(args: Dictionary) -> Dictionary:
	var spec := {"src": source, "dir": folder}
	for k: Variant in ["holes", "keep", "erase"]:
		if args.has(k):
			spec[k] = args[k]
	var out: Dictionary = await _run("cut", spec, "cut_look.png")
	_cut = _cut or not bool(out.get("error", false))
	if _cut and not base.is_empty():
		Files.remove(folder.path_join("cut_raw.png"))
		await PuppetHost.run("align", {"dir": folder, "base": base}, folder.path_join("job"))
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
	var got := await PuppetHost.run(step, spec, folder.path_join("job"))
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
