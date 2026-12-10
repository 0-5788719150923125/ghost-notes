extends "res://tests/unit_case.gd"

## Test for a note's references ([References]), on a made block: a character, a place, two beats and an entry of an unknown
## kind.
##
## - ENTRIES IN ORDER, one of an unknown kind left out; one added lands at the end, or after the entry it is asked to; one
##   moved earlier goes before the one of its kind before it, past what lies between, and one moved past the first of its
##   kind stays first; one removed is gone. Each change hands back a new block (CONTROL: the one
##   it was made from is as it was).
## - AN ID IS THE ENTRY'S FOR GOOD: two made with the same words differ; its words edited keep its id and its pictures' keys.
## - A BEAT'S PANEL DRAWS ITS PEOPLE AS THEIR SHEETS DO: its picture is painted after the turnaround of the character it names and
##   the picture of the place it names, as whole words in any case, each named for its painter ("Wren: turnaround"; a character's
##   next sheets name its turnaround; CONTROL: its turnaround, painted after nothing, names nothing). CONTROL: a name inside
##   another word ("Wrenfield" for "Wren") and a beat named by another beat bring nothing.
## - A CHARACTER IS THE SAME IN EVERY SHEET: its faces and mouths are painted after its turnaround, which waits on nothing of
##   its own (CONTROL: a place naming no one waits on nothing).
## - A BEAT'S TITLE CARRIES NO NUMBER OF ITS OWN, shown or told: its place numbers it (CONTROL: a number that is part of a name,
##   and any other kind's title, kept).
## - A LOOK, A THING AND A CHARACTER ARE PAINTED ALONE: none waits on the sheet of whoever its words name, so nobody they
##   mention is guessed at; a thing is asked for by itself (CONTROL: a beat naming the same waits on it). A place waits on the
##   things it names and never on a character (CONTROL: the thing's sheet it waits on).
## - A PANEL'S PAINTER IS TOLD WHO IT SHOWS: the words of each entry it names follow its own, so their heights and builds are
##   kept against each other (CONTROL: what is painted alone - a look, a thing - is told nobody else's words).
## - A NAME IS FOUND BY WHAT IT IS CALLED: a character named by its first name (`called`) is found, and an agent is told it
##   (CONTROL: with nothing called, the first name alone finds nothing); a name the card types with commas is split. A show's
##   character is found by either ([method References.character_named]), and its sheet is its model's; a set by its place's
##   title ([method References.kind_named], CONTROL: not as another kind).
## - A CHARACTER ASKS FOR A TURNAROUND, FACES AND MOUTHS, each a model sheet; a beat for a panel.
## - WHAT AN AGENT IS TOLD: every entry's kind, title and words, the beats numbered in order, and the pictures found.
##
## Run: a unit of tests/note/note_units_check.gd (`-- --only=references_unit`)

var _fails: Array = []


