extends RefCounted
class_name NoteCopies

## NoteCopies - a note's COPIES: its words as many markdown files, each read its own way ([constant READS]). The note's own body
## is the first; every markdown file in the folder of the note's own name beside it ([method folder_of]: `show.md` has `show/`,
## its subfolders kept, `people/librarian.md`) is another, in the order of their paths.
##
## ONE NOTE, ONE WORLD: the note says how each copy is read - its `copies:` block, each copy's settings under its path in the
## folder ([method of]) - and a copy holds words alone. A copy carrying a `ghost:` block of its own is wrong ([method wrong_of]).
## A file the block does not name is read as `notes`, so nothing a person did not choose changes what a show does. The note's
## own words are read as its script, or as its brief where a show's words are its brief.
##
## A BOOK'S CHAPTERS ARE COPIES: each copy read as a `chapter` is one, headed by its own name ([method heading_of]) or a title set
## for it, in the order they are printed in ([method in_order]: the places a person gave them, then their paths), its `page`s
## before or after them. One may be printed in one binding alone (`bound`). A PAPER is the note's own words, any chapters after
## them, then each copy read as an `appendix`.
##
## A corpus's lines are its paragraphs and list items, marks and headings taken out ([method lines_of]): each a thing its voice
## may say, drawn by [Chorus].
##
## Pure but for [method found] and [method read], which read the disk (a worker's, or once as a card opens).
##
## Test: tests/note/note_copies_unit.gd.

## The note's block that says how each copy is read.
const BLOCK := "copies"
## What a copy beside a note may be, by its extension.
const EXTS := ["md", "markdown"]
## How deep in the folder copies are found.
const DEPTH := 4

## How a copy is read: its label, what it does, the marks its editor offers ([ScriptMarks]' panel mode, "" none), whether only the
## note's own words may be read so (`own`), and the components a note must have one of for it to be offered (`with`) or must not
## (`without`): a copy already read so stays as it is.
const READS := {
	"script": {"label": "Script", "marks": "generative", "own": true,
		"blurb": "Read top to bottom, timed by its marks: the words the voices read."},
	"chapter": {"label": "Chapter", "marks": "chapter", "own": false, "with": ["book", "paper"],
		"blurb": "A chapter of what is printed, under its heading in its place among the others."},
	"appendix": {"label": "Appendix", "marks": "paper", "own": false, "with": ["paper"],
		"blurb": "Attached after the paper on a page of its own, under its heading: a transcript, a table, a source."},
	"page": {"label": "Page", "marks": "chapter", "own": false, "with": ["book"],
		"blurb": "A page of the book beside its chapters: a dedication, an author's note, an afterword."},
	"blurb": {"label": "Back cover", "marks": "", "own": false, "with": ["book"],
		"blurb": "What the back of the cover says, its paragraphs parted by empty lines."},
	"brief": {"label": "Brief", "marks": "table", "own": false,
		"blurb": "Handed to every agent with the note's own brief, never read aloud and never printed."},
	"corpus": {"label": "Corpus", "marks": "generative", "own": false, "without": "book",
		"blurb": "Each paragraph or list item a line that may be said, drawn at random over time without end in its voice: several are a crowd."},
	"notes": {"label": "Notes", "marks": "", "own": false,
		"blurb": "Kept with the note; nothing reads it."},
}

