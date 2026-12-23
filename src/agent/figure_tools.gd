extends AgentToolset
class_name FigureTools

## FigureTools - what a designer can do to one 3D figure's spec while it works on it with the author ([WriterChat],
## [FigureDesign]): read the spec, change a part of it, write it whole (the text's own tools, [TextTools]), and SEE it - built and
## photographed square-on from four sides in any pose, face and look ([method FigureStudio.turnaround]), its head close wearing
## faces ([method FigureStudio.faces]), the character's sheets it is built to match, its outline measured against their turnaround
## view by view ([FigureCompare]; a stage whose compares stop moving is told to stop), its face against the sheet's face as the
## designer marks it ([method FigureCompare.face_numbers]), and its proportions as numbers ([method FigureFit.frame_of]). The
## designer sees what it built before it says it is done. Served as tools ([AgentTools]); what the designer reads of them is
## rules/figures/designer.md's.

const RULES := "figures/designer"
const TOOLS := {
	"render": {"args": {"pose": {"type": "string"}, "face": {"type": "string"}, "look": {"type": "string"},
		"without": {"type": "array", "items": {"type": "string"}}, "frame": {"type": "string"}, "worn": {"type": "string"},
		"turn": {"type": "number"}, "tilt": {"type": "number"}}, "writes": "nothing",
		"by": "_render"},
	"faces": {"args": {"faces": {"type": "array", "items": {"type": "string"}}}, "writes": "nothing", "by": "_faces"},
	"reference": {"args": {"view": {"type": "string"}, "joint": {"type": "string"}, "sheet": {"type": "integer"}},
		"writes": "nothing", "by": "_reference"},
	"stage": {"args": {"name": {"type": "string"}, "part": {"type": "string"}}, "writes": "nothing", "by": "_stage"},
	"compare": {"args": {"pose": {"type": "string"}, "sheet": {"type": "integer"},
		"views": {"type": "array", "items": {"type": "string"}}}, "writes": "nothing", "by": "_compare"},
	"measure": {"writes": "nothing", "by": "_measure"},
	"face": {"args": {"crown": {"type": "number"}, "eyes": {"type": "number"}, "mouth": {"type": "number"},
		"chin": {"type": "number"}, "eyes_wide": {"type": "number"}, "mouth_wide": {"type": "number"},
		"piece": {"type": "string"}}, "writes": "nothing", "by": "_face"},
}
## The stages a figure is designed in, in order, each `{label, blurb, gate}` (data/figures/stages.json).
const STAGES_FILE := "res://data/figures/stages.json"
static var STAGES: Dictionary = _read_stages()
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
## The scores of this stage's compares, oldest first ([method _compare]).
var _scores: Array[float] = []
## The stage the designer is in ([method _stage]): "" before it enters one.
var _in := ""


func instructions() -> String:
	return text.instructions() + " " + say("instructions", {})


func _beside_tools() -> Object:
	return text


func _words() -> Dictionary:
	return {"poses": ", ".join(PackedStringArray(FigureBody.POSES.keys())), "faces": ", ".join(PackedStringArray(
		FigureTake.FACES.keys())), "look_keys": ", ".join(PackedStringArray(FigureLook.keys())),
		"slot_keys": ", ".join(PackedStringArray(FigureWear.SLOTS.keys())), "stages": stages_said(),
		"stage_keys": ", ".join(PackedStringArray(STAGES.keys()))}


## The stages in order, each with what it is: "body (proportions...), head (...)".
static func stages_said() -> String:
	var out := PackedStringArray()
	for k: Variant in STAGES:
		out.append("%s (%s)" % [k, String((STAGES[k] as Dictionary).get("blurb", "")).trim_suffix(".").to_lower()])
	return ", ".join(out)


static func _read_stages() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(STAGES_FILE))
	return (got as Dictionary).get("stages", {}) if got is Dictionary else {}


