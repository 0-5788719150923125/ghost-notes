extends "res://tests/unit_ok_case.gd"

## passage_marks_unit - a script's marks on the book it reads from ([PassageMarks], against tests/fixtures/verses.txt). No
## renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=passage_marks_unit`)
##
## - A reading lands its words on their verse, each on its own word of it, and the speaker's own words on none; a part of the
##   reference read is still a run of it.
## - A reading that is not word for word is a fault that quotes the passage (control: the same reading as the text has it is
##   none), and so is a reference the text has not, a turn neither forward nor back and a mark on words not just read.
## - Each mark falls after the words said before it, in order: an opening, a turn, an underline; a mark inside a reading
##   underlines what was read up to it and the reading goes on.
## - A comment that is no mark of these, in a reading or out of one, changes nothing (control: the same comment written as a
##   mark is one more).
## - The words read that the page has in italics are written so, the speaker's own and the page's others as they were (control: a
##   reading of none is the script untouched); one an author stressed already, alone or in a run, is left; the same words are
##   said.
## - The references a line of prose names are found, the longer name kept where one ends in another (`1 John` is never also
##   `John`) - only those the text has. A chapter and verse with no book is of the book named last before it that has one, in
##   the line or in what stood before it (control: with no book named anywhere, it is no reference).

const NAMES := {"2SA": "2 Samuel", "MAR": "Mark", "JOH": "John", "JUD": "Jude"}

const SCRIPT := """Okay so turn with me.
<!-- open: Mark 11 -->
I love this one. <!-- read: Mark 11:12-14 -->And on the morrow, when they were come from Bethany, he was hungry: And
seeing a fig tree<!-- mark: fig tree --> afar off having leaves<!-- /read --> Leaves. I just, wow.
<!-- turn: forward -->
Huh.
<!-- turn: back -->
<!-- read: Mark 11:13 -->he found nothing but leaves<!-- /read -->
"""


