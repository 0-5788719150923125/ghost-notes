extends "res://tests/unit_ok_case.gd"

## A book's pages written for TeX (src/book/book_tex.gd): a unit of tests/book/book_units_check.gd (`-- --only=book_tex_unit`)
##
## - what TeX reads as its own is written as itself, and italics as TeX's (control: plain words are as they are).
## - the page is the size asked for, and a scene break is shown, spaced or left out as the book says.
## - its type is bytes of a font, for every face a book may be set in.
## - a letter the italic has none of is set in the roman's, slanted (controls: one it has, one upright).
## - a run's log says how many pages it set, what stopped it and the letters it had none of (control: a clean one says nothing).


func _init() -> void:
	_ok(BookTex.line("50% of $3 & a_b {x} *so*") == "50\\% of \\$3 \\& a\\_b \\{x\\} \\emph{so}",
		"TeX's own marks as themselves: %s"
		% BookTex.line("50% of $3 & a_b {x} *so*"))
	_ok(BookTex.line("Plain words - these.") == "Plain words - these.", "control: plain words as they are")
	_ok(BookTex.body("a\n\n---\n\nb", "stars").contains("*\\quad") and BookTex.body("a\n\n---\n\nb", "space").contains("\\strut")
		and not BookTex.body("a\n\n---\n\nb", "none").contains("\\parted"), "a scene break as the book says")
	var italic := Fonts.face(String((BookTex.FACES["book"] as Dictionary)["italic"]))
	_ok(BookTex.line("*\u0252*", italic) == "\\emph{{\\spare \u0252}}" and BookTex.line("*\u00e9*", italic) == "\\emph{\u00e9}"
		and BookTex.line("\u0252", italic) == "\u0252",
			"a letter the italic lacks is the roman's (controls: one it has, and one upright)")
	var b := Book.new()
	b.title = "Salt"
	b.block = {"trim": "5x8"}
	_ok(BookTex.source(b, "paperback").contains("paperwidth=5.0in,paperheight=8.0in"), "the page is the size asked for")
	for face: String in (Book.FIELDS["face"] as Dictionary)["options"]:
		b.block = {"face": face}
		var got := BookTex.fonts(b)
		_ok(got.has("roman.ttf") and (got["roman.ttf"] as PackedByteArray).size() > 10000, "the type %s is a font's bytes" % face)
	var told := BookTex.told("Missing character: There is no ☃ in font x!\nOutput written on book.pdf (143 pages).")
	_ok(int(told["pages"]) == 143 and told["missing"] == PackedStringArray(["☃"]) and String(told["error"]).is_empty(),
		"a run's pages, and the letters it had none of")
	_ok(String(BookTex.told("! Undefined control sequence.\nl.5 \\x")["error"]).begins_with("Undefined control"),
		"what stopped one")
	print("book_tex_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
