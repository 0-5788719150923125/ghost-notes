extends RefCounted
class_name StickerLibrary

## StickerLibrary - what a show of cut-out drawings draws ([CutoutShow], next/tabletop.md), kept in the library ([Library]) to be
## drawn the same on any later night: a CHARACTER (or a thing, a character of one drawing) on the `cast` shelf, a folder by its
## name holding its model (`model.png`, cut; `model_painted.png`, as painted on its ground, what its poses are painted beside),
## every pose kept with it (`<pose>.png`) and `about.json` ({name, looks, height, thing}); a SET on the `sets` shelf the cartoon's
## sets hang on ([constant PuppetRig.SETS]: `NAME.png`, its words in `NAME.json`).
##
## A sticker step finds what was kept before it paints ([method find], [method find_pose]): the same name, and the same looks or
## none said now; a pose only of a character kept with the very model this night drew it from.

const CAST := "cast"
const ABOUT := "about.json"
const MODEL := "model.png"
const MODEL_PAINTED := "model_painted.png"

# a file -> [modified, size, sha256]: a card asks whether a drawing is kept several times a second
static var _shas := {}


## The folder character [param name] is kept in on the `cast` shelf, its name in any case ("" for a name that makes no folder).
static func folder_of(name: String) -> String:
	var safe := name.strip_edges().validate_filename()
	if safe.is_empty():
		return ""
	var root := Library.shelf(CAST)
	if not DirAccess.dir_exists_absolute(root.path_join(safe)) and DirAccess.dir_exists_absolute(root):
		for d in DirAccess.get_directories_at(root):
			if String(d).to_lower() == safe.to_lower():
				return root.path_join(String(d))
	return root.path_join(safe)


## Where set [param name] is kept on the `sets` shelf, its name in any case.
static func set_path(name: String) -> String:
	var safe := name.strip_edges().validate_filename()
	if safe.is_empty():
		return ""
	var root := Library.shelf(PuppetRig.SETS)
	if not FileAccess.file_exists(root.path_join(safe + ".png")) and DirAccess.dir_exists_absolute(root):
		for f in DirAccess.get_files_at(root):
			if String(f).to_lower() == (safe + ".png").to_lower():
				return root.path_join(String(f))
	return root.path_join(safe + ".png")


## A pose's file name in a character's folder: its key, made a name ([method CutoutWords.key_of]).
static func pose_file(pose: String) -> String:
	return pose.replace("own:", "own_").replace(" ", "_").validate_filename() + ".png"


## What character [param name] keeps (its `about.json`), {} where it is not kept.
static func about(name: String) -> Dictionary:
	var f := folder_of(name)
	if f.is_empty() or not FileAccess.file_exists(f.path_join(ABOUT)):
		return {}
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(f.path_join(ABOUT)))
	return got if got is Dictionary else {}


## What set [param name] keeps ({name, looks}), {} where it is not kept.
static func set_about(name: String) -> Dictionary:
	var p := set_path(name)
	if p.is_empty() or not FileAccess.file_exists(p):
		return {}
	var side := p.get_basename() + ".json"
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(side)) if FileAccess.file_exists(side) else null
	return got if got is Dictionary else {"name": name, "looks": ""}


## Whether what was drawn before with the words [param had] is what is wanted now with [param wanted]: the same words, or none
## wanted (a name said alone is the one drawn before).
static func same_looks(had: String, wanted: String) -> bool:
	return wanted.strip_edges().is_empty() or had.strip_edges() == wanted.strip_edges()


## The kept [param kind] ("set", "model" for a character, "thing") named [param name] whose looks are [param looks]: {file,
## painted, by} to copy in, {} for none.
static func find(kind: String, name: String, looks: String) -> Dictionary:
	if kind == "set":
		var s := set_about(name)
		if s.is_empty() or not same_looks(String(s.get("looks", "")), looks):
			return {}
		return {"file": set_path(name), "painted": "", "by": "library"}
	var a := about(name)
	if a.is_empty() or bool(a.get("thing", false)) != (kind == "thing") or not same_looks(String(a.get("looks", "")), looks):
		return {}
	var f := folder_of(name)
	if not FileAccess.file_exists(f.path_join(MODEL)):
		return {}
	return {"file": f.path_join(MODEL), "painted": f.path_join(MODEL_PAINTED), "by": "library"}


## Pose [param pose] of character [param name], kept with the very model whose digest is [param model]: {file, painted, by}, {}
## for none.
static func find_pose(name: String, pose: String, model: String) -> Dictionary:
	var f := folder_of(name)
	if f.is_empty() or not FileAccess.file_exists(f.path_join(MODEL)) or sha(f.path_join(MODEL)) != model:
		return {}
	var p := f.path_join(pose_file(pose))
	return {"file": p, "painted": "", "by": "library"} if FileAccess.file_exists(p) else {}


