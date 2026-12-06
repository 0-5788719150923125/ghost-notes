extends "res://tests/unit_case.gd"

## Test for a note's references ([References]), on a made block: a character, a place, two beats and an entry of an unknown
## kind.
##
## - ENTRIES IN ORDER, one of an unknown kind left out; one added lands at the end, or after the entry it is asked to; one
##   moved earlier goes before the one of its kind before it, past what lies between, and one moved past the first of its
##   kind stays first; one removed is gone. Each change hands back a new block (CONTROL: the one
##   it was made from is as it was).
## - AN ID IS THE ENTRY'S FOR GOOD: two made with the same words differ; its words edited keep its id and its pictures' keys.
## - A BEAT'S PANEL DRAWS ITS PEOPLE AS THEIR SHEETS DO: its picture carries the turnaround of the character it names and the
##   picture of the place it names, as whole words in any case. CONTROL: a name inside another word ("Wrenfield" for
##   "Wren") and a beat named by another beat bring nothing; a named entry with no picture yet brings nothing.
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
	var painted := {References.key_of("character_1", "turnaround"): "/pics/wren.png",
		References.key_of("place_1", "wide"): "/pics/mill.png"}
	var pic := func(k: String) -> String: return String(painted.get(k, ""))
	var panel: Dictionary = References.pictures_of(block, References.entry(block, "beat_1"), pic)[0]
	_check(panel["with"] == ["/pics/wren.png", "/pics/mill.png"] and String(panel["placement"]) == "panel",
		"a beat's panel carries the sheets of who and where it names: %s" % [panel["with"]])
	var split: Dictionary = References.pictures_of(block, References.entry(block, "beat_2"), pic)[0]
	_check(split["with"] == ["/pics/wren.png"],
		"a name in any case is found, one inside another word is not: %s" % [split["with"]])
	var named := References.named_in(block, {"id": "x", "title": "", "text": "after Arrival"})
	_check(named.is_empty(), "CONTROL: a beat named by another brings nothing")
	var bare: Dictionary = References.pictures_of(block, References.entry(block, "beat_1"))[0]
	_check((bare["with"] as Array).is_empty(), "CONTROL: with no pictures found, a panel carries none")

	# VIEWS
	var views := References.pictures_of(block, References.entry(block, "character_1"))
	_check(views.size() == 3 and views.all(func(v: Dictionary) -> bool: return String(v["placement"]) == "sheet")
		and String((views[2] as Dictionary)["view"]) == "mouths" and String((views[0] as Dictionary)["prompt"]).contains("Wren"),
		"a character asks for a turnaround, faces and mouths, each a model sheet with its words")

	# WHAT AN AGENT IS TOLD
	var told := References.text_of(block, pic)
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
