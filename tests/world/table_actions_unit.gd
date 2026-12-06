extends "res://tests/unit_case.gd"

## table_actions_unit - the table's verbs as one registry (next/notes.md step 9, "Actions are a
## registry"), which changed no behavior: cards_check, table_wash_check and table_place_check run
## unchanged through it. This holds the registry itself.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=table_actions_unit`)
##
## The rests are the old sums, every case of them: the voice waits exactly as long as it did - the
## shuffle's lead, a first draw's push, a draw after a shown card's lay, a first jumper, a later one,
## the spread after a shown card and with none.
##
## The moments agree, both ways: every moment a verb makes is one the air knows
## ([constant TableLook.MOMENTS]), and every moment the air knows is made by some verb.
##
## The marks are the written verbs: each written verb parses as a mark, a verb performed between them
## (the lay, the push) does not, and neither does a verb nobody registered.

var _fails: Array = []


func _initialize() -> void:
	print("-- the rests")
	var cases := [["shuffle", false, CardActions.SHUFFLE_LEAD], ["draw", false, CardActions.PUSH + CardActions.DRAW],
		["draw", true, CardActions.LAY + CardActions.DRAW], ["jumper", false, CardActions.JUMP],
			["jumper", true, CardActions.LAY + CardActions.JUMP],
		["spread", true, CardActions.LAY + CardActions.SETTLE], ["spread", false, CardActions.SETTLE]]
	for c: Variant in cases:
		var got := CardActions.rest_of(String(c[0]), bool(c[1]))
		_ok(is_equal_approx(got, float(c[2])), "%s %s: %.2f s (was %.2f)" % [c[0],
			"after a shown card" if c[1] else "with nothing shown", got, float(c[2])])
	_ok(CardReading.rest_of("draw", true) == CardActions.rest_of("draw", true), "CardReading's rest is the registry's")
	_ok(CardActions.lead_of("draw", true) == CardActions.PUSH and CardActions.lead_of("jumper", true) == 0.0
		and CardActions.lead_of("draw", false) == CardActions.LAY,
		"a card's lead: the push for a first draw, none for a first jumper, the lay after a card")
	print("-- the moments")
	for k: Variant in CardActions.REGISTRY:
		for m: Variant in CardActions.REGISTRY[k]["moments"]:
			_ok(TableLook.MOMENTS.has(m), "%s makes '%s', which the air knows" % [k, m])
	for m: Variant in TableLook.MOMENTS:
		_ok(CardActions.moments().has(m), "the air's '%s' is made by some verb" % m)
	print("-- the marks")
	_ok(CardActions.written()
		== ["shuffle", "open", "begin", "draw", "jumper", "spread", "deal", "fan", "show", "rummage", "linger", "tap", "untap",
		"flip", "work", "roll", "move", "place", "fall", "rise", "remove", "map", "reveal", "picture", "board", "turn"],
		"the written verbs include searching, a silent hold, a card's work, a show with no cards and what happens at a game's table (%s)" % str(CardActions.written()))
	# A game's mark names what happened, neither a card nor a beat (next/tabletop.md): and every one of them is a thing the ledger
	# says a viewer sees
	for k: Variant in GameLedger.KINDS:
		_ok(bool((GameLedger.KINDS[k] as Dictionary)["table"]) == CardActions.names_event(k),
			"the ledger and the table agree whether a viewer sees '%s'" % k)
	_ok(not CardActions.names_event("draw") and not CardActions.names_event("work"),
		"the control: a card's and a beat's marks are no events")
	_ok(CardReading.rest_of("linger", true) == CardActions.LINGER and
		CardReading.rest_of("rummage", true) == CardActions.LAY + CardActions.RUMMAGE,
		"a silent hold preserves the shown card, while a search puts it down first")
	for v: Variant in CardActions.written():
		var line := "<!-- table: %s 2 -->" % v if CardActions.takes_card(v) else "<!-- table: %s -->" % v
		var p := CardReading.parse(line + "\n\nWords.\n")
		_ok((p["passages"] as Array).any(func(x: Dictionary) -> bool: return String(x["kind"]) == v),
			"'%s' is read as a mark" % line)
	for v: Variant in ["lay", "push", "square", "gather"]:
		var p := CardReading.parse("<!-- table: %s -->\n\nWords.\n" % v)
		_ok((p["actions"] as Array).is_empty(), "'%s' is not a mark a reading writes" % v)
	_ok(CardReading.is_reading("<!-- table: spread -->") and not CardReading.is_reading("<!-- table: lay -->"),
		"a reading is known by a written verb's mark")
	var composed := CardReading.compose([{"kind": "shuffle"}, {"kind": "draw", "card": 1, "text": "One."},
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
	_ok((CardReading.parse(CardReading.compose([{"kind": "shuffle", "text": clean}]))["actions"] as Array).size() == 1,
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
