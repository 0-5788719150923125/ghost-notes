extends RefCounted
class_name FolderRead

## FolderRead - the files of one folder as they were read: whoever makes something of them asks here for each ([method json], or
## [method took] for one it reads itself), is told when one changes ([method watch]), and can ask whether what it made is still of
## them as they are ([method stale]). A file is told by its time and its size - and by what is in it, where it was read within
## [constant FileWatch.FRESH_S] of being written, when neither need move - and one that is not there is as good as any other: it
## is changed when it comes. Any thread reads; [method watch] is the main thread's.
##
## Test: tests/platform/folder_read_unit.gd.

## The folder read ("" for none).
var dir := ""
var _read: Dictionary[String, String] = {}      # a file's name -> its stamp as it was read
var _fresh: Dictionary[String, String] = {}     # ...and its digest, where it was just written
var _watched: Dictionary[String, bool] = {}     # the paths watched


## File [param name] as JSON holds it, as it is now; null where it is not there or says nothing.
func json(name: String) -> Variant:
	took(name)
	if _read[name].is_empty():
		return null
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(path_of(name))) == OK else null


## ...as a map, {} where it is none.
func map(name: String) -> Dictionary:
	var got: Variant = json(name)
	return got if got is Dictionary else {}


## File [param name] taken as it is now, read by whoever asks: its path.
func took(name: String) -> String:
	var path := path_of(name)
	_read[name] = _stamp(name)
	_fresh.erase(name)
	if not _read[name].is_empty() and Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(path)) \
		< FileWatch.FRESH_S:
		_fresh[name] = FileAccess.get_md5(path)
	return path


func path_of(name: String) -> String:
	return dir.path_join(name)


## Whether any of [param names] is other than it was when it was last read: never read, changed since, come or gone.
func stale(names: PackedStringArray) -> bool:
	for name in names:
		if not _read.has(name) or _read[name] != _stamp(name) or _fresh.has(name) and _fresh[name] \
			!= FileAccess.get_md5(path_of(name)):
			return true
	return false


## Nothing read: every file is stale.
func forget() -> void:
	_read = {}
	_fresh = {}


## [param on_change] (`(path: String) -> void`) called for [param owner] whenever one of [param names] in folder [param of]
## changes from now ([FileWatch]), and for none of another folder's.
func watch(of: String, names: PackedStringArray, owner: Object, on_change: Callable) -> void:
	dir = of
	var want: Dictionary[String, bool] = {}
	if not of.is_empty():
		for name in names:
			want[path_of(name)] = true
	for path: String in _watched.keys():
		if not want.has(path):
			FileWatch.unwatch(path, owner)
	for path in want:
		if not _watched.has(path):
			FileWatch.watch(path, owner, on_change)
	_watched = want


func _stamp(name: String) -> String:
	var path := path_of(name)
	return "%d|%d" % [FileAccess.get_modified_time(path), FileAccess.get_size(path)] if not dir.is_empty() \
		and FileAccess.file_exists(path) else ""
