extends RefCounted
class_name NoteHome

## NoteHome - notes kept somewhere else brought into Ghost Notes' own folder, with everything they have: `--bring-home <file or
## folder>` (main.gd), each note named or in the folder named.
##
## COPIED, NEVER MOVED: the file and the folder of briefs beside it (the folder of its name) are written into the notes folder
## under the names they have, read back and compared, and the ones there were are left for the person to remove. What is made for
## the note in folders named by its path - its steps' work, its sketches - goes with it, its place in the list, the workspace that
## has it open, and its history ([method History.follow]). A note whose name is taken there is left where it is, and said.
##
## Test: tests/app/note_home_check.gd.


## The notes at [param path] - a note, or a folder's - brought home: a line for each, what was done or why not.
static func bring(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var at := path.simplify_path()
	var mine := Array(NoteStore.paths()).filter(func(p: String) -> bool: return p == at or p.get_base_dir() == at)
	if mine.is_empty():
		out.append("no note of the list is at %s" % at)
	for p: String in mine:
		var why := _bring(p)
		out.append("%s: %s" % [p.get_file(), "brought home" if why.is_empty() else "left where it is - " + why])
	return out


static func _bring(from: String) -> String:
	var to := NoteStore.folder().path_join(from.get_file()).simplify_path()
	if to == from:
		return "it is home already"
	if FileAccess.file_exists(to) or DirAccess.dir_exists_absolute(to.get_basename()):
		return "there is a \"%s\" in the notes folder already" % to.get_file().get_basename()
	for made: String in [NoteUpload.folder_of(to), Sketches.folder_of(to)]:
		if DirAccess.dir_exists_absolute(made):
			return "another note's work is at %s" % made
	var placed := NoteStore.placed_at(from)
	var files := {from: to}
	_in_folder(from.get_basename(), to.get_basename(), files)
	# (the note last: until it is whole, nothing is there by its name)
	var order := files.keys()
	order.reverse()
	for f: String in order:
		var why := Files.copy(f, String(files[f]))
		if why.is_empty() and FileAccess.get_sha256(f) != FileAccess.get_sha256(String(files[f])):
			why = "%s did not come over whole" % f.get_file()
		if not why.is_empty():
			return why
	for why: String in [NoteUpload.carry(from, to, true), Sketches.carry(from, to, true)]:
		if not why.is_empty():
			push_warning("ghost: " + why)
	History.moved(from, to)
	NoteStore.rewritten(to, placed)
	NoteStore.remove(from)
	for section in Settings.sections():
		if String(Settings.read(section, "doc_path", "")) == from:
			Settings.write(section, "doc_path", to)
	return ""


static func _in_folder(dir: String, to: String, out: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		out[dir.path_join(f)] = to.path_join(f)
	for s in d.get_directories():
		_in_folder(dir.path_join(s), to.path_join(s), out)


## `--bring-home`: the history opened first, so it goes on over the move; each note's line said; then the end. The exit code says
## whether all came.
static func run_cli(path: String) -> int:
	if Settings.is_read_only():
		print("ghost: this session is read-only")
		return 1
	var tree := Engine.get_main_loop() as SceneTree
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await tree.process_frame
	if not History.is_open():
		print("ghost: nothing is moved without a history - " + History.fault)
		return 1
	await History.settle()
	var said := bring(path)
	print("ghost: " + "\nghost: ".join(said))
	Settings.flush()
	await History.sweep()
	await History.end()
	return 0 if Array(said).all(func(l: String) -> bool: return l.ends_with("brought home")) else 1
