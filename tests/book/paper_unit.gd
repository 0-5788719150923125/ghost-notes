extends "res://tests/unit_ok_case.gd"

## A note read as a paper (src/book/paper.gd): a unit of tests/book/book_units_check.gd (`-- --only=paper_unit`)
##
## - its words become paragraphs, headings, list items, quotations and rules; a line that keeps its break keeps it (control: one
##   that does not is joined).
## - italics, bold and links are read, one inside the other too, and what a backslash keeps is itself.
## - the references begin on a page of their own and end at the next heading of their rank; an appendix file's own title is left
##   out and what is under it moves down (control: a heading in the text begins no page).
## - words are counted with and without citations, the references and what is attached apart (control: a span of years, a list's
##   number, are none).
## - a style says how it looks and the note what of it is changed; the title block leaves out what the note has nothing for.
## - an amendment's Section is bold and its Article a heading (control: in an essay neither).
## - every style in data/papers/ is whole, and what is made from the paper is stale once its words or style change.


func _init() -> void:
	var b := Paper.parsed("One\nline.  \nBroken.\n\n## Under\n\n- a\n  - b\n1. no list yet\n\n3. three\n\n> said\n> on\n\n---\n")
	_ok(b.map(func(x: Paper.Block) -> String: return x.what) == ["para", "heading", "item", "item", "item", "item", "quote", "rule"],
		"its words as blocks %s" % str(b.map(func(x: Paper.Block) -> String: return x.what)))
	_ok(b[0].text == "One line.\nBroken.", "a break kept (control: a line that keeps none is joined): %s" % b[0].text.c_escape())
	_ok(b[1].rank == 2 and b[3].rank == 1 and b[5].mark == "3." and b[6].text == "said on",
		"ranks, marks and a quotation's lines")
	_ok(Paper.spans("**bold and *both***") == [["bold and ", false, true, ""], ["both", true, true, ""]],
		"one inside the other %s" % str(Paper.spans("**bold and *both***")))
	_ok(Paper.spans("a \\*b\\* [c](https://d.e/f_g_h) _i_ j_k_l") == [["a *b* ", false, false, ""],
		["c", false, false, "https://d.e/f_g_h"], [" ", false, false, ""], ["i", true, false, ""], [" j_k_l", false, false, ""]],
		"a link, and what a backslash keeps %s" % str(Paper.spans("a \\*b\\* [c](https://d.e/f_g_h) _i_ j_k_l")))
	_ok(Book.runs("5 * 3 * 2") == [["5 * 3 * 2", false, false]] and Book.runs("*a* b**")
		== [["a", true, false], [" b**", false, false]],
		"control: an asterisk that marks nothing is itself")
	_sections()
	_counts()
	_looks()
	print("paper_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(words: String, style := "essay") -> Paper:
	var p := Paper.new()
	p.title = "On Salt"
	p.author = "Ann Other"
	p.block = {"style": style}
	p.words = words
	return p


func _sections() -> void:
	var p := _made("# On Salt\n\nFirst (Reed, 2020).\n\n## Method\n\nSecond.\n\n## References\n\nReed. (2020). *Salt*.\n\n## After\n\nLast.\n")
	p.appendices = [Paper.Part.new("Appendix: Log", "# The log\n\n---\n\n## Day one\n\nWet.\n")]
	var b := p.blocks()
	_ok(b[0].what == "para", "a first heading that is the title again is not printed twice")
	_ok(b[1].text == "Method" and not b[1].fresh, "control: a heading in the text begins no page")
	_ok(b[3].fresh and b[3].center and b[4].section == "references" and b[6].section == "body",
		"the references on a page of their own, ended by the next heading")
	_ok(b[7].text == "Appendix: Log" and b[7].fresh and b[8].text == "Day one" and b[8].rank == 3 and b.size() == 10
		and b[9].section == "appendix", "an appendix under its own heading, its title and rules left out")
	p.chapters = [Paper.Part.new("Two", "More.\n")]
	b = p.blocks()
	_ok(b[7].text == "Two" and b[7].rank == 1 and b[7].fresh and b[9].rank == 1, "a chapter follows on a page of its own")


func _counts() -> void:
	var p := _made("One two three (Reed, 2020). In (1914-1918) it was (2) so, said Reed (1931) (Law, 2018, s. 4(d)(1)).\n\n"
		+ "<!-- a note to myself -->\n\n## References\n\nReed. Salt.\n")
	p.appendices = [Paper.Part.new("Appendix", "Four five.\n")]
	var n := p.counts()
	_ok(int(n["citations"]) == 3, "three citations (controls: a span of years and a number are none): %s" % str(n))
	_ok(int(n["words"]) - int(n["bare"]) == 7 and int(n["references"]) == 3 and int(n["appendices"]) == 3,
		"counted with them and without, the references and the appendix apart %s" % str(n))


func _looks() -> void:
	for k: String in Paper.styles():
		_ok(Schema.problems(Data.read("papers", k, Paper.SCHEMA), Paper.SCHEMA, k, {}).is_empty(), "the style %s is whole" % k)
	var p := _made("Text.\n", "apa7")
	_ok(float(p.look("spacing")) == 2.0 and float(p.look("size")) == 12.0, "a style says its own, and the rest is as every page")
	p.block["set"] = {"apa7": {"size": 11.0}, "essay": {"size": 9.0}}
	_ok(float(p.look("size")) == 11.0, "what the note changed of this style (control: not what it changed of another)")
	p.block["lines"] = {"course": "ED 1", "date": " "}
	_ok(p.title_lines() == [["title", "On Salt"], ["author", "Ann Other"], ["course", "ED 1"]],
		"the title block, what it has nothing for left out %s" % str(p.title_lines()))
	var words := "Article\n\nSection 1. A sea is salt.\n"
	var law := _made(words, "amendment").blocks()
	_ok(law[0].what == "heading" and law[1].text == "**Section 1.** A sea is salt.", "an amendment's Article and Section")
	var plain := _made(words).blocks()
	_ok(plain[0].what == "para" and not plain[1].text.contains("*"), "control: an essay's are as they are written")
	var was := p.stamp()
	_ok(p.stamp() == was, "control: made again of the same it is the same")
	p.words += "More.\n"
	var now := p.stamp()
	p.block["style"] = "essay"
	_ok(now != was and p.stamp() != now, "words changed, or the style, and it is another")
