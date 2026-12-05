extends AgentToolset
class_name OrnamentTools

## OrnamentTools - what a designer can do to one ornament's or texture's code while it works on it with the author ([WriterChat],
## [OrnamentDesign]): read the code, change a part of it, write it whole (the text's own tools, [TextTools]) and RENDER it - the
## code as it stands compiled ([method Ornaments.compile_errors]: where it does not, line by line in its own code) and
## photographed on its swatch ([method OrnamentLibrary.swatch], [method PropStudio.views]: an ornament round a turned vase and on
## a flat plaque, a texture all over a clay bowl and a stone block). The designer sees what it drew before it says it is done.
## Served as tools ([AgentTools]); what the designer reads of them is rules/table/ornament_designer.yaml's.

const RULES := "table/ornament_designer"
const TOOLS := {
	"render": {"writes": "draft", "by": "_render"},
}

## The text's own tools: read, edit, write.
var text: TextTools
## Its name (its renders are kept in its folder) and what it is ([constant OrnamentLibrary.ORNAMENT] or [constant
## OrnamentLibrary.TEXTURE]).
var name := ""
var kind := OrnamentLibrary.ORNAMENT
## A render landed: `func(paths: Array)`, so whoever shows the ornament can show its draft.
var rendered: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions", _words())


func _beside_tools() -> Object:
	return text


## Its kind, and what the render photographs it on, in words.
func _words() -> Dictionary:
	return {"kind": kind, "on": say("swatch", {"texture": kind == OrnamentLibrary.TEXTURE})}


func _render() -> Dictionary:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed", {"kind": kind})}
	var code := String(raw)
	var why := Ornaments.compile_errors(code, kind)
	if not why.is_empty():
		return {"error": reply("uncompiled", {"why": why})}
	if not PropStudio.can_see():
		return {"text": reply("unseen")}
	var sw := OrnamentLibrary.swatch(code, kind)
	var paths: Array = await PropStudio.views(sw["thing"], sw["materials"], code.sha256_text().left(16),
		OrnamentLibrary.folder(name).path_join("draft"))
	var images: Array = []
	for p: Variant in paths.slice(0, 2):
		var img := Image.load_from_file(String(p))
		if img != null:
			images.append(img)
	if rendered.is_valid():
		rendered.call(paths)
	return {"text": reply("pictured", {"texture": kind == OrnamentLibrary.TEXTURE, "size": str(Props.TEX_OWN_SIZE)}),
		"images": images}
