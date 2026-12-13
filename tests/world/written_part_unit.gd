extends "res://tests/unit_ok_case.gd"

## written_part_unit - a script written as it is read laid out on a page ([WrittenPart]) in a format made of rows alone: a lab
## notebook with no desk, no camera, no gestures of the pen's and no pictures, its rows in a block of its own. No renderer.
##
## - Its block's hand writes it, the page's actions its lines, a drawing and a strike, each with the strokes it is drawn by.
## - The stills, the rests and the hesitations are the page's and the pen's to ask for, where its marks put them (control: the
##   words either side have none).
## - A word a line writes is read on the page; a thought's is not.
## - The same document again is not laid out again; another hand's number is (control).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=written_part_unit`)

const KEY := "notebook_of_a_lab"
const LAB := {"label": "Lab notebook", "parts": [
	{"part": "spine"},
	{"part": "pen", "settings": {"pace": "ahead", "travel": "hand"}},
	{"part": "page"},
	{"part": "written", "settings": {"rows": "lab", "how": {"decide": 1.0, "strike": 0.3}}}]}
const NOTES := """Batch nine went in at noon.

<!-- sketch: the tray, its middle marked -->

*It had sunk by one.*

<!-- still -->

*I had not touched it.*

It came out pale.

<!-- hesitation: 2 -->

<!-- strike -->
"""
const TRAY := "<svg viewBox=\"0 0 200 80\"><circle id=\"middle\" cx=\"100\" cy=\"40\" r=\"3\"/></svg>"


func _init() -> void:
	Format.REGISTRY[KEY] = LAB
	_ok(Format.problems().is_empty(), "its definition is rows its parts know (%s)" % [Format.problems()])
	var f := Format.make(KEY)
	var part := f.part_by("written") as WrittenPart
	var page := PageState.of(f)
	var doc := {"source": NOTES, "lab": {"seed": 4, "svgs": {Manuscript.image_key("the tray, its middle marked"): TRAY}}}
	part.took_document(doc, PackedStringArray())
	var kinds := page.actions.map(func(a: Dictionary) -> String: return a["kind"])
	_ok(kinds == ["pad-text", "draw", "pad-text", "strike"], "its lines, its drawing and its strike (%s)" % [kinds])
	var written := true
	for a: Dictionary in page.actions:
		written = written and (String(a["kind"]) != "pad-text" or page.strokes.has(String(a["id"])))
	_ok(written and float((page.actions[3] as Dictionary)["decide"]) == 1.0,
		"each line with its strokes, the writer's own second to decide")
	var still := page.stills_from[0] if not page.stills_from.is_empty() else -1
	_ok(page.stills_from.size() == 1 and part.still_between(still - 1, still) and not part.still_between(0, still - 1),
		"a still where its mark is (control: none before it)")
	var last := SpineState.of(f).spoken_n - 1
	_ok(part.hesitates_after(last) and not part.hesitates_after(last - 1) and page.rests[0] >= PenPlan.BLANK_PAGE,
		"the writer stops where the script hesitates, and the voice rests for the blank page (%.1f s)" % page.rests[0])
	var shown := part.shown_words()
	_ok(shown.has(0) and shown.has(last) and not shown.has(still), "what a line writes is read on the page, a thought is not")
	var was := page.actions
	part.took_document(doc, PackedStringArray(["source"]))
	var again := is_same(page.actions, was)
	part.took_document({"source": NOTES, "lab": {"seed": 5}}, PackedStringArray(["lab"]))
	_ok(again and not is_same(page.actions, was),
		"laid out once for a document (control: another number's hand is laid out again)")
	f.free()
	Format.REGISTRY.erase(KEY)
	print("written_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
