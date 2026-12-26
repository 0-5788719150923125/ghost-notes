extends RefCounted
class_name Files

## Files - THE ONE PLACE A FILE IS WRITTEN. What is kept on the disk is written whole or not at all: made in a part beside it, its
## own to this process and this write, then moved into place ([method write_text], [method write_json], [method write_bytes],
## [method write_with], [method write_private], [method save_image], [method save_wav], [method save_config], [method copy];
## [method put_in_place] for a part another program wrote), so a crash mid-write never leaves half a file where a whole one was,
## and two writers never share a part. What is written as it goes - a log, a stream a program reads while it grows, a file
## appended to - is opened by [method stream], and a file changed where it stands (a header written last) by [method patch].
## `docs.py --check` fails a file opened for writing, a picture, a sound or a config saved, a file copied, or a part moved into
## place anywhere else. A path may be `user://`, `res://` or absolute. Since every write lands here, so does knowing when a file
## read often must be read again ([method held]).
##
## TEXT IS KEPT ONE WAY ON EVERY MACHINE ([method plain]): UTF-8 with no byte-order mark, each line ended by LF alone. Whoever
## wants to know of each file written, whatever wrote it, is told through [member landed] (the history, [History]).
##
## IT IS THE ONE PLACE A FILE IS TAKEN AWAY too ([method remove], [method remove_tree], [method trash]; `docs.py --check` fails
## `DirAccess.remove_absolute` or `OS.move_to_trash` anywhere else), so one guard says what never goes ([method unremovable]):
## the root of anything, and in a test's launch whatever is not the test's own.
##
## Test: tests/core/files_check.gd.

## The owner's alone: to read and write a file, and to enter a folder ([method write_private]).
const OWNER_FILE := FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
const OWNER_DIR := OWNER_FILE | FileAccess.UNIX_EXECUTE_OWNER

## Told of every file written whole, once it is in place: `(full: String) -> void`, the file's absolute path. CALLED ON THE THREAD
## THAT WROTE IT, so it only notes the path; unset, nobody is told.
static var landed := Callable()

static var _parts := 0
static var _parts_lock := Mutex.new()

## A FILE READ OFTEN IS READ ONCE ([method held]): what a reader answered for a file, held until the file changes - written
## through this part (every write lands here), or its modified time or size not what they were (another program's). A file changed
## in the last [constant HELD_FRESH_S] seconds is read again each time: a modified time is whole seconds. Past [constant
## HELD_MOST] files held, all are let go.
const HELD_FRESH_S := 2.0
const HELD_MOST := 512
static var _held := {}           # "path|reader" -> [modified time, size, writes, what the reader answered]
static var _writes := {}         # absolute path -> how many times this process has written it
static var _written := 0         # ...and any file at all
static var _held_lock := Mutex.new()


## The folder under [param root] that keeps what is made for the note at [param note], absolute: named after the note's file,
## told apart from another of that name by its path. "" for a note with no file.
static func note_folder(root: String, note: String) -> String:
	if note.is_empty():
		return ""
	var abs := ProjectSettings.globalize_path(note)
	var base := abs.get_file().get_basename().strip_edges().to_lower().replace(" ", "-").validate_filename()
	return ProjectSettings.globalize_path(root.path_join("%s-%s" % [base, abs.md5_text().substr(0, 8)]))


## Whether [param a] and [param b], two answers of [method held] (or of what reads through it), are the same: the very same
## object while the file has not changed, or both empty (no file gives a new empty one each time). Never compares them whole.
static func same_held(a: Dictionary, b: Dictionary) -> bool:
	return is_same(a, b) or a.is_empty() and b.is_empty()


## What [param read] (`(path) -> Variant`, a named function: its name keys what is held) answers for the file at [param path],
## read once and held until the file changes ([constant HELD_FRESH_S]); read every time where the file is missing. What is held is
## SHARED: a caller that would change it duplicates it first. While a look is open ([Glance]) the disk is asked once of each file,
## and again after any write of this process.
static func held(path: String, read: Callable) -> Variant:
	if not Glance.is_open():
		return _held_now(path, read)
	return Glance.once([&"held", path, read.get_object_id(), read.get_method(), _written], _held_now.bind(path, read))


