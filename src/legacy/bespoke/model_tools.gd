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
## rules/table/modeler.md's.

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

var _raw := {"sections": []}
var _made := {}
var _warned_floating := false


func _init(job_dir: String, keep := false) -> void:
	begin_run(job_dir, keep, true)


func _one_at_a_time() -> bool:
	return true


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
	var raw := draft()
	_made = await Workers.away(func() -> Dictionary: return AssemblyModel.make(raw), "a model laid", {})


func _look(args: Dictionary) -> Dictionary:
	var spent := looks_spent(LOOKS)
	if not spent.is_empty():
		return spent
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
	return {"text": look_taken(LOOKS), "images": [got["image"]]}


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
	return hand_in({"raw": _raw, "made": safe(_made)}, {"name": String(_made["name"]), "parts": parts.size()})


## What was made, as a file can hold it.
static func safe(made: Dictionary) -> Dictionary:
	var out := made.duplicate()
	out["notes"] = Array(made.get("notes", PackedStringArray()))
	return out
