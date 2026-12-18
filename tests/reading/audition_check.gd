extends Node

## audition_check - Test: one voice on its own, the passage streamed in it ([ReadingAudition]):
##
##   tests/run_boot_probe.sh tests/reading/audition_check.gd 120
##
## Holds, with a stand-in voice host that answers with takes made here:
##
## - Test asks the host for the passage's first [constant ReadingAudition.AHEAD] sentences, not all of it, in the
##   selected voice, and says so on its button; the rest are asked as replies arrive, each with the voice's
##   settings as they are then (a pace changed mid-test reaches the sentences asked after it, and not those before);
## - a sentence that arrives before the one ahead of it waits: nothing is joined out of order;
## - the passage is joined as a reading joins it ([ReadingJoin]): every sentence, a seam of the voice's
##   between each two, a second of silence after the last, every joined frame through the room once;
## - a take is taken off the disk once it is joined;
## - Stop drops the replies still in flight and cancels them on the host (every sentence still asked, and no other).
## - Test pauses a show playing where it is (the transport's pause), never stops it or the reading on the stream.
## - Test has the host: the reading's sentences in its line are let go and asked again from the first once Test is
##   done, and the reading asks nothing while Test plays ([method ReadingStream.yield_host]).
##
## - What a reading says ahead of Play is seen ([method ReadingStream.warming]; control: asking nothing, it says nothing), and
##   Stop holds it until Play.
## - A sentence already said in the voice as it is now ([TakeCache]) lands at once and is never asked of the host (control: one
##   not kept is asked); a dial of the room moved mid-test asks nothing again (control: a pace changed does, above).
## - Test is heard at the Voice card's Level, followed as it moves.
## - A test is one from its press until it is stopped or has played out: of kept sentences alone, nothing asked and nothing yet
##   heard, Test pressed stops it (as a delivery's Lab reads it, [method ReadingPanel.testing]).
##
## Controls: a reply held back leaves nothing joined until the one ahead arrives; a Stop after every
## sentence has arrived cancels nothing; a Test with the show paused pauses nothing; a take before the first let go
## stays; with nothing of the reading's in line, nothing is cancelled.
##
## The panel is built by hand and never added to the tree (its `_ready` starts the python voice host);
## the audition is handed a player that is in it, so the ring can be fed.

class Host extends VoiceHost:
	var asked: Array = []

	func request(text: String, voice: String, out_path: String,
			params: Dictionary = {}, phonemes: Variant = null) -> int:
		asked.append({"voice": voice, "out": out_path, "params": params})
		return 1000 + asked.size()

	var cancelled: Array = []

	func cancel(ids: Array) -> void:
		cancelled.append_array(ids)

	func is_up() -> bool:
		return true


const SR := 22050

var _fails: Array = []
var _ed: ReadingPanel
var _host: Host


func _ready() -> void:
	# the test's own takes, never the author's
	TakeCache.root = "user://audition_check_takes"
	Files.remove_tree(TakeCache.root)
	_ed = ReadingPanel.new()
	_ed._build_panel()
	# the words read are the plain reading's: a format's walk (a Letter's, a desk's) taken from the Director's last
	# format in the author's settings must not choose them
	_ed.walk = TextWalk.new()
	if _ed._doc != null:
		_ed._doc._sync = false
	_ed.remove_child(_ed._panel)
	add_child(_ed._panel)
	_host = Host.new()
	_ed._host = _host
	_ed.take_dir = TakeCache.root.path_join("heard")   # what it hears, in the test's own folder
	_ed._cast._names = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate()]
	_ed._cast._order = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast.slot = 0
	# the voices the host lists, as they arrive: the picker filled and the tab's voice selected
	_ed._cast.fill_voices([{"id": "en_US-lessac-medium", "name": "lessac medium", "speakers": 1, "installed": true},
		{"id": "en_US-libritts-high", "name": "libritts high", "speakers": 904, "installed": true}])
	_ed._sr = SR
	var player := AudioStreamPlayer.new()
	add_child(player)
	_ed._audition._player = player
	_run.call_deferred()


