extends "res://tests/unit_case.gd"

## table_actions_unit - the table's moves (`data/moves/table.json`, [Moves]) and the scripts marked with them.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=table_actions_unit`)
##
## The rests are their sums, every case of them: the
## shuffle's lead, a first draw's push, a draw after a shown card's lay, a first jumper, a later one,
## the spread after a shown card and with none.
##
## The moments agree, both ways: every moment a verb makes is one the air knows
## ([member NamedPlaces.moments]), and every moment the air knows is made by some verb.
##
## The marks are the written verbs: each written verb parses as a mark, a verb performed between them
## (the lay, the push) does not, and neither does a verb nobody registered.

var _fails: Array = []
var _moves := Moves.of("table")
var _script := MarkedScript.of("table")


func _initialize() -> void:
	print("-- the rests")
	var cases := [["shuffle", false, _moves.move("shuffle").rest], ["draw", false, _moves.move("push").rest + _moves.move("draw").rest],
		["draw", true, _moves.lay + _moves.move("draw").rest], ["jumper", false, _moves.move("jumper").rest],
			["jumper", true, _moves.lay + _moves.move("jumper").rest],
		["spread", true, _moves.lay + _moves.move("spread").rest], ["spread", false, _moves.move("spread").rest]]
	for c: Variant in cases:
		var got := _moves.rest_of(String(c[0]), bool(c[1]))
		_ok(is_equal_approx(got, float(c[2])), "%s %s: %.2f s (of %.2f)" % [c[0],
			"after a shown card" if c[1] else "with nothing shown", got, float(c[2])])
	_ok(_moves.lead_of("draw", true) == _moves.move("push").rest and _moves.lead_of("jumper", true) == 0.0
		and _moves.lead_of("draw", false) == _moves.lay,
		"a card's lead: the push for a first draw, none for a first jumper, the lay after a card")
	print("-- the moments")
	for k in _moves.keys():
		for m in _moves.move(k).moments:
			_ok(TableLook.places().moments.has(m), "%s makes '%s', which the air knows" % [k, m])
	for m: Variant in TableLook.places().moments:
		_ok(_moves.moments().has(m), "the air's '%s' is made by some verb" % m)
	print("-- the marks")
	_ok(_moves.written()
		== ["shuffle", "open", "begin", "draw", "jumper", "spread", "deal", "fan", "show", "rummage", "linger", "tap", "untap",
		"flip", "work", "roll", "move", "place", "fall", "rise", "remove", "map", "reveal", "picture", "board", "turn"],
		"the written verbs include searching, a silent hold, a card's work, a show with no cards and what happens at a game's table (%s)" % str(_moves.written()))
	# A game's mark names what happened ([Ledger]'s events), neither a card nor a beat
	for k: String in ["roll", "move", "place", "fall", "rise", "remove", "map", "reveal", "picture", "board", "turn"]:
		_ok(_moves.move(k).names == "event", "a viewer sees the ledger's '%s'" % k)
	_ok(not _moves.move("draw").names == "event" and not _moves.move("work").names == "event",
		"the control: a card's and a beat's marks are no events")
	_ok(_moves.rest_of("linger", true) == _moves.move("linger").rest and
		_moves.rest_of("rummage", true) == _moves.lay + _moves.move("rummage").rest,
		"a silent hold preserves the shown card, while a search puts it down first")
	for v in _moves.written():
		var line := "<!-- table: %s 2 -->" % v if not _moves.move(v).names.is_empty() else "<!-- table: %s -->" % v
		var p := _script.parse(line + "\n\nWords.\n")
		_ok((p["passages"] as Array).any(func(x: Dictionary) -> bool: return String(x["kind"]) == v),
			"'%s' is read as a mark" % line)
	for v: Variant in ["lay", "push", "square", "gather"]:
		var p := _script.parse("<!-- table: %s -->\n\nWords.\n" % v)
		_ok((p["actions"] as Array).is_empty(), "'%s' is not a mark a reading writes" % v)
	_ok(_script.is_marked("<!-- table: spread -->") and not _script.is_marked("<!-- table: lay -->"),
		"a reading is known by a written verb's mark")
	var composed := _script.compose([{"kind": "shuffle"}, {"kind": "draw", "card": 1, "text": "One."},
		{"kind": "spread"}])
	_ok(composed.contains("<!-- table: shuffle -->") and composed.contains("<!-- table: draw 1 -->")
		and composed.contains("<!-- table: spread -->"), "compose writes a card only for a verb that takes one")
	print("-- a reader writes words, never the table's actions")
	var reply := "Oh, look at this.\n<!-- table: draw 2 -->\n<!-- delivery: quicker -->\nThe second card. <!-- a note to myself -->\n<!-- speaker: Familiar -->\nHa."
	var clean := TableProducer.clean_spoken(reply)
	_ok(not clean.contains("table:") and not clean.contains("a note to myself"),
		"a table mark and a stray note in a reply are dropped")
	_ok(clean.contains("<!-- delivery: quicker -->") and clean.contains("<!-- speaker: Familiar -->"),
		"the voice's own marks stay")
	_ok((_script.parse(_script.compose([{"kind": "shuffle", "text": clean}]))["actions"] as Array).size() == 1,
		"composed into a script, the reply deals nothing")
	if _fails.is_empty():
		print("table_actions_unit: ALL OK")
		quit(0)
		return
	print("table_actions_unit: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)
