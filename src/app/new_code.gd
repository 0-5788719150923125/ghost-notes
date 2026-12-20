extends Node
class_name NewCode

## NewCode - changed code noticed by the app that is open, and taken up by itself: once nobody has touched the checkout for
## [constant STILL_S], and no more often than [constant APART_S], a copy of it is made and checked (scripts/steady.sh: what
## differs from the last, and what reads it), and [Successor] puts a Ghost Notes run from that copy in this one's place at a quiet
## moment. A button somebody adds is there a few minutes later, the app never closed.
##
## What is compared is the code this one runs with the checkout's ([method look]), by what it says and not by when it was written:
## a comment wrapped or a file laid out again by a launch's own upkeep ([AutoDocs]) is no new code. Code that does not pass is
## told of in `user://logs/steady.log` and tried no more until it changes again.
##
## Only in a checkout, in the window a person has open, where steady.sh can run (Linux); never beside an export, whose graphics
## card it would share.
##
## Test: tests/app/new_code_check.gd.

const COPIER := "scripts/steady.sh"
const FOLDERS := ["src", "scenes", "shaders", "rules", "hosts", "data"]
const KINDS := ["gd", "gdshader", "gdshaderinc", "tscn", "json", "yml", "yaml", "md", "py"]
## Written by the app's own upkeep from the code.
const MADE := ["data/defaults.yaml", "data/build_info.json"]
## Seconds between looks at the checkout, and how long it is to be left alone.
const LOOK_S := 5.0
const STILL_S := 30.0
## ...and the least between two copies, or since this app began: each is a minute of a processor others are using, making the show
## again. F5 waits for none of it.
const APART_S := 300.0

## Why the place could not be taken now, "" when it may ([Successor]).
var held := Callable()
## The checkout looked at, and the code this app runs.
var checkout := ""
var running := ""
## The seconds between two copies; a test's own.
var apart := APART_S
## What makes the copy, started as a program: its process.
var copy := _copy

var _mine := ""                  # the digest of the code running
var _files := {}                 # the checkout's, path -> [modified, size, what it says]
var _last := ""                  # the digest at the last look, and since when it stands
var _since := 0
var _tried := ""                 # the digest last copied
var _pid := 0
var _looking := false
var _opened := Time.get_ticks_msec()
var _ended := 0

## When the copy being made was begun (msec), 0 for none.
var began := 0

## Whether this session looks for new code at all.
static func wanted() -> bool:
	return OS.has_feature("editor") and OS.get_name() == "Linux" and DisplayServer.get_name() != "headless" \
		and not Boot.handheld() and not Settings.is_read_only() and FileAccess.file_exists(Boot.checkout().path_join(COPIER))


func _ready() -> void:
	if checkout.is_empty():
		checkout = Boot.checkout()
		running = Boot.project_dir()
	var opened := Time.get_unix_time_from_system() - Time.get_ticks_msec() * 0.001
	var mine: Dictionary = await Workers.away(look.bind(running, {}), "the code running", {})
	if running.simplify_path() == checkout.simplify_path():
		# (a file written since this began is not what it runs)
		for path: String in mine:
			if int(mine[path][0]) >= int(opened):
				mine[path][2] = 0
		_files = mine.duplicate(true)
		for path: String in _files:
			if int(_files[path][2]) == 0:
				_files[path][0] = 0
	_mine = digest(mine)
	var every := Timer.new()
	every.wait_time = LOOK_S
	every.autostart = true
	every.timeout.connect(_look)
	add_child(every)


func _exit_tree() -> void:
	Subprocess.stop(_pid)


## Whether a copy is being made.
func copying() -> bool:
	return Subprocess.alive(_pid)


## Whether a copy ended so lately that word of it may still come.
func just_ended() -> bool:
	if copying():
		_ended = 0
		return false
	if _ended == 0:
		_ended = Time.get_ticks_msec()
	return began > 0 and Time.get_ticks_msec() - _ended < 3000


## A copy made now, without waiting for the checkout to be left alone: whether it holds anything this app does not run.
func take_up() -> bool:
	while _mine.is_empty() or _looking:
		await get_tree().process_frame
	if copying():
		return true
	_files = await Workers.away(look.bind(checkout, _files), "the checkout's code", _files)
	var now := digest(_files)
	if now == _mine:
		return false
	_begin(now)
	return true


func _begin(now: String) -> void:
	_tried = now
	began = Time.get_ticks_msec()
	_ended = 0
	_pid = int(copy.call())
	print("ghost: new code - a copy is being made and checked")


func _look() -> void:
	if copying() or _looking or _mine.is_empty():
		return
	_looking = true
	_files = await Workers.away(look.bind(checkout, _files), "the checkout's code", _files)
	_looking = false
	if not is_inside_tree() or copying():
		return
	var now := digest(_files)
	if now != _last:
		_last = now
		_since = Time.get_ticks_msec()
		return
	if now == _mine or now == _tried or Time.get_ticks_msec() - _since < int(STILL_S * 1000.0):
		return
	if Time.get_ticks_msec() - maxi(began, _opened) < int(apart * 1000.0):
		return
	if held.is_valid() and not String(held.call()).is_empty():
		return
	_begin(now)


func _copy() -> int:
	return Subprocess.start_logged("bash", PackedStringArray([checkout.path_join(COPIER)]), "user://logs/steady.log", "steady")


## The code in folder [param root], as path -> [modified, size, what it says as one number]: read again only where a file is not
## as [param known] has it. For a worker.
static func look(root: String, known: Dictionary) -> Dictionary:
	var out := {}
	var dirs := PackedStringArray(FOLDERS)
	while not dirs.is_empty():
		var dir := dirs[-1]
		dirs.remove_at(dirs.size() - 1)
		var full := root.path_join(dir)
		for d in DirAccess.get_directories_at(full):
			dirs.append(dir.path_join(d))
		for f in DirAccess.get_files_at(full):
			var path := dir.path_join(f)
			if not KINDS.has(f.get_extension()) or MADE.has(path):
				continue
			var at := full.path_join(f)
			var when := FileAccess.get_modified_time(at)
			var size := FileAccess.get_size(at)
			var was: Array = known.get(path, [])
			out[path] = was if not was.is_empty() and was[0] == when and was[1] == size \
				else [when, size, said(FileAccess.get_file_as_string(at))]
	return out


## What [param text] says as one number, however its lines are broken.
static func said(text: String) -> int:
	for c: String in ["\n", "\t", "\r", " ", "#", "\\"]:
		text = text.replace(c, "")
	return text.hash()


## Files [param files] ([method look]) as one digest of what they say.
static func digest(files: Dictionary) -> String:
	var paths := files.keys()
	paths.sort()
	var lines := PackedStringArray()
	for path: String in paths:
		lines.append("%s %d" % [path, files[path][2]])
	return "\n".join(lines).sha256_text()
