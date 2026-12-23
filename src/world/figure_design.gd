extends DesignChat
class_name FigureDesign

## FigureDesign - one 3D figure being refined with its designer (next/figures_3d.md): its spec as JSON text, the draft the
## designer changes through its tools ([FigureTools]: it builds and photographs what it wrote, beside the character's sheets), in
## a conversation kept in the figure's folder ([DesignChat], rules/figures/designer.md). A turn that leaves a spec that
## reads and passes [method FigureLibrary.checked] is a new version of the figure, used from then on ([method
## FigureLibrary.keep]), and the figure's view shows it ([signal DesignChat.changed]).
##
## Refined in a Refine… docked into the figure's view ([TextRefine], [method toggle]); a figure not kept yet is kept as it stands
## first, its versions' home. One design a figure, held while the process runs ([method of]).

var name := ""
## The character's words and sheets (picture paths), for what the designer is told and shown.
var words := ""
var reference: Array = []
var window: TextRefine = null
## A render landed: the turnaround's path, for the view to show beside the figure.
var last_render := ""

static var _open := {}            # name -> FigureDesign


## Spec [param spec] given the look figure [param kept] has, or none where it has none: how a figure is drawn is chosen by the
## author in its view, never by its designer.
static func own_look(spec: Dictionary, kept: Dictionary) -> void:
	if kept.has("look"):
		spec["look"] = kept["look"]
	else:
		spec.erase("look")


## The design of the figure named [param figure], made the first time it is asked for.
static func of(figure: String) -> FigureDesign:
	var d: FigureDesign = _open.get(figure)
	if d == null:
		d = FigureDesign.new(figure)
		_open[figure] = d
	return d


## Whether the Refine… of the figure named [param figure] stands open: only looked at, nothing made.
## The design of the figure named [param figure] while the process holds one ([method of] made it), else null.
static func held(figure: String) -> FigureDesign:
	return _open.get(figure)


static func open_now(figure: String) -> bool:
	var d: FigureDesign = _open.get(figure)
	return d != null and d.is_open()


## The design of [param figure] let go, where it was renamed or removed: its window closed.
static func forget(figure: String) -> void:
	var d: FigureDesign = _open.get(figure)
	if d == null:
		return
	if d.window != null and is_instance_valid(d.window):
		d.window.queue_free()
	d.let_go()
	_open.erase(figure)


func _init(figure: String) -> void:
	name = figure
	draft = JsonLayout.text(FigureLibrary.spec_of(name))
	_bind(FigureLibrary.folder_of(name), "figures/designer", func(t: Object) -> Object:
		return Asking.ask("tools", ["figure", {"text": t, "folder": FigureLibrary.folder_of(name), "reference": reference,
			"rendered": func(path: String) -> void: last_render = path, "drafted": show_draft}]))


## What the designer is told it works on: the system prompt's names (rules/figures/designer.md).
func about() -> Dictionary:
	var build := FigureFit.said(CarriedKit.build_for(words) as Dictionary) if CarriedKit.build_for(words) is Dictionary else ""
	var joints := PackedStringArray()
	for j: String in FigureBody.ORDER:
		joints.append("- %s: %s" % [j, String(FigureBody.joint(j, "blurb", FigureBody.joint(j, "label", j)))])
	var slots := PackedStringArray()
	for k: Variant in FigureWear.SLOTS:
		var row: Dictionary = FigureWear.SLOTS[k]
		slots.append("- %s (%s, on %s): %s" % [k, String(row.get("fit", "rigid")), String(row.get("on", "")),
			String(row.get("blurb", ""))])
	var looks := PackedStringArray()
	for k: Variant in FigureLook.LOOKS:
		looks.append("%s (%s)" % [k, String((FigureLook.LOOKS[k] as Dictionary).get("blurb", ""))])
	return {"name": name, "words": words, "has_words": not words.strip_edges().is_empty(), "build": build,
		"has_build": not build.is_empty(), "joints": "\n".join(joints),
			"poses": ", ".join(PackedStringArray(FigureBody.POSES.keys())),
		"faces": ", ".join(PackedStringArray(FigureTake.FACES.keys())),
			"hands": ", ".join(PackedStringArray(FigureBody.HANDS.keys())),
		"slots": "\n".join(slots), "looks": "; ".join(looks), "sculpt": String(Props.SHAPES.get("sculpt", "")),
		"reference": not reference.is_empty(), "stages": Asking.ask("figure_stages"),
			"worn_language": FigureDesign.worn_language(),
		"tall": str(roundi(FigureBody.tall_of(FigureBody.rest_of(FigureLibrary.plain()["joints"] as Dictionary))))}


