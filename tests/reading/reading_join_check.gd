extends SceneTree

## reading_join_check - a reading's take joined a chunk at a time, the live window's and the export's
## alike ([ReadingJoin]):
##
##   godot --headless --path . --script tests/reading/reading_join_check.gd
##
## Holds, on takes made here (a tone per chunk, the host's spans written by hand), with no voice and no panel:
##
## - the seams: nothing rests before the first chunk joined, whichever it is; each later one rests the seam
##   [method Delivery.gap_before] gives it, a handover the Turn rest on top;
## - the room's marks: the opening voice at frame 0 (a lead is heard in its room), a later voice at its own first
##   frame after its seam, a move nearer before the seam; a handover written after the player consumed every mark
##   so far still lands on its own frame, never at 0;
## - the words, in the take's seconds: a chunk's word at its chunk's frame plus its span, a lead included; a word
##   after a hesitation moves by exactly the rest spliced in before it, less what the voice already rested there
##   (the host's `rested`), so a hesitation is its own length;
## - the fade starts at the first fading chunk; ending the take where it runs out drops what was joined past it and
##   every word that starts there, or, when the text ran out first, says how much silence fills it out.
## - a take read for both ears: its spread is joined beside the line, at the frames its take lands on, cut where the
##   take is cut and silent through the hesitation spliced in; a take in one ear has none (the control).
##
## - the export's take ([method ReadingPanel._join_take], on takes written here): each voice's room dialed at its mark, so a
##   second voice that leans makes the take stereo (control: the same voice twice is mono).
##
## - a take held to a Length says how many of its words its end cut off (control: a Length it fits in cuts none).
##
## - a take placed again after its last sentence changed keeps what was placed before the change and resumes the room there, and
##   is the same take, byte for byte, as one placed from nothing (control: resumed from the chain as it was at the start, it is
##   another).
##
## Controls: a chunk read with a different Turn rests differently, a word before the hesitation does not move, a
## voice that rested the whole hesitation is cut nowhere, and a word inside the take survives its end.
##
## Loaded by path after the tree is up: named here, the join would compile with this test before the autoloads
## its libraries read exist.

const SR := 1000

