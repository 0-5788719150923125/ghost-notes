extends AgentToolset
class_name ModelTools

## ModelTools - what the modeler works with ([TablePrompts.modeler], [AssemblyModel]): a loop, like the set dresser's and the
## puppeteer's.
##
##   shape   write sections of it (one of a name already there replaces it), told what the whole now comes to in real parts,
##           and what holds on to nothing
##   remove  take sections out
##   look    see it from four sides, as far as a section if asked ([ModelStudio])
##   submit  hand it in: refused while it comes to too many parts, or anything floats until handed in so twice
##
## What it writes is data, worked out on a worker: a model takes seconds, and the app goes on drawing. Every picture counts
## against [constant LOOKS]; words cost nothing. What the modeler reads of its tools and their answers is
## rules/table/modeler.yaml's.

const RULES := "table/modeler"
const SUBMITTED := SUBMISSION
## How many pictures one modeler may take.
const LOOKS := 24
const RESUME_FIELDS := ["_raw", "_made", "_looks", "_warned_floating", "submitted"]

const TOOLS := {
	"shape": {"args": {"name": {"type": "string"}, "size": {"type": "array", "items": {"type": "number"}},
			"colors": {"type": "object"}, "base_color": {"type": "string"},
			"sections": {"type": "array", "items": {"type": "object"}}},
		"writes": "draft", "by": "_shape"},
	"remove": {"args": {"names": {"type": "array", "items": {"type": "string"}}}, "required": ["names"], "writes": "draft",
		"by": "_remove"},
	"look": {"args": {"section": {"type": "string"}}, "writes": "nothing", "by": "_look"},
	"submit": {"writes": "job", "by": "_submit"},
}

var dir := ""
var submitted := false

var _raw := {"sections": []}
var _made := {}
var _looks := 0
var _warned_floating := false


func _init(job_dir: String, keep := false) -> void:
	dir = job_dir
	DirAccess.make_dir_recursive_absolute(dir)
	if not keep:
		AgentToolset.clear_run(dir, true)


func release() -> void:
	_released = true


func looks_used() -> int:
	return _looks


func instructions() -> String:
	return say("instructions")


func _one_at_a_time() -> bool:
	return true


func _refuse(_name: String) -> Dictionary:
	if _released:
		return {"text": reply("closed"), "error": true}
	return {}


## The draft as written - the shape a one-reply answer has.
func draft() -> Dictionary:
	return _raw.duplicate(true)


func _shape(args: Dictionary) -> Dictionary:
	for k: Variant in ["name", "size", "colors", "base_color"]:
		if args.has(k):
			_raw[k] = args[k]
	for s: Variant in (args.get("sections") if args.get("sections") is Array else []):
		if not (s is Dictionary):
			continue
		var nm := String((s as Dictionary).get("name", "")).strip_edges().to_lower()
		var list: Array = _raw["sections"]
		var at := -1
		for i in list.size():
			if String((list[i] as Dictionary).get("name", "")).strip_edges().to_lower() == nm:
				at = i
		if at >= 0:
			list[at] = s
		else:
			list.append(s)
	return await _said()


func _remove(args: Dictionary) -> Dictionary:
	var names: Array = args.get("names") if args.get("names") is Array else []
	var left: Array = []
	for s: Variant in _raw["sections"]:
		if not names.has(String((s as Dictionary).get("name", "")).strip_edges()) \
			and not names.has(String((s as Dictionary).get("name", "")).strip_edges().to_lower()):
			left.append(s)
	_raw["sections"] = left
	return await _said()


func _said() -> Dictionary:
	await _make_now()
	return {"text": AssemblyModel.report(_made) + "\n\n" + AssemblyModel.plan_text(_made)}


## The model worked out on a worker: the app goes on drawing while it is.
func _make_now() -> void:
	var holder := {}
	var raw := draft()
	var task := WorkerThreadPool.add_task(func() -> void: holder["made"] = AssemblyModel.make(raw), false, "a model laid")
	while not WorkerThreadPool.is_task_completed(task):
		await TablePreview._tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_made = holder["made"]


func _look(args: Dictionary) -> Dictionary:
	if _looks >= LOOKS:
		return {"text": reply("no_looks"), "error": true}
	if _made.is_empty() or (_made["parts"] as Array).is_empty():
		return {"text": reply("nothing_to_see"), "error": true}
	if not TablePreview.can_see():
		return {"text": reply("no_pictures")}
	var upto := -1
	if args.get("section") is String:
		var want := String(args["section"]).strip_edges().to_lower()
		var found := -1
		for i in (_made["sections"] as Array).size():
			if String(((_made["sections"] as Array)[i] as Dictionary)["name"]) == want:
				found = i
		if found < 0:
			return {"text": reply("no_section", {"name": want}), "error": true}
		upto = 0
		for q: Variant in _made["parts"]:
			if int((q as Dictionary)["section"]) <= found:
				upto += 1
	var got: Dictionary = await ModelStudio.views(_made, upto)
	if got.has("error"):
		return {"text": reply("unshown", {"error": String(got["error"])}), "error": true}
	_looks += 1
	return {"text": reply("looked", {"left": LOOKS - _looks}), "images": [got["image"]]}


func _submit() -> Dictionary:
	await _make_now()
	var parts: Array = _made["parts"]
	if parts.is_empty():
		return {"text": reply("no_parts", {"report": AssemblyModel.report(_made)}), "error": true}
	if parts.size() > AssemblyModel.PARTS_MOST:
		return {"text": reply("too_many", {"parts": parts.size(), "most": AssemblyModel.PARTS_MOST}), "error": true}
	if String(_made["name"]).is_empty():
		return {"text": reply("no_name"), "error": true}
	if not (_made["floating"] as Array).is_empty() and not _warned_floating:
		_warned_floating = true
		return {"text": reply("floating", {"report": AssemblyModel.report(_made)}), "error": true}
	var err := Files.write_text(dir.path_join(SUBMITTED), JSON.stringify({"raw": _raw, "made": safe(_made)}))
	if not err.is_empty():
		return {"text": reply("unwritten", {"error": err}), "error": true}
	submitted = true
	return {"text": reply("handed_in", {"name": String(_made["name"]), "parts": parts.size()})}


## What was made, as a file can hold it.
static func safe(made: Dictionary) -> Dictionary:
	var out := made.duplicate()
	out["notes"] = Array(made.get("notes", PackedStringArray()))
	return out
