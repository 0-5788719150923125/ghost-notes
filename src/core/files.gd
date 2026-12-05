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
## Test: tests/core/files_check.gd.

## The owner's alone: to read and write a file, and to enter a folder ([method write_private]).
const OWNER_FILE := FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
const OWNER_DIR := OWNER_FILE | FileAccess.UNIX_EXECUTE_OWNER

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
static var _held_lock := Mutex.new()


## What [param read] (`(path) -> Variant`, a named function: its name keys what is held) answers for the file at [param path],
## read once and held until the file changes ([constant HELD_FRESH_S]); read every time where the file is missing. What is held is
## SHARED: a caller that would change it duplicates it first.
static func held(path: String, read: Callable) -> Variant:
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
	if c.size() == 4 and int(c[0]) == mt and int(c[1]) == size and int(c[2]) == writes \
			and Time.get_unix_time_from_system() - float(mt) > HELD_FRESH_S:
		return c[3]
	var v: Variant = read.call(path)
	_held_lock.lock()
	if _held.size() >= HELD_MOST:
		_held.clear()
	_held[key] = [mt, size, writes, v]
	_held_lock.unlock()
	return v


## The Settings autoload, found by its node so a script naming it compiles where no autoload is up (a bare `--script` run's
## first lines); null there.
static func settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Settings") if tree != null and tree.root != null else null


## Whether this process may write the author's things: where the Settings autoload runs, it is no read-only session (a render, a
## test probe); a process without it (a script run on its own) may not.
static func authors_writable() -> bool:
	var s := settings()
	return s != null and not bool(s.call("is_read_only"))


## The file at [param full] (absolute) is being written: what is held of it is read again ([method held]).
static func _wrote(full: String) -> void:
	_held_lock.lock()
	_writes[full] = int(_writes.get(full, 0)) + 1
	_held_lock.unlock()


## [param text] kept at [param path], its folder made where it is missing; [param read_back], read back and found as written
## before it replaces what stood (a note's words). "" done, else why not.
static func write_text(path: String, text: String, read_back := false) -> String:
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