func _init() -> void:
	var block := {"entries": [
		{"id": "character_1", "kind": "character", "title": "Wren", "text": "A tall miller, flour on her sleeves."},
		{"id": "place_1", "kind": "place", "title": "The mill", "text": "A stone mill by a slow river."},
		{"id": "beat_1", "kind": "beat", "title": "Arrival", "text": "Wren walks up to the mill with a sack."},
		{"id": "beat_2", "kind": "beat", "title": "The sack splits",
			"text": "Flour everywhere; WREN does not react. Wrenfield is far."},
		{"id": "nope_1", "kind": "nope", "title": "Unknown"},
	]}
	var list := References.entries(block)
	_check(list.size() == 4 and String(list[2]["id"]) == "beat_1", "entries in order, the unknown kind left out")

	# CHANGES
	var a := References.added(block, "thing", "A sack")
	_check(String(References.entries(a["block"])[4]["title"]) == "A sack", "one added lands at the end")
	var b := References.added(block, "beat", "Between", "", "beat_1")
	_check(String(References.entries(b["block"])[3]["title"]) == "Between", "one added after an entry lands after it")
	_check(References.entries(block).size() == 4, "CONTROL: the block it was made from is as it was")
	var up := References.moved(block, "beat_2", -1)
	_check(String(References.entries(up)[2]["id"]) == "beat_2", "a beat moved earlier goes before the beat before it")
	var later := References.moved(block, "beat_1", 1)
	_check(String(References.entries(later)[3]["id"]) == "beat_1", "a beat moved later goes after the beat after it")
	var past := References.moved({"entries": [block["entries"][2], block["entries"][0], block["entries"][3]]}, "beat_2", -1)
	_check((past["entries"] as Array).map(func(e: Dictionary) -> String: return String(e["id"]))
		== ["beat_2", "beat_1", "character_1"], "past what lies between")
	var top := References.moved(block, "character_1", -3)
	_check(String(References.entries(top)[0]["id"]) == "character_1" and References.entries(top).size() == 4,
		"one moved past the first of its kind stays first")
	_check(References.entries(References.removed(block, "place_1")).size() == 3, "one removed is gone")
	_check(String(References.added(block, "nope", "x")["made"]) == "", "an unknown kind adds nothing")

	# IDS
	var one := References.new_id("beat", "same")
	var two := References.new_id("beat", "same")
	_check(one != two and one.begins_with("beat_"), "two ids made from the same words differ (%s, %s)" % [one, two])
	var edited := References.edited(block, "character_1", "text", "A short miller.")
	var wren := References.entry(edited, "character_1")
	_check(String(wren["text"]) == "A short miller." and String((References.pictures_of(edited, wren)[0] as Dictionary)["key"])
		== References.key_of("character_1", "turnaround"), "words edited keep the id and the pictures' keys")

	# NAMES
	var wren_sheet := References.key_of("character_1", "turnaround")
	var mill_sheet := References.key_of("place_1", "wide")
	var panel: Dictionary = References.pictures_of(block, References.entry(block, "beat_1"))[0]
	_check(panel["after"] == [wren_sheet, mill_sheet] and String(panel["placement"]) == "panel",
		"a beat's panel is painted after the sheets of who and where it names: %s" % [panel["after"]])
	var wren_name := "%s: turnaround" % References.title_of(References.entry(block, "character_1"))
	_check(panel.get("names") == {wren_sheet: wren_name, mill_sheet: "%s: wide" % References.title_of(
		References.entry(block, "place_1"))}, "...each sheet named for its painter: %s" % [panel.get("names")])
	var face: Dictionary = References.pictures_of(block, References.entry(block, "character_1"))[1]
	_check(face.get("names") == {wren_sheet: wren_name}, "a character's next sheets name its turnaround: %s"
		% [face.get("names")])
	_check((References.pictures_of(block, References.entry(block, "character_1"))[0] as Dictionary).get("names") == {},
		"CONTROL: its turnaround, painted after nothing, names nothing")
	var split: Dictionary = References.pictures_of(block, References.entry(block, "beat_2"))[0]
	_check(split["after"] == [wren_sheet],
		"a name in any case is found, one inside another word is not: %s" % [split["after"]])
	var named := References.named_in(block, {"id": "x", "title": "", "text": "after Arrival"})
	_check(named.is_empty(), "CONTROL: a beat named by another brings nothing")

	# ONE CHARACTER IN EVERY SHEET
	var sheets := References.pictures_of(block, References.entry(block, "character_1"))
	_check((sheets[0]["after"] as Array).is_empty() and sheets.slice(1).all(func(p: Dictionary) -> bool:
		return p["after"] == [wren_sheet]), "a character's faces and mouths are painted after its turnaround, which waits on "
		+ "nothing: %s" % [sheets.map(func(p: Dictionary) -> Array: return p["after"])])
	var place: Dictionary = References.pictures_of(block, References.entry(block, "place_1"))[0]
	_check((place["after"] as Array).is_empty(), "CONTROL: a place naming no one waits on nothing: %s" % [place["after"]])
	_check(References.title_of({"kind": "beat", "title": "2. Two Barrels"}) == "Two Barrels"
		and References.title_of({"kind": "beat", "title": "3) Karma's Roll"}) == "Karma's Roll",
		"a beat's title carries no number of its own")
	_check(References.title_of({"kind": "beat", "title": "1984 Arrives"}) == "1984 Arrives"
		and References.title_of({"kind": "place", "title": "7. Dials"}) == "7. Dials",
		"CONTROL: a number that is part of a name, and any other kind's title, are kept")
	var said_beat := References.text_of({"entries": [{"id": "beat_n", "kind": "beat", "title": "1. Down the Lane", "text": "x"}]})
	_check(said_beat.contains("Beat 1: Down the Lane"), "...and none is told: %s" % said_beat.get_slice("\n", 0))
	var look: Dictionary = References.pictures_of(block, {"id": "look_1", "kind": "look", "title": "Ink",
		"text": "Hard black ink, the way Wren is lit."})[0]
	var thing: Dictionary = References.pictures_of(block, {"id": "thing_1", "kind": "thing", "title": "Sack",
		"text": "The sack Wren carries."})[0]
	var friend: Dictionary = References.pictures_of(block, {"id": "character_2", "kind": "character", "title": "Moss",
		"text": "Wren's friend, by the mill."})[0]
	_check((look["after"] as Array).is_empty() and String(look["view"]) == "sample" and (thing["after"] as Array).is_empty()
		and (friend["after"] as Array).is_empty() and String(thing["prompt"]).contains("Whoever its words mention is not in"),
		"a look, a thing and a character wait on no sheet of whoever their words name, a thing asked for alone: %s, %s, %s"
			% [look["after"], thing["after"], friend["after"]])
	var beat_names: Dictionary = References.pictures_of(block, {"id": "beat_9", "kind": "beat", "title": "Lift",
		"text": "Wren lifts the sack."})[0]
	_check(beat_names["after"] == [wren_sheet], "CONTROL: a beat naming the same waits on it: %s" % [beat_names["after"]])
	var told_panel := String(beat_names["prompt"])
	_check(told_panel.contains("WHO AND WHAT IT SHOWS") and told_panel.contains("\n- Wren: A tall miller, flour on her sleeves."),
		"a beat's painter is told the words of whoever it shows, their heights and builds among them: %s"
			% told_panel.get_slice("WHO", 1).left(80))
	_check(not String(look["prompt"]).contains("WHO AND WHAT IT SHOWS") and not String(thing["prompt"]).contains("WHO AND WHAT"),
		"CONTROL: what is painted alone is told nobody else's words")
	var with_sack := {"entries": (block["entries"] as Array) + [{"id": "thing_2", "kind": "thing", "title": "The sack"}]}
	var mill: Dictionary = References.pictures_of(with_sack, {"id": "place_9", "kind": "place", "title": "Yard",
		"text": "Wren's yard, the sack by the door."})[0]
	_check(mill["after"] == [References.key_of("thing_2", "picture")],
		"a place waits on the things it names and never on a character: %s" % [mill["after"]])

	# CALLED
	var long_name := {"entries": [{"id": "character_k", "kind": "character", "title": "Karma Sutra", "called": ["Karma"]},
		{"id": "beat_k", "kind": "beat", "title": "Roll", "text": "Karma's roll goes badly."}]}
	var karma_sheet := References.key_of("character_k", "turnaround")
	_check((References.pictures_of(long_name, References.entry(long_name, "beat_k"))[0] as Dictionary)["after"] == [karma_sheet],
		"a character named by the name it is called is found")
	_check(References.text_of(long_name).contains("Character: Karma Sutra (called Karma)"), "...and an agent is told it")
	var uncalled := References.edited(long_name, "character_k", "called", "")
	_check(((References.pictures_of(uncalled,
		References.entry(uncalled, "beat_k"))[0] as Dictionary)["after"] as Array).is_empty(),
		"CONTROL: with nothing called, the first name alone finds nothing")
	_check(String(References.character_named(long_name, "karma").get("id", "")) == "character_k"
		and String(References.character_named(long_name, "Karma Sutra").get("id", "")) == "character_k",
		"a show's character is found by the name it is called or its title, any case: its sheet is its model's")
	_check(References.character_named(uncalled, "Karma").is_empty(), "CONTROL: with nothing called, not by its first name")
	_check(String(References.kind_named(block, "place", "the MILL").get("id", "")) == "place_1",
		"a show's set is found as a place by its title, any case: its wide is the set's first painting")
	_check(References.kind_named(block, "character", "The mill").is_empty(), "CONTROL: not as another kind")
	_check(References.called_of(References.entry(References.edited(long_name, "character_k", "called", " Karma, KS ,"),
		"character_k")) == PackedStringArray(["Karma", "KS"]), "a name the card types with commas is split")

	# VIEWS
	var views := References.pictures_of(block, References.entry(block, "character_1"))
	_check(views.size() == 3 and views.all(func(v: Dictionary) -> bool: return String(v["placement"]) == "sheet")
		and String((views[2] as Dictionary)["view"]) == "mouths" and String((views[0] as Dictionary)["prompt"]).contains("Wren"),
		"a character asks for a turnaround, faces and mouths, each a model sheet with its words")

	# WHAT AN AGENT IS TOLD
	var painted := {wren_sheet: "/pics/wren.png", mill_sheet: "/pics/mill.png"}
	var told := References.text_of(block, func(k: String) -> String: return String(painted.get(k, "")))
	_check(told.contains("Character: Wren") and told.contains("Beat 1: Arrival") and told.contains("Beat 2: The sack splits")
		and told.contains("Turnaround: /pics/wren.png") and not told.contains("Unknown"),
		"an agent is told each entry, the beats numbered, and the pictures found")
	_check(References.text_of({}).is_empty() and References.text_of(null).is_empty(), "no references tell nothing")

	if _fails.is_empty():
		print("references_unit: ALL OK")
		quit(0)
	else:
		for f: Variant in _fails:
			print("references_unit: FAIL  " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
