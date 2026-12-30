extends RefCounted
class_name CodeStamp

## CodeStamp - the code and data that make a thing, as one digest: what a kept thing's key holds so that a changed script, shader
## or file of data/ never opens an old one ([KeptStages]).
##
##   static var code := CodeStamp.new(SCRIPT, ["Maker", "Rows"], ["Card"])
##   static var part := CodeStamp.new(SCRIPT, ["Maker", "Rows"], ["Card"], [["Maker", "_grown"]])     # one kind of its work
##   code.now()          # "" where it cannot be told which code this process runs
##
## IT IS THE CODE THIS PROCESS RUNS, not what the disk has by now: a script that is loaded is read as it was loaded ([method
## text_of]), however often its file is saved after, so an app open over a tree being worked in, or one that wraps its own scripts
## as it starts, goes on opening and keeping what it makes. What is not loaded yet, a shader and a row of data/ are read when they
## are needed: one that says another thing than it did at the first asking leaves the stamp in doubt.
##
## It holds the script it begins at and every one that script names, and so on down through those of `src/core/` and
## `src/geometry/` and the makers it is told of: one of any other class is held itself, and nothing it names. So a script a maker
## begins to name is in it at once, by itself; make it a maker too where what it names in turn shapes the thing. `beside` are
## classes that shape nothing of it and are left out. With each script go the shaders and fonts it names by path, what a shader
## includes, and every file of each kind of data/ it reads by name.
##
## WITH `roots` - the functions the making begins at, each `[class, function]` - of those files it holds only what they can come
## to ([CodeReach]), so a script changed where the making never goes leaves the stamp as it was. Each kind of work kept apart has
## a stamp of its own roots.
##
## A SCRIPT IS HELD BY WHAT IT DOES ([method said]): its comments and how its lines are broken are no part of it.
##
## To see which scripts a thing is made by, profile one being made (`scripts/profile.py --most 6000`).
##
## Test: tests/platform/code_stamp_unit.gd.

const BELOW := ["res://src/core/", "res://src/geometry/"]
## The scripts whose paths to files are no account of what they read: the loader of data/ and the table of the props' roles.
const LISTS := ["res://src/core/data.gd", "res://src/world/prop_makes.gd"]

var _from := ""
var _makers: Array = []
var _beside: Array = []
var _roots: Array = []
var _parts := {}                      # what it holds, by name -> its digest (with roots)
var _lock := Mutex.new()
var _stamp := ""
var _loose := {}                      # those not loaded when it was worked -> when their file was written, and what it says
var _doubted := false


func _init(from: String, makers: Array, beside: Array, roots: Array = []) -> void:
	_from = from
	_makers = makers
	_beside = beside
	_roots = roots


## The digest of the code this process runs; "" where it is in doubt: a file that is no script changed between this process's
## start and the first asking, or one not loaded by then says another thing since. Any thread.
func now() -> String:
	_lock.lock()
	if _stamp.is_empty():
		var files := files_of(_from, _makers, _beside)
		if _roots.is_empty() or files.is_empty():
			_stamp = digest_of(files)
		else:
			var reached := CodeReach.of(_roots, files)
			_doubted = reached.is_empty()
			if _doubted:
				push_warning("ghost: a stamp begins at a function that is not there: %s" % [_roots])
			else:
				files = reached["files"]
				_parts = parts_of(reached)
			_stamp = digest_of_parts(_parts)
		var loose := loose_of(files)
		_doubted = _doubted or changed_since(PackedStringArray(Array(loose).filter(func(f: String) -> bool:
			return not f.ends_with(".gd"))), _began())
		for path in loose:
			_loose[path] = [FileAccess.get_modified_time(path), _digest_of_file(path)]
	_doubted = _doubted or _says_another()
	var out := _stamp if not _doubted else ""
	_lock.unlock()
	return out


# Whether one of those not loaded at the first asking says another thing by now: a file saved as it was, or only wrapped, does
# not.
func _says_another() -> bool:
	for path: String in _loose:
		var was: Array = _loose[path]
		var when := FileAccess.get_modified_time(path)
		if when == int(was[0]):
			continue
		if _digest_of_file(path) != String(was[1]):
			return true
		was[0] = when
	return false


static func _digest_of_file(path: String) -> String:
	return said(FileAccess.get_file_as_string(path)).sha256_text() if path.ends_with(".gd") else FileAccess.get_sha256(path)


## The text of script [param path] as this process runs it: as it was loaded, or as its file is where it has not been.
static func text_of(path: String) -> String:
	var loaded := ResourceLoader.get_cached_ref(path) as Script if path.begins_with("res://") \
		and ResourceLoader.has_cached(path) else null
	return loaded.source_code if loaded != null and not loaded.source_code.is_empty() else FileAccess.get_file_as_string(path)


## With roots, each part of the code it holds ("Class.function", or a file's path) and its digest: what changed where the stamp
## did.
func parts() -> Dictionary:
	now()
	return _parts


