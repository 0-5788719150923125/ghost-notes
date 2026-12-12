extends RefCounted
class_name NoteHistory

## NoteHistory - a note's newest saved states, what Ctrl+Z walks: read at once, on the app's thread, with no program run. Every
## save there has been is the history's ([History]), which is fed by the same writes; here the newest are kept ([member most]).
## Each time a note's file is written (its autosave, after every change) its text is kept in a folder of the note's own
## (`history/` in what is made for it) with the moment and a line of what changed since the one before: a setting by its place in
## the note's blocks (`look.vignette 0.4 → 0.35`), the words by how many more or fewer.
##
## Going back never loses the way forward: a state put back is written as the note's file and so is kept as the newest entry, the
## state it replaced stays in the history, and "forward" is putting back a later entry. A tree the note keeps beside its file (its
## storyboard) is kept the same way, as JSON in a folder of its own ([method record_data]).

const KEPT := 300
## How many are kept: [constant KEPT] until the history holds them all, then those Ctrl+Z needs ([constant History.UNDO_KEPT]).
static var most := KEPT
const INDEX := "history.json"


## The note's text [param text] kept in [param dir] (the newest [param kept], 0 for [member most]), the change since the one
## before said, and marked `quiet` where [param quiet] (`(before: String, after: String) -> bool`) says another store holds that
## change as steps of its own ([method Things.held_alone]). "" kept, or the same as the newest (kept once); else why not.
static func record(dir: String, text: String, kept := 0, quiet := Callable()) -> String:
	return _keep(dir, text, "md", summary, kept, quiet)


## [param data], a tree the note keeps beside its file (its storyboard), kept in [param dir] as JSON, the change since
## the one before said by each place in the tree. "" kept, or the same as the newest by value (its keys in another order, a
## whole number written as a fraction: kept once); else why not.
static func record_data(dir: String, data: Dictionary, kept := 0) -> String:
	var list := _index(dir)
	if not list.is_empty() and DataPath.same(data_of(dir, list.back()), data):
		return ""
	return _keep(dir, JSON.stringify(data, "\t", false), "json", data_summary, kept)


## The tree entry [param entry] holds ([method record_data]), {} when it is gone.
static func data_of(dir: String, entry: Dictionary) -> Dictionary:
	var d: Variant = JSON.parse_string(text_of(dir, entry))
	return d if d is Dictionary else {}


## What changed from [param before] to [param after] (two JSON texts of one tree), in a line: each value by its place.
static func data_summary(before: String, after: String) -> String:
	var a: Variant = JSON.parse_string(before)
	var b: Variant = JSON.parse_string(after)
	var changes := PackedStringArray()
	_diff(a if a is Dictionary else {}, b if b is Dictionary else {}, "", changes)
	if changes.is_empty():
		return "nothing changed"
	var shown := ", ".join(changes.slice(0, 3))
	return shown + (" and %d more" % (changes.size() - 3) if changes.size() > 3 else "")


static func _keep(dir: String, text: String, ext: String, said: Callable, kept: int, quiet := Callable()) -> String:
	if dir.is_empty():
		return "the note has no folder of its own"
	var list := _index(dir)
	var before := ""
	if not list.is_empty():
		before = FileAccess.get_file_as_string(dir.path_join(String((list.back() as Dictionary)["file"])))
		if before == text:
			return ""
	DirAccess.make_dir_recursive_absolute(dir)
	var at := Time.get_unix_time_from_system()
	# ...one file each, though two can land in one millisecond (the second would write over the first)
	var n := int(at * 1000.0)
	while FileAccess.file_exists(dir.path_join("%d.%s" % [n, ext])):
		n += 1
	var file := "%d.%s" % [n, ext]
	if not Files.write_text(dir.path_join(file), text).is_empty():
		return "could not keep the note's state in " + dir
	list.append({"at": at, "file": file, "said": String(said.call(before, text)) if not list.is_empty()
		else "as it was first kept"})
	if list.size() > 1 and quiet.is_valid() and bool(quiet.call(before, text)):
		(list.back() as Dictionary)["quiet"] = true
	while list.size() > (kept if kept > 0 else most):
		Files.remove(dir.path_join(String((list.pop_front() as Dictionary)["file"])))
	if not Files.write_text(dir.path_join(INDEX), JSON.stringify(list, "\t")).is_empty():
		return "could not write the history's index"
	return ""


## Every state kept in [param dir], newest first: `[{at (unix seconds), file, said, quiet?}]`.
static func entries(dir: String) -> Array:
	var list := _index(dir)
	list.reverse()
	return list


## The text of entry [param entry] ([method entries]), "" when it is gone.
static func text_of(dir: String, entry: Dictionary) -> String:
	var p := dir.path_join(String(entry.get("file", "")))
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


## What changed from [param before] to [param after] (two texts of one note), in a line: each setting changed by its
## place in the note's blocks, then the words; "nothing a reader sees" when only spacing changed.
static func summary(before: String, after: String) -> String:
	var a := FrontMatter.read_block(before)
	var b := FrontMatter.read_block(after)
	var changes := PackedStringArray()
	_diff(a.data if a.ok and a.data is Dictionary else {}, b.data if b.ok and b.data is Dictionary else {}, "", changes)
	var wa := _words(String(FrontMatter.split(before).body))
	var wb := _words(String(FrontMatter.split(after).body))
	if String(FrontMatter.split(before).body).strip_edges() != String(FrontMatter.split(after).body).strip_edges():
		changes.append("the words"
			+ (", %d more" % (wb - wa) if wb > wa else (", %d fewer" % (wa - wb) if wa > wb else " changed")))
	if changes.is_empty():
		return "nothing a reader sees"
	var shown := ", ".join(changes.slice(0, 3))
	return shown + (" and %d more" % (changes.size() - 3) if changes.size() > 3 else "")


static func _diff(a: Variant, b: Variant, at: String, out: PackedStringArray) -> void:
	if a is Dictionary and b is Dictionary:
		var keys: Array = (a as Dictionary).keys()
		for k: Variant in (b as Dictionary).keys():
			if not keys.has(k):
				keys.append(k)
		for k: Variant in keys:
			var place := (at + "." + str(k)) if not at.is_empty() else str(k)
			if not (a as Dictionary).has(k):
				out.append("%s set to %s" % [place, _short((b as Dictionary)[k])])
			elif not (b as Dictionary).has(k):
				out.append("%s unset" % place)
			else:
				_diff((a as Dictionary)[k], (b as Dictionary)[k], place, out)
		return
	if not DataPath.same(a, b):
		out.append(change_said(at, a, b))


## A value at [param at] going from [param a] to [param b] (null: unset), in words: `look.vignette 0.4 → 0.35`.
static func change_said(at: String, a: Variant, b: Variant) -> String:
	if a == null:
		return "%s set to %s" % [at, _short(b)]
	if b == null:
		return "%s unset" % at
	return "%s %s → %s" % [at, _short(a), _short(b)]


static func _short(v: Variant) -> String:
	var s := JSON.stringify(v) if (v is Dictionary or v is Array) else str(v)
	return s if s.length() <= 24 else s.left(22) + "…"


static func _words(text: String) -> int:
	return text.replace("\n", " ").replace("\t", " ").split(" ", false).size()


static func _index(dir: String) -> Array:
	var p := dir.path_join(INDEX)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
	return (d as Array).duplicate() if d is Array else []
