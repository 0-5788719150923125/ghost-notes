extends "res://tests/unit_ok_case.gd"

## The voices reveal's pure parts (src/show/subtitles.gd): a unit of tests/show/show_units_check.gd
## (`-- --only=subtitle_voices_unit`): the voices heard most by seconds said times how loud, a stream's words moved to the
## show's clock by its start and how far into itself it plays (once or looped), and each voice's place kept inside the text area.
## Control: a voice that says more but quieter still ranks by seconds times its gain, and a stream heard from 15 s shows nothing
## before then.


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

	for frame: Rect2 in [Rect2(0, 0, 1080, 1920), Rect2(0, 0, 1920, 1080)]:
		var box := Subtitles.text_area(frame)
		var area: Rect2 = box["area"]
		var seen := {}
		for i in Subtitles.VOICES:
			var p := Subtitles.voice_place(i, 300.0, box)
			_ok(p.x >= area.position.x and p.x + 300.0 <= area.end.x and p.y > area.position.y and p.y <= area.end.y,
				"voice %d inside the area in %s" % [i, frame])
			seen[Vector2i(p)] = true
		_ok(seen.size() == Subtitles.VOICES, "each voice in a place of its own")
	quit(1 if _fails > 0 else 0)
