extends RefCounted
class_name Book

## Book - a note read as a book ([NoteCopies]: its chapters, its pages, its back cover): what it is called, and what is printed
## in one binding of it, in order ([method sections]). The words are the files' own; what print does to them is done here, once,
## for every form the book is made in ([BookEpub], [BookTex]): the marks only a voice or a tool reads are taken out, straight
## quotes are turned, and a number the book keeps of itself is filled in ([method filled]).
##
## Its settings are the note's `book:` block ([constant FIELDS]), each binding's under its key in `bindings`
## ([constant BINDING_FIELDS]).
##
## Pure but for [method read], which reads the disk (a worker's).
##
## Test: tests/book/book_unit.gd.

const BLOCK := "book"
## The book's settings.
const FIELDS := {
	"trim": {"label": "Page", "type": "choice", "default": "6x9", "blurb": "The size of a printed page."},
	"paper": {"label": "Paper", "type": "choice", "default": "white", "blurb": "What it is printed on: how thick the spine is."},
	"face": {"label": "Type", "type": "choice", "default": "book", "options": ["book", "fell", "typed_plain"],
		"labels": {"book": "Garamond", "fell": "Fell", "typed_plain": "Typewriter"},
		"blurb": "The type its pages are set in."},
	"size": {"label": "Size", "type": "number", "min": 8.0, "max": 16.0, "step": 0.5, "default": 11.0, "suffix": " pt",
		"blurb": "How large its pages' type is."},
	"paragraphs": {"label": "Paragraphs", "type": "choice", "default": "indented", "options": ["indented", "parted"],
		"labels": {"indented": "Indented", "parted": "A space between"}, "blurb": "How one paragraph is told from the next."},
	"breaks": {"label": "Scene breaks", "type": "choice", "default": "stars", "options": ["stars", "space", "none"],
		"labels": {"stars": "* * *", "space": "A space", "none": "Not shown"},
		"blurb": "What a scene break (`---` on a line of its own) is in the book."},
	"contents": {"label": "Contents page", "type": "toggle", "default": true, "blurb": "A page listing the chapters."},
}
## A binding's own settings.
const BINDING_FIELDS := {
	"off": {"label": "Leave out", "type": "toggle", "default": false,
		"blurb": "Not one of the bindings this book comes in: nothing of it is made."},
	"pages": {"label": "Pages", "type": "whole", "min": 0, "max": 2000, "default": 0,
		"blurb": "How many pages the cover is cut for: 0, as many as the pages made here have. Set it for a book whose pages are printed from a file made elsewhere."},
	"sheet": {"label": "Cover's sheet", "type": "text", "default": "",
		"blurb": "The size of the cover's sheet as the printer's own template has it, in inches: `12.572 x 9.25`. Empty, worked out from the pages and the paper."},
}
## A number the book keeps of itself, `${NAME}` or `${NAME:what it says elsewhere}`: how many words it has, and how many come
## before the next note in square brackets on a quoted line.
const COUNTS := {"WORD_COUNT_IN_WORDS": "all", "NOTE_POSITION_IN_WORDS": "note"}
const COUNT := "\\$\\{([A-Z][A-Z0-9_]*)(?::([^}\\n]*))?\\}"

## The elisions a quote before is an apostrophe of ('em, 'tis).
const ELIDED := "^(?:em|tis|twas|til|till|round|cause|bout|n)\\b"

var title := ""
var subtitle := ""
var author := ""
var blurb := ""
## The note's `book:` block.
var block := {}
## Its chapters and pages, in the order they are printed.
var all: Array[Section] = []


## A chapter or a page of it: its heading, its words as its file has them, and the binding it is printed in alone ("" every one).
class Section:
	extends RefCounted
	var key := ""
	var heading := ""
	var words := ""
	var chapter := true
	var bound := ""


## A piece of a section as print has it: `text` a paragraph, `quote` its lines set apart, `heading` one inside a chapter, `break`
## between two scenes. A line keeps its `*italic*` and `**bold**`.
class Piece:
	extends RefCounted
	var what := "text"
	var lines := PackedStringArray()

	func _init(is_a: String, said := PackedStringArray()) -> void:
		what = is_a
		lines = said


