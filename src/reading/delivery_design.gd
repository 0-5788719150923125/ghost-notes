extends DesignChat
class_name DeliveryDesign

## DeliveryDesign - one delivery a note says tuned with a designer: its spec as a text ([method
## DeliveryBank.spec_of], JSON) the designer changes through its tools and HEARS ([DeliveryTools], [DeliveryHearing]), in a
## conversation ([WriterChat], rules/voice/delivery.md) kept in the delivery's folder beside the note, with its versions
## ([KeptVersions]). Refine… in the delivery's Lab opens it ([DeliveryLab], [TextRefine]).
##
## A turn starts from the delivery as the note says it now. One that leaves it changed is a new version, used at once (the reading
## and the Lab's Test say it); the delivery as it stood before is kept as a version first where it was none, so a hand's change is
## never lost. One design a folder ([method at]), live across a Lab opened again: the Lab binds what it stands for each time
## ([member spec_of], [member put], [member words_of], [member hearer]).

## The delivery's name, as a script says it.
var name := ""
## What the draft measured when last heard ([DeliveryHearing]'s text).
var heard := ""

## The delivery as the note says it now: `func() -> Dictionary`, {} once its Lab is gone.
var spec_of: Callable
## A spec made the version used: `func(spec: Dictionary, note: String, by: String) -> String`, "" done, else why not.
var put: Callable
## The words the author tests it on: `func() -> String`.
var words_of: Callable
## Words said with a draft and without, heard: `func(words: String, draft: Dictionary) -> Dictionary` (awaited, [method
## DeliveryHearing.hear]'s answer).
var hearer: Callable

static var _live := {}


## The design live in [param folder] now, null for none.
static func live(folder: String) -> DeliveryDesign:
	return _live.get(ProjectSettings.globalize_path(folder))


## The design kept in [param folder] for delivery [param delivery]: the one live there, else a new one on the conversation kept
## there.
static func at(folder: String, delivery: String) -> DeliveryDesign:
	var key := ProjectSettings.globalize_path(folder)
	if not _live.has(key):
		_live[key] = DeliveryDesign.new(folder, delivery)
	return _live[key]


func _init(folder: String, delivery: String) -> void:
	name = delivery
	_bind(folder, "voice/delivery", func(t: TextTools) -> Object:
		var tools := DeliveryTools.new()
		tools.text = t
		tools.hear = hear
		return tools, "composer")
	chat.web = true


func _spec() -> Dictionary:
	return spec_of.call() if spec_of.is_valid() else {}


## The text the designer sees: the draft while a turn is under way, else the delivery as the note says it now.
func _read() -> String:
	if _working or chat.busy() or aside.busy():
		return draft
	_from = _spec()
	draft = text_of(_from)
	return draft


## The turn that ended landed: its draft, where it changed the delivery, made the version used.
func _land() -> void:
	error = ""
	var last := last_turn()
	var said_error := String(last.get("error", ""))
	var got := landed(draft)
	if got.has("error"):
		error = said_error if not said_error.is_empty() else String(got["error"])
		return
	var made: Dictionary = got["spec"]
	if KeptVersions.what(made) == KeptVersions.what(_from):
		error = said_error
		return
	if not KeptVersions.writable(dir):
		error = "this session cannot keep its versions"
		return
	if not _from.is_empty() and DeliveryLibrary.versions.of(dir, _from) < 0:
		DeliveryLibrary.versions.add(dir, _from, "", "")
	if not put.is_valid():
		DeliveryLibrary.versions.add(dir, made, String(last.get("you", "")), by_of(last))
		error = "the Lab was closed: the new version is kept, to pick on the delivery's entry"
	else:
		error = String(put.call(made, String(last.get("you", "")), by_of(last)))
	chat.seen = text_of(made)
	chat.save()


