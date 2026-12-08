extends AgentToolset
class_name FigureActingTools

## FigureActingTools - what an animator can do to one action while it works on it with the author in a figure's view
## ([WriterChat], [FigureActing]): read the action, change a part of it, write it whole (the text's own tools, [TextTools]), and
## SEE a take of it on the figure as moments across it ([method FigureStudio.action]), told first what in it names nothing there
## is ([method FigureActions.checked]). Served as tools ([AgentTools]); what the animator reads of them is
## rules/cartoon/figure_animator.yaml's.

const RULES := "cartoon/figure_animator"
const TOOLS := {
	"render": {"args": {"seed": {"type": "integer"}, "side": {"type": "string"}, "words": {"type": "string"}},
		"writes": "nothing", "by": "_render"},
}

## The text's own tools: read, edit, write.
var text: TextTools
## The figure it is seen on, and where its pictures are written.
var spec := {}
var folder := ""


func instructions() -> String:
	return text.instructions() + " " + say("instructions", {})


func _beside_tools() -> Object:
	return text


func _render(args: Dictionary) -> Dictionary:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed")}
	var j := JSON.new()
	if j.parse(String(raw)) != OK or not (j.data is Dictionary):
		return {"error": reply("unread", {"line": j.get_error_line(), "why": j.get_error_message()})}
	var action: Dictionary = j.data
	var faults := FigureActions.checked(action)
	if not faults.is_empty():
		return {"error": reply("faults", {"why": "; ".join(PackedStringArray(faults))})}
	var side := String(args.get("side", "three_quarter"))
	if not FigureStudio.SIDES.has(side):
		return {"error": reply("no_such", {"name": side})}
	if not FigureStudio.can_see():
		return {"text": reply("unseen")}
	var seed := int(args.get("seed", 1))
	var path: String = await FigureStudio.action(spec, folder, folder.path_join("draft/take.png"), action, seed, side,
		String(args.get("words", "")))
	if path.is_empty():
		return {"text": reply("unseen")}
	var take := FigureTake.make(action, seed, FigureBody.rest_of(spec.get("joints", {}) as Dictionary))
	return {"text": reply("pictured", {"seed": seed, "length": str(snappedf(take.length, 0.01)), "side": side.replace("_", "-"),
		"step": str(snappedf(take.length / float(FigureStudio.MOMENTS - 1), 0.01))}), "images": [Image.load_from_file(path)]}
