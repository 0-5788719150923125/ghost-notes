extends "res://tests/unit_ok_case.gd"

## written_acts_unit - work written on one page under the words ([WrittenActs]), in a walker's field card: a small card with
## wide rules, a script whose marks are the legs of a walk (`<!-- walk: leg 2 -->`), words in a hand and nothing else.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=written_acts_unit`)
##
## Each act's writing begins at its word, or after the one before where it has none; they are in the legs' order whatever order
## they were written in; the card's own rules lay them; a strike crosses the line it names. Controls: a leg the walk has not is
## left out, a strike at nothing writes nothing and is said, a talk too short for its writing is rested and a long one is not.

const CARD := {"label": "Field card", "blurb": "A small card, wide ruled.", "size": [0.1, 0.15], "px": [600.0, 900.0],
	"rule": 70.0, "first_rule": 120.0, "left": 40.0, "indent": 60.0, "right": 30.0, "foot": 60.0, "thick": 0.0005}
const WALK := {"label": "A walk's legs", "blurb": "Setting off, each leg, and home.", "mark": "walk", "thing": "leg",
	"source": "gate", "sources": {"gate": {"about": "the gate", "opens": "off"}},
	"moves": {"off": {"about": "they set off", "source": "gate"}, "leg": {"about": "a leg begins", "names": "beat", "rest": 0.5},
		"home": {"about": "they are home", "ends": true}}}
const SCRIPT := "<!-- walk: off -->\n\nWe leave <!-- act: hour --> at seven in the morning and the gate is cold to the hand.\n\n<!-- walk: leg 1 -->\n\nUp through the larches for a mile or so, quietly.\n\n<!-- walk: leg 2 -->\n\nThen the ridge, and the <!-- act: wrong --> wind comes round, not west at all but north.\n\n<!-- walk: home -->\n\nHome by noon, with wet boots and a heron seen.\n"


func _init() -> void:
	var work := WrittenActs.new(MarkedScript.new(Moves.new(WALK)), Pad.Page.of(CARD))
	var parsed := work.marked.parse(SCRIPT)
	var said: PackedStringArray = parsed["spoken"]
	WrittenActs.with_words(parsed, work.word_ends(SCRIPT))
	_ok((parsed["voices"] as PackedStringArray).size() == said.size(), "every word said is found in the script as written")
	var got := work.lesson_of({"acts": [
		_write("heron", "close", "heron"), _write("wind", "2", "wind: west"), _write("hour", "intro", "7:00"),
		_write("trees", "1", "larches"), _write("lost", "3", "a third leg"),
		{"name": "wrong", "beat": "2", "tracks": [{"law": "write", "thing": "card", "part": "page", "strike": "wind"}]},
		{"name": "stray", "beat": "close", "tracks": [{"law": "write", "thing": "card", "part": "page", "strike": "rain"}]}]},
		null, parsed, 2, 5)
	var names := got.actions.map(func(a: Dictionary) -> String: return String(a.get("tex", a["kind"])))
	_ok(names.slice(0, 2) == ["7:00", "larches"] and names.has("heron") and names.find("heron") == names.size() - 1,
		"the writing is in the walk's order, not the acts' (%s)" % str(names))
	_ok(not names.has("a third leg"), "control: a leg the walk has not is nobody's")
	_ok(said[int((got.actions[0] as Dictionary)["after"])] == "at", "the hour begins at its word")
	var hour: Dictionary = got.actions[0]
	_ok(int((got.actions[1] as Dictionary)["after"]) == int(hour["after"]) + int(hour["span"]),
		"the trees, with no word of their own, once the hour's words are done")
	var strike: Array = got.actions.filter(func(a: Dictionary) -> bool: return String(a["kind"]) == "strike")
	_ok(strike.size() == 1 and String((got.actions[int((strike[0] as Dictionary)["of"])] as Dictionary)["tex"]) == "wind: west",
		"the wind is crossed out when it turns")
	_ok(got.notes.size() == 1 and got.notes[0].contains("rain"), "control: a strike at nothing is said, and writes nothing")
	var laid := work.laid(got)
	var fits := laid.filter(func(a: Dictionary) -> bool: return a.has("at")).all(func(a: Dictionary) -> bool:
		var at: Vector2 = a["at"]
		return at.x >= 40.0 - 1.0 and at.x < 600.0 and at.y < 900.0)
	_ok(laid.size() >= got.actions.size() and fits, "and the card's own rules lay it")
	_rests(work)
	print("written_acts_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


static func _write(name: String, beat: String, words: String) -> Dictionary:
	return {"name": name, "beat": beat,
		"tracks": [{"law": "write", "thing": "card", "part": "page", "text": words, "hand": "neat"}]}


func _rests(work: WrittenActs) -> void:
	var long := "the wind has gone round to the north and it will rain before we are down"
	var acts := {"acts": [_write("one", "1", long), _write("two", "1", long)]}
	var brief := "<!-- walk: off -->\n\nOff.\n\n<!-- walk: leg 1 -->\n\n<!-- act: one --> Wind now. <!-- act: two --> Rain. And so on.\n"
	var roomy := "<!-- walk: off -->\n\nOff.\n\n<!-- walk: leg 1 -->\n\n<!-- act: one --> %s. <!-- act: two --> %s. And so on.\n" % [long, long]
	var dir := OS.get_cache_dir().path_join("ghost_written_acts_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("acts.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(acts))
	f.close()
	var held := work.rested(brief, dir, 1, 5, false)
	_ok(held != brief and held.contains("quiet:"), "a talk too short for its writing waits for the pen")
	_ok(work.rested(held, dir, 1, 5, false) == held, "once it has, it owes nothing more")
	var eased := work.rested(roomy, dir, 1, 5, false)
	_ok(eased.count("quiet:") < held.count("quiet:") or eased == roomy, "control: one that says what is written waits less")
	Files.remove_tree(dir)
