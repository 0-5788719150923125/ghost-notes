extends "res://tests/unit_ok_case.gd"

## story_places_unit - where an episode's story goes ([StoryPlaces]), from its beats' `cast` and the words as they are heard.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=story_places_unit`)
##
## - The same people written another way are at the same place; a beat that tells nobody stays. Controls: the same voices playing
##   other people are somewhere else; beats with no cast, or one throughout, go nowhere.
## - The story moves after the last word of the beat before and before the first of the new one, the opening the first beat's
##   and the close the last's. Control: a beat not heard yet is not told.

const SCRIPT := """<!-- table: begin -->

one two three

<!-- table: work 1 -->

four five

<!-- table: work 2 -->

six seven

<!-- table: work 3 -->

eight nine

<!-- table: spread -->

ten eleven"""


func _init() -> void:
	_ok(_by(["Warm as Ada, Deep as Bo, by the weir", "Warm as Cy and Deep as Di, up the mast",
		"Bo (Deep) and Ada (Warm), still by the weir"]) == PackedInt32Array([0, 1, 0]), "people come back to are at their place")
	_ok(_by(["two ringers up a tower", null, "a ferryman by his boat"]) == PackedInt32Array([0, 0, 1]),
		"a beat that tells nobody stays; a cast with no names is told by its words")
	_ok(_by([null, null]).is_empty() and _by(["Ada, Bo", "Bo, Ada"]).is_empty() and StoryPlaces.of([]).is_empty(),
		"control: no cast, or one throughout, goes nowhere")
	var script := MarkedScript.of("table")
	var parse := script.parse(SCRIPT)
	var words: Array = []
	var t := 5.0
	var texts := "one two three four five six seven eight nine ten eleven".split(" ")
	for i in texts.size():
		# (two seconds quiet before each beat)
		t += 2.0 if i in [3, 5, 7, 9] else 0.0
		words.append({"text": texts[i], "t0": t, "t1": t + 0.4})
		t += 0.5
	var there := PackedInt32Array([0, 1, 0])
	var all := _told(parse, script.moves, words, there)
	_ok(all.size() == 3 and all[0] == Vector3.ZERO and all[1].y == 1.0 and all[2].y == 0.0, "it moves and comes back (%s)" % all)
	var ok := all.size() == 3
	for k: Array in [[1, 5], [2, 7]]:
		ok = ok and absf(all[k[0]].x - float(words[k[1] - 1]["t1"])) < 0.001 \
			and absf(all[k[0]].z - float(words[k[1]]["t0"])) < 0.001
	_ok(ok, "...as the quiet before the new people begins, and says when they speak")
	_ok(_told(parse, script.moves, words.slice(0, 5), there).size() == 1
		and _told(parse, script.moves, words.slice(0, 6), there) == all.slice(0, 2),
		"control: a beat not heard yet is not told, and one told stays where it is as more is heard")
	_ok(_told(parse, script.moves, words, PackedInt32Array()).is_empty(), "control: a story that stays put has no moments")
	print("story_places_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


static func _by(casts: Array) -> PackedInt32Array:
	return StoryPlaces.of(casts.map(func(c: Variant) -> Dictionary: return {"name": "a beat", "cast": c} if c != null else {}))


static func _told(parse: Dictionary, moves: Moves, words: Array, places: PackedInt32Array) -> PackedVector3Array:
	var f := ReadingFollower.new()
	f.reset(parse["spoken"])
	f.extend(words)
	return StoryPlaces.moments(places, parse, moves, f)