func _stage(args: Dictionary) -> Dictionary:
	# (a part of how a thing is written, read in place of the stage: the stage is left as it is)
	var part := String(args.get("part", "")).strip_edges().to_lower()
	if part == FigureDesign.PROPS_PART:
		return {"text": FigureDesign.props_kept()}
	if not part.is_empty():
		var parts := FigureDesign.thing_parts()
		if not parts.has(part):
			return {"error": reply("no_part", {"part": part, "parts": ", ".join(PackedStringArray(parts.keys()))})}
		return {"text": String(parts[part])}
	var name := String(args.get("name", "")).strip_edges()
	if not STAGES.has(name):
		return {"error": reply("no_stage", {"name": name, "stages": ", ".join(PackedStringArray(STAGES.keys()))})}
	_in = name
	_scores.clear()
	var gate: Variant = (STAGES[name] as Dictionary).get("gate")
	var vars := {"gate": str(gate) if gate != null else ""}
	if name == "costume":
		vars["worn_language"] = FigureDesign.worn_language(true)
	var forms := PackedStringArray()
	var said := PackedStringArray()
	for f: Variant in ((STAGES[name] as Dictionary).get("forms", []) as Array):
		if not FigureForm.form(String(f)).is_empty():
			forms.append(String(f))
			said.append("%s:\n%s" % [f, FigureForm.measures_said(String(f))])
	var which := String((STAGES[name] as Dictionary).get("styles", ""))
	if FigureForm.STYLES.has(which):
		vars["styles"] = FigureForm.styles_said(which)
	if not forms.is_empty():
		vars["form"] = forms[0]
		vars["forms"] = ", ".join(forms)
		vars["form_measures"] = "\n".join(said)
	# (a stage's words are its row's under `stages`, named as data/figures/stages.json names it)
	var words_at := "stages.%s" % name
	return {"text": say(words_at, vars)}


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


func _reference(args: Dictionary) -> Dictionary:
	var view := String(args.get("view", "")).strip_edges()
	var joint := String(args.get("joint", "")).strip_edges()
	if view.is_empty() and joint.is_empty():
		var images: Array = []
		for p: Variant in reference.slice(0, SHEETS_MOST):
			var img := Image.load_from_file(String(p)) if FileAccess.file_exists(String(p)) else null
			if img != null:
				images.append(img)
		if images.is_empty():
			return {"text": reply("no_reference")}
		return {"text": reply("referenced", {"count": images.size()}), "images": images}
	var pick := int(args.get("sheet", 0)) - 1 if args.get("sheet") is float or args.get("sheet") is int else -1
	var sheet: Dictionary = await Workers.away(func() -> Dictionary: return FigureCompare.sheet_of(reference, pick),
		"figure sheet", {})
	if sheet.is_empty():
		return {"text": reply("no_turnaround" if not reference.is_empty() else "no_reference")}
	var none: Array[String] = []
	var named := FigureCompare.names_for(sheet, none)
	var names: Array[String] = named.get("names", none)
	var at := names.find(view if not view.is_empty() else "front")
	if at < 0:
		return {"error": reply("no_view", {"name": view, "names": ", ".join(PackedStringArray(names))})}
	var share := Vector2(0.0, 1.0)
	if not joint.is_empty():
		var got: Variant = _spec()
		if (got as Dictionary).has("error"):
			return got
		var rest := FigureBody.rest_of((got as Dictionary)["joints"] as Dictionary)
		if not rest.has(joint):
			return {"error": reply("no_frame", {"name": joint})}
		share = FigureCompare.band_of(rest, joint)
	var region: Rect2i = (sheet["views"] as Array)[at]
	var top := region.position.y + int(region.size.y * (1.0 - share.y))
	var part := Rect2i(region.position.x, top, region.size.x, maxi(1, int(region.size.y * (share.y - share.x))))
	var img: Image = await Workers.away(func() -> Image: return Turnaround.crop(sheet["image"] as Image, part,
		FigureStudio.CLOSE), "a sheet's part", null)
	if img == null:
		return {"text": reply("no_reference")}
	return {"text": reply("referenced_part", {"view": names[at], "joint": joint}), "images": [img]}


