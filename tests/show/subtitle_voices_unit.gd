extends "res://tests/unit_ok_case.gd"

## The voices reveal's pure parts (src/show/subtitles.gd): a unit of tests/show/show_units_check.gd
## (`-- --only=subtitle_voices_unit`): the voices heard most by seconds said times how loud, a stream's words moved to the
## show's clock by its start and how far into itself it plays (once or looped), each voice's place kept inside the text area, and
## its words shown in pairs that end at a phrase's end, a sentence's and a pause, each held while its second word is said.
## Control: a voice that says more but quieter still ranks by seconds times its gain, a stream heard from 15 s shows nothing
## before then, and one word at a time shows only the second word of a pair.
## The cast reveal: every voice a place of its own while places last, then the place whose voices are up farthest from it
## (control: one up beside a place's voice does not take that place).


func _init() -> void:
	var a := [{"t0": 0.0, "t1": 1.0}, {"t0": 1.0, "t1": 2.0}]               # 2 s said
	var b := [{"t0": 0.0, "t1": 3.0}]                                        # 3 s said
	var c := [{"t0": 0.0, "t1": 0.5}]
	var all := {"a": a, "b": b, "c": c, "d": []}
	_ok(Subtitles.voices_of(all, {}, 3) == ["b", "a", "c"], "ranked by seconds said: %s" % [Subtitles.voices_of(all, {}, 3)])
	_ok(Subtitles.voices_of(all, {"b": 0.5}, 3) == ["a", "b", "c"], "a quieter voice ranks by seconds times its gain")
	_ok(Subtitles.voices_of(all, {}, 2).size() == 2, "at most the number asked")
	_ok(not Subtitles.voices_of(all, {}, 9).has("d"), "a voice that says nothing is never shown")

	var said := [{"text": " hello ", "t0": 0.3, "t1": 0.8}, {"text": "there", "t0": 5.0, "t1": 5.5},
		{"text": "end", "t0": 9.0, "t1": 9.4}]
	var once := Subtitles.caption_words({"start": 15.0, "into": 0.0}, said)
	_ok(once.size() == 3 and is_equal_approx(float(once[0].t0), 15.3), "heard from its start: %s" % [once])
	_ok(String(once[0].text) == "hello", "a word's spaces left off")
	_ok(int(Subtitles.word_at(once, 10.0)[0]) == -1, "nothing shown before the stream comes in")
	var cut := Subtitles.caption_words({"start": 2.0, "into": 4.0}, said)
	_ok(cut.size() == 2 and is_equal_approx(float(cut[0].t0), 3.0), "words before its start in itself are left off: %s" % [cut])
	var looped := Subtitles.caption_words({"start": 0.0, "into": 0.0, "loop": true, "length": 10.0}, said, 25.0)
	_ok(looped.size() == 8 and is_equal_approx(float(looped[3].t0), 10.3), "looped round its length: %d" % looped.size())

	_pairs()
	_cast()

	for frame: Rect2 in [Rect2(0, 0, 1080, 1920), Rect2(0, 0, 1920, 1080)]:
		var box := Subtitles.text_area(frame)
		var area: Rect2 = box["area"]
		var seen := {}
		for i in Subtitles.VOICES_MOST:
			var p := Subtitles.voice_place(i, 300.0, box)
			_ok(p.x >= area.position.x and p.x + 300.0 <= area.end.x and p.y > area.position.y and p.y <= area.end.y,
				"voice %d inside the area in %s" % [i, frame])
			seen[Vector2i(p)] = true
		_ok(seen.size() == Subtitles.VOICES_MOST, "each voice in a place of its own")
	quit(1 if _fails > 0 else 0)


# Words a few at a time: pairs that end at a phrase's end, a sentence's and a pause, each held while its second word is said.
func _pairs() -> void:
	var said: Array = []
	var t := 0.0
	for w: String in ["Hello,", "you", "beautiful", "soul.", "So", "there", "was", "a"]:
		said.append({"text": w, "t0": t, "t1": t + 0.3})
		t += 0.35
	said[7]["t0"] = 4.0
	said[7]["t1"] = 4.3
	var starts := Subtitles.chunks_of(said, 2)
	var times := Subtitles.chunk_times(said, starts)
	_ok(starts == PackedInt32Array([0, 1, 3, 4, 6, 7]), "pairs end at a phrase's end and before a pause: %s" % [starts])
	_ok(Subtitles.chunks_of(said, 1).size() == said.size(), "control: one at a time, every word its own")
	var sentences := [{"text": "one", "t0": 0.0, "t1": 0.3, "sentence": 0}, {"text": "two", "t0": 0.35, "t1": 0.6, "sentence": 1}]
	_ok(Subtitles.chunks_of(sentences, 2).size() == 2, "a pair never runs across two sentences")
	_ok(Subtitles.ends_phrase("said.\"") and Subtitles.ends_phrase("wait-") and not Subtitles.ends_phrase("don't"),
		"a phrase's end is read past the quotes round it")
	# while "beautiful" (word 2) is said, "you" (word 1) is still up with it
	var during := float(said[2]["t0"]) + 0.1
	var at := Subtitles.chunk_at(times[0], times[1], during)
	_ok(int(at[0]) == 1, "the pair is held while its second word is said: group %d" % int(at[0]))
	_ok(int(Subtitles.word_at(said, during)[0]) == 2, "control: one word at a time shows only the second")
	_ok(int(Subtitles.chunk_at(times[0], times[1], float(said[0]["t0"]) - 0.5)[0]) == -1, "nothing up before the first word")
	_ok(int(Subtitles.chunk_at(times[0], times[1], 3.3)[0]) == -1,
		"a pair goes once its last word is past and nothing follows yet")
	_ok(int(Subtitles.chunk_at(times[0], times[1], 4.1)[0]) == 5, "the word after the pause is up as it is said")



func _cast() -> void:
	# (each voice's groups: [begins, ends])
	var turns: Array = []
	for k in 8:
		turns.append([PackedFloat32Array([k * 10.0]), PackedFloat32Array([k * 10.0 + 2.0])])
	var at := Subtitles.places_of(turns, 6)
	_ok(at.size() == 8 and Array(at.slice(0, 6)) == [0, 1, 2, 3, 4, 5], "every voice its own place while they last: %s" % [at])
	# ...the seventh speaks at 60 s, beside the sixth (place 5, at 50 s) and farthest from the first's (place 0, at 0 s)
	_ok(at[6] != 5 and at[6] != 4, "one past them shares no place whose voice is up near it: %s" % [at])
	var near: Array = [[PackedFloat32Array([0.0]), PackedFloat32Array([2.0])],
		[PackedFloat32Array([3.0]), PackedFloat32Array([5.0])]]
	_ok(Subtitles.places_of(near, 1) == PackedInt32Array([0, 0]) and Subtitles.places_of(near, 2) == PackedInt32Array([0, 1]),
		"CONTROL: with one place both stand there, with two each its own")
