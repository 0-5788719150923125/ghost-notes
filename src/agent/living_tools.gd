extends AgentToolset
class_name LivingTools

## LivingTools - what a designer can do to one of an episode's living figures while it talks it over with its author
## ([LivingRows], [LivingDesign]): change its text ([TextTools], beside it) and LOOK at the figure as it stands. Every word it
## reads is rules/agents/living_figure.md's.
##
## Test: tests/agent/living_tools_check.gd.

const RULES := "agents/living_figure"
const TOOLS := {"look": {"writes": "nothing", "by": "_look"}}

var text: TextTools
## Pictures of the figure as its text has it, written into a folder: `(dir: String) -> Array` of paths, awaited.
var seen: Callable


## The conversation kept in [param folder], its designer looking through [param seen].
static func chat(folder: String, seen: Callable) -> WriterChat:
	var c := WriterChat.at(folder)
	c.rules = RULES
	c.role = "designer"
	c.toolset = func(t: TextTools) -> Object:
		var tools := LivingTools.new()
		tools.text = t
		tools.seen = seen
		tools.dir = folder
		return tools
	return c


func _beside_tools() -> Object:
	return text


func _one_at_a_time() -> bool:
	return true


func _look() -> Dictionary:
	var paths: Array = await seen.call(dir.path_join("seen")) if seen.is_valid() else []
	if paths.is_empty():
		return {"error": reply("unseen")}
	return {"text": reply("seen"), "images": PropTools._images(paths)}
