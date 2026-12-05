extends AgentToolset
class_name SoundTools

## SoundTools - what a sound designer can do to one sound's patch while it works on it with the author ([WriterChat],
## next/music.md): read the patch, change a part of it, write it whole (the text's own tools, [TextTools]) and RENDER
## it - the patch as it stands made into sound by the music host and told back as numbers ([method SoundEffects.heard_text]:
## its loudness, brightness and pitch over time, its onsets, how it fades). The designer hears what it made before it says it
## is done; a patch is checked against its words, never written once and left. Served as tools ([AgentTools]); what the designer
## reads of them is rules/sound/designer.yaml's.

const RULES := "sound/designer"
const TOOLS := {
	"render": {"writes": "draft", "by": "_render"},
}

## The text's own tools: read, edit, write.
var text: TextTools
## The sound's key ([method SoundEffects.key_of]): its draft is made in its folder.
var key := ""
## A render landed: `func(heard: Dictionary)`, so whoever shows the sound can show its draft.
var rendered: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions")


func _beside_tools() -> Object:
	return text


func _render() -> Dictionary:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed")}
	var patch: Variant = JSON.parse_string(String(raw))
	if not (patch is Dictionary):
		return {"error": reply("not_json")}
	var res: Dictionary = await SoundEffects.render(patch, SoundEffects.seed_of(key),
		SoundEffects.folder(key).path_join("draft.wav"))
	if not bool(res.get("ok", false)):
		return {"error": String(res["error"]) if res.has("error") else reply("unmade")}
	var heard: Dictionary = res.get("heard", {})
	if rendered.is_valid():
		rendered.call(heard)
	return {"text": SoundEffects.heard_text(heard)}
