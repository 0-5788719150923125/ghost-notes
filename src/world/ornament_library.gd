extends RefCounted
class_name OrnamentLibrary

## OrnamentLibrary - surfaces written by an agent, kept to wear on any prop (next/library.md; [Ornaments]): ornaments (a part's
## `ornament`) and textures (a material's `texture`), on the library's `ornaments` shelf ([Library]), a folder each -
## `<slug>/ornament.json` (`{name, kind, words, versions: [{code, said}], used}`, `kind` [constant ORNAMENT] or [constant
## TEXTURE]) beside the conversation its designer made it in ([OrnamentDesign]). A version is kept, never deleted; the one used is
## what every prop wearing it by its name draws ([method code_of]). Read once and held until the shelf is written here ([member
## Library.version]), from any thread.
##
## A swatch shows one: an ornament on a turned vase and a plaque, a texture on a bowl and a block ([method swatch]), photographed
## as any prop is ([PropPictures]).

const SHELF := "ornaments"
const FILE := "ornament.json"
## What a kept one is: an ornament or a texture ([constant Ornaments.HOOKS]).
const ORNAMENT := Ornaments.ORNAMENT
const TEXTURE := Ornaments.TEXTURE
## The name a new one is given until it is named, numbered after any so called: an ornament's, a texture's.
const NEW_NAME := "Ornament"
const NEW_TEXTURE := "Texture"

## The shelf: an ornament or a texture a folder ([Library]).
static var shelf := Library.new(SHELF, _read, PackedStringArray(), FILE)


## Where the ornament named [param name] is kept: its folder.
static func folder(name: String) -> String:
	return shelf.path_of(name)


## The entry in folder [param at] made safe, {} where it is none.
static func _read(at: String) -> Dictionary:
	var path := at.path_join(FILE)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (d is Dictionary):
		return {}
	var name := Props._text((d as Dictionary).get("name", ""), 60)
	if name.is_empty():
		return {}
	var kind := TEXTURE if (d as Dictionary).get("kind") == TEXTURE else ORNAMENT
	var versions: Array = []
	for v: Variant in ((d as Dictionary).get("versions", []) if (d as Dictionary).get("versions") is Array else []):
		if v is Dictionary and (v as Dictionary).get("code") is String:
			versions.append({"code": String((v as Dictionary)["code"]).left(Ornaments.LONGEST),
				"said": Props._text((v as Dictionary).get("said", ""), 400)})
	var used := clampi(int((d as Dictionary).get("used", versions.size() - 1)), -1, versions.size() - 1)
	return {"name": name, "kind": kind, "words": Props._text((d as Dictionary).get("words", ""), 400), "versions": versions,
		"used": used,
		"code": String((versions[used] as Dictionary)["code"]) if used >= 0 else ""}


## The one named [param name] (in any case), {} for none - or for one that is not a [param kind], where it says one.
static func find(name: String, kind := "") -> Dictionary:
	var e := shelf.find(name)
	return e if kind.is_empty() or String(e.get("kind", "")) == kind else {}


## Every [param kind] kept that has been made, as an agent is told of them: each `{name, words}`.
static func listing(kind := ORNAMENT) -> Array:
	var out: Array = []
	for e: Variant in shelf.entries():
		if not String((e as Dictionary)["code"]).is_empty() and String((e as Dictionary)["kind"]) == kind:
			out.append({"name": String((e as Dictionary)["name"]), "words": String((e as Dictionary)["words"])})
	return out


## The code the ornament named [param name] draws (its version used), "" for none.
static func code_of(name: String) -> String:
	return String(find(name).get("code", ""))


## A new [param kind] to be made from [param words] (perhaps none yet), called [param name] or a new name of its own: its name, ""
## where it cannot be kept.
static func make(words := "", name := "", kind := ORNAMENT) -> String:
	var to := name.strip_edges().left(60)
	if to.is_empty() or not find(to).is_empty():
		var n := 1
		var base := NEW_TEXTURE if kind == TEXTURE else NEW_NAME
		to = base
		while not find(to).is_empty() or DirAccess.dir_exists_absolute(folder(to)):
			n += 1
			to = "%s %d" % [base, n]
	var err := _write({"name": to, "kind": kind, "words": words.strip_edges().left(400), "versions": [], "used": -1})
	return to if err.is_empty() else ""


