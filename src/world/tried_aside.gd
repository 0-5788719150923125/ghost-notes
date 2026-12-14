extends StoodAside
class_name TriedAside

## TriedAside - files tried before they are kept: written in a folder of their own, beside copies of what they are read with, a
## format stood over that folder to one side ([StoodAside]) and looked at ([method seen]). What a file comes to is the format's
## own answer, as it will play. The format is a key or a definition; what its document says is worked out of the folder by whoever
## opens this (`says`).
##
## Files that only change what a part can take up as it stands are not stood again: the part says how (`rework_aside(changed, was,
## now)`: the names that differ, what the files were and are; a callable for a worker, an invalid one where it must be stood).
##
## Test: tests/world/tried_aside_unit.gd (its files), tests/world/table_thread_check.gd (an episode's set, and a shelf that is no
## episode).

var folder := ""
var _of: Variant
var _says: Callable
var _shared := {}
var _was := {}                   # what stands was stood from: a file's name -> its text
var _told := Told.new()


## [param of] the format, [param says] `(folder: String) -> Dictionary` its document, [param dir] the folder, and [param shared]
## what is read beside what is tried: `{from: a folder, files: [names]}`.
func _init(of: Variant, says: Callable, dir: String, shared := {}) -> void:
	_of = of
	_says = says
	folder = dir
	_shared = shared


## Look [param name] ([method StoodAside.look]) with [param args] at the format stood over [param files]: `{image, ...}` or
## `{error}`.
func seen(name: String, files: Dictionary, args := {}) -> Dictionary:
	var err := await try(files)
	return await look(name, args) if err.is_empty() else {"error": err}


## The format stood over [param files] (a name -> what it holds, null for one that is not there); "" once it stands, else why not.
func try(files: Dictionary) -> String:
	if not can_stand():
		return Rules.say(WORDS + "fault_unstood", {"see": PropStudio.can_see()})
	var now := {}
	var err := write(files, now)
	if not err.is_empty():
		return err
	var work := _reworked(now)
	if work.is_valid():
		err = await again(work, "what is tried")
	else:
		_told = Told.new()
		_told.document = _says.call(folder)
		err = await stand(_of, _told)
	_was = now if err.is_empty() else {}
	return err


## [param files] written in the folder beside what is shared, their text in [param texts]; "" or why not.
func write(files: Dictionary, texts := {}) -> String:
	_share()
	for name: String in files:
		var path := folder.path_join(name)
		if files[name] == null:
			if FileAccess.file_exists(path):
				Files.remove(path)
			continue
		texts[name] = JSON.stringify(files[name], "\t")
		var err := Files.write_text(path, texts[name])
		if not err.is_empty():
			return err
	return ""


# How a part takes up [param now] as it stands, an invalid callable where none can.
func _reworked(now: Dictionary) -> Callable:
	if not stands() or _was.is_empty():
		return Callable()
	var names := now.merged(_was).keys()
	var changed := names.filter(func(n: String) -> bool: return now.get(n) != _was.get(n))
	for p in format.parts:
		if p.has_method(&"rework_aside"):
			var got: Callable = p.call(&"rework_aside", changed, _was, now)
			if got.is_valid():
				return got
	return Callable()


# What is read beside it, copied again where it changed (it may still be being made) and taken away where it went.
func _share() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in _shared.get("files", []):
		var src := String(_shared["from"]).path_join(name)
		var dst := folder.path_join(name)
		if FileAccess.file_exists(src):
			if not FileAccess.file_exists(dst) or FileAccess.get_modified_time(src) > FileAccess.get_modified_time(dst):
				Files.copy(src, dst)
		elif FileAccess.file_exists(dst):
			Files.remove(dst)


## Look [param name] at [param files] on [param tried], with [param args] ([method seen]), as a toolset's row asks for it.
static func looked(tried: TriedAside, files: Dictionary, name: String, args := {}) -> Dictionary:
	return await tried.seen(name, files, args)
