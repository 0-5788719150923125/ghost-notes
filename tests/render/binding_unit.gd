extends "res://tests/unit_ok_case.gd"

## A cover's sheet round a book (src/render/binding.gd, data/bindings/): a unit of tests/render/render_units_check.gd
## (`-- --only=binding_unit`)
##
## - a paperback's sheet is two pages, the spine and the bleed; a case's is what its printer's own template says for the same
##   book, by the arithmetic alone.
## - the three panels meet with nothing between them, on every binding, page and paper.
## - a size typed off a template is taken, and what is left is the spine (control: one too small for the page is refused).


func _init() -> void:
	var all := Binding.all()
	var soft := Binding.sheet(all["paperback"], "6x9", "white", 143)
	_ok((soft.size / 72.0 - Vector2(12.572, 9.25)).length() < 0.001, "a paperback of 143 white pages: %s" % str(soft.size / 72.0))
	var hard := Binding.sheet(all["hardcover"], "6x9", "white", 142)
	_ok((hard.size / 72.0 - Vector2(14.0836, 10.4173)).length() < 0.001, "a case of 142: %s" % str(hard.size / 72.0))
	var cream := Binding.sheet(all["hardcover"], "6x9", "cream", 302)
	_ok((cream.size / 72.0 - Vector2(14.5139, 10.4167)).length() < 0.03, "...and of 302 on cream, near its template's: %s"
		% str(cream.size / 72.0))
	var met := true
	for b: String in ["paperback", "hardcover"]:
		for trim: String in Binding.TRIMS:
			for paper: String in Binding.PAPERS:
				var w := Binding.sheet(all[b], trim, paper, 200)
				met = met and absf(w.back.end.x - w.spine.position.x) < 0.01 and absf(w.spine.end.x - w.front.position.x) < 0.01 \
					and absf(w.size.x - w.front.end.x - w.back.position.x) < 0.01
	_ok(met, "the panels meet, and stand in the middle of the sheet")
	var said := Binding.sheet(all["paperback"], "6x9", "white", 143, Binding.size_said("12.6 × 9.25 in"))
	_ok(absf(said.spine.size.x / 72.0 - 0.35) < 0.001, "a size typed is taken, its spine what is left")
	_ok(Binding.size_said("wide") == Vector2.ZERO and not Binding.size_wrong(all["paperback"], "6x9", Vector2(9, 9)).is_empty()
		and Binding.size_wrong(all["paperback"], "6x9", Vector2(12.6, 9.25)).is_empty(), "control: one too small is refused")
	_ok(not Binding.sheet(all["ebook"], "6x9", "white", 0).wraps, "one read on a screen has a front alone")
	_ok(not Binding.pages_wrong(all["hardcover"], 40).is_empty() and Binding.pages_wrong(all["hardcover"], 140).is_empty(),
		"too few pages for a case are said")
	print("binding_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
