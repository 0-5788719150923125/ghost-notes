extends "res://tests/unit_ok_case.gd"

## A paper's pages written for TeX (src/book/paper_tex.gd): a unit of tests/book/book_units_check.gd (`-- --only=paper_tex_unit`)
##
## - what TeX reads as its own is written as itself; a long address may break where one may (control: a word may not).
## - the page and its number are the style's (control: another style's are not).
## - every face a paper may be set in is a font's bytes, and the source names each by the file it is given.


func _init() -> void:
	_ok(PaperTex.line("50% & *so*") == "50\\% \\& \\emph{so}", "TeX's own marks as themselves: %s" % PaperTex.line("50% & *so*"))
	_ok(PaperTex.line("https://a.b/c").contains("/\\allowbreak{}") and not PaperTex.line("either/or").contains("allowbreak"),
		"an address may break (control: a word may not)")
	_ok(PaperTex.line("[a](https://b.c/d%20e)") == "\\href{https://b.c/d\\%20e}{a}", "a link: %s"
		% PaperTex.line("[a](https://b.c/d%20e)"))
	var p := Paper.new()
	p.title = "Salt"
	p.words = "One.\n\n## References\n\nReed.\n"
	var src := PaperTex.source(p)
	_ok(src.contains("paperwidth=8.5in") and src.contains("\\def\\@oddhead{}\\def\\@oddfoot{\\numbered}")
		and src.contains("\\clearpage"),
		"an essay's page, its number at the foot and its references on a page of their own")
	p.block = {"style": "story"}
	src = PaperTex.source(p)
	_ok(src.contains("paperwidth=6.0in") or src.contains("paperwidth=6in"), "control: a story's page is another")
	_ok(src.contains("\\def\\@oddhead{}\\def\\@oddfoot{}"), "...and has no number")
	for face: String in Paper.FACES:
		p.block = {"set": {"essay": {"face": face}}}
		var got := PaperTex.files(p)
		var all := true
		for m in RegEx.create_from_string("[a-z]+\\.ttf").search_all(String(got["pages.tex"])):
			all = all and got.get(m.get_string()) is PackedByteArray and (got[m.get_string()] as PackedByteArray).size() > 10000
		_ok(all, "the face %s is the files its source names" % face)
	print("paper_tex_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
