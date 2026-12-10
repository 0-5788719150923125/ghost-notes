extends AgentToolset
class_name SoundTools

## SoundTools - what a sound designer can do to one sound's patch while it works on it with the author ([WriterChat]): read the
## patch, change a part of it, write it whole (the text's own tools, [TextTools]) and RENDER it - the patch as it stands made into
## sound by the music host and told back as numbers ([method SoundEffects.heard_text]: its loudness, brightness and pitch over
## time, its onsets, how it fades). The designer hears what it made before it says it is done; a patch is checked against its
## words, never written once and left. It SEARCHES THE LIBRARY of sounds made before ([method SoundLibrary.search]), each with its
## patch, to start from one that is near. Served as tools ([AgentTools]); what the designer reads of them is
## rules/sound/designer.yaml's.

const RULES := "sound/designer"
const TOOLS := {
	"render": {"writes": "draft", "by": "_render"},
	"library": {"args": {"need": {"type": "string"}}, "required": ["need"], "writes": "nothing", "by": "_library"},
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


## The sounds of the library closest to what [param args] needs, each with what it was made from and its patch.
func _library(args: Dictionary) -> Dictionary:
	var need := String(args.get("need", "")).strip_edges()
	if need.is_empty():
		return {"error": reply("need")}
	var found := SoundLibrary.search(need).map(func(e: Dictionary) -> Dictionary:
		return {"name": String(e.get("name", "")), "words": String(e.get("words", "")),
			"patch": JSON.stringify(e.get("patch", {}))})
	if found.is_empty():
		return {"text": reply("library_none", {"need": need})}
	return {"text": reply("library_found", {"found": found})}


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
