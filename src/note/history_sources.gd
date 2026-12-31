extends RefCounted
class_name HistorySources

## HistorySources - what the history keeps ([History]): the SOURCES a project is made again from - what a person or an agent wrote
## - and never an ARTIFACT made from them (a take, a picture, a clip, a bake, a cache, a run's log). What no row here names is
## left out, so a new cache never finds its way in.
##
## A source is kept under the same path on every machine: what is under `user://` by its path there ([constant WHAT]), a note
## under `notes/<its folder's name>/` ([method NoteStore] lists them, wherever they stand) with the briefs beside it under
## `beside/` - the folder of the note's own name next to it, as `show.md` has `show/PLAN.md`.
##
## NO CREDENTIAL IS EVER KEPT: none is kept in a folder named here, and a file that holds one all the same is refused ([method
## refused]).
##
## Pure but for [method found], which walks the disk: call that on a worker. Test: tests/note/history_sources_unit.gd.

## What is kept under `user://`, by its folder: `match` the paths kept, `*` any run of characters but a slash; `but` the names
## left out of them.
const WHAT := {
	"table": {"match": ["*/*/*.json", "*/*/*.txt", "*/*/*.md", "*/*/refine/*/chat.json", "*/*.json"],
		"but": ["take.json", "take_es_mixed.json", "take_es_whole.json", "ink.json"]},
	"readings": {"match": ["*/*.json", "*/*.md", "*/*.txt", "*/refine/*/chat.json", "*/sound/*.json", "*/cartoon/*.json",
		"*/cartoon/*.md"], "but": ["render.json"]},
	"library": {"match": ["*/*.json", "*/*.txt", "*/*/*.json", "*/*/*.md"], "but": ["library.json"]},
	"illustrations": {"match": ["*/v*.json"], "but": []},
	"masks": {"match": ["*/session*.json"], "but": []},
}
## Folders in those that hold runs, never sources.
const RUNS := ["jobs", "turns", "versions", "history", "own_history", ".trash"]
## Past this many bytes a text is something a program made.
const MOST := 1 << 20
## What a credential reads as.
const SECRET := "\"(refresh_token|access_token|client_secret)\"\\s*:|PRIVATE KEY-----|\\b(gh[opusr]_|github_pat_)[A-Za-z0-9_]{30,}"
## What a brief beside a note may be.
const BRIEFS := ["md", "markdown", "txt", "json", "yaml", "yml"]
## The folder a note's briefs are kept in, and what says where it stood.
const BESIDE := "beside"
const ABOUT := "about.json"


## Where each folder of [constant WHAT] is: absolute path -> its name. All under [param base] but Masking's, which a checkout
## keeps beside the code ([param checkout], absolute, "" in a build).
static func roots(base: String, checkout := "") -> Dictionary:
	var out := {}
	for root: String in WHAT:
		out[(checkout if root == "masks" and not checkout.is_empty() else base).path_join(root)] = root
	return out


static var _secret := RegEx.create_from_string(SECRET)


## Where the file at [param full] (absolute) is kept, "" for no source. [param dirs] are the folders there are ([method roots])
## and [param notes] the notes, path -> its folder's name ([method names_of]).
static func place_of(full: String, dirs: Dictionary, notes: Dictionary) -> String:
	if notes.has(full):
		return "notes/%s/%s" % [notes[full], full.get_file()]
	for dir: String in dirs:
		if full.begins_with(dir + "/"):
			var rel := String(dirs[dir]).path_join(full.trim_prefix(dir + "/"))
			return rel if matches(rel) else ""
	if not (full.get_extension().to_lower() in BRIEFS):
		return ""
	for note: String in notes:
		var beside := note.get_basename() + "/"
		if full.begins_with(beside) and not full.trim_prefix(note.get_basename()).contains("/."):
			return "notes/%s/%s/%s" % [notes[note], BESIDE, full.trim_prefix(beside)]
	return ""