func _compare(args: Dictionary) -> Dictionary:
	var got: Variant = _spec()
	if (got as Dictionary).has("error"):
		return got
	var pick := int(args.get("sheet", 0)) - 1 if args.get("sheet") is float or args.get("sheet") is int else -1
	var sheet: Dictionary = await Workers.away(func() -> Dictionary: return FigureCompare.sheet_of(reference, pick),
		"figure sheet", {})
	if sheet.is_empty():
		return {"text": reply("no_turnaround" if not reference.is_empty() else "no_reference")}
	var names: Array[String] = []
	for n: Variant in (args.get("views", []) as Array if args.get("views") is Array else []):
		names.append(String(n))
	var pose := String(args.get("pose", "stand"))
	var bad := _unknown(pose, "rest", FigureLook.FIRST)
	if not bad.is_empty():
		return {"error": bad}
	var named := FigureCompare.names_for(sheet, names)
	if String(named.get("error", "")) == "count":
		return {"error": reply("compare_count", {"count": int(named["views"])})}
	if named.has("error"):
		return {"error": reply("compare_name", {"name": String(named["name"]), "names": ", ".join(PackedStringArray(
			(Turnaround.ROWS.get("views", {}) as Dictionary).keys()))})}
	if not FigureStudio.can_see():
		return {"text": reply("unseen")}
	var spec: Dictionary = got
	var out: Dictionary = await FigureCompare.compare(spec, folder, sheet, names, {"pose": pose,
		"look": String(spec.get("look", FigureLook.FIRST))})
	if (out.get("views", []) as Array).is_empty():
		return {"text": reply("unseen")}
	var lines := PackedStringArray()
	for v: Variant in out["views"]:
		lines.append(_view_said(v as Dictionary))
	var score := FigureCompare.score_of(out)
	var was := _scores[-1] if not _scores.is_empty() else -1.0
	_scores.append(score)
	var images: Array = []
	var path := folder.path_join("draft/compare.png")
	if out.get("picture") is Image and Files.save_image(out["picture"] as Image, path).is_empty():
		images.append(out["picture"])
	var gate: Variant = (STAGES.get(_in, {}) as Dictionary).get("gate")
	return {"text": reply("compared", {"sheet": reference.find(sheet["path"]) + 1, "views": "\n".join(lines),
		"stage": _in, "gate": str(gate) if gate != null else "", "reached": gate != null and score >= float(gate),
		"score": str(snappedf(score, 0.001)), "was": str(snappedf(was, 0.001)) if was >= 0.0 else "",
		"stalled": _stalled()}), "images": images}


# One view of a compare said ([method FigureCompare.compare]): its score, its worst bands and its colors off the sheet's.
func _view_said(v: Dictionary) -> String:
	var sides := {"left": reply("side_left"), "right": reply("side_right"), "front": reply("side_front"),
		"back": reply("side_back")}
	var bands := PackedStringArray()
	for b: Variant in v["worst"]:
		var d: Dictionary = b
		var parts := PackedStringArray()
		for e: String in ["left", "right"]:
			var cm := snappedf(float(d[e]), 0.1)
			if absf(cm) > float(Turnaround.ROWS.get("within", 1.0)):
				var at := {"cm": str(absf(cm)), "side": sides.get(String(d[e + "_side"]), "")}
				parts.append(reply("edge_out", at) if cm > 0.0 else reply("edge_in", at))
		if float(d["missing"]) > 0.25:
			parts.append(reply("rows_lone", {"share": str(roundi(float(d["missing"]) * 100.0))}))
		bands.append(reply("band", {"lo": str(roundi(float(d["lo"]))), "hi": str(roundi(float(d["hi"]))),
			"joint": String(d.get("joint", "")), "what": ", ".join(parts)}))
	var colors := PackedStringArray()
	for b: Variant in v["colors"]:
		var d: Dictionary = b
		colors.append(reply("color_off", {"lo": str(roundi(float(d["lo"]))), "hi": str(roundi(float(d["hi"]))),
			"joint": String(d.get("joint", "")), "sheet": "#" + (d["sheet_color"] as Color).to_html(false),
			"model": "#" + (d["model_color"] as Color).to_html(false)}))
	return reply("view", {"name": String(v["name"]), "flipped": bool(v["flipped"]), "score": str(snappedf(float(v["score"]),
		0.001)), "bands": "; ".join(bands), "colors": "; ".join(colors)})


