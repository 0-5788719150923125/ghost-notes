extends "res://tests/unit_ok_case.gd"

## A note's copies (src/note/note_copies.gd): a unit of tests/note/note_units_check.gd (`-- --only=note_copies_unit`)
##
## - found: every markdown file in the folder beside the note and the folders under it, sorted, none hidden (control: a picture
##   there is not a copy).
## - of: the note's own words first, read as its script (as its brief where a show's words are), then each copy as the note's
##   block says; one the block names nothing for, or names a way only the note's own words are read, is Notes.
## - a corpus's lines: each paragraph and list item, marks, headings, rules and code taken out (control: a heading is no line).
## - one note, one world: a copy carrying a ghost: block is wrong; frontmatter of its own is not.
## - the block kept: a setting at its default unwritten, a copy renamed and thrown away, a new copy's name and a name typed.
## - a show's brief: the note's own words, then each brief copy under its heading.

const ROOT := "user://note_copies_unit"


func _init() -> void:
	Files.remove_tree(ROOT)
	_found()
	_of()
	_lines()
	_wrong()
	_block()
	_brief()
	_printed()
	Files.remove_tree(ROOT)
	print("note_copies_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _note() -> String:
	var note := ROOT.path_join("show.md")
	_write(note, "---\ntitle: Show\n---\nThe note's own words.\n")
	_write(ROOT.path_join("show/BRIEF.md"), "What the show is.\n")
	_write(ROOT.path_join("show/people/vendor.md"), "- Fresh fish!\n- Two for one.\n")
	_write(ROOT.path_join("show/.hidden.md"), "not a copy\n")
	_write(ROOT.path_join("show/.drafts/old.md"), "not a copy\n")
	_write(ROOT.path_join("show/reference.png"), "PNG")
	return note


func _found() -> void:
	var note := _note()
	var got := NoteCopies.found(note)
	_ok(got == PackedStringArray(["BRIEF.md", "people/vendor.md"]),
		"found: each markdown file beside the note and under it, sorted, none hidden (%s)" % str(got))
	_ok(not got.has("reference.png"), "control: a picture beside the note is not a copy")
	_ok(NoteCopies.folder_of(note) == ROOT.path_join("show"), "the folder is the note's own name beside it")
	_ok(NoteCopies.found(ROOT.path_join("none.md")).is_empty(), "a note with no folder has no copies beside it")


func _of() -> void:
	var note := ROOT.path_join("show.md")
	var block := {"people/vendor.md": {"read": "corpus", "voice": "Dry"}, "BRIEF.md": {"read": "script"}}
	var copies := NoteCopies.of(note, block, PackedStringArray(["BRIEF.md", "people/vendor.md", "loose.md"]))
	_ok(copies.size() == 4 and copies[0].own() and copies[0].read == "script" and copies[0].path == note,
		"the note's own words first, read as its script")
	_ok(NoteCopies.of(note, block, PackedStringArray(), true)[0].read == "brief",
		"...as its brief where a show's words are its brief")
	_ok(copies[2].read == "corpus" and String(copies[2].setting("voice")) == "Dry"
		and is_equal_approx(float(copies[2].setting("every")),
		8.0), "a copy as the block says, its settings with their defaults")
	_ok(copies[3].read == "notes", "a copy the block names nothing for is Notes")
	_ok(copies[1].read == "notes", "...and one it names a way only the note's own words are read")
	_ok(copies[2].title() == "people/vendor" and copies[0].title() == "show", "what each is called")
	_ok(NoteCopies.read_as(copies, "corpus").size() == 1, "the copies read one way")


func _printed() -> void:
	_ok(NoteCopies.heading_of("c/03-the-way-of-salt.md") == "The Way of Salt" and NoteCopies.heading_of("chapter 2.md")
		== "Chapter 2",
		"a chapter is headed by its file's name, its number left out")
	_ok(NoteCopies.heading_of("On McHale.md") == "On McHale" and NoteCopies.heading_of("1984.md") == "1984",
		"control: a name with capitals, and one all number, as written")
	var note := ROOT.path_join("show.md")
	var block := {"a.md": {"read": "chapter"}, "b.md": {"read": "chapter"}, "c.md": {"read": "chapter"},
		"end.md": {"read": "page", "stands": "after"},
		"front.md": {"read": "page"}}
	var files := PackedStringArray(["a.md", "b.md", "c.md", "end.md", "front.md", "notes.md"])
	var keys := func(b: Dictionary) -> Array:
		return NoteCopies.of(note, b, files).map(func(c: NoteCopies.Copy) -> String: return c.key)
	_ok(keys.call(block) == ["", "front.md", "a.md", "b.md", "c.md", "end.md", "notes.md"],
		"pages before, chapters, pages after, the rest %s"
		% str(keys.call(block)))
	var up := NoteCopies.moved(block, NoteCopies.of(note, block, files), "c.md", -1)
	_ok(keys.call(up) == ["", "front.md", "a.md", "c.md", "b.md", "end.md", "notes.md"], "a chapter moved is where it was put %s"
		% str(keys.call(up)))
	_ok(NoteCopies.moved(block, NoteCopies.of(note, block, files), "a.md", -1) == block
		and NoteCopies.moved(block, NoteCopies.of(note, block, files), "notes.md", 1) == block,
			"control: not past the first, and notes have no place")
	_ok(NoteCopies.offers("chapter", ["copies", "book"]) and not NoteCopies.offers("chapter", ["copies"])
		and NoteCopies.offers("corpus", ["copies"]) and not NoteCopies.offers("corpus", ["copies", "book"])
		and not NoteCopies.offers("script", ["copies"]),
			"a book is offered chapters and no crowd; the own words' way is never offered")
	_ok(NoteCopies.offers("appendix", ["copies", "paper"]) and NoteCopies.offers("chapter", ["copies", "paper"])
		and not NoteCopies.offers("page", ["copies", "paper"]) and not NoteCopies.offers("appendix", ["copies", "book"]),
			"a paper is offered chapters and an appendix, and no page of a book's (control: a book, no appendix)")
	block = {"a.md": {"read": "appendix"}, "b.md": {"read": "appendix"}, "end.md": {"read": "chapter"}}
	files = PackedStringArray(["a.md", "b.md", "end.md", "notes.md"])
	keys = func(b: Dictionary) -> Array:
		return NoteCopies.of(note, b, files).map(func(c: NoteCopies.Copy) -> String: return c.key)
	_ok(keys.call(block) == ["", "end.md", "a.md", "b.md", "notes.md"], "appendices follow the chapters %s"
		% str(keys.call(block)))
	up = NoteCopies.moved(block, NoteCopies.of(note, block, files), "b.md", -1)
	_ok(keys.call(up) == ["", "end.md", "b.md", "a.md", "notes.md"],
		"...and one moved is where it was put %s" % str(up))


func _lines() -> void:
	var text := "---\ntitle: Vendor\n---\n# Things the vendor says\n\nFresh **fish**, caught\nthis morning!\n\n" \
		+ "- Two for one. <!-- voice: Dry -->\n- Mind the ice.\n\n---\n\n```\ncode is not said\n```\n\n1. Last call.\n"
	var lines := NoteCopies.lines_of(text)
	_ok(lines == PackedStringArray(["Fresh fish, caught this morning!", "Two for one.", "Mind the ice.", "Last call."]),
		"a corpus's lines: each paragraph and list item, marks, headings, rules and code taken out (%s)" % str(lines))
	_ok(not lines.has("Things the vendor says"), "control: a heading is no line")
	_ok(NoteCopies.lines_of("").is_empty(), "no words, no lines")


func _wrong() -> void:
	_ok(not NoteCopies.wrong_of("---\nghost:\n  voice: {}\n---\nWords.\n").is_empty(),
		"one note, one world: a copy carrying a ghost: block is wrong")
	_ok(NoteCopies.wrong_of("---\ntitle: A page\n---\nWords.\n").is_empty(), "control: frontmatter of its own is not")
	_ok(NoteCopies.words_of("---\ntitle: A page\n---\nWords.\n").strip_edges() == "Words.", "a copy's words are after it")


func _block() -> void:
	var b := NoteCopies.with_setting({}, "a.md", "read", "corpus")
	_ok(b == {"a.md": {"read": "corpus"}}, "a setting written under its copy")
	_ok(NoteCopies.with_setting(b, "a.md", "read", "notes").is_empty(), "a copy at every default is not written")
	var kept := NoteCopies.Copy.new()
	_ok(NoteCopies.heard_in(kept, 7) and NoteCopies.heard_in(kept, 8), "a corpus is heard in every episode")
	kept.settings = {"only": 7}
	_ok(NoteCopies.heard_in(kept, 7) and not NoteCopies.heard_in(kept, 8), "...or in the one it is kept to, and no other")
	_ok(NoteCopies.renamed(b, "a.md", "b.md") == {"b.md": {"read": "corpus"}}, "a copy renamed keeps its settings")
	_ok(NoteCopies.without(b, "a.md").is_empty(), "a copy thrown away takes them with it")
	_ok(NoteCopies.new_key(PackedStringArray(["copy.md", "copy 2.md"])) == "copy 3.md", "a new copy's name, numbered when taken")
	_ok(NoteCopies.key_for("people/vendor") == "people/vendor.md" and NoteCopies.key_for("../out.md").is_empty()
		and NoteCopies.key_for(".hid.md").is_empty() and NoteCopies.key_for("a/.b/c.md").is_empty(),
		"a name typed: in the folder, none hidden, a markdown file")


func _brief() -> void:
	var said := NoteCopies.brief_with("The show.", [{"title": "people/vendor", "words": "Sells fish."}, {"title": "empty",
		"words": "  "}])
	_ok(said.begins_with("The show.") and said.contains("\"people/vendor\"") and said.ends_with("Sells fish.")
		and not said.contains("empty"), "a show's brief: its own words, then each brief copy under its heading (%s)"
		% said.replace("\n", " / "))
	var note := ROOT.path_join("show.md")
	_note()
	var briefs := NoteCopies.briefs_of(note, {"BRIEF.md": {"read": "brief"}})
	_ok(briefs.size() == 1 and String((briefs[0] as Dictionary)["words"]).strip_edges() == "What the show is.",
		"the brief copies read off the disk")
