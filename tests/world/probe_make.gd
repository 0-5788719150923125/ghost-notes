extends RefCounted

## probe_make - a probe's own library holding one prop it plays (`--make <prop.json>`): kept there, never in the author's
## library, and chosen as a role's make ([method PropMakes.chosen]). [method release] puts the author's library back and takes the
## probe's away.

const ROOT := "user://probe_make"

static var _was := ""


## The prop at [param path] (a `.prop.json`, as Export writes one) kept in the probe's own library: its choice `{kept, v}`, {}
## where it is no prop.
static func keep(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or not ((d as Dictionary).get("thing") is Dictionary):
		return {}
	_clean(ProjectSettings.globalize_path(ROOT))
	_was = Library.root
	Library.root = ROOT.path_join("library")
	Library.discard = func(p: String) -> int: return DirAccess.remove_absolute(p)
	var thing: Dictionary = (d["thing"] as Dictionary).duplicate(true)
	thing["name"] = String((d as Dictionary).get("name", thing.get("name", "a prop")))
	var why := ThingLibrary.keep(thing, (d as Dictionary).get("materials", {}), String((d as Dictionary).get("line", "")))
	if not why.is_empty():
		print("probe_make: not kept - %s" % why)
		return {}
	return PropMakes.chosen({"kept": String(ThingLibrary.read(String(thing["name"])).get("name", thing["name"]))})


## A probe's `k=v,k=v` (`--top`, the desk itself as the Props card sets it, [DeskMake]) as the fields it sets: numbers read as
## numbers, the rest as words.
static func fields_of(said: String) -> Dictionary:
	var out := {}
	for pair in said.split(",", false):
		var kv := pair.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0].strip_edges()] = float(kv[1]) if kv[1].is_valid_float() else kv[1].strip_edges()
	return out


## The author's library back, the probe's taken away.
static func release() -> void:
	if _was.is_empty():
		return
	Library.root = _was
	Library.discard = Callable()
	_was = ""
	_clean(ProjectSettings.globalize_path(ROOT))


static func _clean(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_clean(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
