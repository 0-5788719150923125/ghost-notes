extends "res://tests/unit_case.gd"

## citations_unit - a note's sources found by their shape and printed as the note asks ([code]src/core/citations.gd[/code]). No
## renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=citations_unit`)
##
## - Found: every in-text citation of a paper's fixture - one source, several parted by semicolons, a page, `et al.`, `&`, a body
##   named as its author with `n.d.` - and none inside a comment (control: the same words out of the comment are one).
## - The references: the run of reference-shaped paragraphs at the end, the heading over them theirs whatever it says (control: a
##   heading named References over paragraphs not shaped like references finds none, and a note ending on prose finds none).
## - Matched: every source to its reference by first author and year (control: a source with no reference matches none, and its
##   note is its own words); a long author list shortened to its first and `et al.`, an address dropped.
## - Printed: inline as written; off with no citation left and the references kept; footnotes a mark for each source cited after
##   the punctuation that closed its citation, the references hidden with their heading or printed; footnoted text without its
##   marks is the off text (control: a mark left in is not).
## - The marks a page numbers its notes with: numbers, and letters past z.
## - The author's paper, read-only where it is on this machine: every citation found, every reference matched, the counts said.

const PAPER := "/home/crow/repos/rift/papers/cut-it-out/cut-it-out.md"

