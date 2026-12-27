extends RefCounted
class_name CodeStamp

## CodeStamp - the code and data that make a thing, as one digest: what a kept thing's key holds so that a changed script, shader
## or file of data/ never opens an old one ([KeptStages]).
##
##   static var code := CodeStamp.new(SCRIPT, ["Maker", "Rows"], ["Card"])
##   code.now()          # "" where it cannot be told which code this process runs
##
## IT IS THE CODE THIS PROCESS RUNS, not what the disk has by now: asked for once its scripts are loaded, it stands for them
## however often they are saved after ([method now]), so an app open over a tree being worked in goes on opening and keeping what
## it makes. A process that will ask for it does so early ([method CityStages.hold]): a file changed before that is not known to
## be the one loaded. A row of data/ or a shader is read when it is needed, so one changed since leaves the stamp in doubt.
##
## It holds the script it begins at and every one that script names, and so on down through those of `src/core/` and
## `src/geometry/` and the makers it is told of: one of any other class is held itself, and nothing it names. So a script a maker
## begins to name is in it at once, by itself; make it a maker too where what it names in turn shapes the thing. `beside` are
## classes that shape nothing of it and are left out. With each script go the shaders and fonts it names by path, what a shader
## includes, and every file of each kind of data/ it reads by name.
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
var _lock := Mutex.new()
var _stamp := ""
var _loose := PackedStringArray()     # those not loaded when it was worked: one changed since is in doubt
var _doubted := false


func _init(from: String, makers: Array, beside: Array) -> void:
	_from = from
	_makers = makers
	_beside = beside


## The digest of the code this process runs; "" where it is in doubt: one of its files changed between this process's start and
## the first asking, or one not loaded by then has changed since. Any thread.
func now() -> String:
	_lock.lock()
	if _stamp.is_empty():
		var files := files_of(_from, _makers, _beside)
		_loose = loose_of(files)
		_stamp = digest_of(files)
		_doubted = changed_since(files, _began())
	var out := _stamp
	var loose := _loose
	var doubted := _doubted
	_lock.unlock()
	return out if not doubted and not changed_since(loose, _began()) else ""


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
		var bytes := said(FileAccess.get_file_as_string(path)).to_utf8_buffer() if path.ends_with(".gd") \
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
		var text := comments.sub(FileAccess.get_file_as_string(path), "", true)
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
