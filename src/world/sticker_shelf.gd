extends ShelfSection
class_name StickerShelf

## StickerShelf - what a show of cut-out drawings keeps in the library ([StickerLibrary], next/tabletop.md) on the Dex's shelves:
## each kept character or thing by its model, each of its poses, and each kept set - so a show draws the same ones on any later
## night. Each is kept as the step that draws it keeps it; a sticker step finds them by name before it paints. Remove takes one to
## the trash: a character with every pose, a pose alone, or a set with its words.

const SHELVES := [
	{"key": "cast", "label": "Characters", "tip": "The characters and things kept from a sticker book's pages: a later night that draws one of the same name draws it this way."},
	{"key": "poses", "label": "Poses", "tip": "Every pose kept with a character, drawn from its model."},
	{"key": "sets", "label": "Sets", "tip": "The places kept from a sticker book's pages (and a cartoon's painted sets): a later night set in one of the same name uses it."},
]

## Every tile's Remove.
const REMOVE := {"key": "forget", "label": "Remove", "tip": "Take it out of your library, to the trash."}

var thumbs := StickerThumbs.new()
var _files := {}             # offer key -> its picture's file


func title() -> String:
	return "Characters and sets"


func shelves() -> Array:
	return SHELVES


func offers() -> Array:
	var out: Array = []
	_files.clear()
	for d: Dictionary in StickerLibrary.characters():
		var name := String(d["name"])
		var about: Dictionary = d["about"]
		var poses: Array = d["poses"]
		out.append(_offer("cast:" + name, String(d["folder"]).path_join(StickerLibrary.MODEL), name, "%s%d pose%s"
			% ["a thing - " if bool(about.get("thing", false)) else "", poses.size(), "" if poses.size() == 1 else "s"],
			String(about.get("looks", name))))
		for p: Variant in poses:
			var pose := String(p).get_basename().replace("own_", "").replace("_", " ")
			out.append(_offer("pose:%s/%s" % [name, String(p)], String(d["folder"]).path_join(String(p)), "%s, %s" % [name, pose],
				name, String(about.get("looks", name))))
	var root := Library.shelf(PuppetRig.SETS)
	var files := DirAccess.get_files_at(root) if DirAccess.dir_exists_absolute(root) else PackedStringArray()
	files.sort()
	for f in files:
		var place := String(f).get_basename()
		if String(f).ends_with(".png"):
			var about := StickerLibrary.set_about(place)
			out.append(_offer("set:" + place, root.path_join(String(f)), String(about.get("name", place)),
				String(about.get("looks", "")).left(80), String(about.get("looks", place))))
	return out


## The tile of [param key] (its shelf the key's head), its picture from [param file].
func _offer(key: String, file: String, name: String, line: String, tip: String) -> Dictionary:
	_files[key] = file
	var shelf: String = {"pose": "poses", "set": "sets"}.get(key.get_slice(":", 0), "cast")
	return {"key": key, "name": name, "line": line, "tip": tip, "shelf": shelf, "picture": thumbs.of(file), "verbs": [REMOVE]}


func picture(key: String) -> Variant:
	return thumbs.of(String(_files.get(key, "")))


func want_pictures(keys: Array) -> void:
	for k: Variant in keys:
		thumbs.of(String(_files.get(String(k), "")))


func act(key: String, verb: String) -> String:
	if verb != "forget":
		return super(key, verb)
	return StickerLibrary.remove(String(_files.get(key, "")), key.get_slice(":", 0))
