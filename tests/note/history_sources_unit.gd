extends "res://tests/unit_ok_case.gd"

## history_sources_unit - What the history keeps ([HistorySources]), by path and by what a file says.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=history_sources_unit`)
##
## What is written is a source, what is made from it is not: each kept path beside its control left out. A credential is never
## kept. A text is kept the same from every machine: LF, no byte-order mark.


func _initialize() -> void:
	for pair: Array in [["table/show/7/script.md", "table/show/7/take.wav"], ["table/show/7/say_1.txt", "table/show/7/take.json"],
			["table/show/7/refine/script/chat.json", "table/show/7/refine/script/turns/1/prompt.txt"],
			["table/show/7/plan.json", "table/show/7/jobs/plan/reply.json"],
				["table/show/7/own.json", "table/show/7/own_history/1.json"],
			["library/things/cup/versions.json", "library/jobs/refine_1/system.txt"],
				["readings/a-1/storyboard.json", "readings/a-1/history/1.md"],
			["masks/clip/session.json", "masks/clip/video.mp4"], ["illustrations/k/v001.sent.json", "illustrations/k/v001.png"],
			["library/pictures/ab.txt", "library/pictures/ab.png"], ["table/show/7/design_1.json", "youtube/token.json"]]:
		_ok(HistorySources.matches(pair[0]) and not HistorySources.matches(pair[1]), "%s is a source, and %s is not" % pair)
	var notes := {"/w/Show.md": "show-1", "/u/notes/B.md": "b-2"}
	var dirs := HistorySources.roots("/u", "/code")
	for c: Array in [["/w/Show.md", "notes/show-1/Show.md"], ["/w/Show/PLAN.md", "notes/show-1/beside/PLAN.md"],
			["/w/Show/deep/a.txt", "notes/show-1/beside/deep/a.txt"], ["/w/Show/shot.png", ""], ["/w/Other.md", ""],
			["/w/Show/.git/config.txt", ""], ["/u/notes/B.md", "notes/b-2/B.md"],
				["/u/table/s/1/script.md", "table/s/1/script.md"],
			["/code/masks/c/session.json", "masks/c/session.json"], ["/u/youtube/token.json", ""]]:
		var at := HistorySources.place_of(c[0], dirs, notes)
		_ok(at == c[1], "%s is kept at \"%s\"" % [c[0], at])
	_ok(HistorySources.home_of("readings/show-1/storyboard.json") == HistorySources.home_of("notes/show-1/beside/a.md")
		and HistorySources.home_of("table/s/1/refine/script/chat.json") == "table/s/1",
			"what is made for a note is the note's, and an episode's its own")
	var text := func(s: String) -> PackedByteArray: return s.to_utf8_buffer()
	_ok(HistorySources.kept_as(text.call("a\r\nb\rc\n")) == text.call("a\nb\nc\n"), "lines end in LF whatever machine wrote them")
	_ok(HistorySources.kept_as(PackedByteArray([0xEF, 0xBB, 0xBF]) + text.call("a\n")) == text.call("a\n"),
		"...with no byte-order mark")
	_ok(not HistorySources.refused(text.call("{\"refresh_token\": \"x\"}")).is_empty()
		and not HistorySources.refused(text.call("ghp_" + "a1".repeat(18))).is_empty(), "a credential is refused")
	_ok(HistorySources.refused(text.call("My access_token essay, and ghp_ is a prefix.")).is_empty(),
		"THE CONTROL: words about one are not")
	var big := PackedByteArray()
	big.resize(HistorySources.MOST + 1)
	big.fill(65)
	_ok(not HistorySources.refused(big).is_empty(), "what no person writes is left out by its size")
	quit(1 if _fails > 0 else 0)
