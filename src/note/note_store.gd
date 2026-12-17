extends RefCounted
class_name NoteStore

## NoteStore - where notes live: a default folder, and every other folder or file the user
## points Ghost Notes at. One small interface (list, create, add, and a stamp for outside edits), so a database can
## arrive later as an index rebuilt from the files, which stay the source of truth.
##
## A note is a markdown file, as a rift chapter already is: frontmatter, then a body, and its components are the blocks
## under `ghost:` ([method Components.attached_of]). A new note has none. Attaching a component writes only the block
## that says it is there ([method Components.attach_blocks]) and leaves every setting to its card, which writes one the
## first time it is changed (an empty `illustrations:` block would wipe the pictures' look).
##
## THE LIST IS IN THE ORDER THE AUTHOR WORKED ON THEM, newest first ([method list]): a note a tool rewrites on its own (moved onto
## new defaults, [NoteDefaults]) keeps the place its time before put it ([method rewritten]) until its file changes again.

## The default folder.
const DEFAULT := "user://notes"
## Where notes are made and listed from: [constant DEFAULT], or a test's own folder.
static var root := DEFAULT
## The folders and files listed beside the default folder's, when set: a test's seam, the author's left unread.
static var listed := PackedStringArray()
## [Settings] section: `sources`, the folders and files the user added.
const SECTION := "notes"
const EXTS := ["md", "markdown"]
## Where the notes a tool rewrote keep their places, in the default folder: `{path: [its time before, its time after]}`.
const PLACES := ".places.json"
## How a deleted note is thrown away, when set: a test's seam, so a check never fills the author's trash (`(path) -> String`, ""
## done, else why not: [method Files.remove]). Unset, a note goes to the system's trash ([method trash]).
static var discard: Callable = Callable()


## The default folder, absolute, made if it is not there.
static func folder() -> String:
	var abs := ProjectSettings.globalize_path(root)
	DirAccess.make_dir_recursive_absolute(abs)
	return abs


## The folders and files the user added, as absolute paths.
static func sources() -> PackedStringArray:
	if not listed.is_empty():
		return listed
	var v: Variant = Settings.read(SECTION, "sources", [])
	var out := PackedStringArray()
	for p: Variant in (v as Array if v is Array else []):
		out.append(String(p))
	return out


## Point Ghost Notes at [param path] - a note anywhere, or a folder of them. A note already in a
## listed folder is not added twice. Returns false when there is nothing there.
static func add(path: String) -> bool:
	var p := path.simplify_path()
	if not (FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(p)):
		return false
	if _covered(p):
		return true
	var list := sources()
	list.append(p)
	Settings.write(SECTION, "sources", Array(list))
	return true


## Forget [param path] as a source. The file itself is left exactly as it is.
static func remove(path: String) -> void:
	var list := sources()
	var i := list.find(path.simplify_path())
	if i >= 0:
		list.remove_at(i)
		Settings.write(SECTION, "sources", Array(list))


## Every note, newest first: `{path, title, mtime}` - the default folder and every source, each file once. The title
## is the frontmatter's `title:` (read textually, one line), else the file's name.
static func list() -> Array:
	var out: Array = []
	for p in paths():
		out.append({"path": p, "title": title_of(p), "mtime": placed_at(p)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["mtime"]) > int(b["mtime"]))
	return out


## The path of every note, each file once, none of them read.
static func paths() -> PackedStringArray:
	var out := PackedStringArray()
	var dirs := PackedStringArray([folder()])
	var files := PackedStringArray()
	for s in sources():
		if DirAccess.dir_exists_absolute(s):
			dirs.append(s)
		elif FileAccess.file_exists(s):
			files.append(s)
	for d in dirs:
		for f in DirAccess.get_files_at(d):
			if String(f.get_extension()).to_lower() in EXTS:
				files.append(d.path_join(f))
	for f in files:
		var p := f.simplify_path()
		if not out.has(p):
			out.append(p)
	return out


