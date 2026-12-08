extends DesignChat
class_name FigureActing

## FigureActing - an action worked on with an animator in a figure's view (next/figures_3d.md): the action as JSON text, the
## draft the animator changes through its tools ([FigureActingTools]: a take played on the figure and photographed), in a
## conversation kept in the figure's folder ([DesignChat], rules/cartoon/figure_animator.yaml). What a turn leaves is the action
## open in the view ([member draft], read by the view as [signal DesignChat.changed] says a turn ended), never the library: the
## author keeps it ([method FigureActions.keep]).
##
## Docked into the figure's view as Act… ([TextRefine], [method toggle]). One a figure, held while the process runs ([method of]).

## The folder its conversation is kept in, under the figure's.
const DIR := "acting"

var figure := ""
var window: TextRefine = null

static var _open := {}            # figure -> FigureActing


## The animator's conversation in figure [param name]'s view, made the first time it is asked for.
static func of(name: String) -> FigureActing:
	var d: FigureActing = _open.get(name)
	if d == null:
		d = FigureActing.new(name)
		_open[name] = d
	return d


func _init(name: String) -> void:
	figure = name
	var at := FigureLibrary.folder_of(name)
	_bind(at.path_join(DIR), "cartoon/figure_animator", func(t: TextTools) -> Object:
		var tools := FigureActingTools.new()
		tools.text = t
		tools.spec = FigureLibrary.spec_of(figure)
		tools.folder = at
		return tools, "animator")


## What the animator is told it works on: the system prompt's names (rules/cartoon/figure_animator.yaml).
func about() -> Dictionary:
	var joints := PackedStringArray()
	for j: String in FigureBody.ORDER:
		joints.append("- %s: %s" % [j, String(FigureBody.joint(j, "blurb", FigureBody.joint(j, "label", j)))])
	var poses := PackedStringArray()
	for k: Variant in FigureBody.POSES:
		poses.append("- %s: %s" % [k, String((FigureBody.POSES[k] as Dictionary).get("blurb", (FigureBody.POSES[k] as Dictionary)
			.get("label", k)))])
	for n: Variant in FigurePoses.names():
		poses.append("- %s: %s" % [n, String(FigurePoses.row_of(String(n)).get("blurb", "kept"))])
	return {"figure": figure, "joints": "\n".join(joints), "poses": "\n".join(poses),
		"hands": ", ".join(PackedStringArray(FigureBody.HANDS.keys())),
			"faces": ", ".join(PackedStringArray(FigureTake.FACES.keys())),
		"actions": ", ".join(PackedStringArray(FigureActions.names()))}


## The action [param action] worked on from now (where no turn is under way): what the animator reads next.
func hold(action: Dictionary) -> void:
	if not busy():
		draft = JSON.stringify(action, "\t")


## The action as it stands after the last turn: {} where the draft does not read.
func action() -> Dictionary:
	var j := JSON.new()
	return j.data if j.parse(draft) == OK and j.data is Dictionary else {}


## Its Act… as a toggle, docked where [param from] is (the figure's view), [param button] shown pressed while it is open.
func toggle(from: Node = null, button: BaseButton = null) -> bool:
	if window == null or not is_instance_valid(window):
		window = TextRefine.new(chat, "an action on \"%s\"" % figure)
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return false
		tree.root.add_child(window)
	return window.toggle(from, button)