## What [CodeReach] reached, [param reached], each part's digest by its name.
static func parts_of(reached: Dictionary) -> Dictionary:
	var out := {}
	for part: String in reached["parts"]:
		out[part] = String(reached["parts"][part]).sha256_text()
	for path: String in reached["files"]:
		if not path.ends_with(".gd"):
			out[path] = FileAccess.get_sha256(path)
	return out


static func digest_of_parts(parts: Dictionary) -> String:
	var names := parts.keys()
	names.sort()
	var lines := PackedStringArray([Engine.get_version_info()["string"]])
	for n: String in names:
		lines.append("%s %s" % [n, parts[n]])
	return "\n".join(lines).sha256_text()


static func _began() -> float:
	return Time.get_unix_time_from_system() - Time.get_ticks_msec() * 0.001


## Those of [param files] this process has not loaded: every one that is no script, and the scripts nothing has asked for yet.
static func loose_of(files: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for path in files:
		if not path.ends_with(".gd") or not ResourceLoader.has_cached(path):
			out.append(path)
	return out


## Whether one of [param files] was written at [param when] (seconds) or after, or in the second before.
static func changed_since(files: PackedStringArray, when: float) -> bool:
	for path in files:
		if FileAccess.get_modified_time(path) >= int(when) - 1:
			return true
	return false


## Files [param files] and the engine as one digest. With no script to read (a build that ships none), the program itself.
static func digest_of(files: PackedStringArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(String(Engine.get_version_info()["string"]).to_utf8_buffer())
	if files.is_empty():
		var exe := OS.get_executable_path()
		for path: String in [exe, exe.get_basename() + ".pck"]:
			ctx.update(("%s %d %d" % [path, FileAccess.get_modified_time(path), FileAccess.get_size(path)]).to_utf8_buffer())
	for path in files:
		var bytes := said(text_of(path)).to_utf8_buffer() if path.ends_with(".gd") \
			else FileAccess.get_file_as_bytes(path)
		ctx.update(("%s %d\n" % [path, bytes.size()]).to_utf8_buffer())
		if not bytes.is_empty():
			ctx.update(bytes)
	return ctx.finish().hex_encode()


## What script [param text] does, as it would stand with no comment of its own line, no blank line and no statement broken over
## several: a header written anew, or a file wrapped at a launch, is the code it was. How far a line is indented is kept.
static func said(text: String) -> String:
	if _carried == null:   # (the last one made: another thread asking meanwhile makes its own)
		_whole = RegEx.create_from_string("(?m)^[ \\t]*(?:##?(?: .*)?)?\\n")
		_opened = RegEx.create_from_string("([(\\[{])[ \\t]*\\n[ \\t]*")
		_listed = RegEx.create_from_string(",[ \\t]*\\n[ \\t]*")
		_carried = RegEx.create_from_string("[ \\t]*(?:\\\\\\n[ \\t]*|\\n[ \\t]*(?=(?:and|or|%|\\+|\\*|==|!=|<|>)[ \\t]))")
	var out := _whole.sub(text + "\n", "", true)
	out = _opened.sub(out, "$1", true)
	out = _listed.sub(out, ", ", true)
	return _carried.sub(out, " ", true)


static var _whole: RegEx = null
static var _opened: RegEx = null
static var _listed: RegEx = null
static var _carried: RegEx = null


## Every file it holds, in order.
static func files_of(from: String, makers: Array, beside: Array) -> PackedStringArray:
	var paths := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		paths[String(c["class"])] = String(c["path"])
	var down := {from: true}
	for n: String in makers:
		down[paths.get(n, "")] = true
	var skip := {}
	for n: String in beside:
		skip[paths.get(n, "")] = true
	var words := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]+\\b")
	var named := RegEx.create_from_string("res://(?:shaders|fonts|data)/[\\w/.-]+\\.\\w+")
	var rows := RegEx.create_from_string("Data\\.(?:read|keys)\\(\"(\\w+)\"")
	var comments := RegEx.create_from_string("(?m)^\\s*##?(?: .*)?$")
	var out := {}
	var left := PackedStringArray([from])
	while not left.is_empty():
		var path := left[left.size() - 1]
		left.remove_at(left.size() - 1)
		if out.has(path) or skip.has(path) or not FileAccess.file_exists(path):
			continue
		out[path] = true
		var script := path.ends_with(".gd")
		if script and not down.has(path) and not BELOW.any(func(b: String) -> bool: return path.begins_with(b)):
			continue
		if not script and not path.get_extension() in ["gdshader", "gdshaderinc"]:
			continue
		var text := comments.sub(text_of(path), "", true)
		if not LISTS.has(path):
			for m in named.search_all(text):
				left.append(m.get_string())
		if not script:
			continue
		for m in words.search_all(text):
			if paths.has(m.get_string()):
				left.append(String(paths[m.get_string()]))
		for m in rows.search_all(text):
			for k in Data.keys(m.get_string(1)):
				left.append(Data.path_of(m.get_string(1), k))
	var list := PackedStringArray(out.keys())
	list.sort()
	return list