static func _held_now(path: String, read: Callable) -> Variant:
	var full := ProjectSettings.globalize_path(path)
	if path.is_empty() or not FileAccess.file_exists(full):
		return read.call(path)
	var mt := FileAccess.get_modified_time(full)
	var size := FileAccess.get_size(full)
	var key := "%s|%d|%s" % [full, read.get_object_id(), read.get_method()]
	_held_lock.lock()
	var c: Array = _held.get(key, [])
	var writes := int(_writes.get(full, 0))
	_held_lock.unlock()
	if _stands(c, mt, size, writes):
		return c[3]
	var v: Variant = read.call(path)
	_held_lock.lock()
	if _held.size() >= HELD_MOST:
		_held.clear()
	_held[key] = [mt, size, writes, v]
	_held_lock.unlock()
	return v


static func _stands(c: Array, mt: int, size: int, writes: int) -> bool:
	return c.size() == 4 and int(c[0]) == mt and int(c[1]) == size and int(c[2]) == writes \
		and Time.get_unix_time_from_system() - float(mt) > HELD_FRESH_S


## Whether [method held] would answer [param path] by [param read] with what it holds, reading nothing: for a long reading that is
## then sent to a worker.
static func is_held(path: String, read: Callable) -> bool:
	var full := ProjectSettings.globalize_path(path)
	if path.is_empty() or not FileAccess.file_exists(full):
		return false
	_held_lock.lock()
	var c: Array = _held.get("%s|%d|%s" % [full, read.get_object_id(), read.get_method()], [])
	var writes := int(_writes.get(full, 0))
	_held_lock.unlock()
	return _stands(c, FileAccess.get_modified_time(full), FileAccess.get_size(full), writes)


## What the JSON file at [param path] says, read once and held until it changes ([method held]): SHARED, never changed by who
## asks.
static func json(path: String) -> Variant:
	return held(path, _parsed)


