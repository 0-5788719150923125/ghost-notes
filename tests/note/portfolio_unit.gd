extends "res://tests/unit_ok_case.gd"

## A paper's portfolio (src/note/portfolio.gd): a unit of tests/note/note_units_check.gd (`-- --only=portfolio_unit`)
##
## - The latest three stand where the paper asks for them, the newest first, each with its numbers; a fourth sends the first to
##   the foot.
## - One picture a piece: another of the same one takes its place, and nobody else's moves.
## - What its author wrote is as it was, and writing the same again changes nothing (control: the paper is not the one it was).
## - A frame with much in it is graded over a blank one and a black one.

const PAPER := "# A paper\n\nWhat it says.\n\n<!-- portfolio: latest -->\n<!-- /portfolio: latest -->\n\n## Next\n\n- More.\n"


func _pieces(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		out.append({"title": "Place %d" % (i + 1), "line": "at 0:0%d" % i, "file": "%03d_place.webp" % (i + 1),
			"facts": {"Copies": str(i * 10)}})
	return out


func _init() -> void:
	var three := Portfolio.with(PAPER, "a_paper", _pieces(3))
	_ok(three != PAPER, "CONTROL: the paper is not the one it was")
	_ok(three.count("<img") == 3 and not three.contains(Portfolio.HEADING), "three are the latest, and there is no foot yet")
	_ok(three.contains("<td valign=\"top\">Copies</td><td valign=\"top\">20</td><td valign=\"top\">10</td><td valign=\"top\">0</td>"), "their numbers stand under them")
	_ok(three.contains("<a href=\"a_paper/002_place.webp\"><img src=\"a_paper/002_place.webp\""), "each opens whole")
	var sized := RegEx.create_from_string("width=\"(\\d+)\"").search_all(three).map(func(m: RegExMatch) -> int: return int(m.get_string(1)))
	_ok(sized == [260, 208, 156], "the newest the widest, each after it a fifth of that narrower (%s)" % [sized])
	_ok(three.count("<td valign=\"top\"><a href") == 3, "and each stands at the top of its cell")
	_ok(Portfolio.with(three, "a_paper", _pieces(3)) == three, "written again, the same")
	var nine := Portfolio.with(three, "a_paper", _pieces(9))
	var foot := nine.substr(nine.find(Portfolio.HEADING))
	_ok(nine.count("<img") == 9 and foot.count("<img") == 6 and foot.contains("001_place") and not foot.contains("007_place"),
		"none is shown twice: the latest three above, the rest at the foot")
	_ok(nine.contains("What it says.") and nine.contains("## Next\n\n- More.") and nine.count(Portfolio.HEADING) == 1,
		"its author's words as they were")
	_ok(Portfolio.with(nine, "a_paper", _pieces(9)) == nine, "and again the same with a foot")
	var other := Portfolio.put(_pieces(3), {"title": "Place 2", "line": "", "file": "004_place.webp"})
	_ok(other.size() == 3 and String(other[1]["file"]) == "004_place.webp" and Portfolio.put(_pieces(3), {"title": "New"}).size()
		== 4,
		"another of one takes its place, a new one goes last")
	_ok(Portfolio.with("# Asks for none\n", "a_paper", _pieces(2)).count("<img") == 2,
		"a paper that asks for no latest has all at its foot")
	_ok(Portfolio.folder_of("res://research/a_paper.md") == "res://research/a_paper", "its pictures are in a folder of its name")
	_ok(Portfolio.slug("Learning Fields: Hypothesis!") == "learning_fields_hypothesis", "a title as a file's name")
	var flat := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	flat.fill(Color(0.4, 0.5, 0.7))
	var black := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	var busy := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			busy.set_pixel(x, y,
				Color.from_hsv(float((x / 5 * 7 + y / 4 * 3) % 11) / 11.0, 0.6, 0.2 + 0.7 * float((x / 3 + y / 5) % 4) / 4.0))
	_ok(Portfolio.graded(busy) > Portfolio.graded(flat) + 0.2 and Portfolio.graded(flat) > Portfolio.graded(black),
		"much to see over little: %.2f, %.2f, %.2f" % [Portfolio.graded(busy), Portfolio.graded(flat), Portfolio.graded(black)])
	quit(1 if _fails > 0 else 0)
