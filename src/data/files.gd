extends RefCounted
class_name Files

## Files - what is kept on the disk written whole or not at all, read back, and measured. A file is written to a `.part` beside it and
## moved into place ([method write_text]), so a crash mid-write never leaves half a file where a whole one was. A path may be
## `user://`, `res://` or absolute.
##
## Gate: tests/data/files_check.gd.


## [param text] kept at [param path], its folder made where it is missing: "" done, else why not.
static func write_text(path: String, text: String) -> String:
	var full := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var f := FileAccess.open(full + ".part", FileAccess.WRITE)
	if f == null:
		return "could not write " + path
	f.store_string(text)
	f.close()
	return "" if DirAccess.rename_absolute(full + ".part", full) == OK else "could not move %s into place" % path


## [param data] kept at [param path] as JSON, each level indented by [param indent] ([method write_text]): "" done, else why not.
static func write_json(path: String, data: Variant, indent := "\t") -> String:
	return write_text(path, JSON.stringify(data, indent))


## How many bytes the file at [param path] holds, -1 where there is none.
static func size_of(path: String) -> int:
	if path.is_empty() or not FileAccess.file_exists(path):
		return -1
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var n := f.get_length()
	f.close()
	return n


## Every `.json` file in [param dir] read by [param read] (`(path) -> Dictionary`, {} for one it cannot read), each with `file`, the
## path it is kept at: sorted by `name`, as a library lists what it keeps. [] where the folder is missing.
static func entries(dir: String, read: Callable) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for fn in DirAccess.get_files_at(dir):
		if String(fn).ends_with(".json"):
			var e: Dictionary = read.call(dir.path_join(fn))
			if not e.is_empty():
				e["file"] = dir.path_join(fn)
				out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("name", "")).naturalnocasecmp_to(String(b.get("name", ""))) < 0)
	return out