static func _parsed(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


## The Settings autoload, found by its node so a script naming it compiles where no autoload is up (a bare `--script` run's
## first lines); null there. Held once known ([method know_settings]): a worker may not look a node up in the tree, so one asks
## the held node and never the tree.
static func settings() -> Node:
	if is_instance_valid(_settings):
		return _settings
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return null
	var tree := Engine.get_main_loop() as SceneTree
	_settings = tree.root.get_node_or_null("Settings") if tree != null and tree.root != null else null
	return _settings


static var _settings: Node = null


## [param node] is the Settings autoload, held for [method settings] (called by it as it enters the tree).
static func know_settings(node: Node) -> void:
	_settings = node


## Whether this process may write the author's things: where the Settings autoload runs, it is no read-only session (a render, a
## test probe); a process without it (a script run on its own) may not.
static func authors_writable() -> bool:
	var s := settings()
	return s != null and not bool(s.call("is_read_only"))


## Whether this process may keep what it makes out of the author's things - a world stood, a sentence said, a sound placed - each
## under what it was made from, so any process finds the same: one that may write theirs, and the stage process, which writes
## nothing else ([method Settings.keeps_made]).
static func made_writable() -> bool:
	var s := settings()
	return s != null and bool(s.call("keeps_made"))


## The file at [param full] (absolute) is being written: what is held of it is read again ([method held]).
static func _wrote(full: String) -> void:
	_held_lock.lock()
	_writes[full] = int(_writes.get(full, 0)) + 1
	_written += 1
	_held_lock.unlock()


## [param text] as text is kept: no byte-order mark, its lines ended by LF alone.
static func plain(text: String) -> String:
	var out := text.trim_prefix("\uFEFF")
	return out.replace("\r\n", "\n").replace("\r", "\n") if out.contains("\r") else out


## [param words] kept at [param path] as text is ([method plain]), its folder made where it is missing; [param read_back], read
## back and found as written before it replaces what stood (a note's words). "" done, else why not.
static func write_text(path: String, words: String, read_back := false) -> String:
	var text := plain(words)
	var fill := func(f: FileAccess) -> String:
		f.store_string(text)
		return ""
	var check := Callable()
	if read_back:
		check = func(part: String) -> String:
			return "" if FileAccess.get_file_as_string(part) == text \
				else "%s did not read back as written: what stood is untouched" % path.get_file()
	return write_with(path, fill, check)


## [param text] kept at [param path] for its owner alone (a credential): its folder and its part made the owner's before a byte of
## it is written. "" done, else why not.
static func write_private(path: String, text: String) -> String:
	var full := _made_room(path)
	if not DirAccess.dir_exists_absolute(full.get_base_dir()):
		return "could not make the folder %s" % full.get_base_dir()
	FileAccess.set_unix_permissions(full.get_base_dir(), OWNER_DIR)
	return write_with(full, func(f: FileAccess) -> String:
		FileAccess.set_unix_permissions(f.get_path_absolute(), OWNER_FILE)
		f.store_string(text)
		return "")


## [param data] kept at [param path] as JSON, each level indented by [param indent] ([method write_text]): "" done, else why not.
static func write_json(path: String, data: Variant, indent := "\t") -> String:
	return write_text(path, JSON.stringify(data, indent))


## [param bytes] kept at [param path] ([method write_text]): "" done, else why not.
static func write_bytes(path: String, bytes: PackedByteArray) -> String:
	return write_with(path, func(f: FileAccess) -> String:
		f.store_buffer(bytes)
		return "")


## A file kept at [param path] as [param fill] writes it (`func(f: FileAccess) -> String`, "" once written, else why not), and as
## [param check] finds the part once closed (`func(part: String) -> String`, the same): put in place once both say "", and nothing
## left where either says why. "" done, else why not.
static func write_with(path: String, fill: Callable, check := Callable()) -> String:
	var full := _made_room(path)
	var part := part_of(full)
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return "could not write " + path
	var err := String(fill.call(f))
	f.close()
	if err.is_empty() and check.is_valid():
		err = String(check.call(part))
	if not err.is_empty():
		DirAccess.remove_absolute(part)
		return err
	return put_in_place(part, full)


## [param img] kept at [param path], whole, as its extension names it: `jpg`/`jpeg` and `webp` at [param quality] (0-1; a `webp`
## at 1 lossless), `exr`, else PNG. "" done, else why not.
static func save_image(img: Image, path: String, quality := 0.9) -> String:
	if img == null or img.is_empty():
		return "no picture to keep at " + path
	var full := _made_room(path)
	var part := part_of(full)
	var e := OK
	match full.get_extension().to_lower():
		"jpg", "jpeg":
			e = img.save_jpg(part, quality)
		"webp":
			e = img.save_webp(part, quality < 1.0, quality)
		"exr":
			e = img.save_exr(part)
		_:
			e = img.save_png(part)
	if e != OK:
		DirAccess.remove_absolute(part)
		return "could not keep %s (%s)" % [path, error_string(e)]
	return put_in_place(part, full)


## [param wav] (16-bit PCM, mono or stereo) kept at [param path] as a WAV, whole. "" done, else why not.
static func save_wav(wav: AudioStreamWAV, path: String) -> String:
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return "only a 16-bit sound is kept at " + path
	var bytes := wav.data
	var ch := 2 if wav.stereo else 1
	var rate := wav.mix_rate
	return write_with(path, func(f: FileAccess) -> String:
		f.store_buffer("RIFF".to_ascii_buffer())
		f.store_32(36 + bytes.size())
		f.store_buffer("WAVEfmt ".to_ascii_buffer())
		f.store_32(16)
		f.store_16(1)                  # PCM
		f.store_16(ch)
		f.store_32(rate)
		f.store_32(rate * 2 * ch)      # bytes a second
		f.store_16(2 * ch)             # bytes a frame
		f.store_16(16)
		f.store_buffer("data".to_ascii_buffer())
		f.store_32(bytes.size())
		f.store_buffer(bytes)
		return "")


## The file at [param from] copied whole to [param path], its permissions [param chmod] where it says (a program's). "" done, else
## why not.
static func copy(from: String, path: String, chmod := -1) -> String:
	var full := _made_room(path)
	var part := part_of(full)
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(from), part, chmod) != OK:
		DirAccess.remove_absolute(part)
		return "could not copy %s to %s" % [from, path]
	return put_in_place(part, full)


## [param cfg] kept at [param path] whole ([method write_text]). "" done, else why not.
static func save_config(cfg: ConfigFile, path: String) -> String:
	return write_text(path, cfg.encode_to_text())


## [param part], written whole by another program or call, moved into place at [param path] over what stood there; where it cannot
## be, the part goes. "" done, else why not.
static func put_in_place(part: String, path: String) -> String:
	var from := ProjectSettings.globalize_path(part)
	_wrote(ProjectSettings.globalize_path(path))
	if DirAccess.rename_absolute(from, ProjectSettings.globalize_path(path)) == OK:
		if landed.is_valid():
			landed.call(ProjectSettings.globalize_path(path).simplify_path())
		return ""
	DirAccess.remove_absolute(from)
	return "could not move %s into place" % path


## Where a write to [param path] is made before it is put in place: beside it, its own to this process and this write (a name
## ending `.part`, which a folder's sweep may clear).
static func part_of(path: String) -> String:
	_parts_lock.lock()
	_parts += 1
	var n := _parts
	_parts_lock.unlock()
	return "%s.%d-%d.part" % [ProjectSettings.globalize_path(path), OS.get_process_id(), n]