## When the author last changed the note at [param path], as its place in the list says: its file's time, else - where a tool
## rewrote it since ([method rewritten]) - the time it had before.
static func placed_at(path: String) -> int:
	var t := FileAccess.get_modified_time(path)
	var kept: Variant = (Files.held(folder().path_join(PLACES), _places_in) as Dictionary).get(path.simplify_path())
	return int((kept as Array)[0]) if kept is Array and (kept as Array).size() == 2 and int((kept as Array)[1]) == t else t


## A tool, not its author, rewrote the note at [param path], its file's time [param was] before: the list keeps it where that time
## put it until the file changes again - through every rewrite in between. Each place whose file has changed since is the
## author's again, and forgotten. "" kept, else why not.
static func rewritten(path: String, was: int) -> String:
	var at := folder().path_join(PLACES)
	var places := (Files.held(at, _places_in) as Dictionary).duplicate(true)
	var p := path.simplify_path()
	var old: Variant = places.get(p)
	var keep := int((old as Array)[0]) if old is Array and (old as Array).size() == 2 and int((old as Array)[1]) == was else was
	for k: Variant in places.keys():
		var v: Variant = places[k]
		if not (v is Array) or (v as Array).size() != 2 or FileAccess.get_modified_time(String(k)) != int((v as Array)[1]):
			places.erase(k)
	places[p] = [keep, FileAccess.get_modified_time(p)]
	return Files.write_text(at, JSON.stringify(places, "\t"))


