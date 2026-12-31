extends "res://tests/unit_ok_case.gd"

## A script's line said by an actor's own recording (src/reading/sampled_take.gd): a unit of tests/reading/reading_units_check.gd
## (`-- --only=sampled_take_unit`)
##
## - a line finds the bank's line with its own words, case and marks aside, before one that shares most of them; one that
##   shares under half finds none (control: a bank with only other words gives nothing). A sentence the bank cut in two is
##   found over both, one piece from the first's start to the second's end (control: two lines far apart are not joined), a
##   word said twice counted twice (control: said once, the line alone), and
##   what the recording notes in brackets is no word.
## - a sound is set at another rate by its length's ratio, its ends kept.
## - a piece cut wide is cut again at the quiet before and after its words, a little kept either side, never into another
##   word heard at its edge (control: a piece all speech is kept whole); its words are timed over the frames spoken, a pause
##   holding none and a longer word more (control: with nothing spoken, evenly); never cut into the lines said either side of it
##   (control: a line alone is cut its whole margin wide), a line of nothing but bracketed notes beside it no fence, a caption's
##   times running late. A rest after a word goes in the quiet the actor left near where its letters reckon it ends, never
##   through a word (control: where its letters reckon it ends is in the first word's sound). The room heard after its words,
##   loud enough to pass for speech, holds none of them, while a word said softly between two loud ones keeps its share (control:
##   the room as loud as the words is spoken).
## - where a voice's Other lines are said, only a line in its very words is the recording's, over two of the bank's lines too
##   (control: left, the nearest is), and a reading's lines are told apart so.
## - a few words out of a longer sentence are found inside it by the recording's own word times, across two of the bank's lines
##   too, cut between the words either side, and of two places the one with more rest round it (CONTROLS: the same words not one
##   after another, and one word alone, are no phrase; words that are a whole line are that line).
## - a phrase in running speech begins and ends where one sound turns into another, a hiss its words are spelled with kept whole.
## - a voice's Double is laid on what an actor says, and never on what a reader does, who is asked for a second reading.
## - a chunk's words are its text, else its tokens' words.