## Is [param rel] (a path in the user's folder) one of the sources there?
static func matches(rel: String) -> bool:
	var root := rel.get_slice("/", 0)
	if not WHAT.has(root):
		return false
	var inner := rel.trim_prefix(root + "/")
	var name := inner.get_file()
	if name.begins_with(".") or name.ends_with(".part") or (WHAT[root]["but"] as Array).has(name):
		return false
	var parts := inner.split("/")
	for i in parts.size() - 1:
		if RUNS.has(parts[i]) or parts[i].begins_with(".") or parts[i].begins_with("_"):
			return false
	for m: String in WHAT[root]["match"]:
		if _is_like(parts, m.split("/")):
			return true
	return false


static func _is_like(parts: PackedStringArray, like: PackedStringArray) -> bool:
	if parts.size() != like.size():
		return false
	for i in parts.size():
		if not parts[i].matchn(like[i]):
			return false
	return true


## Each of [param paths] (notes, absolute) with the name of the folder it is kept in: its own file's, told apart by its path
## ([method Files.note_folder]), so it is the one what is made for it has.
static func names_of(paths: PackedStringArray) -> Dictionary:
	var out := {}
	for p in paths:
		out[p] = Files.note_folder("user://readings", p).get_file()
	return out


## Every source on the disk: absolute path -> where it is kept. Walks the folders [constant WHAT] names and each note's own.
static func found(dirs: Dictionary, notes: Dictionary) -> Dictionary:
	var out := {}
	for dir: String in dirs:
		_walk(dir, String(dirs[dir]), out)
	out.merge(of_notes(notes))
	return out


## The notes themselves and the briefs beside each, as [method found] gives them.
static func of_notes(notes: Dictionary) -> Dictionary:
	var out := {}
	for note: String in notes:
		if FileAccess.file_exists(note):
			out[note] = place_of(note, {}, notes)
		for f in _briefs(note.get_basename(), 0):
			out[f] = place_of(f, {}, notes)
	return out


static func _walk(dir: String, rel: String, out: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if matches(rel.path_join(f)):
			out[dir.path_join(f)] = rel.path_join(f)
	if rel.count("/") > 4:
		return
	for sub in d.get_directories():
		if not RUNS.has(sub) and not d.is_link(sub):
			_walk(dir.path_join(sub), rel.path_join(sub), out)


static func _briefs(dir: String, depth: int) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.get_extension().to_lower() in BRIEFS and not f.begins_with("."):
			out.append(dir.path_join(f))
	if depth < 2:
		for sub in d.get_directories():
			if not d.is_link(sub):
				out.append_array(_briefs(dir.path_join(sub), depth + 1))
	return out


## What [param bytes] are kept as: the same text as every machine keeps it ([method Files.plain]), or as they are where they are
## no text.
static func kept_as(bytes: PackedByteArray) -> PackedByteArray:
	if not bytes.has(13) and not (bytes.size() > 2 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF):
		return bytes
	if bytes.has(0):
		return bytes
	return Files.plain(bytes.get_string_from_utf8()).to_utf8_buffer()


## Why [param bytes] are not kept, "" where they are.
static func refused(bytes: PackedByteArray) -> String:
	if bytes.size() > MOST:
		return "it is %d KB, more than a person writes" % (bytes.size() / 1024)
	if bytes.has(0):
		return "it is no text"
	return "it holds a credential" if _secret.search(bytes.get_string_from_utf8()) != null else ""


## The one thing a kept path belongs to - a note, an episode, a thing in the library - which a save is of: its folder.
static func home_of(place: String) -> String:
	var parts := place.split("/")
	match parts[0]:
		"notes", "readings":
			return "notes/" + parts[1]
		"table", "library":
			return "/".join(parts.slice(0, 3)) if parts.size() > 3 else "/".join(parts.slice(0, 2))
	return "/".join(parts.slice(0, 2)) if parts.size() > 2 else parts[0]