func _initialize() -> void:
	print("passage_marks_unit")
	var t := VerseText.parse(FileAccess.get_file_as_string("res://tests/fixtures/verses.txt"))
	var r := PassageMarks.read(SCRIPT, t, NAMES)
	_ok(r.faults.is_empty(), "a script read as the text has it has no faults (%s)" % [r.faults])
	var v12 := t.find("MAR 11:12").x
	var first := r.spoken.find("morrow")
	_ok(first > 0 and r.verse_of[first] == v12 and r.word_of[first] == 3,
		"a word read is its verse's own word (morrow: verse %d word %d)" % [
		r.verse_of[first] if first >= 0 else -9, r.word_of[first] if first >= 0 else -9])
	_ok(r.verse_of[r.spoken.find("okay")] == -1 and r.verse_of[r.spoken.find("wow")] == -1,
		"the speaker's own words are no word of the page")
	var fig := r.spoken.find("fig")
	_ok(r.verse_of[fig] == v12 + 1 and r.word_of[fig] == 3, "a reading runs on into the next verse")
	var again := r.spoken.rfind("leaves")
	_ok(r.verse_of[again] == v12 + 1 and r.word_of[again] == VerseText.plain(t.lines[v12 + 1]).split(" ", false).find("leaves;"),
		"a part of a verse read is a run of it")

	var verbs: Array = r.events.map(func(e: PassageMarks.Event) -> String: return e.verb)
	_ok(verbs == ["open", "read", "mark", "read", "turn", "turn", "read"], "each mark in the order it falls (%s)"
		% [verbs])
	var ats: Array = r.events.map(func(e: PassageMarks.Event) -> int: return e.at)
	var rising := true
	for i in range(1, ats.size()):
		rising = rising and int(ats[i]) >= int(ats[i - 1])
	_ok(rising and int(ats[0]) == 5, "...after the words said before it (the opening after %d)" % int(ats[0]))
	var mark := r.events[2]
	_ok(mark.verses == Vector2i(v12 + 1, v12 + 1) and mark.words == Vector2i(3, 4),
		"a mark inside a reading underlines what was just read (%s %s)" % [
		mark.verses, mark.words])
	_ok(r.events[4].by == 1 and r.events[5].by == -1, "a turn forward and a turn back")
	# a passage tagged some way these marks have not, in the talk and inside a reading
	var tagged := SCRIPT.replace("Huh.", "<!-- loved: John 3:16-17 -->Huh.").replace("was hungry:",
		"was <!-- loved: Mark 11:12 -->hungry:")
	var plain := PassageMarks.read(tagged, t, NAMES)
	_ok(tagged != SCRIPT and plain.faults.is_empty() and plain.spoken == r.spoken and plain.verse_of == r.verse_of
		and plain.events.size() == r.events.size(), "a comment that is no mark changes nothing (%d events, %s)"
		% [plain.events.size(), plain.faults])
	_ok(PassageMarks.read(SCRIPT.replace("Huh.", "<!-- open: John 3:16 -->Huh."), t, NAMES).events.size() == r.events.size() + 1,
		"control: one that is a mark is one more")

	var wrong := PassageMarks.read("<!-- read: Mark 11:14 -->And Jesus answered and said to it<!-- /read -->", t, NAMES)
	_ok(wrong.faults.size() == 1 and wrong.faults[0].contains("No man eat fruit of thee"),
		"a reading not word for word is a fault quoting the passage")
	var right := PassageMarks.read("<!-- read: Mark 11:14 -->And Jesus answered and said unto it<!-- /read -->", t, NAMES)
	_ok(right.faults.is_empty(), "control: the same reading as the text has it is none")
	var odd := PassageMarks.read("<!-- open: Luke 2 --> a <!-- turn: sideways --> b <!-- mark: zebra -->", t, NAMES)
	_ok(odd.faults.size() == 3, "a reference the text has not, a turn neither way and a mark on words not read are faults (%s)"
		% [odd.faults])
	_ok(PassageMarks.read("<!-- open: Mark 11 -->", VerseText.parse(""), NAMES).faults[0].contains("has not been fetched"),
		"with no text yet, a mark says it is being fetched")
	_ok(PassageMarks.marked(SCRIPT) and not PassageMarks.marked("plain <!-- delivery: fast --> words"),
		"a script with marks is known from one with none")

	var slant := func(script: String) -> String:
		var got := PassageMarks.read(script, t, NAMES)
		return PassageMarks.leaned(script, got, PassageMarks.italics(got, t))
	var vine := "Okay, a certain man. <!-- read: Mark 12:1 -->A certain man <!-- mark: man -->planted a vineyard, and set an hedge about it, and<!-- /read --> so."
	_ok(slant.call(vine) == vine.replace("-->A certain", "-->A *certain*").replace("about it,", "about *it*,"),
		"the words in italics on the page are written so (%s)" % slant.call(vine))
	_ok(slant.call(SCRIPT) == SCRIPT, "control: a reading of none is the script as it was")
	_ok(PassageMarks.read(slant.call(vine), t, NAMES).spoken == PassageMarks.read(vine, t, NAMES).spoken
		and PassageMarks.read(slant.call(vine), t, NAMES).faults.is_empty(), "the same words are said")
	var own: String = vine.replace("-->A certain man", "-->A *certain man*").replace("about it", "about **it**")
	_ok(slant.call(own) == own, "words stressed already are left as they are (%s)" % slant.call(own))
	_ok(PassageMarks.books_read(SCRIPT + "<!-- open: John 3 --> <!-- read: Luke 2:1 -->", NAMES)
		== PackedStringArray(["MAR", "JOH"]),
		"the books its marks name, those the text has")

	var refs := PassageMarks.references_in("Open at Mark 11:12-14, then 2 Samuel 21:19; she skips Luke 2 and jude 1:2.", t, NAMES)
	_ok(refs == PackedStringArray(["Mark 11:12-14", "2 Samuel 21:19", "jude 1:2"]),
		"the references prose names, those the text has (%s)" % [refs])

	var bare := PassageMarks.references_in("'leaves' in 11:13 is underlined, then John 3:16, then back to 11:12-14.", t, NAMES,
		"The book opens at Mark 11.")
	_ok(bare == PackedStringArray(["Mark 11:13", "John 3:16", "Mark 11:12-14"]),
		"a verse with no book is of the book named last that has it, and what stood before is read for its books alone (%s)"
		% [bare])
	_ok(PassageMarks.references_in("'leaves' in 11:13 is underlined.", t, NAMES).is_empty(),
		"CONTROL: with no book named anywhere, a chapter and verse is no reference")

	print("passage_marks_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)