## The book the note at [param note] is, off the disk, with the blocks [param over] in place of its file's where a card holds
## them.
static func read(note: String, over := {}) -> Book:
	var out := Book.new()
	var raw := FileAccess.get_file_as_string(note)
	var blocks := NoteStore.blocks_of(note).duplicate()
	blocks.merge(over, true)
	out.block = blocks.get(BLOCK, {}) if blocks.get(BLOCK) is Dictionary else {}
	var says := named(note, raw)
	out.title = says["title"]
	out.subtitle = says["subtitle"]
	out.author = says["author"]
	var copies: Variant = blocks.get(NoteCopies.BLOCK, {})
	for c in NoteCopies.read(note, copies if copies is Dictionary else {}):
		if c.read == "blurb" and out.blurb.is_empty():
			out.blurb = NoteCopies.words_of(FileAccess.get_file_as_string(c.path)).strip_edges()
		if not (c.read in ["chapter", "page"]):
			continue
		var s := Section.new()
		s.key = c.key
		s.heading = c.heading()
		s.words = FrontMatter.lf(NoteCopies.words_of(FileAccess.get_file_as_string(c.path)))
		s.chapter = c.read == "chapter"
		s.bound = String(c.setting("bound"))
		out.all.append(s)
	return out


## What the note at [param note], whose file holds [param raw], is called and by whom: `{title, subtitle, author}`, its file's name
## where it has no title.
static func named(note: String, raw: String) -> Dictionary:
	var out := {}
	for f: String in ["title", "subtitle", "author"]:
		out[f] = FrontMatter.field_of(raw, f).strip_edges()
	if String(out["title"]).is_empty():
		out["title"] = note.get_file().get_basename()
	return out


## The book's setting [param field] ([constant FIELDS]).
func setting(field: String) -> Variant:
	return block.get(field, (FIELDS[field] as Dictionary)["default"])


## What binding [param binding] keeps as its [param field] ([constant BINDING_FIELDS]).
func bound(binding: String, field: String) -> Variant:
	var b: Variant = block.get("bindings", {})
	var own: Variant = (b as Dictionary).get(binding, {}) if b is Dictionary else {}
	return (own as Dictionary).get(field, (BINDING_FIELDS[field] as Dictionary)["default"]) if own is Dictionary \
		else (BINDING_FIELDS[field] as Dictionary)["default"]


## The cover's settings: `design` (a key of [method CoverArt.all]), `picture` (a file, or one in the note's folder) and `set`,
## what was changed of each design by its key.
func cover() -> Dictionary:
	return block["cover"] if block.get("cover") is Dictionary else {}


## The cover's design with what the note set of it ([method CoverArt.tuned]).
func design() -> Dictionary:
	var key := design_key()
	var changed: Variant = cover().get("set", {})
	var own: Variant = (changed as Dictionary).get(key, {}) if changed is Dictionary else {}
	return CoverArt.tuned(Data.read("covers", key, CoverArt.SCHEMA), own if own is Dictionary else {})


func design_key() -> String:
	var key := String(cover().get("design", ""))
	return key if Data.has("covers", key) else "split"


## What is printed in [param binding], in order, each section's words with the marks no reader sees taken out and its counts
## filled.
func sections(binding: String) -> Array[Section]:
	var out: Array[Section] = []
	var words := PackedStringArray()
	for s in all:
		if s.bound.is_empty() or s.bound == binding:
			var own := Section.new()
			own.key = s.key
			own.heading = smart(s.heading)
			own.chapter = s.chapter
			own.words = printed(s.words)
			out.append(own)
			words.append(own.words if own.chapter else "")
	words = filled(words)
	for i in out.size():
		if out[i].chapter:
			out[i].words = words[i]
	return out


## The cover's words ([method CoverArt.draw]).
func cover_words() -> Dictionary:
	return {"title": smart(title), "subtitle": smart(subtitle), "author": smart(author), "blurb": smart(blurb)}


## What the book as printed in [param binding] is made from, for telling what was made from something else.
func stamp(binding: String) -> String:
	var parts := PackedStringArray([title, subtitle, author, binding])
	for f: String in FIELDS:
		parts.append(str(setting(f)))
	for s in all:
		if s.bound.is_empty() or s.bound == binding:
			parts.append("%s\n%s\n%s" % [s.heading, s.chapter, s.words])
	return "\u001f".join(parts).sha256_text()


# --- the words as print has them -----------------------------------------------------------------