## The places kept at [param path] ([constant PLACES]), {} where there are none.
static func _places_in(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return v if v is Dictionary else {}


## A note's title: its `title:` line, else its file name without the extension.
static func title_of(path: String) -> String:
	var t := FrontMatter.field_of(FileAccess.get_file_as_string(path), "title").strip_edges()
	return t if not t.is_empty() else path.get_file().get_basename()


## Its blocks under `ghost:` - which components it has - or {} for a note with none.
static func blocks_of(path: String) -> Dictionary:
	var res := FrontMatter.read_block(FileAccess.get_file_as_string(path))
	return res.data if res.ok and res.data is Dictionary else {}


## What the notes list shows of a note, from one read of its file: `title` ([method title_of]), `preview` (its words as
## a reader sees them, [method Manuscript.preview_of], less a first line that only says the title again),
## `attached` (its components, [method Components.attached_of]) and `words`, everything a search looks through: the
## title, the words, the components' names and the Format card's format, lower-cased.
static func summary_of(path: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(path)
	var t := FrontMatter.field_of(raw, "title").strip_edges()
	if t.is_empty():
		t = path.get_file().get_basename()
	var res := FrontMatter.read_block(raw)
	var attached := Components.attached_of(res.data if res.ok and res.data is Dictionary else {})
	var body := plain_of(String(FrontMatter.split(raw)["body"]))
	var names := " ".join(attached.map(func(k: String) -> String: return Components.title_of(k)))
	# ...and the format the Format names ("letter", "dispatch", "tablet"), so a search for one finds it
	var format: Variant = (res.data as Dictionary).get("format") if res.ok and res.data is Dictionary else null
	if format is Dictionary:
		names += " " + String((format as Dictionary).get("use", "")).replace("_", " ")
	var lead := body.strip_edges(true, false).get_slice("\n", 0).strip_edges()
	var shown := body.strip_edges(true, false).substr(lead.length()) if _same_words(lead, t) else body
	return {"title": t, "preview": Manuscript.preview_of(shown), "attached": attached,
		"words": ("%s\n%s\n%s" % [t, body, names]).to_lower()}


## Do [param a] and [param b] say the same words, whatever their case and punctuation?
static func _same_words(a: String, b: String) -> bool:
	var re := RegEx.create_from_string("[^\\p{L}\\p{N}]+")
	return re.sub(a.to_lower(), "", true) == re.sub(b.to_lower(), "", true)


## A note's body as it reads, its marks left out: every `<!-- ... -->` (a reading's cues, a letter's
## sketches), and markdown's own markers - a heading's #, emphasis, a link's brackets.
static func plain_of(body: String) -> String:
	var s := body
	for pair: Variant in PLAIN:
		s = RegEx.create_from_string(String(pair[0])).sub(s, String(pair[1]), true)
	return s


## What [method plain_of] takes out, in order: a pattern and what it leaves. An underscore only at a
## word's edge (`snake_case` keeps its own).
const PLAIN := [
	["<!--[\\s\\S]*?-->", ""],
	["(?m)^[ \\t]{0,3}#{1,6}[ \\t]+", ""],
	["(?m)^[ \\t]{0,3}>[ \\t]?", ""],
	["!?\\[([^\\]]*)\\]\\([^)]*\\)", "$1"],
	["[*`]{1,3}(?=\\S)|(?<=\\S)[*`]{1,3}", ""],
	["(?<!\\w)_{1,2}(?=\\S)|(?<=\\S)_{1,2}(?!\\w)", ""],
]


## A new note in the default folder: its `title:`, [param body] and nothing attached - or [param blocks], for one made
## with components already on it (a recording, a test). Returns its path, or "" with the reason pushed as a warning.
static func create(title := "", body := "", blocks := {}) -> String:
	var name := title.strip_edges()
	if name.is_empty():
		name = "Untitled"
	var path := unique(folder().path_join(_safe(name) + ".md"))
	# a note with no component has no `ghost:` key at all (null removes it), not an empty one
	var err := FrontMatter.create(path, blocks.duplicate(true) if not blocks.is_empty() else null, body, "",
		FrontMatter.KEY, {"title": name})
	if not err.is_empty():
		push_warning("ghost: could not make the note %s - %s" % [path, err])
		return ""
	return path


## A note's file is named after its title and stays so: retitled, a note whose file's name follows its title is
## renamed to the new one's ([method retitle]).
##
## Whether it follows is read off the name, never kept: a file follows its title while its name is the title's
## ([method name_of]), or that and a number another note made it take. A file saved under a name of the author's own,
## brought in under one, or renamed by hand has a name that says something else, so it is left as it is until its
## title is made to match again. A kept flag would be one more thing to fall out of step with the file.

## Does [param path]'s name follow the title [param title] (its own, read from the file, when empty)?
static func follows(path: String, title := "") -> bool:
	var t := title if not title.is_empty() else title_of(path)
	var stem := path.get_file().get_basename()
	var want := name_of(t)
	if stem == want:
		return true
	var tail := stem.substr(want.length() + 1)
	return stem.begins_with(want + " ") and tail.is_valid_int() and int(tail) >= 2


## The name a note titled [param title] is kept under: the title, less what a file system refuses.
static func name_of(title: String) -> String:
	return _safe(title)


## Where a note titled [param title] is kept, beside [param path]: its title's name, with " 2", " 3"... only when
## another file has it ([param path] itself is never in its own way).
static func path_for(path: String, title: String) -> String:
	var dir := path.get_base_dir()
	var ext := path.get_extension() if not path.get_extension().is_empty() else "md"
	var base := name_of(title)
	var n := 1
	while true:
		var p := dir.path_join("%s.%s" % [base, ext] if n == 1 else "%s %d.%s" % [base, n, ext])
		if p.simplify_path() == path.simplify_path() or not FileAccess.file_exists(p):
			return p
		n += 1
	return path


## Retitle the note at [param path]: its `title:` line written ([param title]; empty removes it, and the note is then
## named by its file), and the file renamed after the new title when its name followed the old one ([method follows]).
## Returns where the note is now.
static func retitle(path: String, title: String) -> String:
	var t := title.strip_edges()
	var raw := FileAccess.get_file_as_string(path)
	if FrontMatter.field_of(raw, "title").strip_edges() == t:
		return path
	var follow := follows(path)
	var err := FrontMatter.write_block(path, t if not t.is_empty() else null, "title")
	if not err.is_empty():
		push_warning("ghost: the title of %s was not written - %s" % [path.get_file(), err])
		return path
	if not follow or t.is_empty():
		return path
	return rename(path, path_for(path, t))


## The note at [param from] moved to [param to] on the disk - a rename, nothing copied - and the list told: a file
## added by hand is listed by its new path. Its copies go with it: the folder of its own name beside it ([method
## NoteCopies.folder_of]), never over a folder already there. Returns where the note is now ([param from] when it could
## not move, with the reason pushed as a warning).
static func rename(from: String, to: String) -> String:
	if to.simplify_path() == from.simplify_path():
		return from
	if FileAccess.file_exists(to):
		push_warning("ghost: %s was not renamed - %s is there already." % [from.get_file(), to.get_file()])
		return from
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))
	if err != OK:
		push_warning("ghost: %s could not be renamed to %s (error %d)." % [from.get_file(), to.get_file(), err])
		return from
	var was := ProjectSettings.globalize_path(NoteCopies.folder_of(from))
	var now := ProjectSettings.globalize_path(NoteCopies.folder_of(to))
	if DirAccess.dir_exists_absolute(was):
		if DirAccess.dir_exists_absolute(now):
			push_warning("ghost: the copies of %s stay in %s - %s is there already." % [to.get_file(), was, now])
		elif DirAccess.rename_absolute(was, now) != OK:
			push_warning("ghost: the copies of %s could not be moved to %s." % [to.get_file(), now])
	if is_added(from):
		remove(from)
		add(to)
	return to


