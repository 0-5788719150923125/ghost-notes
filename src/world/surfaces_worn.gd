extends RefCounted
class_name SurfacesWorn

## SurfacesWorn - the kept ornaments and textures the things of a described document wear ([OrnamentLibrary]), as rows of a Props
## section: each once, by name, with Refine… ([OrnamentDesign]) and its versions - every prop wearing one follows the version
## used.
##
## Pure over the document (`{things, materials}`, as a set is written) but for the library it looks in. Test:
## tests/world/set_written_unit.gd.

## What a row's key begins with.
const KEY := "ornament"
const GROUP := {"key": "ornaments", "label": "Surfaces worn", "tip": "The ornaments and textures from your library this episode's things wear. Refine one, or step through its versions: every prop wearing it follows."}


## The names [param doc]'s things wear: `{name: its kind}`, the ornaments first.
static func named_in(doc: Dictionary) -> Dictionary:
	var out := {}
	for th: Variant in doc["things"] if doc.get("things") is Array else []:
		if th is Dictionary:
			_worn((th as Dictionary).get("parts", []), out)
	for m: Variant in (doc["materials"] as Dictionary).values() if doc.get("materials") is Dictionary else []:
		if m is Dictionary and (m as Dictionary).get("texture") is String:
			out.get_or_add(String((m as Dictionary)["texture"]).strip_edges().to_lower(), OrnamentLibrary.TEXTURE)
	return out


# The names a list of parts (and their groups' parts) wear as their ornament's kind, gathered in [param into].
static func _worn(parts: Variant, into: Dictionary) -> void:
	for p: Variant in parts if parts is Array else []:
		if not (p is Dictionary):
			continue
		var o: Variant = (p as Dictionary).get("ornament")
		if o is Dictionary and (o as Dictionary).get("kind") is String:
			into[String((o as Dictionary)["kind"]).strip_edges().to_lower()] = OrnamentLibrary.ORNAMENT
		_worn((p as Dictionary).get("parts", []), into)


## A row each of what [param doc]'s things wear, its swatch one of [param pictures].
static func rows(doc: Dictionary, pictures: Object) -> Array:
	var names := named_in(doc)
	var out: Array = []
	for nm: String in names:
		var e := OrnamentLibrary.find(nm, names[nm])
		if e.is_empty() or out.any(func(r: Dictionary) -> bool: return String(r["name"]) == String(e["name"])):
			continue
		var n := (e["versions"] as Array).size()
		var used := int(e["used"])
		out.append({"key": "%s:%s" % [KEY, e["name"]], "name": String(e["name"]), "group": GROUP["key"],
			"line": "%s  ·  version %d of %d" % [String(e["words"]).left(60), used + 1, n], "tip": String(e["words"]),
			"picture": _swatch(e, pictures),
			"remove_off": "Take it off a thing by refining that thing; remove it from your library on the Dex.",
			"verbs": [{"key": "refine", "label": "Refine…", "asks": "talk",
				"tip": "Ask its designer for a change: a new version, which every prop wearing it shows.",
				"pressed": OrnamentDesign.open_now(String(e["name"]))},
				{"key": "older", "label": "‹", "tip": "Use the version before this one.", "off": used <= 0},
				{"key": "newer", "label": "›", "tip": "Use the version after this one.", "off": used >= n - 1}]})
	return out


# The swatch of the library's [param e] once taken ([method OrnamentLibrary.swatch]), asked for if not; null until then.
static func _swatch(e: Dictionary, pictures: Object) -> Variant:
	if String(e.get("code", "")).is_empty():
		return null
	var sw := OrnamentLibrary.swatch(String(e["code"]), String(e["kind"]))
	return pictures.call(&"of", ThingLibrary.hash_of(sw["thing"], sw["materials"]), sw["thing"], sw["materials"])


## The picture of the one named [param name], large; null for none.
static func picture(name: String, pictures: Object) -> Variant:
	var e := OrnamentLibrary.find(name)
	if String(e.get("code", "")).is_empty():
		return null
	var sw := OrnamentLibrary.swatch(String(e["code"]), String(e["kind"]))
	return pictures.call(&"image", ThingLibrary.hash_of(sw["thing"], sw["materials"]))


## Verb [param verb] of the one named [param name]: Refine… opens its designer's window beside [param host], ‹ and › step through
## its versions.
static func act(name: String, verb: String, host: Node) -> String:
	var e := OrnamentLibrary.find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	match verb:
		"refine":
			OrnamentDesign.of(name).toggle(host)
			return ""
		"older", "newer":
			return OrnamentLibrary.use_version(name, int(e["used"]) + (-1 if verb == "older" else 1))
	return "nothing here does that"