## [param text] with what is written for a voice or a tool taken out - every comment, a line that is one gone whole and one inside
## a sentence closed up, a speaker's cue, and a word said a way (`[home]{held}`) its word alone.
static func printed(text: String) -> String:
	var out := RegEx.create_from_string("(?m)^[ \\t]*(?:<!--(?:(?!-->)[\\s\\S])*?-->[ \\t]*)+$\\n?").sub(text, "", true)
	var made := ""
	var at := 0
	for m in RegEx.create_from_string("([ \\t]*)<!--[\\s\\S]*?-->([ \\t]*)").search_all(out):
		made += out.substr(at, m.get_start() - at)
		at = m.get_end()
		var after := out.substr(at, 1)
		var before := made.right(1)
		var spaced := not (m.get_string(1) + m.get_string(2)).is_empty()
		if spaced and not before in ["", "\n"] and not after in ["", "\n"]:
			var closes := after in [",", ".", ";", ":", "!", "?", ")", "]", "…", "”", "’"] \
				or (after in ["\"", "'"] and m.get_string(2).is_empty())
			made += "" if closes else " "
	out = made + out.substr(at)
	var lines := PackedStringArray()
	for line in out.split("\n"):
		if Manuscript.speaker_of_line(line).is_empty():
			lines.append(line)
	return Manuscript.plain("\n".join(lines))


## [param words] (the book's, in order) with every count ([constant COUNTS]) written out in words: what each says is counted too,
## so they are filled until they no longer change. A name that is none of them says what stands after its colon, or itself.
static func filled(words: PackedStringArray) -> PackedStringArray:
	var rx := RegEx.create_from_string(COUNT)
	var whole := "\n\u001e\n".join(words)
	if rx.search(whole) == null:
		return words
	var says := {}
	for name: String in COUNTS:
		says[name] = "nothing"
	var now := ""
	for _again in 12:
		var out := ""
		var at := 0
		for m in rx.search_all(whole):
			out += whole.substr(at, m.get_start() - at)
			at = m.get_end()
			var name := m.get_string(1)
			out += String(says[name]) if says.has(name) else m.get_string(2) if m.get_string().contains(":") else m.get_string()
		out += whole.substr(at)
		if out == now:
			break
		now = out
		var note := RegEx.create_from_string("(?m)^>[ \\t]*\\[").search(now)
		says = {"WORD_COUNT_IN_WORDS": number(count(now)),
			"NOTE_POSITION_IN_WORDS": number(count(now.substr(0, note.get_start())) if note != null else 0)}
	return now.split("\n\u001e\n")


## How many words [param text] prints: what stands between its spaces, a quote's mark no word.
static func count(text: String) -> int:
	return RegEx.create_from_string("(?m)(?!^>[ \\t])(?!\u001e)\\S+").search_all(text).size()


## [param n] in English words, hyphens and "and" where a book has them: thirty-one thousand nine hundred and ninety.
static func number(n: int) -> String:
	if n < 0 or n >= 1000000:
		return str(n)
	if n == 0:
		return "zero"
	var parts := PackedStringArray()
	if n >= 1000:
		parts.append(_under_thousand(n / 1000) + " thousand")
	var rest := n % 1000
	if rest >= 100:
		parts.append(TextNorm.ONES[rest / 100] + " hundred")
	if rest % 100 > 0:
		parts.append(("and " if n >= 100 else "") + _under_hundred(rest % 100))
	return " ".join(parts)


static func _under_thousand(n: int) -> String:
	if n < 100:
		return _under_hundred(n)
	return "%s hundred%s" % [TextNorm.ONES[n / 100], " and " + _under_hundred(n % 100) if n % 100 > 0 else ""]


static func _under_hundred(n: int) -> String:
	return TextNorm.cardinal(n).replace(" ", "-")


## [param text] with its straight quotes turned: the ones round what is said, a word's apostrophe, a letter or a year left out
## ('tis, '90s). Its dashes are the author's.
static func smart(text: String) -> String:
	if not (text.contains("'") or text.contains("\"")):
		return text
	var elided := RegEx.create_from_string("(?i)" + ELIDED)
	var out := PackedStringArray()
	for i in text.length():
		var c := text[i]
		if c != "'" and c != "\"":
			out.append(c)
			continue
		# (a mark of italics or bold is no letter: what is before and after it is)
		var before := _next(text, i, -1)
		var after := _next(text, i, 1)
		var opens := not after.is_empty() and not _blank(after)
		if c == "'":
			if _letter(before) or (not after.is_empty() and after.is_valid_int()) or elided.search(text.substr(i + 1, 12)) \
				!= null:
				opens = false
			elif before in [",", ".", "!", "?", ";", ":", "…"]:
				opens = false
			out.append("‘" if opens else "’")
		else:
			if _letter(before) or before in [",", ".", "!", "?", ";", ":", ")", "]", "}", "…", "'", "’"]:
				opens = false
			out.append("“" if opens else "”")
	return "".join(out)