## Character (or thing, [param thing]) [param name] kept: its words, its model ([param model], cut; [param painted], as painted)
## and [param poses] (pose key -> its cut file). A character kept before is kept again whole, its poses joined to those it had
## where its model is the same. "" done, else why not.
static func keep_character(name: String, looks: String, height: float, model: String, painted: String, poses: Dictionary,
	thing := false) -> String:
	if not Library.writable():
		return "this session cannot write the library (read-only)"
	var f := folder_of(name)
	if f.is_empty() or not FileAccess.file_exists(model):
		return "there is no drawing of %s to keep" % name
	DirAccess.make_dir_recursive_absolute(f)
	var same := FileAccess.file_exists(f.path_join(MODEL)) and sha(f.path_join(MODEL)) == sha(model)
	if not same:
		for old in DirAccess.get_files_at(f):
			if String(old).ends_with(".png"):
				Files.remove(f.path_join(String(old)))
		if not Files.copy(model, f.path_join(MODEL)).is_empty():
			return "could not copy the model of %s into the library" % name
		if FileAccess.file_exists(painted):
			Files.copy(painted, f.path_join(MODEL_PAINTED))
	for k: Variant in poses:
		if FileAccess.file_exists(String(poses[k])):
			Files.copy(String(poses[k]), f.path_join(pose_file(String(k))))
	if not Files.write_text(f.path_join(ABOUT),
		JSON.stringify({"name": name, "looks": looks, "height": height, "thing": thing}, "\t")).is_empty():
		return "could not write %s's words into the library" % name
	return ""


## Set [param name] kept: its picture [param file] and its words. "" done, else why not.
static func keep_set(name: String, looks: String, file: String) -> String:
	if not Library.writable():
		return "this session cannot write the library (read-only)"
	var p := set_path(name)
	if p.is_empty() or not FileAccess.file_exists(file):
		return "there is no painting of %s to keep" % name
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if not Files.copy(file, p).is_empty():
		return "could not copy %s into the library" % name
	if not Files.write_text(p.get_basename() + ".json", JSON.stringify({"name": name, "looks": looks}, "\t")).is_empty():
		return "could not write %s's words into the library" % name
	return ""


## Whether character or thing [param name] is kept with the model at [param model] (the same picture), and set [param name] with
## the picture at [param file].
static func kept_character(name: String, model: String) -> bool:
	var f := folder_of(name)
	return not f.is_empty() and FileAccess.file_exists(f.path_join(MODEL)) and FileAccess.file_exists(model) \
		and sha(f.path_join(MODEL)) == sha(model)


static func kept_set(name: String, file: String) -> bool:
	var p := set_path(name)
	return not p.is_empty() and FileAccess.file_exists(p) and FileAccess.file_exists(file) and sha(p) == sha(file)


## What was kept at [param file] taken to the trash, by [param kind]: `cast` a character with every pose (its folder), `pose` the
## pose alone, `set` the set with its words. "" done, else why not.
static func remove(file: String, kind: String) -> String:
	if not Library.writable():
		return "this session is read-only"
	if file.is_empty():
		return "it is no longer in your library"
	var gone: Array = [file.get_base_dir()] if kind == "cast" else [file]
	if kind == "set":
		gone.append(file.get_basename() + ".json")
	for g: Variant in gone:
		if (FileAccess.file_exists(String(g)) or DirAccess.dir_exists_absolute(String(g))) and Library.trash(String(g)) != OK:
			return "it could not be taken to the trash"
	return ""


## The file at [param path]'s SHA-256, read again only once it has been written since.
static func sha(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var mt := FileAccess.get_modified_time(path)
	var size := FileAccess.get_size(path)
	var c: Array = _shas.get(path, [])
	if c.size() == 3 and int(c[0]) == mt and int(c[1]) == size:
		return String(c[2])
	var h := FileAccess.get_sha256(path)
	_shas[path] = [mt, size, h]
	return h


## Every character and thing kept: [{name, folder, about, poses: [pose files but the model]}], by name.
static func characters() -> Array:
	var out: Array = []
	var root := Library.shelf(CAST)
	if not DirAccess.dir_exists_absolute(root):
		return out
	var names := DirAccess.get_directories_at(root)
	names.sort()
	for d in names:
		var f := root.path_join(String(d))
		if not FileAccess.file_exists(f.path_join(ABOUT)) or not FileAccess.file_exists(f.path_join(MODEL)):
			continue
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(f.path_join(ABOUT)))
		var poses: Array = []
		for p in DirAccess.get_files_at(f):
			if String(p).ends_with(".png") and String(p) != MODEL and String(p) != MODEL_PAINTED:
				poses.append(String(p))
		poses.sort()
		out.append({"name": String((got as Dictionary).get("name", d)) if got is Dictionary else String(d), "folder": f,
			"about": got if got is Dictionary else {}, "poses": poses})
	return out