func _run() -> void:
	var a := _ed._audition
	_ed._on_test()
	var n := a.chunks.size()
	_ok(n >= 10 and _host.asked.size() == ReadingAudition.AHEAD,
		"Test asked for %d of the passage's %d sentences at once, not %d" % [_host.asked.size(), n, ReadingAudition.AHEAD])
	_ok(_ed._cast._test.text == "Test ■" and a.busy(), "Test does not say it is testing")
	# nobody listens here, so nothing is heard: the lead is widened, or the asking would stop LEAD seconds in
	a.lead = 1.0e9
	a.fx_ahead = 1.0e9
	var sizes: Array = []
	var files: Array = []
	for i in n:
		sizes.append(int(SR * (0.4 + 0.1 * (i % 3))))
		files.append(_wav(i, int(sizes[i])))
	# the second sentence first: it waits for the first
	a.take(1001 + 1, {"wav": files[1], "sample_rate": SR, "tokens": []})
	await _settle(a)
	_ok(a._next == 0 and a._join.frames == 0, "control: a sentence that came early was joined before the one ahead of it")
	a.take(1001, {"wav": files[0], "sample_rate": SR, "tokens": []})
	await _settle(a)
	# the pace changed mid-test: what is asked and not yet joined is asked again at it, and so is all that follows
	var pending: Array = a._req.keys()
	pending.sort()
	var changed_at := _host.asked.size()
	_ed._cast._slots[0]["pace"] = 1.5
	await _settle(a)
	var dropped := _host.cancelled.duplicate()
	dropped.sort()
	_ok(not pending.is_empty() and dropped == pending,
		"the pace changed: %d of the %d sentences still asked were asked again" % [dropped.size(), pending.size()])
	_host.cancelled = []
	for _r in 400:
		if a._next >= n:
			break
		for id: Variant in a._req.keys():
			a.take(int(id), {"wav": files[int(a._req[id])], "sample_rate": SR, "tokens": []})
		await _settle(a)
	_ok(a._next == n, "%d of %d sentences joined" % [a._next, n])
	# heard at the Voice card's Level, the moment it moves
	_ed._cast._cast["level"] = -12.0
	a.tick()
	_ok(a._player.playing and is_equal_approx(a._player.volume_db, -12.0),
		"Test is not heard at the Voice card's Level of -12 dB (%.1f dB)" % a._player.volume_db)
	_ed._cast._cast["level"] = 0.0
	a.tick()
	_ok(is_equal_approx(a._player.volume_db, 0.0), "at Level 0 Test is not heard as made (%.1f dB)" % a._player.volume_db)
	_ok(_host.asked.all(func(q: Dictionary) -> bool: return String(q["voice"]) == "en_US-libritts-high"),
		"Test asked in another voice than the tab's")
	var scale := func(i: int) -> float: return float((_host.asked[i]["params"] as Dictionary).get("length_scale", 0.0))
	var after_ok := true
	for i in range(changed_at, _host.asked.size()):
		after_ok = after_ok and scale.call(i) < scale.call(0) * 0.8
	_ok(after_ok and _host.asked.size() > changed_at, "a sentence asked after the pace changed did not read at it")
	_ok(is_equal_approx(scale.call(changed_at - 1), scale.call(0)),
		"control: a sentence asked before the pace changed read at the new pace")
	_ed._cast._slots[0]["pace"] = 1.0
	var s: Dictionary = _ed._cast.cfg_of(Manuscript.NARRATOR)
	var seam := int(Delivery.seam_gap_of(s) * SR)
	var spoken := 0
	for v: Variant in sizes:
		spoken += int(v)
	var whole := spoken + (n - 1) * seam + SR
	_ok(a._join.frames == whole, "the audition joined %d frames, not %d of sentences, %d seams of %d and a second of tail"
		% [a._join.frames, spoken, n - 1, seam])
	var seams_ok := true
	for i in range(1, n):
		seams_ok = seams_ok and int(a._join.chunk_at[i]) == int(a._join.chunk_at[i - 1]) + int(sizes[i - 1]) + seam
	_ok(seams_ok, "a sentence does not start a seam after the one before it")
	var wet: int = a._pushed + (a._hold.size() - a._read)
	_ok(wet == whole and a._dry.is_empty(), "%d frames came out of the room for %d joined" % [wet, whole])
	_ok(files.all(func(f: String) -> bool: return not FileAccess.file_exists(f)), "a joined take was left on the disk")
	# Stop drops what is in flight, and cancels it on the host
	_ed._stop_test()
	_ok(_host.cancelled.is_empty(), "control: a Stop with every sentence arrived cancelled %d requests" % _host.cancelled.size())
	var before := _host.asked.size()
	_ed._on_test()
	var late := 1000 + _host.asked.size()
	_ed._stop_test()
	_ok(not a.busy() and not a.owns(late) and _ed._cast._test.text == "Test", "Stop kept a reply in flight as the audition's")
	var asked_now: Array = range(1001 + before, 1001 + _host.asked.size())
	var gone := _host.cancelled.duplicate()
	gone.sort()
	_ok(gone == asked_now, "Stop cancelled %d of the %d sentences still asked on the host" % [gone.size(), asked_now.size()])
	# A sentence said before in the voice as it is now lands at once, never asked; and a dial of the room asks nothing again
	_ed._on_test()
	_ed._stop_test()
	var cfg: Dictionary = _ed._cast.cfg_of(Manuscript.NARRATOR)
	for i in 2:
		TakeCache.put(_ed.take_key(cfg, _ed._request_args(cfg, a.chunks[i])), _wav(100 + i, int(SR * 0.4)),
			{"sample_rate": SR, "tokens": []})
	_host.cancelled = []
	var from := _host.asked.size()
	_ed._on_test()
	for _r in 6:
		await _settle(a)
	var idx_of := func(q: Dictionary) -> int: return int(String(q["out"]).get_file().get_basename().get_slice("_", 2))
	var asked_idx: Array = _host.asked.slice(from).map(idx_of)
	_ok(not asked_idx.has(0) and not asked_idx.has(1) and a._next >= 2, "a sentence kept was asked of the host again: %s"
		% [asked_idx])
	_ok(asked_idx.has(2), "control: a sentence not kept was not asked (%s)" % [asked_idx])
	_ok(not a._req.is_empty(), "the test's ground: a sentence is still asked of the host")
	_ed._cast._slots[0]["echo"] = 0.7
	_ed._cast._slots[0]["room"] = 0.5
	await _settle(a)
	_ok(_host.cancelled.is_empty(), "a dial of the room asked %d sentences again" % _host.cancelled.size())
	_ed._cast._slots[0]["echo"] = 0.0
	_ed._cast._slots[0]["room"] = 0.0
	_ed._stop_test()
	_host.cancelled = []
	# A test of kept sentences alone asks the host nothing and is a test from its press, its takes still decoding and
	# nothing yet heard: Test pressed then stops it, never starts it again
	var line := "The lamps were lit by four."
	var kept_plan: Array = ReadingPlan.make(line, "", _ed._plan_ask(line))["chunks"]
	_ed.audition_chunks(kept_plan, Manuscript.NARRATOR)
	_ed._stop_test()
	for c: Variant in kept_plan:
		TakeCache.put(_ed.take_key(cfg, _ed._request_args(cfg, c)), _wav(200, int(SR * 0.4)), {"sample_rate": SR, "tokens": []})
	var kept_from := _host.asked.size()
	_ed.audition_chunks(kept_plan, Manuscript.NARRATOR)
	_ok(_host.asked.size() == kept_from and a._req.is_empty() and not a._player.playing,
		"the test's ground: a test of kept sentences asked the host, or was heard at once")
	_ok(a.busy() and _ed._cast._test.text == "Test ■", "a test of kept sentences is no test until it is heard")
	_ed._on_test()
	_ok(not a.busy() and _ed._cast._test.text == "Test" and _host.asked.size() == kept_from,
		"Test pressed while kept sentences decoded did not stop the test")
	# Test has the host: what the reading on the stream has in line is let go and asked again from its first once Test
	# is done, a later take already in goes, and the stream asks nothing while Test plays
	var st := _ed._stream
	st.chunks = [{}, {}, {}, {}, {}, {}]
	st._req_chunk = {700: _asked(3, st._epoch), 701: _asked(4, st._epoch)}
	st._in_flight = 2
	st._next_to_request = 5
	st._ready_takes.assign([_take(2), _take(4)])
	_host.cancelled = []
	_ed._on_test()
	var held := _host.asked.size()
	st._pump()
	var let := _host.cancelled.filter(func(id: int) -> bool: return id >= 700)
	let.sort()
	_ok(let == [700, 701] and st._req_chunk.is_empty() and st._in_flight == 0,
		"Test left the reading's sentences in the host's line (%s let go)" % [let])
	_ok(st._next_to_request == 3, "the reading would ask again from sentence %d, not its first let go (3)" % st._next_to_request)
	var kept: Array = st._ready_takes.map(func(t: ReadingStream.Take) -> int: return t.index)
	_ok(kept == [2], "control: the takes kept were %s, not the one before the first let go" % [kept])
	_ok(_host.asked.size() == held, "the reading asked the host %d times while Test played" % (_host.asked.size() - held))
	_ed._stop_test()
	_host.cancelled = []
	st._next_to_request = 5
	st.yield_host()
	_ok(_host.cancelled.is_empty() and st._next_to_request == 5,
		"control: with nothing of the reading's in line, Test cancelled %s" % [_host.cancelled])
	st._ready_takes.clear()
	# what a waiting reading says ahead of Play is seen, and Stop holds it until Play ([method ReadingStream.hold_ahead])
	var ahead := "The kettle had gone quiet. Nobody came down the stairs. The lamp was still lit."
	st.chunks = ReadingPlan.make(ahead, "", _ed._plan_ask(ahead))["chunks"]
	st._chunk_t = ReadingPlan.timeline(st.chunks)
	st._next_to_request = 0
	_ok(st.warming().is_empty(), "control: asking nothing, the reading says it is at work (%s)" % st.warming())
	var was_paused := Spectrum.paused
	Spectrum.paused = true
	st._pump()
	var said := st.warming()
	var asked_n := _host.asked.size()
	_ok(said.contains("of %d sentences" % st.chunks.size()) and not st._req_chunk.is_empty(),
		"saying ahead, the reading does not say so (%s)" % said)
	st.hold_ahead()
	st._pump()
	_ok(st.warming().is_empty() and _host.asked.size() == asked_n and st._next_to_request == 0,
		"stopped, it went on saying ahead while it waits (%s)" % st.warming())
	Spectrum.paused = false
	st._pump()
	_ok(_host.asked.size() > asked_n, "played, it did not carry on from where it was held")
	Spectrum.paused = was_paused
	st._let_go()
	st.chunks = []
	st._next_to_request = 0
	# Test pauses a show playing where it is, and never ends it: a reading on the stream stays there
	var calls: Array = []
	var playing := [true]
	Spectrum.conduct(self, {
		"playing": func() -> bool: return playing[0],
		"pause": func() -> void:
			calls.append("pause")
			playing[0] = false,
		"stop": func() -> void: calls.append("stop")})
	_ed._stream.chunks = [{"text": "A reading part way."}]
	_ed._on_test()
	_ok(calls == ["pause"] and _ed._stream.has_reading(), "Test with a show playing did %s, not a pause alone" % [calls])
	_ed._stop_test()
	calls.clear()
	_ed._on_test()
	_ok(calls.is_empty(), "control: Test with the show paused did %s" % [calls])
	_ed._stop_test()
	Spectrum.release_conductor(self)
	_ed._stream.chunks = []
	print("")
	if _fails.is_empty():
		print("audition_check: ALL OK")
	else:
		for f: Variant in _fails:
			print("audition_check: FAIL - ", f)
		print("audition_check: %d FAILED" % _fails.size())
	# what a failing audition left behind goes too: the takes stand in for the host's
	for f: Variant in files:
		if FileAccess.file_exists(f):
			Files.remove(f)
	_ed._panel.queue_free()
	for _i in 4:
		await get_tree().process_frame
	_ed.free()
	Files.remove_tree(TakeCache.root)
	get_tree().quit(0 if _fails.is_empty() else 1)


## A take of [param frames] frames of a tone, written where the host would write sentence [param i].
func _wav(i: int, frames: int) -> String:
	var pcm := PackedVector2Array()
	pcm.resize(frames)
	for k in frames:
		var v := 0.2 * sin(TAU * 180.0 * float(k) / SR)
		pcm[k] = Vector2(v, v)
	return Splice.write_wav(TakeCache.root.path_join("made/_audition_probe_%d.wav" % i), pcm, 1, SR)


## Frames until the audition's workers are done with everything it has been handed.
func _settle(a: ReadingAudition) -> void:
	for _i in 600:
		a.tick()
		await get_tree().process_frame
		if a._tasks.is_empty() and a._fx_task.is_empty() and a._dry.is_empty():
			a.tick()
			return


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


## A sentence the stream asked the host for: chunk [param idx], in [param epoch].
func _asked(idx: int, epoch: int) -> ReadingStream.Asked:
	var a := ReadingStream.Asked.new()
	a.idx = idx
	a.epoch = epoch
	return a


## A take read and waiting: chunk [param idx]'s.
func _take(idx: int) -> ReadingStream.Take:
	var t := ReadingStream.Take.new()
	t.index = idx
	return t