## A file written as it goes, opened at [param path] (its folder made): a log, a stream another program reads while it grows, or,
## [param append], one added to at its end. Never put in place: what reads it reads it as it stands. null where it cannot be
## opened.
static func stream(path: String, append := false) -> FileAccess:
	var full := _made_room(path)
	_wrote(full)
	if append and FileAccess.file_exists(full):
		var f := FileAccess.open(full, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
		return f
	return FileAccess.open(full, FileAccess.WRITE)


## The file at [param path] opened to change it where it stands (a header written once what follows it is known), at its start.
## null where it is not there or cannot be opened.
static func patch(path: String) -> FileAccess:
	_wrote(ProjectSettings.globalize_path(path))
	return FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ_WRITE) if FileAccess.file_exists(path) else null


## Words a test's own entry of `user://` is named with ([method unremovable]): it is named for its test.
const TEST_WORDS := ["check", "unit", "probe", "test"]
## The window a render boots into, written beside the project for its run and taken away after: a test of an export's size writes
## and takes it away as the export does.
const RENDER_OVERRIDE := "res://override.cfg"


## The file (or empty folder) at [param path] taken away. "" once nothing is there (nor was), else why not ([method unremovable]).
static func remove(path: String) -> String:
	var full := ProjectSettings.globalize_path(path).simplify_path()
	var why := _refused(full)
	return why if not why.is_empty() else _gone(full)


## The folder at [param dir] taken away with everything in it, a link inside taken as a link, never followed (a file at [param
## dir] goes as [method remove] takes it). "" once nothing is there (nor was), else why not ([method unremovable]).
static func remove_tree(dir: String) -> String:
	var full := ProjectSettings.globalize_path(dir).simplify_path()
	var why := _refused(full)
	if not why.is_empty():
		return why
	return _emptied(full) if DirAccess.dir_exists_absolute(full) and not _is_link(full) else _gone(full)


## The file or folder at [param from] moved to [param to] (its folder made), where nothing stands yet: refused where [param from]
## may not be taken away ([method unremovable]). "" done, else why not.
static func move(from: String, to: String) -> String:
	var full := ProjectSettings.globalize_path(from).simplify_path()
	var why := _refused(full)
	if not why.is_empty():
		return why
	var dest := _made_room(to)
	if FileAccess.file_exists(dest) or DirAccess.dir_exists_absolute(dest):
		return "%s is there already" % to
	_wrote(dest)
	var err := DirAccess.rename_absolute(full, dest)
	return "" if err == OK else "could not move %s to %s (%s)" % [from, to, error_string(err)]


## The file or folder at [param path] moved to the system's trash, so a mistaken yes is a trip there rather than a loss. A test
## never fills the author's trash: it is refused in a test's launch. "" done, else why not ([method unremovable]).
static func trash(path: String) -> String:
	var full := ProjectSettings.globalize_path(path).simplify_path()
	var why := _refused(full)
	if why.is_empty() and is_probe_launch(OS.get_cmdline_args()):
		why = "a test never fills the author's trash"
		push_error("ghost: Files will not trash %s: %s" % [path, why])
	if not why.is_empty():
		return why
	var err := OS.move_to_trash(full)
	return "" if err == OK else "could not move %s to the trash (%s)" % [path, error_string(err)]


## Why the file or folder at [param path] may not be taken away, "" where it may. Never the root of anything: a path of no folder
## below a filesystem's root, a folder holding home, the user data folder, the system's temp folder or the repo (or its `dist/`),
## and no folder directly in `user://` (each holds all of one kind of thing: the notes, the episodes). In a test's launch,
## [param test], only a test's own: what is under the system's temp folder (a `DirAccess.create_temp` folder among it), under the
## repo's `dist/`, in an entry of `user://` named for its test ([constant TEST_WORDS]: a seam's root set aside, its scratch), or
## a render's [constant RENDER_OVERRIDE].
static func unremovable(path: String, test: bool) -> String:
	var full := ProjectSettings.globalize_path(path).simplify_path()
	if full.count("/") < 2:
		return "it is a filesystem's root, or a folder right under one"
	var user := OS.get_user_data_dir()
	var temp := OS.get_temp_dir().simplify_path()
	var dist := ProjectSettings.globalize_path("res://dist").simplify_path()
	for top: String in [OS.get_environment("HOME"), user, temp, ProjectSettings.globalize_path("res://").simplify_path(), dist]:
		if not top.is_empty() and (top + "/").begins_with(full + "/"):
			return "it holds %s" % top
	var in_user := full.trim_prefix(user + "/").get_slice("/", 0) if full.begins_with(user + "/") else ""
	var named_for_a_test := TEST_WORDS.any(func(w: String) -> bool: return in_user.contains(w))
	if full.get_base_dir() == user and DirAccess.dir_exists_absolute(full) and not (test and named_for_a_test):
		return "it holds all of one kind of thing"
	var a_render := full == ProjectSettings.globalize_path(RENDER_OVERRIDE).simplify_path()
	if test and not (full.begins_with(temp + "/") or full.begins_with(dist + "/") or named_for_a_test or a_render):
		return "a test takes away only its own: under the system's temp folder, the repo's dist/, or a user:// entry named for it"
	return ""


