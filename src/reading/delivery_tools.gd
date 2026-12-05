extends AgentToolset
class_name DeliveryTools

## DeliveryTools - what a designer tuning a delivery can do while it works on it with the author ([DeliveryDesign], [WriterChat]):
## read the delivery as JSON, change a part of it, write it whole (the text's own tools, [TextTools]) and HEAR it - the words said
## with the delivery as the text stands and without it, in the voice the author tests it in, told back as numbers
## ([DeliveryHearing]: how long, how high, how wide, how loud, pitch and level across it). The designer hears what it made before
## it says it is done. Served as tools ([AgentTools]); what the designer reads of them is rules/voice/delivery.yaml's.

const RULES := "voice/delivery"
const TOOLS := {
	"hear": {"args": {"words": {"type": "string"}}, "writes": "nothing", "by": "_hear"},
}

## The text's own tools: read, edit, write.
var text: TextTools
## The words said with the delivery as the text stands, and without: `func(words: String) -> Dictionary` (awaited), `{text}` or
## `{error}`; "" words are the Lab's own.
var hear: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions")


func _beside_tools() -> Object:
	return text


func _hear(args: Dictionary) -> Dictionary:
	if not hear.is_valid():
		return {"error": reply("closed")}
	return await hear.call(String(args.get("words", "")) if args.get("words") is String else "")