## A copy's settings in the note's block. `voice`, `every` and `level` are a corpus's; `title`, `bound` and `place` a chapter's
## and a page's, `stands` a page's.
const FIELDS := {
	"read": {"label": "Read as", "type": "choice",
		"options": ["chapter", "appendix", "page", "blurb", "brief", "corpus", "notes"],
		"default": "notes",
		"blurb": "How these words are read: a Chapter of a book or a paper, a Page or the Back cover of a book, an Appendix of a paper; Brief, handed to every agent; Corpus, its lines drawn at random over time in its voice; Notes, kept and read by nothing."},
	"title": {"label": "Heading", "type": "text", "default": "",
		"blurb": "What it is headed as it is printed. Empty, its file's name, its number left out: `03-the-long-way.md` is The Long Way."},
	"bound": {"label": "Printed in", "type": "key", "default": "",
		"blurb": "Which bindings of the book it is printed in: every one, or one alone, for a chapter that is not the same in each."},
	"stands": {"label": "Stands", "type": "choice", "options": ["before", "after"], "default": "before",
		"labels": {"before": "Before the chapters", "after": "After the chapters"}, "blurb": "Where in the book the page is."},
	"place": {"label": "Place", "type": "whole", "min": 0, "max": 100000, "default": 0,
		"blurb": "Its place among the chapters, counted from 1; 0, after those that have one, by its file's name."},
	"crowd": {"label": "Said by", "type": "key", "default": "",
		"blurb": "Who says its lines: one of the note's voices (empty), the episode's own crowd (its lines among the crowd's), or a crowd - dozens of voices drawn anew for each episode, each its own reader, tone and pace, heard from its own place, near or far, speaking in its own spells (a crowd of data/draws/)."},
	"voice": {"label": "Voice", "type": "key", "default": "",
		"blurb": "Which of the note's voices says its lines (empty: the first); a crowd's voices are its readers, blended and changed."},
	"every": {"label": "Every", "type": "seconds", "min": 1.0, "default": 8.0,
		"blurb": "About how long between its lines (s)."},
	"level": {"label": "Level", "type": "level", "default": -10.0,
		"blurb": "How loud its lines are, against the voices reading (dB)."},
	"crowd_level": {"label": "Level", "type": "level", "default": 0.0,
		"blurb": "How loud the whole crowd is, over each voice's own loudness (dB): most of a crowd is far off and quiet."},
	"only": {"label": "Heard in", "type": "seed", "default": 0,
		"blurb": "Which episode its lines are heard in: every one, or one alone - what the people of one city say is no other's."},
}
## The settings a corpus shows beside Read as: said by one voice, by a crowd, and by the episode's own crowd.
const CORPUS_FIELDS := ["crowd", "voice", "every", "level", "only"]
const CROWD_FIELDS := ["crowd", "voice", "crowd_level", "only"]
const JOINED_FIELDS := ["crowd", "only"]
## The settings of a copy that is printed; `bound` is a book's alone.
const PRINTED_FIELDS := {"chapter": ["title", "bound"], "appendix": ["title"], "page": ["title", "stands", "bound"]}
## Words a heading made from a file's name keeps small, but for its first and last.
const SMALL := ["a", "an", "and", "at", "but", "by", "for", "in", "of", "on", "or", "the", "to"]
## Said by the episode's own crowd: the corpus's lines said among those its crowd was written with, by the same voices.
const EPISODE_CROWD := "episode"


## One copy of a note.
class Copy:
	extends RefCounted
	## Its path in the note's folder, with `/` between folders: "" for the note's own words.
	var key := ""
	## Its file, absolute.
	var path := ""
	## How it is read: a key of [constant NoteCopies.READS].
	var read := "notes"
	## Its settings as the note's block keeps them.
	var settings := {}

	## Whether it is the note's own words.
	func own() -> bool:
		return key.is_empty()

	## What it is called: its path in the folder without the extension, the note's file name for its own words.
	func title() -> String:
		var p := path.get_file() if key.is_empty() else key
		return p.get_basename() if p.get_extension().to_lower() in NoteCopies.EXTS else p

	## What it is headed in a book: its `title`, else its file's name as a heading ([method NoteCopies.heading_of]).
	func heading() -> String:
		var t := String(setting("title")).strip_edges()
		return t if not t.is_empty() else NoteCopies.heading_of(key)

	## Its setting [param field] ([constant NoteCopies.FIELDS]), its default where the note says none.
	func setting(field: String) -> Variant:
		return settings.get(field, (NoteCopies.FIELDS[field] as Dictionary)["default"])


# --- where they are ------------------------------------------------------------------------------

## The folder a note's copies are kept in: the folder of the note's own name beside it (`notes/show.md` has `notes/show/`).
static func folder_of(note: String) -> String:
	return note.get_basename() if not note.is_empty() else ""