var _fails: Array = []
var _slot: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_slot = ((load("res://src/reading/reading_panel.gd") as GDScript).get("SLOT_DEFAULTS") as Dictionary).duplicate()
	_check_seams_and_marks()
	_check_started_part_way()
	_check_words()
	_check_rested()
	_check_fade()
	_check_spread()
	_check_export()
	for f: Variant in _fails:
		printerr("FAIL: ", f)
	print("reading_join_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	quit(0 if _fails.is_empty() else 1)


## Chunk [param i] of a script: one word, said by [param who], rested [param rest] seconds after it.
func _chunk(i: int, who: String, rest := 0.0, near := {}, fade := false) -> Dictionary:
	var c := {"speaker": who, "near": near, "fade": fade,
		"words": [{"text": "w%d" % i, "index": 0, "end": 0, "sentence": i},
			{"text": "x%d" % i, "index": 1, "end": 1, "sentence": i}], "holds": []}
	if rest > 0.0:
		(c["holds"] as Array).append({"tok": 0, "sec": rest, "before": false})
	return c


## A take of [param n] frames, and the spans that time its two words.
func _take(n := 400) -> PackedFloat32Array:
	var pcm := PackedFloat32Array()
	pcm.resize(n)
	pcm.fill(0.2)
	return pcm


func _spans() -> Array:
	return [{"index": 0, "t0": 0.05, "t1": 0.15}, {"index": 1, "t0": 0.25, "t1": 0.35}]


func _check_seams_and_marks() -> void:
	var near := {"c": 0.6, "hush": 0.2}
	var chunks := [_chunk(0, "A"), _chunk(1, "A", 0.0, near), _chunk(2, "B")]
	var j := ReadingJoin.new(SR, [], 100)
	var first: PackedFloat32Array = j.add(chunks, 0, _take(), _spans(), _slot, 1.0)
	_ok(first.size() == 400, "the first chunk joined rested a seam before it (%d frames for a 400-frame take)" % first.size())
	_ok(j.marks.size() >= 1 and j.marks[0].at == 0 and j.marks[0].dials and j.marks[0].speaker == "A",
		"the opening voice's room is dialed at frame 0 (%d marks)" % j.marks.size())
	var seam := int(Delivery.gap_before(chunks, 1, _slot, 1.0) * SR)
	var at1: int = j.frames
	var second: PackedFloat32Array = j.add(chunks, 1, _take(), _spans(), _slot, 1.0)
	_ok(second.size() == seam + 400 and int(j.chunk_at[1]) == at1 + seam,
		"the second chunk rests %d frames, not the seam's %d" % [second.size() - 400, seam])
	var moved: Array = j.marks.filter(func(m: RoomMark) -> bool: return m.moves).map(func(m: RoomMark) -> int: return m.at)
	_ok(moved == [at1], "the reader moves at %s, not before the seam at %d" % [str(moved), at1])
	# the player consumes the marks as the push reaches them (ReadingStream._fx_admit)...
	j.marks.clear()
	var at2: int = j.frames
	j.add(chunks, 2, _take(), _spans(), _slot, 1.0)
	var turn := int(Delivery.gap_before(chunks, 2, _slot, 1.0) * SR)
	var handover: Array = j.marks.filter(func(m: RoomMark) -> bool: return m.dials) \
		.map(func(m: RoomMark) -> String: return "%s@%d" % [m.speaker, m.at])
	# ...and the next voice's room still waits for the next voice's first frame
	_ok(handover == ["B@%d" % (at2 + turn)], "the handover to B is dialed at %s, not at its first frame %d"
		% [str(handover), at2 + turn])
	_ok(turn > seam, "a handover rests %d frames, no longer than a seam's %d" % [turn, seam])
	var calm := ReadingJoin.new(SR)
	for i in 3:
		calm.add(chunks, i, _take(), _spans(), _slot, 0.0)
	_ok(int(calm.chunk_at[2]) - int(calm.chunk_at[1]) != int(j.chunk_at[2]) - int(j.chunk_at[1]),
		"control: Turn 0 rested a handover as long as Turn 1")


func _check_started_part_way() -> void:
	var chunks := [_chunk(0, "A"), _chunk(1, "A"), _chunk(2, "A")]
	var j := ReadingJoin.new(SR)
	var out: PackedFloat32Array = j.add(chunks, 2, _take(), _spans(), _slot, 1.0)
	_ok(out.size() == 400 and int(j.chunk_at[2]) == 0, "a reading started at chunk 2 rested a seam before its first sentence")


func _check_words() -> void:
	var chunks := [_chunk(0, "A"), _chunk(1, "A", 0.5)]
	var words: Array = []
	var j := ReadingJoin.new(SR, words, 100)
	j.add(chunks, 0, _take(), _spans(), _slot, 1.0)
	j.add(chunks, 1, _take(), _spans(), _slot, 1.0)
	_ok(words.size() == 4, "%d words joined, not 4" % words.size())
	if words.size() != 4:
		return
	_ok(is_equal_approx(float(words[0]["t0"]), 0.1 + 0.05), "the first word is at %s s, not after the lead" % words[0]["t0"])
	var c1 := float(j.chunk_at[1]) / SR
	_ok(is_equal_approx(float(words[2]["t0"]), c1 + 0.05), "control: the word before the rest moved to %s s" % words[2]["t0"])
	_ok(absf(float(words[3]["t0"]) - (c1 + 0.25 + 0.5)) < 0.002,
		"the word after the rest is at %s s, not moved by the 0.5 s spliced in" % words[3]["t0"])
	_ok(String((words[3] as Dictionary).get("speaker", "")) == "A", "a joined word lost who says it")


func _check_rested() -> void:
	var chunks := [_chunk(0, "A", 0.5)]
	var spans := _spans()
	(spans[0] as Dictionary)["rested"] = 0.2
	var words: Array = []
	var j := ReadingJoin.new(SR, words)
	var out: PackedFloat32Array = j.add(chunks, 0, _take(), spans, _slot, 1.0)
	_ok(out.size() == 400 + 300, "a 0.5 s rest the voice began 0.2 s of spliced %d frames, not 300" % (out.size() - 400))
	_ok(words.size() == 2 and absf(float(words[1]["t0"]) - (0.25 + 0.3)) < 0.002,
		"the word after it is at %s s, not moved by what is left of the rest" % (words[1]["t0"] if words.size() == 2 else "-"))
	var all := _spans()
	(all[0] as Dictionary)["rested"] = 0.8
	var whole: PackedFloat32Array = ReadingJoin.new(SR).add(chunks, 0, _take(), all, _slot, 1.0)
	_ok(whole.size() == 400 and whole == _take(), "control: a rest the voice rested whole was cut %d frames into"
		% (whole.size() - 400))


func _check_fade() -> void:
	var chunks := [_chunk(0, "A"), _chunk(1, "A", 0.0, {}, true), _chunk(2, "A", 0.0, {}, true)]
	var words: Array = []
	var j := ReadingJoin.new(SR, words)
	j.add(chunks, 0, _take(), _spans(), _slot, 1.0)
	_ok(j.fade_end(0.3) == -1, "a fade ends before a fading chunk is in")
	j.add(chunks, 1, _take(), _spans(), _slot, 1.0)
	_ok(j.fade_at == int(j.chunk_at[1]), "the fade starts at %d, not at the first fading chunk %s" % [j.fade_at, j.chunk_at[1]])
	j.add(chunks, 2, _take(), _spans(), _slot, 1.0)
	var end: int = j.fade_end(0.3)
	var had: int = j.frames
	var dropped: int = j.end_at(end)
	_ok(dropped == had - end and j.frames == end, "ending the take at %d dropped %d of %d frames" % [end, dropped, had])
	var last := float(end) / SR
	var late: Array = words.filter(func(w: Dictionary) -> bool: return float(w["t0"]) >= last)
	_ok(late.is_empty(), "words past the fade's end are still on the subtitles: %s" % str(late))
	_ok(words.size() >= 3, "control: words inside the take went with the fade's end (%d left)" % words.size())
	var short := ReadingJoin.new(SR)
	short.add([_chunk(0, "A", 0.0, {}, true)], 0, _take(), _spans(), _slot, 1.0)
	_ok(short.end_at(short.fade_end(2.0)) == 400 - 2000, "a fade longer than the text says nothing of the silence it needs")


func _check_spread() -> void:
	var chunks := [_chunk(0, "A"), _chunk(1, "A", 0.08), _chunk(2, "A")]
	var j := ReadingJoin.new(SR, [], 0)
	var wide := PackedFloat32Array()
	wide.resize(400)
	wide.fill(0.05)
	var line := PackedFloat32Array()
	line.append_array(j.add(chunks, 0, _take(), _spans(), _slot, 1.0, [], wide))
	var second_at: int = j.frames
	var got: PackedFloat32Array = j.add(chunks, 1, _take(), _spans(), _slot, 1.0, [], wide)
	line.append_array(got)
	var at: int = int(j.chunk_at[1])
	var spread: PackedFloat32Array = j.spread_between(0, j.frames)
	_ok(spread.size() == j.frames, "the spread reaches over the whole take (%d of %d)" % [spread.size(), j.frames])
	_ok(absf(spread[10] - 0.05) < 1e-6 and absf(spread[at + 10] - 0.05) < 1e-6,
		"each take's spread is on the frames its take lands on")
	_ok(absf(spread[at - 1]) < 1e-9 and at > second_at, "the seam before the second take has no spread")
	var quiet := 0
	for f in range(at, j.frames):
		if absf(spread[f]) < 1e-9:
			quiet += 1
	_ok(quiet >= int(0.07 * SR), "the hesitation spliced into the take is silent in the spread too (%d frames)" % quiet)
	_ok(j.frames - at == got.size() - (at - second_at), "the spread is as long as its spliced take")
	# control: a take in one ear joins no spread
	var k := ReadingJoin.new(SR, [], 0)
	k.add(chunks, 0, _take(), _spans(), _slot, 1.0)
	_ok((k.spread_between(0, k.frames) as PackedFloat32Array).is_empty(), "control: a take in one ear has a spread")


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


## The export joins its takes on its marks ([method ReadingPanel._join_take]): each voice's room is dialed where its mark says,
## so a second voice that leans makes the take stereo. Control: the same voice twice, mono.
func _check_export() -> void:
	var rate := 16000
	var dir := "user://reading_join_check"
	var panel := load("res://src/reading/reading_panel.gd") as GDScript
	var parts: Array = []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for i in 2:
		var pcm := PackedVector2Array()
		pcm.resize(rate / 2)
		for k in pcm.size():
			var v := 0.3 * sin(TAU * 220.0 * float(k) / float(rate))
			pcm[k] = Vector2(v, v)
		parts.append({"wav": Splice.write_wav(dir + "/take_%d.wav" % i, pcm, 1, rate), "out": {}, "s": _slot})
	var leaning := _slot.duplicate()
	leaning["lean"] = 1.0
	var channels := {}
	for second: String in ["A", "B"]:
		var chunks := [_chunk(0, "A"), _chunk(1, second)]
		var box := {}
		panel.call("_join_take", {"chunks": chunks, "parts": parts, "cfgs": {"A": _slot, "B": leaning}, "turn": 1.0,
			"head": 0, "intro": 0.0, "outro": 0.0, "fade": 0.0, "seed": 1, "env": null, "sr": rate, "body": "", "bank": [],
			"feel": {}, "path": dir + "/joined_%s.wav" % second}, box)
		var f := FileAccess.open(String(box.get("abs_path", "")), FileAccess.READ)
		if f != null:
			f.seek(22)
			channels[second] = f.get_16()
			f.close()
	for length: float in [0.8, 60.0]:
		var spoken := parts.map(func(p: Dictionary) -> Dictionary: return p.merged({"out": {"tokens": _spans()}}, true))
		var held := {}
		panel.call("_join_take", {"chunks": [_chunk(0, "A"), _chunk(1, "A")], "parts": spoken, "cfgs": {"A": _slot}, "turn": 0.0,
			"head": 0, "intro": 0.0, "outro": 0.0, "fade": 0.0, "length": length, "seed": 1, "env": null, "sr": rate, "body": "",
			"bank": [], "feel": {}, "path": dir + "/held.wav"}, held)
		_ok((int(held.get("cut", 0)) > 0) == (length < 1.0),
			"a take held to %.1f s says how many words its end cut off (%s of %s)" % [length, held.get("cut"), held.get("words")])
	_ok(channels.get("B", 0) == 2, "the export dials the leaning second voice at its mark: a stereo take (%s)" % str(channels))
	_ok(channels.get("A", 0) == 1, "THE CONTROL: the same voice twice is a mono take (%s)" % str(channels))
	_check_placed_again(panel, dir, rate)
	Files.remove_tree(dir)


## A take placed again from the first sentence that changed ([method ReadingPanel._join_take]'s `placed_before`) is the take
## placed from nothing.
func _check_placed_again(panel: GDScript, dir: String, rate: int) -> void:
	var tone := func(hz: float, i: int) -> Dictionary:
		var pcm := PackedVector2Array()
		pcm.resize(rate * 5 / 2)
		for k in pcm.size():
			var v := 0.3 * sin(TAU * hz * float(k) / float(rate)) * (1.0 if k < rate * 2 else 0.0)
			pcm[k] = Vector2(v, v)
		return {"wav": Splice.write_wav(dir + "/again_%d_%d.wav" % [i, int(hz)], pcm, 1, rate), "out": {}, "s": _slot}
	var room := _slot.duplicate()
	room["echo"] = 0.6
	var chunks := [_chunk(0, "A"), _chunk(1, "A"), _chunk(2, "A")]
	var before := [tone.call(220.0, 0), tone.call(247.0, 1), tone.call(262.0, 2)]
	var after := [before[0], before[1], tone.call(330.0, 2)]
	var job := func(parts: Array, was: Dictionary, name: String) -> Dictionary:
		var box := {}
		panel.call("_join_take", {"chunks": chunks, "parts": parts, "cfgs": {"A": room}, "turn": 1.0, "head": 0, "intro": 0.0,
			"outro": 0.0, "fade": 0.0, "seed": 3, "sr": rate, "body": "", "bank": [], "feel": {}, "placed_before": was,
			"path": dir + "/%s.wav" % name}, box)
		return box
	var first: Dictionary = job.call(before, {}, "first")
	var again: Dictionary = job.call(after, first.get("placing", {}), "again")
	var fresh: Dictionary = job.call(after, {}, "fresh")
	var bytes := func(box: Dictionary) -> PackedByteArray: return FileAccess.get_file_as_bytes(String(box.get("abs_path", "")))
	_ok(float(again.get("kept_from", 0.0)) > 0.5, "the take placed again kept what came before its change (from %s s)"
		% again.get("kept_from"))
	_ok(not (bytes.call(fresh) as PackedByteArray).is_empty() and bytes.call(again) == bytes.call(fresh),
		"a take placed again from its change is the take placed from nothing")
	_ok(bytes.call(first) != bytes.call(fresh), "the changed sentence changed the take")
	# the control: resumed from the chain as it was at the start, never as it was at the change
	var wrong: Dictionary = (first["placing"] as Dictionary).duplicate()
	var helds: Array = (wrong["helds"] as Array).duplicate()
	for i in helds.size():
		helds[i] = helds[0]
	wrong["helds"] = helds
	var off: Dictionary = job.call(after, wrong, "off")
	_ok(float(off.get("kept_from", 0.0)) > 0.5 and bytes.call(off) != bytes.call(fresh),
		"THE CONTROL: resumed from the chain as it was at the start, the take is another")
