extends AgentToolset
class_name FigureTools

## FigureTools - what a designer can do to one 3D figure's spec while it works on it with the author ([WriterChat],
## [FigureDesign]): read the spec, change a part of it, write it whole (the text's own tools, [TextTools]), and SEE it - built and
## photographed square-on from four sides in any pose, face and look ([method FigureStudio.turnaround]), its head close wearing
## faces ([method FigureStudio.faces]), the character's sheets it is built to match, and its proportions as numbers ([method
## FigureFit.frame_of]). The designer sees what it built before it says it is done. Served as tools ([AgentTools]); what the
## designer reads of them is rules/figures/designer.yaml's.

const RULES := "figures/designer"
const TOOLS := {
	"render": {"args": {"pose": {"type": "string"}, "face": {"type": "string"}, "look": {"type": "string"},
		"without": {"type": "array", "items": {"type": "string"}}, "frame": {"type": "string"}, "worn": {"type": "string"},
		"turn": {"type": "number"}, "tilt": {"type": "number"}}, "writes": "nothing",
		"by": "_render"},
	"faces": {"args": {"faces": {"type": "array", "items": {"type": "string"}}}, "writes": "nothing", "by": "_faces"},
	"reference": {"writes": "nothing", "by": "_reference"},
	"measure": {"writes": "nothing", "by": "_measure"},
}
## The faces its head is shown wearing where none are named.
const FACES_SHOWN := ["rest", "grin", "angry", "surprised", "sad", "smug"]
## The most sheets of the character it is shown.
const SHEETS_MOST := 2

## The text's own tools: read, edit, write.
var text: TextTools
## The figure's folder: its pictures, and where its renders are written.
var folder := ""
## The character's sheets it is built to match (picture paths).
var reference: Array = []
## A render landed: `func(path: String)`, so whoever shows the figure can show its draft.
var rendered: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions", {})


func _beside_tools() -> Object:
	return text


func _words() -> Dictionary:
	return {"poses": ", ".join(PackedStringArray(FigureBody.POSES.keys())), "faces": ", ".join(PackedStringArray(
		FigureTake.FACES.keys())), "look_keys": ", ".join(PackedStringArray(FigureLook.keys())),
		"slot_keys": ", ".join(PackedStringArray(FigureWear.SLOTS.keys()))}


# The spec as it stands: a Dictionary, or the reply saying what is wrong with it.
func _spec() -> Variant:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed")}
	var j := JSON.new()
	if j.parse(String(raw)) != OK or not (j.data is Dictionary):
		return {"error": reply("unread", {"line": j.get_error_line(), "why": j.get_error_message()})}
	var spec := FigureLibrary.clean(j.data as Dictionary)
	if spec.is_empty():
		return {"error": reply("no_body")}
	var faults := FigureLibrary.checked(spec)
	if not faults.is_empty():
		return {"error": reply("unbuilt", {"why": "; ".join(PackedStringArray(faults))})}
	return spec


func _render(args: Dictionary) -> Dictionary:
	var got: Variant = _spec()
	if (got as Dictionary).has("error"):
		return got
	var spec: Dictionary = got
	if not FigureStudio.can_see():
		return {"text": reply("unseen")}
	var pose := String(args.get("pose", "stand"))
	var face := String(args.get("face", "rest"))
	# (judged plain unless a look is asked: a drawn look's flat shade hides the forms)
	var look := String(args.get("look", FigureLook.FIRST))
	var bad := _unknown(pose, face, look)
	if not bad.is_empty():
		return {"error": bad}
	if drafted.is_valid():
		drafted.call(spec)
	# (what it wears left out of this picture alone: the spec, and the view showing it, keep it all)
	var without: Array = args.get("without", []) if args.get("without") is Array else []
	if not without.is_empty():
		var bare := FigureTools.without(spec, without)
		if bare.has("error"):
			return {"error": reply("no_such", {"what": "slot", "name": String(bare["error"])})}
		spec = bare
	var how := {"pose": pose, "face": face, "look": look}
	# (a part of the body or a worn thing framed close, and an angle: this picture only)
	var frame := String(args.get("frame", "")).strip_edges()
	var worn := String(args.get("worn", "")).strip_edges()
	if not worn.is_empty():
		if not FigureTools.worn_of(spec).has(worn):
			return {"error": reply("no_worn", {"name": worn, "worn": ", ".join(FigureTools.worn_of(spec))})}
		how["worn"] = worn
	elif not frame.is_empty():
		if not FigureTools.frames_of(spec).has(frame):
			return {"error": reply("no_frame", {"name": frame})}
		how["frame"] = frame
	for k: String in ["turn", "tilt"]:
		if args.get(k) is float or args.get(k) is int:
			how[k] = float(args[k])
	var close := how.has("frame") or how.has("worn")
	var angled := how.has("turn") or how.has("tilt")
	var whole := not close and not angled
	var path: String = await FigureStudio.turnaround(spec, folder, folder.path_join("draft/%s.png"
		% ("turnaround" if whole else "close")), how)
	if path.is_empty():
		return {"text": reply("unseen")}
	if rendered.is_valid() and whole:
		rendered.call(path)
	var wears := PackedStringArray()
	for w: Variant in (spec.get("wears", []) as Array if spec.get("wears") is Array else []):
		wears.append(reply("worn", {"prop": String((w as Dictionary).get("prop", "")), "slot": FigureWear.key_of(w)}))
	return {"text": reply("pictured", {"pose": pose, "face": face, "look": look, "wears": ", ".join(wears),
		"part": worn if how.has("worn") else frame, "angled": angled, "sides": whole, "close": close and not angled}),
		"images": [Image.load_from_file(path)]}