## What the designer is told it works on: rules/voice/delivery.md's names.
func about() -> Dictionary:
	var axes: Array = []
	for k: Variant in DeliveryBank.AXES:
		var a: Dictionary = DeliveryBank.AXES[k]
		axes.append({"key": k, "label": String(a["label"]), "blurb": String(a["blurb"]),
			"range": "%s to %s%s"
				% [_num(a["lo"]), _num(a["hi"]), (" " + String(a["unit"])) if not String(a["unit"]).is_empty() else ""],
			"neutral": "1" if String(a["kind"]) == "mult" else "0"})
	var acts: Array = []
	for k: Variant in DeliveryBank.ACTS:
		var c := DeliveryBank.contour_of(String(k))
		acts.append({"key": k, "blurb": String(DeliveryBank.ACTS[k]["blurb"]), "contour": JSON.stringify(c) if not c.is_empty()
			else "none"})
	var qualities: Array = []
	for k: Variant in DeliveryCurves.axes():
		if k != DeliveryCurves.PITCH:
			qualities.append(String(k))
	var shapes: Array = []
	for k: Variant in DeliveryBank.SHAPES:
		shapes.append({"key": k, "blurb": String(DeliveryBank.SHAPES[k]["blurb"])})
	var rows := func(of: Dictionary) -> Array:
		return of.keys().map(func(k: Variant) -> Dictionary: return {"key": k, "blurb": String(of[k]["blurb"])})
	var blurb := DeliveryBank.blurb_of(name)
	return {"title": title, "name": name, "about": blurb if not blurb.is_empty() else Rules.say("voice/delivery.own"),
		"axes": axes, "acts": acts, "shapes": shapes, "pieces": rows.call(DeliveryCurves.OF),
			"places": rows.call(DeliveryCurves.AT), "qualities": ", ".join(qualities), "words": String(words_of.call())
				if words_of.is_valid() else ""}


## The draft heard ([DeliveryTools]' `hear`): [param words] ("" the Lab's) said with it and without. `{text}` or `{error}`, in
## rules/voice/delivery.md's words.
func hear(words: String) -> Dictionary:
	var got := landed(draft)
	if got.has("error"):
		return {"error": Rules.say("voice/delivery.unread", {"why": String(got["error"])})}
	if not hearer.is_valid():
		return {"error": Rules.say("voice/delivery.replies.closed")}
	var w := words if not words.strip_edges().is_empty() else (String(words_of.call()) if words_of.is_valid() else "")
	var told := {"line": DeliveryBank.line_of(got["spec"]), "unknown": got["unknown"]}
	doing = "hearing it"
	changed.emit()
	var h: Dictionary = await hearer.call(w, {name: got["spec"]})
	doing = ""
	changed.emit()
	if h.has("error"):
		return {"error": Rules.say("voice/delivery.unheard", {"error": String(h["error"])})}
	heard = String(h["text"])
	told.merge({"said": DeliveryHearing.passage_of(name, w), "heard": heard})
	return {"text": Rules.say("voice/delivery.heard", told)}


# --- the text, pure for the test -----------------------------------------------------------------------------------------


## Spec [param spec] as the designer reads it: JSON, every part named even where it is empty.
static func text_of(spec: Dictionary) -> String:
	var out := {"axes": spec.get("axes", {}), "brake": spec.get("brake", {}), "shape": String(spec.get("shape", "")),
		"acts": spec.get("acts", {}), "contours": spec.get("contours", {}), "emph": int(spec.get("emph", 0)),
		"secs": spec.get("secs", {}), "curves": spec.get("curves", [])}
	return JSON.stringify(out, "\t", false)


## The text [param text] the designer left, as a spec: `{spec, unknown}` - made safe through the bank's own reading
## ([method DeliveryBank.from_spec]), and the keys, axes and acts it does not know - or `{error}` where it is no JSON object.
static func landed(text: String) -> Dictionary:
	var j := JSON.new()
	if text.strip_edges().is_empty() or j.parse(text) != OK or not (j.data is Dictionary):
		return {"error": Rules.say("voice/delivery.not_an_object")}
	var d: Dictionary = j.data
	var unknown: Array = []
	for k: Variant in d:
		if not String(k) in ["axes", "brake", "shape", "acts", "contours", "emph", "secs", "curves"]:
			unknown.append(String(k))
	for k: Variant in (d.get("axes", {}) if d.get("axes") is Dictionary else {}):
		if not DeliveryBank.AXES.has(String(k)):
			unknown.append("axis " + String(k))
	for k: Variant in (d.get("acts", {}) if d.get("acts") is Dictionary else {}):
		if not DeliveryBank.ACTS.has(String(k)):
			unknown.append("act " + String(k))
	for k: Variant in (d.get("secs", {}) if d.get("secs") is Dictionary else {}):
		if not DeliveryBank.RESTS.has(String(k)):
			unknown.append("rest " + String(k))
	if not String(d.get("shape", "")).is_empty() and not DeliveryBank.SHAPES.has(String(d.get("shape", ""))):
		unknown.append("shape " + String(d["shape"]))
	unknown.append_array(DeliveryCurves.unknown_in(d.get("curves")))
	var spec := DeliveryBank.spec_from(DeliveryBank.from_spec(d))
	# a contour the designer drew is kept as drawn (from_spec held it to its bounds)
	return {"spec": spec, "unknown": unknown}
