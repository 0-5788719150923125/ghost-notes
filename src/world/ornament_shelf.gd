extends KeptShelf
class_name OrnamentShelf

## OrnamentShelf - the ornaments and textures kept in the library on the Dex's shelves ([KeptShelf], [OrnamentLibrary];
## next/library.md), under Surfaces. A tile on each shelf makes a new one: Make… opens its Refine… window ([OrnamentDesign]),
## where the author says what it is and a designer writes it, renders it and shows it. Each kept one shows its swatch ([method
## OrnamentLibrary.swatch]), its words and which version is used; Refine… asks for a change, ‹ and › step through its versions
## (the one shown is what every prop wearing it draws), its name is changed in place, Remove takes it to the trash. A prop wears
## an ornament by its name ([Props] `ornament`), a material a texture ([Props] `texture`).

const SHELVES := [{"key": "kept", "label": "Ornaments",
	"tip": "Ornament written by a designer, worn on any prop by its name: relief, and where a color is laid in it."},
	{"key": "textures", "label": "Textures", "tip": "Texture written by a designer, worn by any material by its name: relief, roughness and its second color all over it."}]

var pictures := PropPictures.new()


func _init() -> void:
	super(OrnamentLibrary.shelf)


func title() -> String:
	return "Ornaments and textures"


func category() -> String:
	return "Surfaces"


func shelves() -> Array:
	return SHELVES


func offers() -> Array:
	return [{"key": "new", "name": "A new ornament", "shelf": "kept",
		"line": "Say what it is: a designer writes it, renders it and shows it to you.",
		"tip": "Make an ornament from your words. Each version the designer makes is kept; the one shown is used.",
		"verbs": [{"key": "make", "label": "Make…", "tip": "Open a conversation with a designer about a new ornament."}]},
		{"key": "new_texture", "name": "A new texture", "shelf": "textures",
		"line": "Say what it is like to the touch: a designer writes it, renders it on a bowl and a block and shows it to you.",
		"tip": "Make a texture from your words - grain, pits, cracks, weave, scales. Each version the designer makes is kept; the one shown is used.",
		"verbs": [{"key": "make", "label": "Make…", "tip": "Open a conversation with a designer about a new texture."}]}] \
		+ super.offers()


func offer(e: Dictionary) -> Dictionary:
	var name := String(e["name"])
	var n := (e["versions"] as Array).size()
	var used := int(e["used"])
	var line := String(e["words"]).left(80)
	line += ("  ·  " if not line.is_empty() else "") + ("version %d of %d" % [used + 1, n] if n > 0 else "nothing made yet")
	if _busy(name):
		line += "  ·  the designer is at work"
	return {"shelf": "textures" if String(e["kind"]) == OrnamentLibrary.TEXTURE else "kept", "line": line,
		"tip": String(e["words"]), "picture": _picture(String(e["code"]), String(e["kind"])),
		"verbs": [{"key": "refine", "label": "Refine…", "pressed": OrnamentDesign.open_now(name),
			"tip": "Ask the designer for a change: a new version, kept beside the others."},
			{"key": "older", "label": "‹", "tip": "Use the version before this one.", "off": used <= 0},
			{"key": "newer", "label": "›", "tip": "Use the version after this one.", "off": used >= n - 1}]}


func forget_tip(e: Dictionary) -> String:
	return "Take it out of your library, to the trash. " + ("A prop wearing it by its name keeps the version it wore last."
		if String(e["kind"]) == OrnamentLibrary.TEXTURE else "A prop wearing it by its name wears none.")


func act(key: String, verb: String) -> String:
	if key in ["new", "new_texture"] and verb == "make":
		var name := OrnamentLibrary.make("", "", OrnamentLibrary.TEXTURE if key == "new_texture" else OrnamentLibrary.ORNAMENT)
		if name.is_empty():
			return "this session cannot write the library"
		OrnamentDesign.of(name).open()
		return ""
	return super.act(key, verb)


func act_on(name: String, verb: String) -> String:
	var e := OrnamentLibrary.find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	match verb:
		"refine":
			OrnamentDesign.of(name).toggle()
			return ""
		"older", "newer":
			var err := OrnamentLibrary.use_version(name, int(e["used"]) + (-1 if verb == "older" else 1))
			if err.is_empty() and OrnamentDesign._open.has(name) and not _busy(name):
				(OrnamentDesign._open[name] as OrnamentDesign).draft = OrnamentLibrary.code_of(name)
			return err
	return "nothing here does that"


func forget(name: String) -> String:
	OrnamentDesign.forget(name)
	return super.forget(name)


func renames() -> bool:
	return true


func renamed(name: String, to: String) -> String:
	if _busy(name):
		return "the designer is at work on it: rename it once it is done"
	OrnamentDesign.forget(name)
	return OrnamentLibrary.rename(name, to)


## Whether a designer is at work on the one called [param name].
static func _busy(name: String) -> bool:
	return OrnamentDesign._open.has(name) and (OrnamentDesign._open[name] as OrnamentDesign).busy()


func pictures_from() -> Object:
	return pictures


func picture(key: String) -> Variant:
	if not key.begins_with(KEPT):
		return null
	var e := OrnamentLibrary.find(key.substr(KEPT.length()))
	return _picture(String(e.get("code", "")), String(e.get("kind", OrnamentLibrary.ORNAMENT)))


## The swatch of [param code] as a [param kind] once taken, null until then ([PropPictures]; asked for when it is wanted).
func _picture(code: String, kind: String) -> Variant:
	if code.is_empty():
		return null
	var sw := OrnamentLibrary.swatch(code, kind)
	return pictures.image(ThingLibrary.hash_of(sw["thing"], sw["materials"]))


## The swatches of offers [param keys], as [PropPictures] is asked for them: each `[hash, thing, materials]`.
func pictured(keys: Array) -> Array:
	var out: Array = []
	for k: Variant in keys:
		if not String(k).begins_with(KEPT):
			continue
		var e := OrnamentLibrary.find(String(k).substr(KEPT.length()))
		var code := String(e.get("code", ""))
		if code.is_empty():
			continue
		var sw := OrnamentLibrary.swatch(code, String(e["kind"]))
		out.append([ThingLibrary.hash_of(sw["thing"], sw["materials"]), sw["thing"], sw["materials"]])
	return out
