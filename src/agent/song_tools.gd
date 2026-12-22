extends AgentToolset
class_name SongTools

## SongTools - what a composer can do to one song's settings while it works on it with the author: read them, change a part,
## write them whole (the text's own tools, [TextTools]) and HEAR them - the settings as they stand worked out into the song
## they make and told back in words ([method SongDesign.told]: its tempo, key and length, each section and the parts in it,
## each part's pattern and instrument, its first chords), or why they cannot be played ([method SongDesign.problem]). The
## composer checks what its settings make before it says it is done. Served as tools ([AgentTools]); what the composer reads
## of them is rules/sound/songwriter.md's.

const RULES := "sound/songwriter"
const TOOLS := {
	"hear": {"writes": "nothing", "by": "_hear"},
}

## The text's own tools: read, edit, write.
var text: TextTools


func instructions() -> String:
	return text.instructions() + " " + say("instructions")


func _beside_tools() -> Object:
	return text


func _hear() -> Dictionary:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed")}
	var p: Variant = JSON.parse_string(String(raw))
	if not (p is Dictionary):
		return {"error": reply("not_json")}
	var why := SongDesign.problem(p)
	if not why.is_empty():
		return {"error": why}
	return {"text": SongDesign.told(p)}
