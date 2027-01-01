extends "res://tests/probe_case.gd"

## stage_front_check - what the window says of a show that plays in another process ([StageFront], [ShowAway]), with no process
## started: the stage's words are handed in as they would come. It holds:
##
## - the transport says what was last heard, and nothing of another note's show (control: the note's own is taken);
## - a press is shown as done at once, stays so while the stage tells of what it did before it, and gives way to what the stage
##   says once it has done it (control: a state heard with nothing pressed is shown as it comes);
## - until the first word the show is held, and by nobody once it has come;
## - the [Director] answers of the show there, a question asked there is answered when its own answer comes, and not by
##   another's; [ShowAsked] awaits such an answer, and has nothing where the show is gone;
## - put away while an export renders on a card too small for both, it keeps its moment and starts nothing (control: after it);
## - closed, the transport and the Director are this process's own again.
##
##   tests/run_boot_probe.sh tests/app/stage_front_check.gd 60

const NOTE := "user://stage_front_check/a.md"


func _ready() -> void:
	var front := StageFront.new()
	add_child(front)
	front.note = NOTE
	var sent: Array = []
	# (its words go nowhere: no process was started)
	front._away.send = func(word: StringName, what: Dictionary) -> int:
		sent.append(word)
		return front.send(word, what)
	front.conduct()
	_ok(Spectrum.timed() and Director.away != null, "it conducts, and the Director asks it")
	_ok(not Spectrum.transport_playing() and Spectrum.scrub_length() == 0.0, "nothing heard, nothing is said")

	front._heard(&"state", _state({"note": "/elsewhere/b.md", "length": 9.0}))
	_ok(Spectrum.scrub_length() == 0.0, "another note's show is not this one's")
	front._heard(&"state", _state({"length": 50.0, "position": 3.0}))
	_ok(Spectrum.scrub_length() == 50.0 and Spectrum.scrub_position() == 3.0, "CONTROL: its own is")
	_ok(not Spectrum.being_built(), "...and nobody holds it")
	front._heard(&"state", _state({"length": 50.0, "held": PackedStringArray(["a", "b"])}))
	_ok(Spectrum.being_built(), "what is being built there is being built")

	var before := front._n
	Spectrum.transport_play()
	_ok(Spectrum.transport_playing(), "Play is shown as done at once")
	front._heard(&"state", _state({"n": before, "playing": false}))
	_ok(Spectrum.transport_playing(), "...and still is as the stage tells of before it")
	front._heard(&"state", _state({"n": front._n, "playing": false}))
	_ok(not Spectrum.transport_playing(), "...until the stage has done it, and says otherwise")
	Spectrum.seek(12.0)
	_ok(Spectrum.scrub_position() == 12.0, "a seek is shown where it goes")
	front._heard(&"state", _state({"n": front._n, "position": 11.9}))
	_ok(Spectrum.scrub_position() == 11.9, "...then where the show is")
	front._heard(&"state", _state({"n": front._n, "position": 14.0, "playing": true}))
	_ok(Spectrum.scrub_position() == 14.0 and Spectrum.transport_playing(), "CONTROL: nothing pressed, what is heard is shown")

	front._heard(&"state", _state({"attached": true, "entry": 4, "elapsed": 1.5, "seed": 77, "look": true}))
	_ok(Director.is_attached() and Director.cursor_entry() == 4 and Director.session_seed() == 77 and Director.can_look(),
		"the Director answers of the show there")
	Director.next()
	_ok(sent.has(&"next"), "...and is done there")
	var got := [{}, {}]
	Director.frame_rect = Rect2(0, 0, 100, 100)
	Director.pick_then(Vector2.ONE, func(a: Dictionary) -> void: got[0] = a)
	var one := front._n
	Director.pick_then(Vector2.ONE, func(a: Dictionary) -> void: got[1] = a)
	front._heard(&"answer", {"n": one, "answer": {"thing": "cup"}})
	_ok(got[0] == {"thing": "cup"} and got[1] == {}, "a question is answered by its own answer alone")

	var asked: Array = []
	var ask := func(dir: String) -> void: asked.append(await ShowAsked.ask(ShowAsked.PLAN, {"dir": dir}))
	ask.call("a")
	_ok(asked.is_empty() and sent.back() == &"ask", "what only the show knows is asked there, and awaited")
	front._heard(&"answer", {"n": front._n, "answer": {"plan": {"laid": 3}}})
	_ok(asked == [{"plan": {"laid": 3}}], "...and is what it answers")
	ask.call("b")
	front._away.lost()
	_ok(asked.size() == 2 and asked[1] == {}, "...or nothing, where the show is gone before it answers")
	var shot := Image.create(4, 3, false, Image.FORMAT_RGB8)
	shot.fill(Color.RED)
	var pictured: Array = []
	var picture := func() -> void: pictured.append(await PropPictures.new()._taker().call({"name": "cup"}, {}, "stage_front_check_none", false))
	picture.call()
	front._heard(&"answer", {"n": front._n, "answer": {"png": shot.save_png_to_buffer(), "size": "8 cm"}})
	_ok(pictured.size() == 1 and (pictured[0]["image"] as Image).get_pixel(1, 1).is_equal_approx(Color.RED)
		and pictured[0]["size"] == "8 cm", "a thing is photographed there")
	front._heard(&"state", _state({"level": Vector2(-6.0, -9.0)}))
	_ok(Mixer.peak(Mixer.MASTER) == Vector2(-6.0, -9.0), "the meter shows what is heard there")

	_ok(StageFront.tight(6.0, 7.0) and StageFront.tight(0.5, 0.0) and not StageFront.tight(13.0, 0.5),
		"a card with 6 GB left cannot hold a render of a show of 7 beside it (CONTROL: 13 left, a show of half a GB)")
	front._heard(&"state", _state({"length": 50.0, "position": 14.0, "playing": true, "can_play": true}))
	front.rest(true)
	Spectrum.transport_play()
	_ok(front.resting and not Spectrum.transport_playing() and Spectrum.being_built() and Spectrum.scrub_position() == 14.0
		and front.warm().is_empty() and front.pid() == 0,
		"put away for an export it plays nothing, starts nothing and keeps its moment")
	front.resting = false
	front._heard(&"state", _state({"length": 50.0, "position": 14.0}))
	Spectrum.transport_play()
	_ok(Spectrum.transport_playing(), "CONTROL: put up again, a press is a press")

	front.close()
	_ok(Director.away == null and not Spectrum.timed() and not Director.is_attached(),
		"closed, both are this process's own again")
	_ok(await ShowAsked.ask(ShowAsked.PLAN, {"dir": "a"}) == {} and Mixer.peak(Mixer.MASTER).x < -70.0,
		"CONTROL: ...with no show up to ask, and nothing heard")
	print("stage_front_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _state(has: Dictionary) -> Dictionary:
	var s := {"n": 0, "note": ProjectSettings.globalize_path(NOTE), "timed": true, "playing": false, "can_play": true,
		"can_stop": true, "position": 0.0, "length": 0.0, "ahead": -1.0, "stepping": false, "stale": false,
		"held": PackedStringArray(), "shown": true, "attached": false, "entry": -1, "elapsed": 0.0, "look": false, "audio": "",
		"song": 0.0, "seed": 0, "scene": {}}
	s.merge(has, true)
	return s