func _faces(args: Dictionary) -> Dictionary:
	var got: Variant = _spec()
	if (got as Dictionary).has("error"):
		return got
	if not FigureStudio.can_see():
		return {"text": reply("unseen")}
	var asked: Array = args.get("faces", []) if args.get("faces") is Array and not (args["faces"] as Array).is_empty() \
		else FACES_SHOWN
	for f: Variant in asked:
		if not FigureTake.FACES.has(String(f)):
			return {"error": _unknown("stand", String(f), FigureLook.FIRST)}
	var path: String = await FigureStudio.faces(got as Dictionary, folder, folder.path_join("draft/faces.png"), asked)
	if path.is_empty():
		return {"text": reply("unseen")}
	return {"text": reply("faced", {"faces": ", ".join(PackedStringArray(asked.slice(0, FigureStudio.FACES_MOST)))}),
		"images": [Image.load_from_file(path)]}


func _reference() -> Dictionary:
	var images: Array = []
	for p: Variant in reference.slice(0, SHEETS_MOST):
		var img := Image.load_from_file(String(p)) if FileAccess.file_exists(String(p)) else null
		if img != null:
			images.append(img)
	if images.is_empty():
		return {"text": reply("no_reference")}
	return {"text": reply("referenced", {"count": images.size()}), "images": images}


func _measure() -> Dictionary:
	var got: Variant = _spec()
	if (got as Dictionary).has("error"):
		return got
	var spec: Dictionary = got
	var f := FigureFit.frame_of(spec)
	var rest := FigureBody.rest_of(spec["joints"] as Dictionary)
	var tall := FigureBody.tall_of(rest)
	var head := float(f.get("top", tall)) - float(f.get("chin", tall * 0.87))
	var girth := FigureWear.girths(spec, rest)
	var wide := (float(girth.get("chest", 10.0)) + float(girth.get("hips", 10.0))) / maxf(tall * 0.85, 1.0)
	return {"text": reply("measured", {"tall": str(roundi(tall)), "heads": str(snappedf(tall / maxf(head, 1.0), 0.1)),
		"legs": str(snappedf(float(f.get("legs", 0.0)) / maxf(tall, 1.0), 0.01)), "wide": str(snappedf(wide, 0.01))})}


# What is unknown of a pose, a face and a look asked for, as the shared words say it: "" for nothing.
## The joints a render of spec [param spec] can frame ([method FigureStudio.framed]): every one it has, both sides of each
## paired one.
static func frames_of(spec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var joints: Dictionary = spec.get("joints", {}) if spec.get("joints") is Dictionary else {}
	for j: Variant in FigureBody.rest_of(joints):
		for n: String in [String(j), FigureBody.mirrored(String(j))]:
			if not out.has(n):
				out.append(n)
	return out


## The worn things a render of spec [param spec] can frame ([method FigureStudio.worn_framed]): each by its slot's key.
static func worn_of(spec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for w: Variant in (spec.get("wears", []) as Array if spec.get("wears") is Array else []):
		if w is Dictionary:
			out.append(FigureWear.key_of(w as Dictionary))
	return out


## Spec [param spec] with what it wears on the slots named in [param slots] left out ("all" for everything it wears), as a
## copy; `{error: name}` for a name that is no slot.
static func without(spec: Dictionary, slots: Array) -> Dictionary:
	var names := PackedStringArray(slots.map(func(s: Variant) -> String: return String(s).strip_edges().to_lower()))
	for n: String in names:
		if n != "all" and not FigureWear.SLOTS.has(n):
			return {"error": n}
	var out := spec.duplicate(true)
	if names.has("all"):
		out["wears"] = []
		return out
	var kept: Array = []
	for w: Variant in (out.get("wears", []) as Array):
		if not (w is Dictionary and names.has(String((w as Dictionary).get("slot", "")))):
			kept.append(w)
	out["wears"] = kept
	return out


func _unknown(pose: String, face: String, look: String) -> String:
	if not FigureActions.pose_known(pose):
		return reply("no_such", {"what": "pose", "name": pose})
	if not FigureTake.FACES.has(face):
		return reply("no_such", {"what": "face", "name": face})
	if not FigureLook.LOOKS.has(look):
		return reply("no_such", {"what": "look", "name": look})
	return ""
