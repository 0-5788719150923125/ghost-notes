extends "res://tests/unit_ok_case.gd"

## word_match_unit - the voice's words matched to a script's, one rule for every format ([WordMatch]; [ReadingFollower],
## [BookPagesPart], [BrowsingPart]). No renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=word_match_unit`)
##
## - Words heard in order land on their script words; one skipped is passed over and the next lands.
## - A word said in pieces: its first piece lands on it, the rest belong to it (the word before the cursor), and the word after
##   lands on its own.
## - A heard word that holds two script words lands on the first at the cursor, and the next word heard goes on from the second.
## - One letter heard lands on a script word it begins only at the cursor; past it, it matches nothing (control: two letters past
##   the cursor do).
## - An empty word belongs to the word before; a word heard twice after a restart lands where the restart put the cursor, not on
##   an earlier one.
## - Nothing past the window is matched (control: the same word inside it is).
## - Book, Tablet and the follower land a take's words on the same script words.


func _initialize() -> void:
	print("word_match_unit")
	var script := PackedStringArray(["the", "quick", "brown", "fox", "jumped", "over", "the", "lazy", "dog"])
	var m := WordMatch.new()
	_ok(_run(m, script, ["the", "quick", "fox", "jumped"]) == [0, 1, 3, 4], "in order, one skipped passed over")

	m.reset()
	var parts := PackedStringArray(["a", "dashjoined", "word"])
	_ok(_run(m, parts, ["a", "dash", "joined", "word"]) == [0, 1, 1, 2],
		"a word said in pieces belongs to itself, the next lands")

	m.reset()
	var two := PackedStringArray(["seven", "teen", "days"])
	_ok(_run(m, two, ["seventeen", "days"]) == [0, 2], "a heard word holding two script words lands on the first, then goes on")

	m.reset()
	_ok(_run(m, script, ["t"]) == [0] and m.fresh(), "one letter at the cursor lands on the word it begins")
	m.reset()
	_ok(_run(m, script, ["the", "f"]) == [0, -1], "one letter past the cursor matches nothing")
	m.reset()
	_ok(_run(m, script, ["the", "fo"]) == [0, 3], "control: two letters past the cursor do")

	m.reset()
	_ok(_run(m, script, ["the", ""]) == [0, 0] and not m.fresh(), "an empty word belongs to the word before")
	m.reset(5)
	_ok(_run(m, script, ["the"]) == [6], "after a restart at a word, a repeated word lands at the cursor, never earlier")

	var long := PackedStringArray()
	for i in WordMatch.WINDOW + 3:
		long.append("w%d" % i)
	long.append("far")
	m.reset()
	_ok(_run(m, long, ["far"]) == [-1], "nothing past the window is matched")
	m.reset(4)
	_ok(_run(m, long, ["far"]) == [long.size() - 1], "control: the same word inside the window is")

	# the follower lands a take's words where a matcher on its own does
	var take := ["the", "quick", "brwn", "fox", "jump", "ed", "over", "the", "l", "lazy", "dog"]
	var f := ReadingFollower.new()
	f.reset(script)
	var words: Array = []
	for i in take.size():
		words.append({"text": take[i], "t0": float(i), "t1": float(i) + 0.5})
	f.extend(words)
	m.reset()
	var alone := _run(m, script, take)
	_ok(f.map == PackedInt32Array(alone), "the follower lands a take's words where the matcher does (%s against %s)"
		% [f.map, alone])

	# words typed, found where a text opens by saying them: a clause put in is stepped over
	var typed := PackedStringArray(["put", "it", "back", "on", "the", "shelf"])
	var says := PackedStringArray(["so", "put", "it", "back", "would", "you", "on", "the", "shelf", "and", "sit", "down"])
	var found := WordMatch.said_as_opens(typed, says)
	_ok(found.size() == 6 and found[0] == Vector2i(0, 1) and found[5] == Vector2i(5, 8),
		"a typed line is found where a text opens by saying it (%s)" % [found])
	var late := PackedStringArray(["well", "then", "my", "dear", "friend"])
	late.append_array(says)
	_ok(WordMatch.said_as_opens(typed, late).is_empty()
		and WordMatch.said_as_opens(typed, PackedStringArray(["put", "it", "down"])).is_empty(),
		"controls: said later than its opening, or in two words only, it is not")

	print("word_match_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


func _run(m: WordMatch, norms: PackedStringArray, heard: Array) -> Array:
	var out: Array = []
	for h: Variant in heard:
		out.append(m.step(String(h), norms))
	return out