## The paths of the copies in the folder beside the note at [param note], sorted: each markdown file there and in the folders
## under it, with `/` between folders, none hidden. Reads the disk.
static func found(note: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := folder_of(note)
	if not dir.is_empty() and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		_walk(ProjectSettings.globalize_path(dir), "", out)
	out.sort()
	return out


static func _walk(dir: String, rel: String, out: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.begins_with(".") and f.get_extension().to_lower() in EXTS:
			out.append(rel.path_join(f) if not rel.is_empty() else f)
	if rel.count("/") + 1 >= DEPTH:
		return
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_walk(dir.path_join(sub), rel.path_join(sub) if not rel.is_empty() else sub, out)


# --- what they are -------------------------------------------------------------------------------

## The copies of the note at [param note] as its [param block] says they are read: its own words first (read as `brief` where
## [param brief_own], else as its script), then each of [param files] (paths in its folder, [method found]).
static func of(note: String, block: Dictionary, files: PackedStringArray, brief_own := false) -> Array[Copy]:
	var out: Array[Copy] = []
	var own := Copy.new()
	own.path = note
	own.read = "brief" if brief_own else "script"
	out.append(own)
	for f in files:
		var c := Copy.new()
		c.key = f
		c.path = folder_of(note).path_join(f)
		c.settings = (block[f] as Dictionary).duplicate() if block.get(f) is Dictionary else {}
		c.read = read_of(c.settings)
		out.append(c)
	return in_order(out)


## [param copies] in the order a book prints them: the note's own words, the pages before the chapters, the chapters, the pages
## after them - each by its `place`, one with none after those that have one - then the rest, those alike as they came.
static func in_order(copies: Array[Copy]) -> Array[Copy]:
	var out := copies.duplicate()
	var came := {}
	for i in copies.size():
		came[copies[i]] = i
	out.sort_custom(func(a: Copy, b: Copy) -> bool:
		var x := _group(a)
		var y := _group(b)
		if x != y:
			return x < y
		var at := _place(a) if x in [1, 2, 3] else 0
		var to := _place(b) if x in [1, 2, 3] else 0
		return at < to if at != to else int(came[a]) < int(came[b]))
	return out


static func _group(c: Copy) -> int:
	return 0 if c.own() else 2 if c.read == "chapter" else 3 if c.read == "appendix" else 4 if c.read != "page" else 1 \
		if c.setting("stands") == "before" else 3


static func _place(c: Copy) -> int:
	var p := int(c.setting("place"))
	return p if p > 0 else 0x7fffffff


## [param block] with copy [param key] moved [param by] places among those of [param copies] it stands with in the book (as
## [method in_order] has them), each of them given its place; as it was where there is no such place.
static func moved(block: Dictionary, copies: Array[Copy], key: String, by: int) -> Dictionary:
	var with := PackedStringArray()
	var group := -1
	for c in copies:
		if c.key == key:
			group = _group(c)
	for c in in_order(copies):
		if _group(c) == group:
			with.append(c.key)
	var at := with.find(key)
	if group not in [1, 2, 3] or at + by < 0 or at + by >= with.size():
		return block
	with.remove_at(at)
	with.insert(at + by, key)
	var out := block
	for i in with.size():
		out = with_setting(out, with[i], "place", i + 1)
	return out


## The file name in [param key] as a heading: a number before it left out, its dashes spaces, each word a capital but the
## [constant SMALL] ones inside it. A name already written with capitals is as it is written.
static func heading_of(key: String) -> String:
	var name := RegEx.create_from_string("^\\d+\\s*[-_. ]\\s*").sub(key.get_file().get_basename(), "")
	if name.is_empty():
		return key.get_file().get_basename()
	if name != name.to_lower():
		return name
	var words := name.replace("_", "-").replace(" ", "-").split("-", false)
	for i in words.size():
		if i == 0 or i == words.size() - 1 or not SMALL.has(words[i]):
			words[i] = words[i].left(1).to_upper() + words[i].substr(1)
	return " ".join(words)


## Whether a note made of [param attached] is offered [param read] as a way a copy beside it is read.
static func offers(read: String, attached: Array) -> bool:
	var row: Dictionary = READS[read]
	return not bool(row["own"]) and (not row.has("with") or (row["with"] as Array).any(attached.has)) \
		and (not row.has("without") or not attached.has(row["without"]))


## The copies of the note at [param note], read off the disk with its [param block] ([method found], [method of]).
static func read(note: String, block: Dictionary, brief_own := false) -> Array[Copy]:
	return of(note, block, found(note), brief_own)


## How a copy beside the note whose settings are [param settings] is read: its `read` where it is one a copy beside the note
## may be, else `notes`.
static func read_of(settings: Dictionary) -> String:
	var r := String(settings.get("read", "notes"))
	return r if READS.has(r) and not bool((READS[r] as Dictionary)["own"]) else "notes"


## The copies among [param copies] read as [param read].
static func read_as(copies: Array[Copy], read: String) -> Array[Copy]:
	var out: Array[Copy] = []
	for c in copies:
		if c.read == read:
			out.append(c)
	return out


## Whether corpus [param c] is heard in the episode of number [param seed]: in every one, or in the one it is kept to (`only`).
static func heard_in(c: Copy, seed: int) -> bool:
	var only := int(c.setting("only"))
	return only == 0 or only == seed


## A copy's words: what its file [param raw] holds after any frontmatter of its own.
static func words_of(raw: String) -> String:
	return String(FrontMatter.split(raw)["body"])


## What is wrong with a copy whose file holds [param raw], "" for nothing: one carrying settings of its own (a `ghost:` block).
static func wrong_of(raw: String) -> String:
	var split := FrontMatter.split(raw)
	if bool(split["has"]) and RegEx.create_from_string("(?m)^ghost\\s*:").search(String(split["head"])) != null:
		return "It carries settings of its own (a ghost: block): the note says how each copy is read, and they are not read."
	return ""


## The lines a corpus's words [param text] may say: each paragraph and each list item, its marks, headings, rules and code
## taken out, plain as a reader reads it ([method NoteStore.plain_of], [method Manuscript.unspoken]); none empty.
static func lines_of(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var body := RegEx.create_from_string("(?s)<!--.*?-->").sub(words_of(text), "", true)
	var item := RegEx.create_from_string("^\\s*(?:[-*+]|\\d+[.)])\\s+(.*)$")
	var said := PackedStringArray()
	var fenced := false
	for raw_line in body.split("\n"):
		var line := String(raw_line)
		var bare := line.strip_edges()
		if bare.begins_with("```") or bare.begins_with("~~~"):
			fenced = not fenced
			_said(said, out)
			continue
		if fenced:
			continue
		if bare.is_empty() or bare.begins_with("#") or RegEx.create_from_string("^([-*_])(\\s*\\1){2,}$").search(bare) != null:
			_said(said, out)
			continue
		var m := item.search(line)
		if m != null:
			_said(said, out)
			said.append(m.get_string(1))
		else:
			said.append(bare)
	_said(said, out)
	return out


static func _said(said: PackedStringArray, out: PackedStringArray) -> void:
	if said.is_empty():
		return
	var line := Manuscript.unspoken(NoteStore.plain_of(" ".join(said))).strip_edges()
	line = RegEx.create_from_string("\\s+").sub(line, " ", true)
	if not line.is_empty():
		out.append(line)
	said.clear()


# --- the note's block ----------------------------------------------------------------------------

## [param block] with copy [param key]'s setting [param field] at [param value]: a copy at every default is not written, nor a
## setting at its default.
static func with_setting(block: Dictionary, key: String, field: String, value: Variant) -> Dictionary:
	var out := block.duplicate(true)
	var s: Dictionary = (out[key] as Dictionary) if out.get(key) is Dictionary else {}
	if value == null or value == (FIELDS[field] as Dictionary)["default"]:
		s.erase(field)
	else:
		s[field] = value
	if s.is_empty():
		out.erase(key)
	else:
		out[key] = s
	return out


## [param block] with copy [param from]'s settings kept under [param to], as a copy renamed or moved.
static func renamed(block: Dictionary, from: String, to: String) -> Dictionary:
	var out := block.duplicate(true)
	if out.has(from):
		out[to] = out[from]
		out.erase(from)
	return out


## [param block] without copy [param key], as a copy thrown away.
static func without(block: Dictionary, key: String) -> Dictionary:
	var out := block.duplicate(true)
	out.erase(key)
	return out


## The path a new copy takes among [param taken]: `copy.md`, then `copy 2.md`, `copy 3.md`... ([param stem] for `copy`)
static func new_key(taken: PackedStringArray, stem := "copy") -> String:
	var n := 1
	while true:
		var k := stem + ".md" if n == 1 else "%s %d.md" % [stem, n]
		if not taken.has(k):
			return k
		n += 1
	return ""


## A path a copy may be renamed to from [param asked] (its name as a person typed it), "" where it may not: in the folder, none
## hidden, no going up, a markdown file (`.md` added where it has none).
static func key_for(asked: String) -> String:
	var k := asked.strip_edges().replace("\\", "/").simplify_path()
	if k.is_empty() or k.begins_with("/") or k.begins_with("..") or k.contains("/../") or k.get_file().begins_with("."):
		return ""
	for part in k.split("/"):
		if String(part).begins_with("."):
			return ""
	if not (k.get_extension().to_lower() in EXTS):
		k += ".md"
	return k


# --- what others are handed ----------------------------------------------------------------------

## A show's brief as its agents are handed it: [param own] (the note's own words), then each of [param briefs]
## (`{title, words}`, the copies read as a brief) under its heading ([code]rules/copies.md[/code]).
static func brief_with(own: String, briefs: Array) -> String:
	var parts := PackedStringArray([own.strip_edges()])
	for b: Variant in briefs:
		var words := String((b as Dictionary).get("words", "")).strip_edges()
		if not words.is_empty():
			parts.append(Rules.say("copies.brief", {"title": String((b as Dictionary).get("title", ""))}).strip_edges()
				+ "\n\n" + words)
	return "\n\n".join(parts).strip_edges()


## The copies of the note at [param note] read as a brief, as [method brief_with] takes them: each `{title, words}`, read off
## the disk.
static func briefs_of(note: String, block: Dictionary) -> Array:
	var out: Array = []
	for c in read_as(read(note, block), "brief"):
		if c.own():
			continue
		out.append({"title": c.title(), "words": words_of(FileAccess.get_file_as_string(c.path))})
	return out