# --- what an episode draws, kept and drawn again ---------------------------------------------------

## The digest of the picture at [param path] ([method sha]), held until it changes; "" for none.
static func digest_of(path: Variant) -> String:
	return String(Files.held(path as String, sha)) if path is String and not (path as String).is_empty() else ""


## Where [param entry] (a `set`, a `model` or a `thing`, as [param kind] says) was drawn before: the library's, else the latest of
## [param earlier] episodes' whose list [param list] has one of that name and those looks ([method same_looks]) - a model only
## where it was painted from the very sheet there is of it now ([param sheet], its digest; [constant SHEET_SIDE]). `{file,
## painted, by}`, null for none.
static func drawn_before(kind: String, list: String, entry: Dictionary, earlier: Array, sheet := "") -> Variant:
	var name := String(entry.get("name", ""))
	var looks := String(entry.get("looks", ""))
	var found := find(kind, name, looks)
	for ep: Episode in earlier if found.is_empty() else []:
		var those: Array = DataPath.record(ep.fact("played")).get(list, [])
		for i in those.size():
			var e: Dictionary = those[i]
			var step := "image:%s:%d" % [kind, i + 1]
			if found.is_empty() and String(e.get("name", "")).to_lower() == name.to_lower() \
				and same_looks(String(e.get("looks", "")), looks) and ep.has(step):
				found = {"file": ep.file_of(step), "painted": ep.painted_of(step), "by": "earlier night"}
	if found.is_empty() or kind == "model" and _side_of(String(found["painted"])) != sheet:
		return null
	return found


## Where the pose [param entry] names ({who, pose}) was drawn before, from the very model whose digest is [param model]: the
## library's, else the latest of [param earlier] episodes'. `{file, painted, by}`, null for none.
static func pose_before(entry: Dictionary, model: String, earlier: Array) -> Variant:
	var name := String(entry.get("who", ""))
	var pose := String(entry.get("pose", ""))
	if model.is_empty():
		return null
	var found := find_pose(name, pose, model)
	if not found.is_empty():
		return found
	for ep: Episode in earlier:
		var poses: Array = DataPath.record(ep.fact("played")).get("poses", [])
		for i in poses.size():
			var q: Dictionary = poses[i]
			var step := "image:pose:%d" % (i + 1)
			if String(q.get("who", "")).to_lower() == name.to_lower() and String(q.get("pose", "")) == pose and ep.has(step) \
					and ep.digest("image:model:%d" % int(ep.says("pose_model", i + 1))) == model:
				return {"file": ep.file_of(step), "painted": ep.painted_of(step), "by": "earlier night"}
	return null


## Beside a character's model as painted: the digest of the sheet its author painted of it, where it was painted from one.
const SHEET_SIDE := ".sheet"


static func _side_of(painted: String) -> String:
	var side := painted + SHEET_SIDE
	return FileAccess.get_file_as_string(side).strip_edges() if not painted.is_empty() and FileAccess.file_exists(side) else ""


## Set [param entry] drawn at [param file], kept so a later episode draws it the same. "" kept, or nothing is kept here; else why
## not.
static func keep_night_set(entry: Dictionary, file: String) -> String:
	return keep_set(String(entry.get("name", "")), String(entry.get("looks", "")), file) if Library.writable() else ""


## Character (or [param thing]) [param entry], drawn at [param file] from [param painted], kept with every one of [param poses]
## ({who, pose}) drawn of it so far ([param pose_files]: which one -> its path). "" kept, or nothing to keep; else why not.
static func keep_drawn(entry: Variant, file: String, painted: String, poses: Variant, pose_files: Dictionary,
	thing: bool) -> String:
	if not Library.writable() or not (entry is Dictionary) or not FileAccess.file_exists(file):
		return ""
	var of: Dictionary = entry
	var name := String(of.get("name", ""))
	var drawn := {}
	for i in (poses as Array).size() if poses is Array else 0:
		var q: Dictionary = poses[i]
		if String(q.get("who", "")).to_lower() == name.to_lower() and FileAccess.file_exists(String(pose_files.get(i + 1, ""))):
			drawn[String(q.get("pose", ""))] = pose_files[i + 1]
	return keep_character(name, String(of.get("looks", "")), float(of.get("height", 170.0)), file, painted, drawn, thing)
