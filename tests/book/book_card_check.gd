extends "res://tests/probe_case.gd"

## book_card_check - a note made a book on its panel ([BookCard], [BookBake], [CopiesList], [ScriptWriter]), on a note made in a
## folder of the test's own with two chapters beside it.
##
##   tests/run_boot_probe.sh tests/book/book_card_check.gd 120
##
## - The card of its words is titled Chapters (control: Contents on a plain note), "+ Add" offers a chapter, a page and a back
##   cover and no crowd (control: a plain note is offered the crowd and no chapter), and the note's own words are its brief.
## - A chapter added goes after the last, in its folder; ↑ moves it before it, and the book is printed so.
## - The cover of the binding selected is drawn; a color changed on the card draws another (control: nothing changed, none).
## - The Pipeline's rows are each binding's; Generate makes the ebook's cover and then its file (control: the file not before its
##   cover), and a chapter written since makes the file stale and leaves the cover made.
## - A cover's pages set by hand and pages made that are not so many are said.
## - Refine on a chapter's tab is its own conversation, told it is a chapter and handed the brief (control: the own words' is
##   not).
## - A Voice is refused beside a Book, with why (control: a Sound is not).

const ROOT := "user://book_card_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	get_tree().root.size = Vector2i(1280, 720)
	Files.remove_tree(ROOT)
	var keep := NoteStore.root
	NoteStore.root = ROOT
	var note := ROOT.path_join("Low Tides.md")
	Files.write_text(note, "---\ntitle: Low Tides\nsubtitle: A Year of Salt\nauthor: Ann Other\nghost:\n  book: {}\n  copies:\n"
		+ "    parts/1-salt.md:\n      read: chapter\n    parts/2-the-tide.md:\n      read: chapter\n---\nA book about a harbor.\n")
	var dir := NoteCopies.folder_of(note)
	Files.write_text(dir.path_join("parts/1-salt.md"), "One.\n")
	Files.write_text(dir.path_join("parts/2-the-tide.md"), "Two.\n")
	var np := NotePanel.new()
	np.path = note
	add_child(np)
	await _until(func() -> bool: return np.up)
	var card := np._cards.get("book") as BookCard
	_ok(card != null, "the note has a Book card")
	if card != null:
		card.bake.folder = ROOT.path_join("made")
		await _until(func() -> bool: return card.bake.book != null and not card.bake.looking())
		_words(np)
		await _chapters(np, card)
		await _cover(card)
		await _made(np, card, dir)
		_refine(np)
	np.queue_free()
	await _frames(4)
	_ok(Components.cannot_attach("voice", ["copies", "book"]).contains("Book")
		and not Components.slot_note("sound", ["copies", "book"]).contains("Book"),
			"a Voice is refused beside a Book (control: a Sound is not)")
	NoteStore.root = keep
	Files.remove_tree(ROOT)
	print("book_card_check: " + ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _frames(n := 4) -> void:
	for _i in n:
		await get_tree().process_frame


# Until [param done] says so, 20 s at most.
func _until(done: Callable) -> void:
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await get_tree().process_frame


func _looked(card: BookCard) -> void:
	await _frames(3)
	await _until(func() -> bool: return not card.bake.looking())


func _words(np: NotePanel) -> void:
	print("-- its words")
	var titles: Array = np._panel.cards().map(func(c: Card) -> String: return c.title)
	_ok(titles.has("Chapters") and not titles.has("Contents"), "the card of its words is titled Chapters %s" % str(titles))
	_ok(Components.contents_title(["copies"]) == "Contents", "control: Contents on a plain note")
	var list := np._writer.copies
	list._list_offers()
	var pop := list.add.get_popup()
	var offers: Array = range(pop.item_count).map(func(i: int) -> String: return pop.get_item_text(i))
	_ok(offers.has("Chapter") and offers.has("Page") and offers.has("Back cover") and not offers.has("Crowd"),
		"+ Add offers what a book is made of %s" % str(offers))
	_ok(NoteCopies.offers("corpus", ["copies"]) and not NoteCopies.offers("chapter", ["copies"]),
		"control: a plain note is offered a crowd and no chapter")
	_ok(list.own.tag() == "brief", "its own words are its brief (%s)" % list.own.tag())


func _heads(card: BookCard) -> Array:
	return card.bake.book.sections("ebook").map(func(s: Book.Section) -> String: return s.heading)


func _chapters(np: NotePanel, card: BookCard) -> void:
	print("-- its chapters")
	var list := np._writer.copies
	_ok(_heads(card) == ["Salt", "The Tide"], "it is printed in the order of its files %s" % str(_heads(card)))
	list._add("Chapter")
	np._writer._leave()
	await _looked(card)
	_ok(_heads(card) == ["Salt", "The Tide", "Chapter"]
		and FileAccess.file_exists(NoteCopies.folder_of(np.path).path_join("parts/chapter.md")),
		"a chapter added goes after the last, in its folder %s" % str(_heads(card)))
	list._move("parts/chapter.md", -1)
	await _looked(card)
	_ok(_heads(card) == ["Salt", "Chapter", "The Tide"], "moved, it is printed where it was put %s" % str(_heads(card)))


func _cover(card: BookCard) -> void:
	print("-- its cover")
	card._select("ebook")
	await _until(func() -> bool: return card._drawn == "ebook" + card.bake.cover_stamp("ebook"))
	_ok(card._picture.texture != null, "the cover of the binding selected is drawn")
	var was := card._picture.texture.get_image() if card._picture.texture != null else null
	card._draw_cover()
	await _frames(3)
	_ok(was != null and card._picture.texture.get_image().get_data() == was.get_data(),
		"control: nothing changed, it is the same one")
	card._put(["cover", "set", "split", "ink_ink"], "#803020", null)
	await _looked(card)
	await _until(func() -> bool: return card._drawn == "ebook" + card.bake.cover_stamp("ebook"))
	_ok(card._picture.texture.get_image().get_data() != was.get_data(), "a color changed draws another")
	_ok(card.capture() == {"cover": {"set": {"split": {"ink_ink": "#803020"}}}}, "and is all its block keeps %s"
		% str(card.capture()))


func _made(np: NotePanel, card: BookCard, dir: String) -> void:
	print("-- what is made")
	var section: PipelineSection = card.pipeline()
	_ok((section as MadeSteps).problems().is_empty(), "the Pipeline can read it %s" % str((section as MadeSteps).problems()))
	_ok(Array(card.bake.steps())
		== ["cover:ebook", "file:ebook", "pages:hardcover", "cover:hardcover", "pages:paperback", "cover:paperback"],
		"a row for each binding's pages and cover, and the ebook's %s" % str(card.bake.steps()))
	for k: String in ["hardcover", "paperback"]:
		card._put(["bindings", k, "off"], true, false)
	await _looked(card)
	section.make()
	_ok(card.bake.state("file:ebook") == "missing" and card.bake.state("cover:ebook") == "running",
		"control: the file is not made before its cover")
	await _until(func() -> bool: return not card.bake.busy())
	await _frames(2)
	section.make()
	await _until(func() -> bool: return not card.bake.busy())
	_ok(card.bake.state("cover:ebook") == "made" and card.bake.state("file:ebook") == "made",
		"Generate makes the cover, then the file (%s, %s)"
		% [card.bake.said("cover:ebook"), card.bake.said("file:ebook")])
	Files.write_text(dir.path_join("parts/1-salt.md"), "One, written again.\n")
	card.bake.look()
	await _looked(card)
	_ok(card.bake.state("file:ebook") == "stale" and card.bake.state("cover:ebook") == "made",
		"a chapter written since makes the file stale, and leaves the cover")
	card._put(["bindings", "paperback"], {"pages": 143}, null)
	card.bake._made["pages:paperback"] = {"stamp": "", "file": "", "pages": 119, "said": ""}
	await _looked(card)
	_ok(card.wrong_of("paperback").contains("119"), "a cover cut for other pages than were made is said (%s)"
		% card.wrong_of("paperback"))
	card.bake._made["pages:paperback"]["pages"] = 143
	_ok(card.wrong_of("paperback").is_empty(), "control: as many, and it is not")


func _refine(np: NotePanel) -> void:
	print("-- talked over")
	var w := np._writer
	w.open_copy("parts/1-salt.md")
	var ed := w._tabs.get_current_tab_control() as CopyEditor
	_ok(ed != null and ed.marks == "chapter", "a chapter opens in a tab with a chapter's marks")
	if ed == null:
		return
	var told := w._talked_beside(ed)
	_ok(told.chat != w.chat() and told.chat.dir != w.chat().dir, "its conversation is its own")
	_ok(bool(w.about_copy(ed)["chapter"]) and String(told.chat.read_note.call()).contains("A book about a harbor."),
		"told it is a chapter, and handed the brief")
	var says := WriterChat.system_of(w.about_copy(ed), true)
	_ok(says.contains("printed exactly as you leave it") and not says.contains("{{"), "...in the words its writer is given")
	_ok(not WriterChat.system_of(w.about(), true).contains("printed exactly as you leave it")
		and WriterChat.system_of(w.about(), true).contains("The brief of a book"),
			"control: the own words' writer is told it is the brief")
	w._leave()