# Whether the last compares have moved nothing: as many in a row as `stalled` says, each within `still` of the one before.
func _stalled() -> bool:
	var n := int(Turnaround.ROWS.get("stalled", 3))
	if _scores.size() <= n:
		return false
	for i in range(_scores.size() - n, _scores.size()):
		if absf(_scores[i] - _scores[i - 1]) >= float(Turnaround.ROWS.get("still", 0.005)):
			return false
	return true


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
	var said := reply("measured", {"tall": str(roundi(tall)), "heads": str(snappedf(tall / maxf(head, 1.0), 0.1)),
		"legs": str(snappedf(float(f.get("legs", 0.0)) / maxf(tall, 1.0), 0.01)), "wide": str(snappedf(wide, 0.01))})
	for p: Variant in (spec.get("pieces", []) as Array):
		if p is Dictionary and (p as Dictionary).has("form") and not (p as Dictionary).has("strokes"):
			var pc: Dictionary = p
			said += "\n" + reply("form_measured", {"piece": String(pc.get("name", "")), "form": String(pc["form"]),
				"measures": FigureForm.drawn_said(pc)})
	return {"text": said}


# The head named `piece` (the head when none) against the sheet's face as the designer marked it in [param args]
# ([method FigureCompare.face_numbers]): each mark in this head's centimeters beside its own, and the measures that match.
func _face(args: Dictionary) -> Dictionary:
	var got: Variant = _spec()
	if (got as Dictionary).has("error"):
		return got
	var spec: Dictionary = got
	var name := String(args.get("piece", "head")).strip_edges()
	var piece := {}
	for p: Variant in (spec.get("pieces", []) as Array):
		if p is Dictionary and String((p as Dictionary).get("name", "")) == name:
			piece = p
	var drawn := {}
	var made := FigureForm.expanded(spec)
	for p: Variant in (made.get("pieces", []) as Array):
		if p is Dictionary and String((p as Dictionary).get("name", "")) == name:
			drawn = p
	if piece.is_empty() or drawn.is_empty():
		return {"error": reply("face_no_form", {"piece": name})}
	var rest := FigureBody.rest_of(made["joints"] as Dictionary)
	var out := FigureCompare.face_numbers(piece, drawn, rest, args)
	if String(out.get("error", "")) == "form":
		return {"error": reply("face_no_form", {"piece": name})}
	if out.has("error"):
		return {"error": reply("face_order")}
	var sheet: Dictionary = out["sheet"]
	var head: Dictionary = out["head"]
	var at := func(k: String) -> Dictionary: return {"sheet": str(snappedf(float(sheet[k]), 0.1)),
		"head": str(snappedf(float(head[k]), 0.1))}
	var marks := PackedStringArray([reply("face_crown", at.call("crown")), reply("face_mouth", at.call("mouth")),
		reply("face_chin", at.call("chin"))])
	if sheet.has("eyes_wide"):
		marks.append(reply("face_eyes_wide", at.call("eyes_wide")))
	if sheet.has("mouth_wide"):
		marks.append(reply("face_mouth_wide", at.call("mouth_wide")))
	var measures := PackedStringArray()
	for k: Variant in out["measures"]:
		measures.append("%s %s" % [k, str(out["measures"][k])])
	return {"text": reply("face_measured", {"tall": str(snappedf(float(out["tall"]), 0.1)), "marks": "; ".join(marks),
		"measures": ", ".join(measures), "held": ", ".join(PackedStringArray(out["held"] as Array))})}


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
