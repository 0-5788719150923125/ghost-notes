extends AgentToolset
class_name FeedbackTools

## FeedbackTools - what a writer helping with a report can do ([FeedbackConsole]'s Refine…, [WriterChat]): the report's own words
## through the text's tools ([TextTools]), and LOOK at what the report is about - the picture taken as it was opened and what the
## app knew of that moment. Served as tools ([AgentTools]); what the writer reads of them is rules/agents/feedback.md's.

const RULES := "agents/feedback"
const TOOLS := {
	"look": {"writes": "nothing", "by": "_look"},
}

## The text's own tools: read, edit, write.
var text: TextTools
## What the report is about: `func() -> Dictionary`, `{picture: Image, facts: String}`, {} once it is closed.
var seen: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions")


func _beside_tools() -> Object:
	return text


func _look() -> Dictionary:
	var got: Dictionary = seen.call() if seen.is_valid() else {}
	if got.is_empty():
		return {"error": reply("closed")}
	var img := got.get("picture") as Image
	return {"text": reply("seen", {"facts": String(got.get("facts", "")), "pictured": img != null and not img.is_empty()}),
		"images": [img] if img != null and not img.is_empty() else []}