static func _next(text: String, at: int, by: int) -> String:
	var i := at + by
	while i >= 0 and i < text.length() and text[i] == "*":
		i += by
	return text[i] if i >= 0 and i < text.length() else ""


static func _blank(c: String) -> bool:
	return c.strip_edges().is_empty()


static func _letter(c: String) -> bool:
	return not c.is_empty() and (c.to_lower() != c.to_upper() or c.is_valid_int())


## A section's words [param text] as its pieces, in order, quotes turned.
static func pieces(text: String) -> Array[Piece]:
	var out: Array[Piece] = []
	var said := PackedStringArray()
	var quoted := PackedStringArray()
	for line: String in Array(text.split("\n")) + [""]:
		var bare := line.strip_edges()
		var quote := bare.begins_with(">")
		if not quote and not quoted.is_empty():
			out.append(Piece.new("quote", quoted))
			quoted = PackedStringArray()
		var rule := RegEx.create_from_string("^([-*_])(\\s*\\1){2,}$").search(bare) != null
		var heading := RegEx.create_from_string("^#{1,6}\\s+(.*?)\\s*#*$").search(bare)
		if (bare.is_empty() or quote or rule or heading != null) and not said.is_empty():
			out.append(Piece.new("text", PackedStringArray([smart(" ".join(said))])))
			said = PackedStringArray()
		if quote:
			quoted.append(smart(bare.substr(1).strip_edges()))
		elif rule:
			out.append(Piece.new("break"))
		elif heading != null:
			out.append(Piece.new("heading", PackedStringArray([smart(heading.get_string(1))])))
		elif not bare.is_empty():
			said.append(bare)
	return out


## [param line] cut where its italics and bold begin and end: `[words, italic, bold]` each, its asterisks gone; one inside the
## other is both. An asterisk that begins or ends nothing is itself.
static func runs(line: String) -> Array:
	# each run of asterisks: where it is, how many are left of it, and whether one may begin or end at it
	var marks: Array = []
	for m in RegEx.create_from_string("\\*+").search_all(line):
		var after := line.substr(m.get_end(), 1)
		var before := line.substr(m.get_start() - 1, 1) if m.get_start() > 0 else ""
		marks.append({"at": m.get_start(), "end": m.get_end(), "n": m.get_string().length(), "opens": not _blank(after),
			"closes": not _blank(before)})
	var cuts := {}                   # where one begins or ends -> how italic and how bold turn there
	for i in marks.size():
		var j := i - 1
		while bool(marks[i]["closes"]) and int(marks[i]["n"]) > 0 and j >= 0:
			if not bool(marks[j]["opens"]) or int(marks[j]["n"]) == 0:
				j -= 1
				continue
			var two := int(marks[i]["n"]) >= 2 and int(marks[j]["n"]) >= 2
			var turn := Vector2i(0, 1) if two else Vector2i(1, 0)
			cuts[int(marks[j]["end"])] = (cuts.get(int(marks[j]["end"]), Vector2i.ZERO) as Vector2i) + turn
			cuts[int(marks[i]["at"])] = (cuts.get(int(marks[i]["at"]), Vector2i.ZERO) as Vector2i) - turn
			marks[j]["n"] = int(marks[j]["n"]) - (2 if two else 1)
			marks[i]["n"] = int(marks[i]["n"]) - (2 if two else 1)
			# (what was left open between the two begins nothing)
			for k in range(j + 1, i):
				marks[k]["opens"] = false
	var out: Array = []
	var way := Vector2i.ZERO
	var said := ""
	var at := 0
	for mark: Dictionary in marks + [{"at": line.length(), "end": line.length(), "n": 0}]:
		said += line.substr(at, int(mark["at"]) - at)
		at = int(mark["end"])
		var next := way + (cuts.get(int(mark["at"]), Vector2i.ZERO) as Vector2i)
		if int(mark["end"]) != int(mark["at"]):
			next += cuts.get(int(mark["end"]), Vector2i.ZERO) as Vector2i
		if next != way or mark["at"] == line.length():
			if not said.is_empty():
				out.append([said, way.x > 0, way.y > 0])
			said = ""
			way = next
		said += "*".repeat(int(mark["n"]))
	return out