## Whether this process is a test: booted at a scene under `res://tests/` (a probe; each run_boot_probe.sh run boots its own
## `tests/_probe_<pid>.tscn`), or running a script from tests/ with `--script` (a SceneTree gate) - read off [param args], the
## command line, so it is known before any autoload is up and on any thread.
static func is_probe_launch(args: PackedStringArray) -> bool:
	for i in args.size():
		var a := args[i]
		if a.begins_with("res://tests/") and a.ends_with(".tscn"):
			return true
		if a == "--script" and i + 1 < args.size() \
				and args[i + 1].trim_prefix("res://").begins_with("tests/"):
			return true
	return false


## [method unremovable] for this process, said once through push_error where it refuses.
static func _refused(full: String) -> String:
	var why := unremovable(full, is_probe_launch(OS.get_cmdline_args()))
	if not why.is_empty():
		push_error("ghost: Files will not take away %s: %s" % [full, why])
	return why


## [param full] (absolute) taken away: "" once nothing is there.
static func _gone(full: String) -> String:
	if not FileAccess.file_exists(full) and not DirAccess.dir_exists_absolute(full) and not _is_link(full):
		return ""
	_wrote(full)
	return "" if DirAccess.remove_absolute(full) == OK else "could not remove " + full


## Whether [param full] (absolute) is a link, a broken one too.
static func _is_link(full: String) -> bool:
	var d := DirAccess.open(full.get_base_dir())
	return d != null and d.is_link(full)


## Everything in the folder [param full] taken away, hidden ones too, then the folder: "" done, else the first that would not go.
static func _emptied(full: String) -> String:
	var d := DirAccess.open(full)
	if d == null:
		return "could not open " + full
	d.include_hidden = true
	var why := ""
	for name in d.get_directories():
		var p := full.path_join(name)
		var w := _gone(p) if d.is_link(name) else _emptied(p)
		why = why if not why.is_empty() else w
	for name in d.get_files():
		var w := _gone(full.path_join(name))
		why = why if not why.is_empty() else w
	return why if not why.is_empty() else _gone(full)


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


## Every `.json` file in [param dir] read by [param read] (`(path) -> Dictionary`, {} for one it cannot read), each with `file`,
## the path it is kept at: sorted by `name`, as a library lists what it keeps. [] where the folder is missing.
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


## [method entries] of [param dir], listed once and held until a `.json` file of the folder is made, removed or changes (each
## file's modified time, size and writes, as [method held] tells a change): THE SAME ARRAY WHILE NOTHING HAS, which is how its
## asker tells there is nothing to work out again. What is held is SHARED: an asker that would change it duplicates it first.
static func entries_held(dir: String, read: Callable) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return []
	var now := Time.get_unix_time_from_system()
	var stamp := PackedStringArray()
	var fresh := false
	_held_lock.lock()
	for fn in DirAccess.get_files_at(dir):
		if String(fn).ends_with(".json"):
			var full := dir.path_join(fn)
			var mt := FileAccess.get_modified_time(full)
			fresh = fresh or now - float(mt) <= HELD_FRESH_S
			stamp.append("%s|%d|%d|%d" % [fn, mt, FileAccess.get_size(full),
				int(_writes.get(ProjectSettings.globalize_path(full), 0))])
	var key := "%s|%d|%s" % [dir, read.get_object_id(), read.get_method()]
	var c: Array = _held_dirs.get(key, [])
	_held_lock.unlock()
	if c.size() == 2 and not fresh and (c[0] as PackedStringArray) == stamp:
		return c[1]
	var out := entries(dir, read)
	_held_lock.lock()
	_held_dirs[key] = [stamp, out]
	_held_lock.unlock()
	return out


static var _held_dirs := {}      # "folder|reader" -> [each file's stamp, its entries]


## [param path] made absolute, its folder made where it is missing.
static func _made_room(path: String) -> String:
	var full := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	return full