func _init() -> void:
	_found()
	_rated()
	_cut()
	_worded()
	_gaps()
	_phrased()
	_seamed()
	print("sampled_take_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _bank(lines: Array) -> Dictionary:
	return {"name": "A", "sources": {"https://a.example/v": {"title": "v", "lines": lines}}}


func _found() -> void:
	var bank := _bank([{"t0": 0.0, "t1": 1.0, "text": "Do you possess any unusual skills today"},
		{"t0": 2.0, "t1": 3.0, "text": "Do you possess any unusual skills?"}, {"t0": 4.0, "t1": 5.0, "text": "Take care."}])
	_ok(float(SampledTake.line_for(bank, "do you POSSESS any unusual skills").get("t0", -1.0)) == 2.0,
		"its own words found, case and marks aside, before one sharing most")
	_ok(float(SampledTake.line_for(bank, "Take care, now").get("t0", -1.0)) == 4.0, "else the one sharing most")
	_ok(SampledTake.line_for(bank, "Lights are changing.").is_empty(), "under half shared, none")
	_ok(SampledTake.line_for(_bank([{"t0": 0.0, "t1": 1.0, "text": "Other words entirely."}]), "Take care.").is_empty(),
		"control: a bank with only other words gives nothing")
	var cut := _bank([{"t0": 10.0, "t1": 14.0, "text": "I am prepared to accompany"}, {"t0": 14.2, "t1": 14.8, "text": "you."},
		{"t0": 30.0, "t1": 31.0, "text": "Far off."}])
	var run := SampledTake.line_for(cut, "I am prepared to accompany you.")
	_ok(float(run.get("t0", -1.0)) == 10.0 and float(run.get("t1", -1.0)) == 14.8, "a sentence cut in two, found over both: %s"
		% [run])
	var twice := _bank([{"t0": 10.0, "t1": 14.0, "text": "I fear you, and I am prepared to accompany"},
		{"t0": 14.2, "t1": 14.8, "text": "you."}])
	var both := SampledTake.line_for(twice, "I fear you, and I am prepared to accompany you.")
	_ok(float(both.get("t1", -1.0)) == 14.8, "a word said twice is wanted twice: the line with its second saying beside it is "
		+ "found with it: %s" % [both])
	_ok(float(SampledTake.line_for(twice, "I fear you, and I am prepared to accompany").get("t1", -1.0)) == 14.0,
		"control: a line said once is found alone")
	var apart := SampledTake.line_for(cut, "you. Far off.")
	_ok(not (float(apart.get("t0", 0.0)) == 14.2 and float(apart.get("t1", 0.0)) == 31.0),
		"control: two lines far apart are not one: %s" % [apart])
	var near := _bank([{"t0": 0.0, "t1": 4.9, "text": "Before it."}, {"t0": 5.0, "t1": 6.0, "text": "The line."},
		{"t0": 6.1, "t1": 7.0, "text": "After it."}])
	var wide := SampleBank.cut_of(SampledTake.line_for(near, "The line."))
	_ok(is_equal_approx(wide.x, 4.9) and is_equal_approx(wide.y, 6.1), "never cut into the lines either side: %s" % wide)
	_ok(is_equal_approx(SampleBank.cut_of({"t0": 5.0, "t1": 6.0}).x, 5.0 - SampleBank.PAD),
		"control: alone, cut its margin wide")
	var sighed := _bank([{"t0": 0.0, "t1": 4.9, "text": "Before it."}, {"t0": 5.0, "t1": 6.0, "text": "The line."},
		{"t0": 6.0, "t1": 7.0, "text": "[sighs] [snorts]"}, {"t0": 9.0, "t1": 10.0, "text": "After it."}])
	var past := SampleBank.cut_of(SampledTake.line_for(sighed, "The line."))
	_ok(is_equal_approx(past.y, 6.0 + SampleBank.PAD) and is_equal_approx(past.x, 4.9),
		"a line with no words beside it is no fence, its margin cut whole: %s (control: a spoken one is, %s)" % [past, wide])
	_ok(float(SampledTake.line_for(_bank([{"t0": 5.0, "t1": 6.0, "text": "Let me see [laughter] some tenderness."}]),
		"Let me see some tenderness.").get("t0", -1.0)) == 5.0, "a bracketed note is no word")


func _rated() -> void:
	var pcm := PackedFloat32Array([0.0, 1.0, 2.0, 3.0])
	var up := SampledTake.resampled(pcm, 24000, 48000)
	_ok(up.size() == 8 and is_equal_approx(up[1], 0.5) and up[0] == 0.0, "twice the rate, twice as long, between neighbors")
	_ok(SampledTake.resampled(pcm, 48000, 24000).size() == 2, "half the rate, half as long")


## Frames of loudness: [param parts] `[[frames, level], ...]` in turn.
func _frames(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: Array in parts:
		for _i in int(p[0]):
			out.append(float(p[1]))
	return out


func _cut() -> void:
	# the next word's end at the start, a rest, the line (two words and a pause), a rest, the next word's start
	var rms := _frames([[10, 0.5], [30, 0.001], [20, 0.5], [30, 0.002], [40, 0.5], [30, 0.001], [10, 0.5]])
	var cut := SampledTake.bounds(rms, Vector2i(30, 30))
	_ok(cut.x == 40 - SampledTake.LEAD and cut.y == 130 + SampledTake.TAIL,
		"cut again at the quiet round its words, a little kept: %s" % cut)
	var all := SampledTake.bounds(_frames([[50, 0.5]]), Vector2i(5, 5))
	_ok(all.y - all.x >= 40, "control: a piece all speech is kept nearly whole: %s" % all)
	var times := SampledTake.timed(rms, cut, PackedStringArray(["I", "wondered"]))
	var first := times[0] as Dictionary
	var second := times[1] as Dictionary
	_ok(is_equal_approx(float(first["t0"]), SampledTake.LEAD * SampledTake.FRAME)
		and is_equal_approx(float(second["t1"]), (130 - cut.x) * SampledTake.FRAME)
		and float(second["t1"]) - float(second["t0"]) > float(first["t1"]) - float(first["t0"]),
		"words timed over the frames spoken, a longer word more: %s" % [times])
	var still := SampledTake.timed(_frames([[100, 0.0]]), Vector2i(0, 100), PackedStringArray(["a", "b"]))
	_ok(is_equal_approx(float((still[1] as Dictionary)["t0"]), 0.5), "control: nothing spoken, evenly: %s" % [still])
	# two words as long, the actor's pause between them later than the letters reckon
	var paused := _frames([[40, 0.5], [4, 0.002], [16, 0.5]])
	var said := SampledTake.timed(paused, Vector2i(0, 60), PackedStringArray(["aaaa", "bbbb"]))
	var rest := float((said[0] as Dictionary)["rest"])
	_ok(rest >= 40 * SampledTake.FRAME - 1e-4 and rest < 44 * SampledTake.FRAME, "a rest goes in the actor's pause: %.2f s"
		% rest)
	_ok(paused[int(float((said[0] as Dictionary)["t1"]) / SampledTake.FRAME)] > 0.1,
		"control: where the letters reckon the first word ends is in its sound: %.2f s" % float((said[0] as Dictionary)["t1"]))
	# loud, soft, loud, then the room at a twentieth of the loudest for as long again
	var roomy := _frames([[20, 0.5], [20, 0.06], [20, 0.5], [60, 0.025]])
	var heard := SampledTake.timed(roomy, Vector2i(0, 120), PackedStringArray(["aaaa", "bbbb", "cccc"]))
	_ok(float((heard[2] as Dictionary)["t1"]) <= 0.6 + 1e-4,
		"the room after the words holds none: the last ends at %.2f s" % float((heard[2] as Dictionary)["t1"]))
	_ok(float((heard[1] as Dictionary)["t0"]) >= 0.15 and float((heard[1] as Dictionary)["t1"]) <= 0.45,
		"a word said softly keeps its share: %s" % [heard[1]])
	var loud_room := _frames([[20, 0.5], [20, 0.06], [20, 0.5], [60, 0.4]])
	var all_said := SampledTake.timed(loud_room, Vector2i(0, 120), PackedStringArray(["aaaa", "bbbb", "cccc"]))
	_ok(float((all_said[2] as Dictionary)["t1"]) > 1.0, "control: a room as loud as the words is spoken: %.2f s"
		% float((all_said[2] as Dictionary)["t1"]))


## A phrase in running speech: a hum, then a hiss, the stop inside the word and its vowel, a recognizer having it begin late.
func _seamed() -> void:
	var rate := 24000
	var hop := rate / 100
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var pcm := PackedFloat32Array()
	for f in 120:
		for i in hop:
			var t := float(f * hop + i) / rate
			var hum := 0.3 * sin(TAU * 180.0 * t)
			var hiss := rng.randf_range(-0.4, 0.4) if (i % 2) == 0 else -pcm[-1] if not pcm.is_empty() else 0.0
			pcm.append(hum if f < 40 else hiss if f < 57 else 0.004 * hum if f < 61 else hum if f < 90 else hiss)
	var rms := SampledTake.framed(pcm, hop)
	var cut := SampledTake.edges(rms, SampledTake.turned(pcm, hop, rate), Vector2(48.0, 88.0), Vector2(47.0, 89.0))
	_ok(absi(cut.x - 40) <= 2, "cut where its first sound begins, eight frames before it is said to: %d" % cut.x)
	_ok(absi(cut.y - 90) <= 2, "and where the next word's does: %d" % cut.y)
	_ok(SampledTake._quietest(rms, 40, 58) >= 57, "CONTROL: the quietest near it is the stop inside the word: %d"
		% SampledTake._quietest(rms, 40, 58))
	# (a hiss that is a sound of its own, a hum before it and after: a turn at each end)
	_ok(SampledTake.hiss_into("be", "significantly") > 0.0 and SampledTake.hiss_into("this", "is") < 0.0
		and SampledTake.hiss_into("the", "night") == 0.0 and SampledTake.hiss_into("this", "sea") == 0.0,
		"a word's spelling says whether it begins in a hiss")
	var hissed := pcm.duplicate()
	for i in range(52 * hop, 60 * hop):
		hissed[i] = 0.3 * sin(TAU * 180.0 * float(i) / rate)
	rms = SampledTake.framed(hissed, hop)
	var turns := SampledTake.turned(hissed, hop, rate)
	cut = SampledTake.edges(rms, turns, Vector2(50.0, 88.0), Vector2(49.0, 89.0), Vector2(1.0, 0.0))
	_ok(absi(cut.x - 40) <= 2, "a word spelled with a hiss first keeps all of it: %d" % cut.x)
	cut = SampledTake.edges(rms, turns, Vector2(50.0, 88.0), Vector2(49.0, 89.0), Vector2(-1.0, 0.0))
	_ok(absi(cut.x - 52) <= 2, "CONTROL: after a word that ends in one, it begins where the hiss does not: %d" % cut.x)
	var rested := pcm.duplicate()
	for i in range(20 * hop, 34 * hop):
		rested[i] = 0.0
	rms = SampledTake.framed(rested, hop)
	cut = SampledTake.edges(rms, SampledTake.turned(rested, hop, rate), Vector2(48.0, 88.0), Vector2(18.0, 89.0))
	_ok(absi(cut.x - (34 - SampledTake.LEAD)) <= 1, "after a rest, from where the rest ends, however late it is said to: %d"
		% cut.x)


func _worded() -> void:
	_ok(SampledTake.text_of({"text": "Hi there."}) == "Hi there.", "a chunk's text")
	_ok(SampledTake.text_of({"tokens": [{"text": "Hi"}, {"text": "there"}]}) == "Hi there", "else its tokens' words")


func _gaps() -> void:
	var bank := _bank([{"t0": 0.0, "t1": 1.0, "text": "You are nothing."}, {"t0": 1.2, "t1": 2.0, "text": "Take [sighs] care."},
		{"t0": 40.0, "t1": 41.0, "text": "Good night."}])
	_ok(float(SampledTake.exactly(bank, "you are NOTHING").get("t0", -1.0)) == 0.0, "its very words, case and marks aside")
	_ok(SampledTake.exactly(bank, "You are everything.").is_empty(), "one word another is no recording of it")
	_ok(not SampledTake.line_for(bank, "You are everything.").is_empty(), "CONTROL: left, the nearest is said for it")
	var both := SampledTake.exactly(bank, "You are nothing, take care")
	_ok(float(both.get("t0", -1.0)) == 0.0 and float(both.get("t1", 0.0)) == 2.0, "over two lines: %s" % [both])
	_ok(SampledTake.exactly(bank, "Take care. Good night.").is_empty(), "CONTROL: two far apart are not one")
	var library := Library.root
	Library.root = "user://sampled_take_unit"
	SampleBank.shelf.write("A", bank)
	var s := {"actor": "A", "gaps": SampledTake.ACTOR}
	var told := SampledTake.told(s, PackedStringArray(["Take care.", "You are everything."]))
	_ok(int(told["recorded"]) == 1 and Array(told["other"] as PackedStringArray) == ["You are everything."], "told apart: %s"
		% [told])
	_ok(SampledTake.said_for(s, "You are everything.").is_empty()
		and not SampledTake.said_for({"actor": "A", "gaps": ""}, "You are everything.").is_empty(),
		"a voice whose other lines are said plays none for it (CONTROL: left, the nearest)")
	Files.remove_tree(Library.root)
	Library.root = library


func _phrased() -> void:
	var streams := MediaFeed.root
	MediaFeed.root = "user://sampled_take_unit_streams"
	var address := "https://a.example/v"
	var words: Array = []
	var at := 0.0
	for w: String in "Now it is buried beneath the surface of everything. Not smaller, far more extensive. | buried beneath the surface | and gone.".split(
			" "):
		if w == "|":
			at += 1.0
			continue
		words.append({"text": w, "t0": at, "t1": at + 0.3})
		at += 0.35
	DirAccess.make_dir_recursive_absolute(MediaFeed.folder())
	Files.write_text(MediaFeed.folder().path_join(MediaFeed.key_of(address) + ".words.json"), JSON.stringify({"words": words}))
	var bank := _bank([{"t0": 0.0, "t1": 3.1, "text": "Now it is buried beneath the surface of everything."},
		{"t0": 3.15, "t1": 3.8, "text": "Not smaller,"}, {"t0": 3.85, "t1": 4.85, "text": "far more extensive."}])
	var found := SampledTake.exactly(bank, "Buried beneath the surface.")
	var second := float((words[14] as Dictionary)["t0"])
	_ok(is_equal_approx(float(found.get("t0", -1.0)), second), "a phrase where it has rest round it: %s" % [found])
	var inside := SampledTake.exactly(bank, "beneath the surface of")
	var cut := SampleBank.cut_of(inside)
	_ok(is_equal_approx(float(inside.get("t0", -1.0)), 1.4) and cut.x > 1.35 - SampledTake.SLACK - 0.01
		and cut.x <= 1.4 and cut.y >= 2.7 and cut.y < 2.8 + SampledTake.SLACK + 0.01, "with room to find its ends in: %s %s"
		% [inside, cut])
	_ok(float(SampledTake.exactly(bank, "smaller, far more").get("t1", 0.0)) > 3.85, "across two lines")
	_ok(not SampledTake.exactly(bank, "Far more extensive.").has("phrase"), "CONTROL: a whole line is that line")
	_ok(SampledTake.exactly(bank, "buried the surface").is_empty(), "CONTROL: never words that do not follow one another")
	_ok(SampledTake.exactly(bank, "everything").is_empty(), "CONTROL: one word is no phrase")
	_ok(SampledTake.said_twice({"actor": "A", "double": 0.4}) == 0.4 and SampledTake.said_twice({"actor": "", "double": 0.4})
		== 0.0
		and SampledTake.made_twice({"actor": "A", "double": 0.4, "gaps": SampledTake.READER}) == 0.0
		and SampledTake.made_twice({"actor": "A", "double": 0.4, "gaps": SampledTake.ACTOR}) == 0.4,
		"doubled where an actor says it, and not where a reader does")
	_sides()
	Files.remove_tree(MediaFeed.root)
	MediaFeed.root = streams


func _sides() -> void:
	var both := {"actor": "A", "gaps": SampledTake.ACTOR, "double": 0.0}
	var ears := func(s: Dictionary, recorded: bool) -> Vector2:
		var mid := PackedFloat32Array()
		mid.resize(400)
		mid.fill(0.2)
		var got := [mid, PackedFloat32Array()]
		SampledTake.placed(got, 24000, s, recorded)
		var side := got[1] as PackedFloat32Array
		var d := side[100] if not side.is_empty() else 0.0
		return Vector2(got[0][100] + d, got[0][100] - d)
	var said: Vector2 = ears.call(both, true)
	var made: Vector2 = ears.call(both, false)
	_ok(absf(said.y / (said.x + said.y) - 0.3) < 0.001 and absf(made.y / (made.x + made.y) - 0.7) < 0.001,
		"recordings lean left and what is made leans right, 70 to 30: %s %s" % [said, made])
	_ok(absf(said.length() - Vector2(0.2, 0.2).length()) < 0.001, "...as loud as in the middle: %s" % said)
	var hard: Vector2 = ears.call(both.merged({"gaps_right": 0.0}), false)
	_ok(absf(hard.y) < 0.0001 and hard.x > 0.2, "none of it in the right ear: %s" % hard)
	for s: Dictionary in [both.merged({"gaps": ""}, true), both.merged({"actor": ""}, true)]:
		_ok(ears.call(s, true) == Vector2(0.2, 0.2), "CONTROL: with no other lines said, in both ears alike")
