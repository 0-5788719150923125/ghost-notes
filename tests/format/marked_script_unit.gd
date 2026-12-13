extends "res://tests/unit_ok_case.gd"

## marked_script_unit - scripts with moves between their passages ([MarkedScript], [Moves]), by rows unlike a table's: a lantern
## show (`tests/fixtures/moves/lantern.json`), whose slides are put in and taken out of a projector and whose mark is `slide`.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=marked_script_unit`)
##
## The voice waits as long as the moves take, by the rows' own numbers; a mark's number is kept under the rows' own word; the
## script comes apart and together again; the words open as the rows say. Controls: another show's marks are words' notes here, a
## move done between the marks is none a script may name, a number the rows do not know rests for nothing.


func _init() -> void:
	var problems := Schema.problems(Data.parsed("res://tests/fixtures/moves/lantern.json", Moves.SCHEMA),
		Moves.SCHEMA, "lantern")
	_ok(problems.is_empty(), "the rows are what the schema says (%s)" % str(problems))
	var moves := Moves.new(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/moves/lantern.json")))
	var ms := MarkedScript.new(moves)
	_rests(moves)
	_walk(ms)
	_opening(ms)
	_chapters(ms)
	print("marked_script_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


func _rests(moves: Moves) -> void:
	_ok(is_equal_approx(moves.rest_of("put", false), 2.0 + 0.5), "the first slide waits for the tray too (%.2f)" % moves.rest_of("put", false))
	_ok(is_equal_approx(moves.rest_of("put", true), 0.75 + 2.0), "a later one for the last to come out (%.2f)" % moves.rest_of("put", true))
	_ok(is_equal_approx(moves.rest_of("run", false, false, true, 4), 1.0 + 3.0 * 0.4), "a run, for each of its slides")
	_ok(is_equal_approx(moves.rest_of("put", false, true, false), 2.0), "control: a source that is not moved aside adds nothing")
	_ok(is_equal_approx(moves.lead_of("put", false), 0.75) and is_equal_approx(moves.lead_of("put", true), 0.5),
		"a move's own phases start once the last slide is out, or the tray is round")
	_ok(moves.written() == ["light", "put", "run", "dim", "knock"] and moves.moments() == ["click"],
		"the moves a script may name, and what they make (%s)" % str(moves.written()))
	_ok(moves.rest_of("draw", true) == 0.0 and not moves.has("draw") and not moves.move("draw").shows,
		"control: a move nobody registered rests for nothing")


func _walk(ms: MarkedScript) -> void:
	var src := "Good evening.\n\n<!-- slide: light -->\n\nHere we go.\n\n<!-- slide: put 2 -->\n\nThe <!-- act: point --> harbor, in winter. <!-- quiet: 5 -->\n\n<!-- slide: run 3-5 -->\n\nAnd its boats.\n\n<!-- slide: dim -->\n\nGood night.\n"
	var p := ms.parse(src)
	var acts: Array = p["actions"]
	_ok(acts.size() == 4 and acts.map(func(a: Dictionary) -> int: return int(a["slide"])) == [0, 2, 3, 0],
		"each mark's number is kept as the rows call it")
	_ok(int((acts[2] as Dictionary)["last"]) == 5 and int(p["count"]) == 5, "a run goes to its last, and five slides are named")
	var durs: Array = acts.map(func(a: Dictionary) -> String: return "%.2f" % float(a["dur"]))
	_ok(durs == ["0.30", "2.50", "2.55", "1.50"], "every rest is its move's (%s)" % str(durs))
	for a: Dictionary in acts:
		_ok(String(p["speakable"]).contains("<!-- action-hold: %s -->" % String.num(float(a["dur"]), 2)), "the voice rests for %s" % a["kind"])
	_ok(not String(p["speakable"]).contains("slide:") and not String(p["speakable"]).contains("act:"), "and hears no mark")
	var cue: Dictionary = (p["cues"] as Array)[0]
	_ok(String(cue["name"]) == "point" and String((p["spoken"] as PackedStringArray)[int(cue["si"])]) == "harbor", "the act starts at its word")
	_ok(float((acts[1] as Dictionary)["tail"]) == 5.0, "the silence its words end on is the move's")
	var parts := ms.split(src)
	_ok(ms.compose(parts) == src, "taken apart and put together it is the same script")
	_ok(not ms.is_marked("<!-- table: draw 3 -->\n\nWords.") and (ms.parse("<!-- table: draw 3 -->\n\nWords.")["actions"] as Array).is_empty(),
		"control: another show's marks are none of these")
	_ok(not ms.is_marked("<!-- slide: out -->") and ms.speakable("Plain words.") == "Plain words.",
		"control: a move done between the marks is none a script names, and a text with none is left alone")


## Four words come before any silence here.
func _opening(ms: MarkedScript) -> void:
	var src := "<!-- quiet: 20 -->\n\nOne two three four five.\n\nSix."
	var out := ms.opens_talking(src)
	_ok(out.strip_edges().begins_with("One") and out.contains("five.\n\n<!-- quiet: 6 -->"),
		"the silence comes after the first words, as much of it as the rows keep (%s)" % out.replace("\n", "/"))
	var breath := "<!-- quiet: 1 -->\n\nOne two three four five."
	_ok(ms.opens_talking(breath) == breath, "control: a breath stays")


func _chapters(ms: MarkedScript) -> void:
	var src := "Good evening.\n\n<!-- slide: put 1 -->\n<!-- chapter: -->\n\nThe harbor.\n\n<!-- slide: knock 2 -->\n\nA knock.\n"
	var words: Array = []
	var said := ms.parse(src)["spoken"] as PackedStringArray
	_ok(" ".join(said) == "good evening the harbor a knock", "a chapter with no name takes none of its passage's words (%s)" % " ".join(said))
	for i in said.size():
		words.append({"text": said[i], "t0": float(i), "t1": float(i) + 0.5})
	var kinds: Array = ms.chapters(src, words).map(func(c: Dictionary) -> String: return "%s %d" % [c["kind"], c["slide"]])
	_ok(kinds == ["intro 0", "put 1"], "a chapter at the move that begins one, none at a knock (%s)" % str(kinds))