## [param code] kept as a new version of [param name], what the designer said of it [param said], and used: its index, -1 where it
## is not what [param name] is ([method Ornaments.check]) or it cannot be kept.
static func add_version(name: String, code: String, said := "") -> int:
	var e := find(name)
	if e.is_empty() or not Ornaments.check(code, String(e["kind"])).is_empty():
		return -1
	var versions: Array = e["versions"]
	versions.append({"code": code.strip_edges(), "said": said.strip_edges().left(400)})
	e["used"] = versions.size() - 1
	return int(e["used"]) if _write(e).is_empty() else -1


## Version [param i] of [param name] made the one used. "" done, else why not.
static func use_version(name: String, i: int) -> String:
	var e := find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	if i < 0 or i >= (e["versions"] as Array).size():
		return "it has no such version"
	e["used"] = i
	return _write(e)


## The words [param name] is made from set to [param words].
static func set_words(name: String, words: String) -> String:
	var e := find(name)
	if e.is_empty():
		return "%s is not in the library" % name
	e["words"] = words.strip_edges().left(400)
	return _write(e)


## The ornament [param name] called [param new_name], its folder moved with it. "" done, else why not.
static func rename(name: String, new_name: String) -> String:
	var e := find(name)
	e["name"] = new_name.strip_edges().left(60)
	return shelf.rename(name, String(e["name"]), _kept(e))


## What shows [param code] as a [param kind], on its shelf and to its designer: an ornament round a turned vase's middle, six
## cells across, and on a plaque; a texture all over a turned clay bowl and a stone block. `{thing, materials}`.
static func swatch(code: String, kind := ORNAMENT) -> Dictionary:
	if kind == TEXTURE:
		var bowl := {"shape": "lathe", "smooth": true, "material": "swatch clay",
			"profile": [[0, 0], [3.2, 0], [3.4, 0.5, 0], [5.6, 3.5], [6.4, 6.5], [6.6, 7.0, 0], [6.0, 7.0], [5.2, 4.0],
				[2.8, 0.8], [0, 0.8]]}
		var block := {"shape": "box", "size": [9.0, 7.0, 6.0], "round": 0.6, "at": [12.0, 0.0, 0.0], "material": "swatch stone"}
		var tx := {"texture": "own", "texture_code": code, "bumps": 0.75}
		return {"thing": {"name": "swatch", "parts": [bowl, block]},
			"materials": {"swatch clay": tx.merged({"kind": "ceramic", "color": "#b8714a", "color2": "#5e3a26", "polish": 0.25}),
				"swatch stone": tx.merged({"kind": "stone", "color": "#cfc8b8", "color2": "#6e685c", "polish": 0.3,
					"pattern": 0.0})}}
	var orn := {"kind": "own", "code": code, "count": 6, "depth": 0.8, "from": 0.12, "to": 0.88}
	var vase := {"shape": "lathe", "smooth": true, "material": "swatch brass", "ornament": orn,
		"profile": [[0, 0], [4.2, 0], [4.6, 0.6, 0], [4.4, 1.2], [5.2, 6.0], [5.0, 10.5], [4.0, 12.0], [4.4, 12.6, 0],
			[4.4, 13.0], [0, 13.0]]}
	var plaque := {"shape": "box", "size": [9.0, 9.0, 0.8], "round": 0.3, "at": [11.0, 0.0, 0.0], "material": "swatch stone",
		"ornament": orn.duplicate()}
	return {"thing": {"name": "swatch", "parts": [vase, plaque]},
		"materials": {"swatch brass": {"kind": "metal", "color": "#c9a24a", "color2": "#5d4a26", "polish": 0.7, "wear": 0.35},
			"swatch stone": {"kind": "stone", "color": "#d8d2c4", "color2": "#8a8478", "polish": 0.4, "pattern": 0.1}}}


static func _write(e: Dictionary) -> String:
	return shelf.write(String(e["name"]), _kept(e))


## What entry [param e] keeps in its file.
static func _kept(e: Dictionary) -> Dictionary:
	return {"name": e.get("name", ""), "kind": e.get("kind", ORNAMENT), "words": e.get("words", ""),
		"versions": e.get("versions", []), "used": e.get("used", -1)}