## A note made a moment ago and left empty goes, outright (Keep's way): New pressed and nothing written leaves no
## "Untitled 3.md" behind. Only one of Ghost Notes' own, with no words and nothing attached; the caller says it is
## new. Returns whether it went.
static func discard_if_empty(path: String) -> bool:
	if not is_own(path) or not FileAccess.file_exists(path):
		return false
	var raw := FileAccess.get_file_as_string(path)
	if not String(FrontMatter.split(raw)["body"]).strip_edges().is_empty() or not blocks_of(path).is_empty():
		return false
	return Files.remove(path).is_empty()


## [param path], or the same name with " 2", " 3"... before the extension, whichever is free.
static func unique(path: String) -> String:
	if not FileAccess.file_exists(path):
		return path
	var base := path.get_basename()
	var ext := path.get_extension()
	var n := 2
	while FileAccess.file_exists("%s %d.%s" % [base, n, ext]):
		n += 1
	return "%s %d.%s" % [base, n, ext]


## When the file last changed - a list or a panel compares it to notice an edit made elsewhere.
static func stamp(path: String) -> int:
	return FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0


static func _covered(p: String) -> bool:
	if p.get_base_dir() == folder().simplify_path():
		return true
	for s in sources():
		if s == p or (DirAccess.dir_exists_absolute(s) and p.get_base_dir() == s):
			return true
	return false


## A file name from a title: what a file system refuses, taken out.
static func _safe(name: String) -> String:
	var s := name
	for c: Variant in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		s = s.replace(c, " ")
	s = s.strip_edges().lstrip(".").strip_edges()       # a name opening on a dot is a hidden file
	return s if not s.is_empty() else "Untitled"


## Delete a note: to the system's trash (a mistaken yes is a trip to the trash, not a loss), and out of the sources if
## it was added by hand. Returns "" once it is gone, or why not.
static func trash(path: String) -> String:
	var p := path.simplify_path()
	if not FileAccess.file_exists(p):
		return "There is no note at %s." % p
	var why := String(discard.call(p)) if discard.is_valid() else Files.trash(p)
	if not why.is_empty():
		return "%s could not be moved to the trash (%s)." % [p.get_file(), why]
	remove(p)
	return ""


## Is [param path] in the list only because it was added by hand, on its own - so it can leave the
## list without leaving the disk? (A note in an added folder is listed with its folder.)
static func is_added(path: String) -> bool:
	return sources().has(path.simplify_path())


## Is [param path] in the default folder - a note Ghost Notes made?
static func is_own(path: String) -> bool:
	return path.simplify_path().get_base_dir() == folder().simplify_path()
