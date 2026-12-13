extends "res://tests/unit_ok_case.gd"

## line_printer_unit - words printed a line at a time ([LinePrinter]), with no tree, on the dot-matrix printer's row and on a
## receipt printer that prints one way off a roll:
##
## - a line wider than the paper goes on under itself, an empty one is kept;
## - nothing before its beat is done; a line comes out as far as the head has gone, the next on the way back (the control: the
##   receipt's head starts every line at the left), and the paper is fed between;
## - done, its lines are on the paper and one more is fed (the control: the receipt feeds none), a second print under the first;
## - twice as fast, the same page in half the time; a print is given no less and no more of the show than its row says.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=line_printer_unit`)

const RECEIPT := {"label": "Receipt printer", "blurb": "A till's, one way, off a roll.", "columns": 12, "line": 0.2}


func _init() -> void:
	var dots := LinePrinter.new(Data.read("printers", "dot_matrix"))
	_ok(Schema.problems(RECEIPT, LinePrinter.SCHEMA, "row").is_empty(), "the receipt printer's row reads")
	var till := LinePrinter.new(RECEIPT)
	var bill := till.set_out("TWO COFFEES, ONE CAKE\n\nTOTAL 9")
	_ok(bill == PackedStringArray(["TWO COFFEES,", " ONE CAKE", "", "TOTAL 9"]),
		"a wide line goes on under itself, an empty one is kept (%s)" % bill)
	var lines := PackedStringArray(["ABCDEFGHIJ", "KLMNOPQRST", "UV"])
	var given: Array[LinePrinter.Print] = [LinePrinter.Print.new(1.0, lines)]
	var out := func(t: float) -> LinePrinter.Page: return dots.at(given, t)
	var first: LinePrinter.Page = out.call(1.5 + 0.42 * 0.82 * 0.55)
	var second: LinePrinter.Page = out.call(1.5 + 0.42 + 0.42 * 0.82 * 0.35)
	var fed: LinePrinter.Page = out.call(1.5 + 0.42 * 0.91)
	_ok((out.call(1.4) as LinePrinter.Page).partial.is_empty() and first.lines.is_empty() and first.partial == "ABCDE"
		and absf(first.head - 0.05) < 1e-4,
		"a line comes out as far as the head has gone (%s at %.2f)" % [first.partial, first.head])
	_ok(second.lines.size() == 1 and second.partial == "       RST" and absf(second.head - 0.15) < 1e-4,
		"the next is printed on the way back (%s)" % second.partial)
	_ok(fed.partial == "ABCDEFGHIJ" and absf(fed.feed - 0.5) < 0.01, "then the paper is fed a line (%.2f)" % fed.feed)
	var two: Array[LinePrinter.Print] = [LinePrinter.Print.new(0.0, bill),
		LinePrinter.Print.new(5.0, PackedStringArray(["THANK YOU"]))]
	var till_page := till.at(two, 0.2 + 0.1)
	_ok(till_page.partial == " ONE" and absf(till_page.head) < 1e-4,
		"control: a one-way head starts every line at the left (\"%s\")" % till_page.partial)
	var done: LinePrinter.Page = out.call(9.0)
	var after := till.at(two, 9.0)
	_ok(done.lines == PackedStringArray(["ABCDEFGHIJ", "KLMNOPQRST", "UV", ""]) and after.lines.size() == 5 and after.lines[4]
		== "THANK YOU" and after.feed == 0.0,
		"done, its lines are on the paper and one more is fed; a roll's next print goes under the last")
	var quick: Array[LinePrinter.Print] = [LinePrinter.Print.new(1.0, lines, 2.0)]
	_ok(dots.at(quick, 1.6).partial == (out.call(2.2) as LinePrinter.Page).partial and not dots.at(quick, 1.6).partial.is_empty(),
		"twice as fast, the same page in half the time")
	_ok(dots.secs(1) == 2.4 and dots.secs(100) == 9.0 and is_equal_approx(dots.secs(10), 5.5)
		and is_equal_approx(till.secs(100), 20.0)
		and is_equal_approx(dots.sheets(), 3584.0 / (15.0 * 38.0)) and till.sheets() == 1.0,
			"a print is given what its row says of the show")
	print("line_printer_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
