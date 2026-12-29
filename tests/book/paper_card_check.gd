extends "res://tests/probe_case.gd"

## paper_card_check - a note made a paper on its panel ([PaperCard], [PaperBake], [CopiesList], [ScriptWriter]), on a note made in
## a folder of the test's own with what it was written for beside it.
##
##   tests/run_boot_probe.sh tests/book/paper_card_check.gd 120
##
## - "+ Add" offers a chapter and an appendix, and no page or back cover (control: a book is offered those and no appendix).
## - The note's own words are the paper, no brief; its Title, Subtitle and Author are typed on their entry.
## - The card says how long it is; a style picked changes what its title block asks for, and only what is changed is kept.
## - Generate makes the Word file (control: words written since make it stale).
## - Refine on the paper is told it is one and handed the brief beside it (control: a plain note is not).
## - A Voice goes with a Paper and a Book does not.

const ROOT := "user://paper_card_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	get_tree().root.size = Vector2i(1280, 720)
	Files.remove_tree(ROOT)
	var keep := NoteStore.root
	NoteStore.root = ROOT
	var note := ROOT.path_join("On Salt.md")
	Files.write_text(note,
		"---\ntitle: On Salt\nauthor: Ann Other\nghost:\n  paper: {}\n  copies:\n    asked.md:\n      read: brief\n---\n"
		+ "Salt keeps (Reed, 2020).\n\n## References\n\nReed. (2020). *Salt*.\n")
	Files.write_text(NoteCopies.folder_of(note).path_join("asked.md"), "Four hundred words on one mineral.\n")
	var np := NotePanel.new()
	np.path = note
	add_child(np)
	await _until(func() -> bool: return np.up)
	var card := np._cards.get("paper") as PaperCard
	_ok(card != null, "the note has a Paper card")
	if card != null:
		card.bake.folder = ROOT.path_join("made")
		await _looked(card)
		_words(np)
		await _styled(card)
		await _made(np, card, note)
		_refine(np)
	np.queue_free()
	await _frames(4)
	_ok(Components.cannot_attach("voice", ["copies", "paper"]).is_empty()
		and Components.cannot_attach("book", ["copies", "paper"]).contains("Paper"),
			"a Voice goes with a Paper, and a Book does not")
	NoteStore.root = keep
	Files.remove_tree(ROOT)
	print("paper_card_check: " + ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _frames(n := 4) -> void:
	for _i in n:
		await get_tree().process_frame


# Until [param done] says so, 20 s at most.
func _until(done: Callable) -> void:
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await get_tree().process_frame


func _looked(card: PaperCard) -> void:
	await _frames(3)
	await _until(func() -> bool: return card.bake.paper != null and not card.bake.looking())


func _words(np: NotePanel) -> void:
	print("-- its words")
	var list := np._writer.copies
	list._list_offers()
	var pop := list.add.get_popup()
	var offers: Array = range(pop.item_count).map(func(i: int) -> String: return pop.get_item_text(i))
	_ok(offers.has("Chapter") and offers.has("Appendix") and not offers.has("Page") and not offers.has("Back cover"),
		"+ Add offers what a paper is made of %s" % str(offers))
	_ok(NoteCopies.offers("page", ["copies", "book"]) and not NoteCopies.offers("appendix", ["copies", "book"]),
		"control: a book is offered a page and no appendix")
	_ok(list.own.tag() == "paper" and not np._writer.is_brief(), "its own words are the paper, no brief (%s)" % list.own.tag())
	_ok(np._writer.shows_field("title") and np._writer.shows_field("subtitle") and np._writer.shows_field("author"),
		"what the title block takes from the note is typed there")


func _styled(card: PaperCard) -> void:
	print("-- how it is set")
	_ok(card.length_line() == "4 words · 2 without its 1 citation · 4 in the references", "how long it is: %s"
		% card.length_line())
	_ok(card.line_of("style").contains("single lines"), "an essay's lines (%s)" % card.line_of("style"))
	for e: EntryCard in card._entries.get_children():
		e.open = true
	card._put(["style"], "apa7", "essay")
	card._put(["lines", "course"], "GEO 1", "")
	card._restyled()
	await _looked(card)
	_ok(card.line_of("style").contains("APA 7") and card.line_of("style").contains("double lines")
		and card.line_of("lines") == "GEO 1", "a style picked, and what its title block says (%s; %s)"
		% [card.line_of("style"), card.line_of("lines")])
	card._put(["set", "apa7", "size"], 11.0, 12.0)
	card._put(["set", "apa7", "spacing"], 2.0, 2.0)
	_ok(card.capture() == {"style": "apa7", "lines": {"course": "GEO 1"}, "set": {"apa7": {"size": 11.0}}},
		"only what is changed is kept %s" % str(card.capture()))
	await _looked(card)


func _made(np: NotePanel, card: PaperCard, note: String) -> void:
	print("-- what is made")
	var section := card.pipeline() as MadeSteps
	_ok(section.problems().is_empty(), "the Pipeline can read it %s" % str(section.problems()))
	_ok(Array(card.bake.steps()) == ["word", "pages"], "a row for the Word file and the PDF")
	card.step_redo("word")
	await _until(func() -> bool: return not card.bake.busy())
	_ok(card.bake.state("word") == "made" and card.bake.file_of("word").get_file() == "on-salt.docx"
		and Files.size_of(card.bake.file_of("word")) > 2000, "the Word file is made (%s)" % card.bake.said("word"))
	np._writer.doc.allow_autosave_for_test()
	np._writer.text_edit.select_all()
	np._writer.text_edit.insert_text_at_caret("Salt keeps, still.\n")
	np._writer._leave()
	await _until(func() -> bool: return FileAccess.get_file_as_string(note).contains("still") and card.bake.state("word") == "stale")
	_ok(card.bake.state("word") == "stale", "words written since make it stale (%s)" % card.bake.state("word"))


func _refine(np: NotePanel) -> void:
	print("-- talked over")
	var w := np._writer
	_ok(String(w.chat().read_note.call()).contains("Four hundred words"), "its writer is handed what it was written for")
	var says := WriterChat.system_of(w.about(), true)
	_ok(says.contains("A paper: one document") and says.contains("makes a document from a note") and not says.contains("{{"),
		"...and told it is a paper")
	_ok(not WriterChat.system_of({"script": true}, true).contains("A paper: one document"), "control: a plain note's is not")
	w._leave()