## How a worn thing is written (rules/figures/designer.md `worn`): a prop, in the props' own language, with the props kept in
## the library it may wear by name. Long: the costume stage's, read only there by a designer with tools.
static func worn_language(in_parts := false) -> String:
	var props := ThingLibrary.names()
	# (read in parts, the props kept are a part of their own, [constant PROPS_PART]: the library grows past one reply)
	var parts := PackedStringArray(thing_parts().keys())
	if not props.is_empty():
		parts.append(PROPS_PART)
	var language := Rules.say("figures/designer.thing_parts", {"parts": ", ".join(parts)}) if in_parts else _thing_language()
	return Rules.say("figures/designer.worn", {"props": ", ".join(PackedStringArray(props)),
		"has_props": not props.is_empty() and not in_parts, "thing_language": language})


## The part of a worn thing's language read in parts that is the props a figure may wear by name ([method props_kept]).
const PROPS_PART := "props kept"


## The props kept in the library a figure may wear by name, as the part [constant PROPS_PART] says them.
static func props_kept() -> String:
	return Rules.say("figures/designer.props_kept", {"props": ", ".join(PackedStringArray(ThingLibrary.names()))})


## The props' language for a worn thing in its parts, each a heading's paragraphs by that heading's words in lower case ("shapes",
## "materials", "working parts"...), in order: read one at a time by `stage`'s `part`, the whole too long for one reply.
static func thing_parts() -> Dictionary:
	var out := {}
	var heading := RegEx.create_from_string("^([A-Z][A-Z' ]*[A-Z])(?=[\\s,:.(])")
	var at := ""
	for para: String in _thing_language().split("\n\n", false):
		var m := heading.search(para)
		if m != null:
			at = m.get_string(1).to_lower()
		elif at.is_empty():
			at = "how a thing is described"
		out[at] = (String(out[at]) + "\n\n" + para) if out.has(at) else para
	return out


# The props' whole language as a worn thing is written in it.
static func _thing_language() -> String:
	return Rules.say("table/set_dresser.thing_language", {"props": Props.describe(), "max_parts": Props.MAX_PARTS,
		"cardless": true, "tools": false, "ornaments": OrnamentLibrary.listing(),
		"textures": OrnamentLibrary.listing(OrnamentLibrary.TEXTURE)})


## Its Refine… as a toggle, docked where [param from] is (the figure's view), [param button] shown pressed while it is open.
## Whether it is open now.
func toggle(from: Node = null, button: BaseButton = null) -> bool:
	if not _made():
		return false
	if not busy():
		var now := JsonLayout.text(FigureLibrary.spec_of(name))
		if not now.is_empty() and now != "{}":
			draft = now
	return window.toggle(from, button)


## Whether its Refine… stands open.
func is_open() -> bool:
	return window != null and is_instance_valid(window) and RefineDock.is_open(window)


func _made() -> bool:
	if window == null or not is_instance_valid(window):
		window = TextRefine.new(chat, "the figure \"%s\"" % name)
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return false
		tree.root.add_child(window)
	return true


## The turn that ended landed: its draft kept as a version where it changed and reads.
func _land() -> void:
	var last := last_turn()
	error = String(last.get("error", ""))
	keep_draft(String(last.get("you", "")), DesignChat.by_of(last))


## The draft as a new version of the figure, where it changed, reads and passes [method FigureLibrary.checked]: "" kept or
## nothing to keep, else why not ([member error] says it too).
func keep_draft(asked := "", by := "designer") -> String:
	var j := JSON.new()
	if draft.strip_edges().is_empty() or j.parse(draft) != OK or not (j.data is Dictionary):
		error = "the spec the designer left does not read"
		return error
	var spec := FigureLibrary.clean(j.data as Dictionary)
	if spec.is_empty():
		error = "the spec the designer left has no joints or no pieces"
		return error
	# (the look is the author's: what the designer writes keeps the one chosen)
	FigureDesign.own_look(spec, FigureLibrary.spec_of(name))
	if KeptVersions.hash_of(spec) == KeptVersions.hash_of(FigureLibrary.spec_of(name)):
		return ""
	var why := FigureLibrary.keep(name, spec, asked if not asked.is_empty() else "refined", by)
	if not why.is_empty():
		error = why
	else:
		# (what it wears now worn by name, as kept)
		draft = JsonLayout.text(FigureLibrary.spec_of(name))
	return why