const FIXTURE := """---
title: A Paper
---
Every mother sent her son with the same goodbye: *Come back with your shield* (Plutarch, 1931). Nobody planned for it.

As boys we were kept hungry, so we would learn to steal (Plutarch, 1914). They took its children to schools (Horton, 2025; Howe, 2016). A line so blunt: "*Kill the Indian in him*" (Pratt, 1892, p. 46).

<!-- spread: a hall of boys, as the sayings have it (Plutarch, 1914) -->

A figure from long ago who never lived (Leavitt et al., 2015). I could ask strangers (Sandiford & Nungak, 2006). The nations begged (National Congress of American Indians, n.d.). A source nobody lists (Nobody, 1999).

<!-- unread -->

## References

Horton, K. (Producer). (2025). *Uncovering boarding schools* [Film]. Oregon Public Broadcasting. https://watch.opb.org/video/x

Howe, J. (Producer). (2016). *Unspoken* [Film]. KUED. https://www.youtube.com/watch?v=x

Leavitt, P. A., Covarrubias, R., Perez, Y. A., & Fryberg, S. A. (2015). "Frozen in time": The impact of media representations. *Journal of Social Issues, 71*(1), 39-53. https://doi.org/10.1111/josi.12095

National Congress of American Indians. (n.d.). *Ending the era of harmful mascots*. https://www.ncai.org/x

Plutarch. (1914). Lycurgus (B. Perrin, Trans.). In *Plutarch's lives* (Vol. 1). Harvard University Press.

Plutarch. (1931). Sayings of Spartan women (F. C. Babbitt, Trans.). In *Moralia* (Vol. 3). Harvard University Press.

Pratt, R. H. (1892). The advantages of mingling Indians with whites. Press of Geo. H. Ellis.

Sandiford, M., & Nungak, Z. (Directors). (2006). *Qallunaat! Why white people are funny* [Film]. National Film Board of Canada.
"""

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("citations_unit")
	_found()
	_references()
	_matched()
	_printed()
	_labels()
	_paper()
	print("citations_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _body() -> String:
	return Manuscript.strip_frontmatter(FIXTURE)


func _found() -> void:
	var c := Citations.cited(_body())
	var said: Array = c.map(func(x: Dictionary) -> String: return String(x["words"]))
	_ok(said == ["Plutarch, 1931", "Plutarch, 1914", "Horton, 2025; Howe, 2016", "Pratt, 1892, p. 46", "Leavitt et al., 2015",
		"Sandiford & Nungak, 2006", "National Congress of American Indians, n.d.", "Nobody, 1999"],
		"every citation found in order, none inside the comment: %s" % [said])
	var multi: Array = (c[2] as Dictionary)["sources"]
	_ok(multi.size() == 2 and String(multi[0]["first"]) == "horton" and String(multi[1]["year"]) == "2016",
		"several sources in one parenthesis, each its own")
	_ok(String((c[3]["sources"][0] as Dictionary)["page"]) == "p. 46", "a page kept with its source")
	_ok(String(c[4]["sources"][0]["first"]) == "leavitt" and String(c[5]["sources"][0]["first"]) == "sandiford"
		and String(c[6]["sources"][0]["first"]) == "nationalcongressofamericanindians"
		and String(c[6]["sources"][0]["year"]) == "n.d.", "et al., & and a body's name with n.d. read for their first author")
	var out := Citations.cited("A hall (Plutarch, 1914) of boys.")
	_ok(out.size() == 1 and String(out[0]["words"]) == "Plutarch, 1914",
		"control: the comment's words out of the comment are a citation")
	var bare := "<!-- a hall (Plutarch, 1914) -->"
	_ok(Citations.cited(bare).is_empty(), "...and inside one, none")


func _references() -> void:
	var r := Citations.references(_body())
	var entries: Array = r.get("entries", [])
	_ok(entries.size() == 8, "every reference found: %d" % entries.size())
	_ok(_body().substr(int(r["cut"])).begins_with("## References"), "the heading over them is theirs")
	_ok(String(entries[0]["first"]) == "horton" and String(entries[3]["first"]) == "nationalcongressofamericanindians"
		and String(entries[3]["year"]) == "n.d." and String(entries[7]["year"]) == "2006",
		"each read for its first author and year, a role or a body's name included")
	var named := "Words.\n\n## Works cited\n\nPratt, R. H. (1892). The advantages of mingling. Press.\n"
	var nr := Citations.references(named)
	_ok((nr.get("entries", []) as Array).size() == 1 and named.substr(int(nr["cut"])).begins_with("## Works cited"),
		"found by their shape under any heading")
	_ok(Citations.references("Words.\n\n## References\n\nThese are my notes, not sources.\n").is_empty(),
		"control: a heading named References over prose is none")
	_ok(Citations.references("He sailed (1914). Then he came home.\n\nThe end of it all.\n").is_empty(),
		"control: a note ending on prose has none")


func _matched() -> void:
	var entries: Array = Citations.references(_body())["entries"]
	var all := 0
	var hit := 0
	for c in Citations.cited(_body()):
		for s in c["sources"]:
			all += 1
			if Citations.matched(s, entries) >= 0:
				hit += 1
	_ok(all == 9 and hit == 8, "every source with a reference matched to it (%d of %d)" % [hit, all])
	var nobody: Dictionary = Citations.cited(_body()).back()
	_ok(Citations.matched(nobody["sources"][0], entries) == -1 and Citations.note_of(nobody["sources"][0], entries)
		== "Nobody, 1999",
		"control: a source with no reference matches none, its note its own words")
	var leavitt: Dictionary = Citations.cited(_body())[4]
	var note := Citations.note_of(leavitt["sources"][0], entries)
	_ok(note.begins_with("Leavitt, P. A., et al. (2015).") and not note.contains("https") and not note.contains("*"),
		"a long author list shortened, its address and emphasis dropped: %s" % note)
	var pratt := Citations.note_of(Citations.cited(_body())[3]["sources"][0], entries)
	_ok(pratt.ends_with(", p. 46."), "a page after its reference: %s" % pratt)
	var two: Array = (Citations.cited(_body())[2]["sources"] as Array).map(func(s: Dictionary) -> String:
		return Citations.note_of(s, entries))
	_ok(String(two[0]).begins_with("Horton, K. (Producer). (2025).")
		and String(two[1]).begins_with("Howe, J. (Producer). (2016)."),
		"two sources, two references: %s" % [two])


func _printed() -> void:
	var inline: Dictionary = Citations.printed(FIXTURE, {"citations": "inline"})
	_ok(String(inline["text"]) == FIXTURE and (inline["notes"] as PackedStringArray).is_empty(), "inline: as written")
	var off := String(Citations.printed(FIXTURE, {"citations": "off"})["text"])
	_ok(Citations.cited(Manuscript.strip_frontmatter(off)).is_empty() and off.contains("learn to steal. They")
		and off.contains("## References") and off.contains("Plutarch. (1914).") and off.begins_with("---\ntitle: A Paper"),
		"off: no citation left, the punctuation and the references kept")
	var foot: Dictionary = Citations.printed(FIXTURE, {"citations": "footnotes", "marks": "numbers", "references": "hidden"})
	var ft := String(foot["text"])
	var notes: PackedStringArray = foot["notes"]
	_ok(notes.size() == 9 and Citations.cited(Manuscript.strip_frontmatter(ft)).is_empty(),
		"footnotes: a note for each source cited")
	_ok(ft.contains("steal." + String.chr(Citations.MARK_BASE + 1) + " They")
		and ft.contains("shield*." + String.chr(Citations.MARK_BASE) + " Nobody")
		and ft.contains("him*\"." + String.chr(Citations.MARK_BASE + 4))
		and ft.contains("schools." + String.chr(Citations.MARK_BASE + 2) + String.chr(Citations.MARK_BASE + 3) + " A line"),
		"each mark after the punctuation that closed its citation, hard against it, one for each of its sources")
	_ok(not ft.contains("## References") and not ft.contains("Harvard University Press") and ft.contains("<!-- unread -->"),
		"the references hidden, heading and all")
	var kept := String(Citations.printed(FIXTURE, {"citations": "footnotes", "references": "printed"})["text"])
	_ok(kept.contains("## References") and kept.contains("Harvard University Press"), "...or printed")
	var off_kept := String(Citations.printed(FIXTURE, {"citations": "off", "references": "hidden"})["text"])
	_ok(off_kept.contains("## References"), "off prints the references as written: no footnote carries them")
	_ok(Citations.unmarked(kept) == off, "footnoted text without its marks is the off text")
	_ok(kept != off, "control: with its marks it is not")
	_ok(Array(Citations.marks_in("steal." + String.chr(Citations.MARK_BASE + 4))) == [4]
		and Citations.marks_in("steal.").is_empty(),
		"a token's marks read back")


func _labels() -> void:
	_ok(Citations.label_of(3, "numbers") == "3" and Citations.label_of(1, "letters") == "a"
		and Citations.label_of(26, "letters") == "z" and Citations.label_of(27, "letters") == "aa"
		and Citations.label_of(28, "letters") == "ab", "numbers, and letters past z")


func _paper() -> void:
	if not FileAccess.file_exists(PAPER):
		print("  skip the author's paper: not on this machine")
		return
	var text := FileAccess.get_file_as_string(PAPER)
	var body := Manuscript.strip_frontmatter(text)
	var c := Citations.cited(body)
	var r := Citations.references(body)
	var entries: Array = r.get("entries", [])
	var sources := 0
	var hit := 0
	var used := {}
	for x in c:
		for s in x["sources"]:
			sources += 1
			var i := Citations.matched(s, entries)
			if i >= 0:
				hit += 1
				used[i] = true
	var raw := Manuscript._rx(Manuscript.CITATION).search_all(body).size()
	print("  the paper: %d citations (%d sources), %d references, %d sources matched, %d references cited" % [c.size(), sources,
		entries.size(), hit, used.size()])
	_ok(c.size() == raw and c.size() == 18 and sources == 19, "the paper: every in-text citation found")
	_ok(entries.size() == 14 and body.substr(int(r["cut"])).begins_with("## References"), "the paper: every reference found")
	_ok(hit == sources and used.size() == entries.size(), "the paper: every source matched, every reference cited")
	var foot: Dictionary = Citations.printed(text, {"citations": "footnotes", "references": "hidden"})
	_ok((foot["notes"] as PackedStringArray).size() == 19 and Citations.unmarked(String(foot["text"])).length() < text.length(),
		"the paper footnoted: a note for each source cited")
