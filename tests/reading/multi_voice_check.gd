extends Node

## Test for speaking in more than one voice: the Generative panel's tabs and the speaker cues that
## hand a passage to one of them. Each claim fails silently if it breaks (an unrecognized cue reads
## on in the narrator's voice; a per-tab setting that never reaches the request changes nothing).
##
## A recording of the Sound card's that is a voice is listed on the Voice card, one song on two cards.
##
## A panel opened on a note starts its cast from one reader in the default voice, never from the cast the panel last
## held (the last note read); a panel opened on no note takes up what it held (control).
##
## Needs a real boot: [Phonemes] and the panel's Director-backed sliders are autoload-bound.
##   tests/run_boot_probe.sh tests/reading/multi_voice_check.gd 120

var _fails: Array = []
var _ed: ReadingPanel


## A walk whose words are not the note's (as an episode's are): its speakers are named where it reads them.
class Elsewhere extends TextWalk:
	func reads_source() -> bool:
		return false


## ...and one that renames where its speakers come from, as an episode's walk does.
class Renames extends Elsewhere:
	func rename_refused(_old: String, _new: String, _words: String) -> String:
		return ""


func _ready() -> void:
	# Built by hand rather than added to the tree: _ready would start the voice
	# host, and nothing here needs a python process.
	_ed = ReadingPanel.new()
	_ed._build_panel()
	# the words read are the plain reading's: a format's walk (a Letter's, a desk's) taken from the Director's last
	# format in the author's settings must not choose them
	_ed.walk = TextWalk.new()
	# Synced to nothing: the settings are the author's own.
	if _ed._doc != null:
		_ed._doc._sync = false
	# The panel conducts the clock from its _ready, which this test skips.
	Spectrum.conduct(_ed, _ed.transport_hooks())
	# The panel must be in the tree: Range emits value_changed only for an owner inside one, so outside it every slider callback
	# is dead.
	_ed.remove_child(_ed._panel)
	add_child(_ed._panel)
	_ed.remove_child(_ed._cast._repace_timer)
	add_child(_ed._cast._repace_timer)
	_ed.remove_child(_ed._cast._cast_timer)
	add_child(_ed._cast._cast_timer)
	_check_cues()
	_check_comments_never_spoken()
	_check_frontmatter()
	_check_macros()
	_check_subtitles_show_the_source()
	_check_chunks_carry_their_voice()
	_check_settings_reach_the_request()
	_check_room_is_per_voice()
	_check_take_channels()
	_check_near_reaches_the_request()
	_check_silent_tabs_stay_silent()
	_check_turn_rest()
	_check_handover_is_sample_accurate()
	_check_tabs()
	_check_recordings()
	_check_reader_is_first()
	_check_rename()
	_check_borrowed()
	_check_saved_shape()
	_check_hesitations()
	_check_hesitation_splice()
	_check_hum_is_held()
	_check_timestamp_pauses()
	_check_ink_travels()
	_check_outro_mark()
	_check_scrub()
	_check_delivery_marks()
	_check_stress_reaches_the_voice()
	_check_cards_familiar()
	_check_voice_colors()
	_check_note_starts_fresh()
	# Free the children moved into the tree while their callback owner is still alive, including deferred UI work.
	for child: Node in [_ed._panel, _ed._cast._repace_timer, _ed._cast._cast_timer]:
		child.queue_free()
	for _i in 4:
		await get_tree().process_frame
	Spectrum.release_conductor(_ed)
	_ed.free()
	if _fails.is_empty():
		print("multi_voice_check: ALL OK")
		get_tree().quit()
		return
	for f: Variant in _fails:
		print("multi_voice_check: FAIL - ", f)
	print("multi_voice_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


func _slots(n: int) -> void:
	var names: Array = [Manuscript.NARRATOR]
	for i in range(1, n):
		names.append("Voice %d" % (i + 1))
	_cast(names)


## Voice [param who]'s Hesitations set to [param secs], as its Lab's row sets it.
func _hesitate(who: String, secs: float) -> void:
	var i := _ed._cast._names.find(who)
	if i >= 0:
		(_ed._cast._slots[i] as Dictionary)["hesitate"] = secs


func _cast(names: Array) -> void:
	_ed._cast._names = PackedStringArray(names)
	_ed._cast._slots = []
	for i in names.size():
		_ed._cast._slots.append(ReadingPanel.SLOT_DEFAULTS.duplicate())
	_ed._cast._stash = {}
	_ed._cast._order = PackedStringArray(names)
	_ed._cast.slot = 0


func _who(segs: Array) -> Array:
	var out: Array = []
	for s: Variant in segs:
		out.append(String((s as Dictionary)["speaker"]))
	return out


## Every rest the passages carry, in text order (each passage keeps its own - see
## [method ReadingPlan.passages]).
func _rests(segs: Array) -> Array:
	var out: Array = []
	for s: Variant in segs:
		out.append_array((s as Dictionary).get("holds", []))
	return out


## The cues. Lines that look like a cue but are prose must not be swallowed and read in the wrong voice.
## The cast another note left in the panel's memory is not this note's: a note starts from one default reader (control: a
## panel on no note takes the stored cast up). In memory only - this process never saves settings.
func _check_note_starts_fresh() -> void:
	var was: Variant = Settings.read(_ed.section(), "cast", {})
	var was_path := _ed.note_path
	Settings.write(_ed.section(), "cast",
		{"Control": {"voice": "kokoro", "speaker": 2}, "Aisle": {"voice": "kokoro", "speaker": 13}})
	_ed.note_path = "/nowhere/a new note.md"
	_ed._cast.load_stored()
	var fresh := _ed._cast.cast_dict()
	_ok(fresh.size() == 1 and fresh.has(Manuscript.NARRATOR)
		and String((fresh[Manuscript.NARRATOR] as Dictionary).get("voice", "")) == ReadingPanel.DEFAULT_VOICE,
		"a note starts from one reader in the default voice, not the last note's cast (%s)" % str(fresh.keys()))
	_ed.note_path = ""
	_ed._cast.load_stored()
	_ok(_ed._cast.cast_dict().has("Control"), "CONTROL: a panel opened on no note takes up the cast it held")
	_ed.note_path = was_path
	Settings.write(_ed.section(), "cast", was)


func _check_cues() -> void:
	_slots(3)
	var segs: Array = _ed._split_speakers(
		"Narrator opens.\n\n<!-- speaker: Charlotte -->\n\nI am the spider.\n\n"
		+ "<!-- speaker: Narrator -->\n\nThe pen comes back.\n\n[speaker: Emily White]\n\nNo Diddy.")
	_ok(segs.size() == 4, "four passages, got %d" % segs.size())
	if segs.size() == 4:
		_ok(_who(segs) == ["Narrator", "Charlotte", "Narrator", "Emily White"],
			"passages went to voices %s" % [_who(segs)])
		_ok(String(segs[1]["text"]).begins_with("I am the spider"),
			"the second passage is %s" % JSON.stringify(segs[1]["text"]))

	# no cues at all is the case every script had before names
	var plain: Array = _ed._split_speakers("Just prose.\nMore of it.")
	_ok(plain.size() == 1 and String(plain[0]["speaker"]) == Manuscript.NARRATOR,
		"an uncued script is one passage, the narrator's")

	# a NUMBER is still a name - the scripts written for numbered tabs keep working
	var num: Array = _ed._split_speakers("One.\n<!-- speaker: 2 -->\nTwo.")
	_ok(_who(num) == ["Narrator", "2"], "a numbered cue is not read as a name: %s" % [_who(num)])

	# HOLDS: prose that mentions a speaker, and a cue that is not alone on its line
	for hold: Variant in ["speaker: Ryan is what he said.", "He said <!-- speaker: Ryan --> aloud.",
			"The speaker: Ryan of them, in fact."]:
		var h: Array = _ed._split_speakers("Before.\n%s\nAfter." % hold)
		_ok(h.size() == 1, "prose taken for a cue: %s" % hold)
	_ok(Manuscript.speakers("Before.\nHe said <!-- speaker: Ryan --> aloud.\n")
			== PackedStringArray(["Narrator"]),
		"a cue inside a line of prose became a tab")

	# a cue for the voice already reading is not a passage boundary
	var same: Array = _ed._split_speakers("<!-- speaker: Ryan -->\nOne.\n<!-- speaker: Ryan -->\nTwo.")
	_ok(same.size() == 1, "a redundant cue split the passage anyway")
	# ...and a chapter that OPENS on a cue has no narrator at all
	_ok(Manuscript.speakers("<!-- speaker: Ryan -->\n\nOne.\n\n<!-- speaker: Judge -->\n\nYou.")
			== PackedStringArray(["Ryan", "Judge"]),
		"a chapter opening on a cue grew an empty narrator tab")


## The outro mark: what follows it fades, only as much as the fade can carry is synthesized, the mark is never spoken, and a
## chapter without one is untouched.
func _check_outro_mark() -> void:
	_slots(1)
	var tail := ""
	for i in 40:
		tail += "Sentence number %d goes on a while. " % i
	var plan: Dictionary = _ed._plan_of("One. Two. <!-- outro --> Three four five. " + tail + "Zebedee.")
	var chunks: Array = plan["chunks"]
	var said := ""
	var before := 0
	var fading := 0
	for c: Variant in chunks:
		var f := bool((c as Dictionary).get("fade", false))
		for w: Variant in (c as Dictionary)["words"]:
			said += String((w as Dictionary)["text"]) + " "
			if not f:
				before += 1
		if f:
			fading += 1
	_ok(before == 2, "the words before the mark are read at full voice (got %d)" % before)
	_ok(fading > 0 and said.contains("Three"), "the words after the mark are read, fading")
	_ok(not said.to_lower().contains("outro"), "the outro mark was spoken: %s" % said)
	_ok(not said.contains("Zebedee"), "text past the fade was synthesized anyway")
	_ok(is_equal_approx(float(plan["fade"]), maxf(0.5, Director.outro_hold)), "the fade is the Outro's length")
	_ok(float(_ed._plan_of("One. Two. Three.")["fade"]) == 0.0, "a chapter with no mark has no fade")
	# the plan is its own: planning for an export leaves a live reading's fade alone
	_ed._stream._fade_len = 2.0
	_ed._build_chunks("One. Two. Three.")
	_ok(_ed._stream._fade_len == 2.0, "planning another reading changed the live reading's fade")
	# the fade itself: whole before, half way through at half, silent at the end
	_ed._stream._join.fade_at = 1000
	_ed._stream._fade_len = 2.0
	var sr := float(_ed._sr)
	_ok(is_equal_approx(_ed._stream._fade_gain(999), 1.0) and absf(_ed._stream._fade_gain(1000 + int(sr)) - 0.5) < 0.01
		and _ed._stream._fade_gain(1000 + int(2.0 * sr)) == 0.0, "the fade runs 1 -> 0 over its length")
	_ed._stream._join.fade_at = -1
	_ed._stream._fade_len = 0.0


## Live scrubbing by sentence: a planned reading lays the bar over its sentences, a seek settles on the
## sentence under it, and a reading started there plays from it with no intro and tells the media where
## it starts. Play from the top hands them nothing.
func _check_scrub() -> void:
	_slots(1)
	var text := ""
	for i in 12:
		text += "Sentence number %d goes here. " % i
	_ed._stream.plan(text)
	var n: int = _ed._stream.chunks.size()
	_ok(n >= 10 and Spectrum.seekable(), "a planned reading can be scrubbed (%d sentences)" % n)
	var bar: PackedFloat32Array = _ed._stream._bar_t
	var ordered := bar.size() == n + 1
	for i in n:
		ordered = ordered and bar[i + 1] > bar[i]
	_ok(ordered and is_equal_approx(_ed._stream.length(), bar[n] + _ed._stream._bar_outro),
		"the bar runs sentence by sentence, first to last")
	_ok(is_equal_approx(bar[0], maxf(0.0, Director.intro_hold))
		and is_equal_approx(_ed._stream._bar_outro, maxf(0.0, Director.outro_hold)),
		"...the intro hold before the first and the outro hold after the last")
	# a sentence joined spans what it was, and the voice's sentences not yet made are scaled by what it measured
	var est5: float = _ed._stream._est[5]
	var was_end: float = bar[n]
	var who := String((_ed._stream.chunks[1] as Dictionary).get("speaker", ""))
	_ed._stream._joined(1, (bar[2] - bar[1]) * 2.0)
	bar = _ed._stream._bar_t
	_ok(bar[n] > was_end + 0.5 * est5 * float(n - 2) and is_equal_approx(bar[6] - bar[5], est5 * _ed._stream._ratio(who)),
		"a sentence measured at twice its estimate stretches the ones still to come: %.1f s -> %.1f s" % [was_end, bar[n]])
	_ok(not is_equal_approx(_ed._stream._ratio(who), 1.0), "...its control: the ratio moved off 1")
	_ed._stream.seek(bar[5] + 0.05)
	_ok(_ed._stream._seek_k == 5 and is_equal_approx(_ed._stream.position(), bar[5]),
		"a seek waits on the sentence under it, and the bar shows it there")
	_ed._stream._seek_k = -1
	var k: int = _ed._stream._start_at(5)
	_ok(k == 5 and _ed._stream._next_to_request == 5 and _ed._stream._next_to_play == 5,
		"a reading started there requests and plays from it")
	_ok(_ed._stream._lead_in == 0.0 and _ed._stream._pending.is_empty(), "...with no intro")
	var sw: PackedStringArray = _ed._stream.start_words()
	_ok(sw.size() >= 4 and sw[0] == "sentence" and sw[2] == "5", "the media are told where it starts: %s" % str(sw))
	_ok(_ed.book_document(text)["start_words"] == sw, "...through the document they read")
	_ok(Director.part_way, "...and the show is said to begin part way: nothing of its opening is drawn over it")
	_ed._stream.plan(text)
	_ok(_ed._stream.start_words().is_empty(), "Play from the top hands them nothing")
	_ok(not Director.part_way, "...and the show begins at its top again")
	# The tablet must find every sentence a scrub can land on from the words the panel hands it, including
	# links followed by punctuation (set as letterless words); one miss restarts the screen from the top.
	var tab := "<!-- url: a.test -->\n\n# Site\n\nOur host is [Dionysus](a.test/d), the god of wine. " \
		+ "He asks one thing.\n\nFrom the [wiki](a.test/w). This is about a cat.\n\n" \
		+ "She's a [cat](a.test/c). Not every stack is a cat.\n\n| Plan | What |\n|---|---|\n" \
		+ "| Free | Dreams as usual. |\n| Premium | No [falling](a.test/f). |\n\nAfter the table, more words.\n"
	_ed._stream.plan(tab)
	var doc := WebScript.parse(tab)
	var norms := PackedStringArray()
	for wi in (doc["spoken"] as PackedInt32Array):
		norms.append(String((doc["words"][wi] as Dictionary)["norm"]))
	var lost := []
	for c in range(1, _ed._stream.chunks.size()):
		_ed._stream._start_at(c)
		if WordMatch.find_run(norms, _ed._stream.start_words()) < 0:
			lost.append(c)
	_ok(_ed._stream.chunks.size() >= 6 and lost.is_empty(),
		"every restart point of a tablet chapter is found by the tablet (lost: %s of %d)"
			% [str(lost), _ed._stream.chunks.size()])
	_ed._stream._reset_playback()
	_ok(not Spectrum.seekable(), "a stopped reading is no longer scrubbable")


## Nothing in <!-- --> is spoken: authoring notes beside the cues are not read.
func _check_comments_never_spoken() -> void:
	_slots(2)
	var chunks: Array = _ed._build_chunks(
		"The pen comes back. <!-- ask about the llama -->\n\n<!-- speaker: Voice 2 -->\n\nNo Diddy.")
	var said := ""
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			said += String((w as Dictionary)["text"]) + " "
	_ok(not said.to_lower().contains("llama") and not said.to_lower().contains("ask"),
		"an authoring note reached the voice: %s" % said)
	_ok(said.to_lower().contains("diddy"), "the text after a note went missing: %s" % said)


## Every chunk knows its voice, and sentence numbering does not restart at a speaker change ([Subtitles] windows the overlay by
## that index).
func _check_chunks_carry_their_voice() -> void:
	_slots(2)
	var chunks: Array = _ed._build_chunks(
		"One. Two.\n\n<!-- speaker: Voice 2 -->\n\nThree. Four.")
	_ok(chunks.size() == 4, "four sentences, got %d chunks" % chunks.size())
	if chunks.size() != 4:
		return
	var slots: Array = []
	var nums: Array = []
	for c: Variant in chunks:
		slots.append(String((c as Dictionary).get("speaker", "?")))
		nums.append(int(((c as Dictionary)["words"][0] as Dictionary)["sentence"]))
	_ok(slots == ["Narrator", "Narrator", "Voice 2", "Voice 2"], "chunk voices came out %s" % [slots])
	_ok(nums == [0, 1, 2, 3], "sentence numbering restarted at the change: %s" % [nums])


## The dials reach the host: a tab's settings show up in the request.
func _check_settings_reach_the_request() -> void:
	_slots(2)
	_ed._cast._slots[0]["pace"] = 1.0
	_ed._cast._slots[0]["tone"] = 0                      # Neutral
	_ed._cast._slots[0]["pause"] = 1.0
	_ed._cast._slots[0]["speaker"] = 0
	_ed._cast._slots[1]["pace"] = 0.5
	_ed._cast._slots[1]["tone"] = 4                      # Spooky: slower, three semitones down
	_ed._cast._slots[1]["pause"] = 3.0
	_ed._cast._slots[1]["pause_sentence"] = 3.0
	_ed._cast._slots[1]["speaker"] = 7
	var ch := {"tokens": [], "plan_u": 0.0, "plan_v": 0.0}
	var a: Dictionary = _ed._request_args(_ed._cast.slot_cfg(0), ch)
	var b: Dictionary = _ed._request_args(_ed._cast.slot_cfg(1), ch)
	_ok(float(b["length_scale"]) > float(a["length_scale"]) * 1.5,
		"a slower, lower voice asked for length_scale %.3f against %.3f"
		% [b["length_scale"], a["length_scale"]])
	_ok(int(b["speaker"]) == 7 and int(a["speaker"]) == 0,
		"the reader id did not follow the tab: %d / %d" % [a["speaker"], b["speaker"]])
	_ok(float(b["pause_scale"]) == 3.0 and float(a["pause_scale"]) == 1.0,
		"the pause scale did not follow the tab")
	_ok(absf(Delivery.pitch_ratio_of(_ed._cast.slot_cfg(1)) - 1.0) > 0.05
		and absf(Delivery.pitch_ratio_of(_ed._cast.slot_cfg(0)) - 1.0) < 0.001,
		"the tone's pitch shift did not follow the tab")
	# The host plays the tone back (piper.py `_resample`, band-limited), so the request must carry the ratio.
	_ok(absf(float(b.get("play_ratio", 0.0)) - Delivery.pitch_ratio_of(_ed._cast.slot_cfg(1))) < 1e-6
		and absf(float(a.get("play_ratio", 0.0)) - 1.0) < 1e-6,
		"the tone's playback ratio did not reach the request: %s / %s"
		% [a.get("play_ratio"), b.get("play_ratio")])
	# ...and the seam between sentences is the incoming voice's own rest, at its Pause at sentence ends
	_ok(Delivery.seam_gap_of(_ed._cast.slot_cfg(1)) > Delivery.seam_gap_of(_ed._cast.slot_cfg(0)),
		"the seam did not follow the tab")
	_ok(is_equal_approx(float(b.get("sentence_scale", float(b["pause_scale"]))), 3.0),
		"the Pause at sentence ends did not follow the tab")


## The room is per voice, applied by dialing one shared chain: the same chain must answer two slots differently.
func _check_room_is_per_voice() -> void:
	_slots(2)
	_ed._cast._slots[0]["echo"] = 0.0
	_ed._cast._slots[0]["room"] = 0.0
	_ed._cast._slots[0]["ambience"] = 0.0
	_ed._cast._slots[1]["echo"] = 0.8
	_ed._cast._slots[1]["room"] = 0.7
	_ed._cast._slots[1]["ambience"] = 0.5
	var fx := VoiceFX.new()
	Delivery.apply_fx(fx, _ed._cast.slot_cfg(0))
	var dry_echo := fx.echo_wet
	var dry_pad := fx.pad
	Delivery.apply_fx(fx, _ed._cast.slot_cfg(1))
	_ok(fx.echo_wet > dry_echo + 0.5 and fx.pad > dry_pad + 0.2,
		"one chain did not re-dial between voices (echo %.2f->%.2f, pad %.2f->%.2f)"
		% [dry_echo, fx.echo_wet, dry_pad, fx.pad])
	# the lean too: one reader may move while the other sits still
	_ed._cast._slots[1]["lean"] = 0.6
	Delivery.apply_fx(fx, _ed._cast.slot_cfg(1))
	var leaning := fx.lean
	Delivery.apply_fx(fx, _ed._cast.slot_cfg(0))
	_ok(absf(leaning - 0.6) < 0.001 and fx.lean == 0.0,
		"the lean did not follow the voice (%.2f, then %.2f)" % [leaning, fx.lean])


## Near is planned per sentence and reaches the request: a voice at Near 0 never moves; the one that
## comes in asks for its softer voice on exactly the sentences the plan hushed, never for an unrequested whisper.
func _check_near_reaches_the_request() -> void:
	_slots(2)
	_ed._cast._slots[1]["near"] = 0.8
	var chunks: Array = []
	for i in 200:
		chunks.append({"speaker": Manuscript.NARRATOR if i % 2 == 0 else "Voice 2",
			"words": [{"text": "word%d" % i}], "tokens": []})
	_ed._plan_near(chunks, 0)
	var still := 0
	var mismatched := 0
	var softer := 0
	for i in chunks.size():
		var ch: Dictionary = chunks[i]
		var near: Dictionary = ch["near"]
		var s: Dictionary = _ed._cast.cfg_of(String(ch["speaker"]))
		var args: Dictionary = _ed._request_args(s, ch)
		var plain: Dictionary = _ed._request_args(s, {"tokens": []})
		if i % 2 == 0 and float(near["c"]) != 0.0:
			still += 1
		if float(args["whisper"]) != float(plain["whisper"]):
			mismatched += 1
		if float(near["hush"]) > 0.0 and float(args["lean_effort"]) < float(plain["lean_effort"]) - 1e-6:
			softer += 1
		elif float(near["hush"]) <= 0.0 and absf(float(args["lean_effort"]) - float(plain["lean_effort"])) > 1e-6:
			mismatched += 1
	_ok(still == 0, "a voice at Near 0 moved (%d sentences)" % still)
	_ok(softer > 0, "the moving voice never hushed")
	_ok(mismatched == 0, "%d requests did not carry their sentence's plan" % mismatched)
	# a plan is never rewritten behind a request: only from `from` on
	var before: Dictionary = chunks[10]["near"]
	_ed._cast._slots[1]["near"] = 0.0
	_ed._plan_near(chunks, 50)
	_ok(chunks[10]["near"] == before, "re-planning rewrote a sentence already requested")
	_ok(float((chunks[51] as Dictionary)["near"]["c"]) == 0.0, "re-planning did not take the new dial")


## The take is stereo when somebody leans and mono otherwise, read back by the loader the render uses.
func _check_take_channels() -> void:
	var frames := PackedVector2Array()
	frames.resize(_ed._sr)
	for i in frames.size():
		var v := 0.3 * sin(TAU * 200.0 * float(i) / float(_ed._sr))
		frames[i] = Vector2(v * 0.6, v * 1.3)
	for ch: Variant in [1, 2]:
		var path := "user://_lean_probe_%d.wav" % ch
		var abs_path: String = Splice.write_wav(path, frames, ch, _ed._sr)
		var wav := AudioStreamWAV.load_from_file(abs_path)
		Files.remove(abs_path)
		_ok(wav != null and wav.stereo == (ch == 2) and wav.mix_rate == _ed._sr,
			"a %d-channel take did not load as one" % ch)
		if wav != null:
			_ok(wav.get_length() > 0.99 and wav.get_length() < 1.01,
				"a %d-channel take is %.2f s long, not 1" % [ch, wav.get_length()])


## The handover lands on a frame: marks are scheduled in absolute frames ahead of the audio, so a buffer
## of one speaker must not be read in the other's room.
func _check_handover_is_sample_accurate() -> void:
	_slots(2)
	_ed._cast._slots[1]["echo"] = 0.9
	_ed._stream.fx = VoiceFX.new()
	_ed._stream._join.marks.assign([RoomMark.voice(0, "Narrator"), RoomMark.voice(1000, "Voice 2")])
	_ed._stream._fx_live_name = ""
	_ed._stream._through = 0
	# at the head: the first voice is dialed in, and the push stops at the change
	_ok(_ed._stream._fx_admit(4096) == 1000, "the push must stop at the handover, got %d"
		% _ed._stream._fx_admit(4096))
	_ok(_ed._stream._fx_live_name == "Narrator", "the opening voice's room was not dialed in")
	_ok(_ed._stream.fx.echo_wet < 0.1, "the second voice's room arrived early")
	# short of it, nothing changes and the remaining distance is what is offered
	_ed._stream._through = 600
	_ok(_ed._stream._fx_admit(4096) == 400, "frames offered up to the handover")
	_ok(_ed._stream._fx_live_name == "Narrator", "the voice changed before its own first frame")
	# on it
	_ed._stream._through = 1000
	_ok(_ed._stream._fx_admit(4096) == 4096, "past the last mark the whole buffer is free")
	_ok(_ed._stream._fx_live_name == "Voice 2" and _ed._stream.fx.echo_wet > 0.5,
		"the second voice's room did not arrive at its own frame")


## A recording heard in the crowd is an entry of the Voice card too, the Sound card's own: set on either, both say it, and it is
## in no block of the Voice's. One only laid under the reading is none (control).
func _check_recordings() -> void:
	var block := {"voice": {}, "sound": {"songs": [{"kind": "stream", "address": "/nowhere/rain.wav"},
		{"kind": "stream", "address": "/nowhere/speaker.wav", "crowd": true, "level": -7.0}]}}
	var sound := SoundCard.for_note({"blocks": block, "path": "", "folder": ""})
	var voice := VoiceCard.new(ReadingCast.new(_ed))
	voice.hear(sound)
	voice._recordings.show_rows(voice._recording_rows())
	var shown := voice._recordings.cards()
	_ok(sound.voices() == PackedInt32Array([1]) and shown.size() == 1 and voice._recorded.visible,
		"the recordings listed are %s, %d shown" % [sound.voices(), shown.size()])
	if not shown.is_empty():
		var rows: Dictionary = shown[0].get_meta(&"rows")
		(rows["loop"] as Button).button_pressed = true
		_ok(bool((sound.songs()[1] as Dictionary).get("loop", false))
			and ((sound._song_rows[1] as Dictionary)["loop"] as Button).button_pressed,
			"a recording set on the Voice card is not set on the Sound card")
		voice._recordings.show_rows(voice._recording_rows())
		((sound._song_rows[1] as Dictionary)["loop"] as Button).button_pressed = false
		voice._recordings.show_rows(voice._recording_rows())
		_ok(voice._recordings.cards()[0] == shown[0] and not (rows["loop"] as Button).button_pressed,
			"a recording set on the Sound card is not set on the Voice card, or its entry was made again")
		sound._take_off(0)
		voice._recordings.show_rows(voice._recording_rows())
		_ok(sound.voices() == PackedInt32Array([0]) and voice._recordings.size() == 1, "a song taken off before it lost it")
	voice.free()
	sound.free()


## The tabs are the script's speakers: they appear in order of first cue, a new one copies the first voice,
## switching away and back returns what was left, and a name that leaves keeps its settings.
func _check_tabs() -> void:
	_cast([Manuscript.NARRATOR])
	_ed._cast._rebuild_tabs()
	_ok(_ed._cast._shown.cards().size() == 1, "a fresh panel is one tab")

	_ed._cast._slot_write("arc", 0.20)                      # something to recognize the narrator by
	_ed._cast.refresh("Opening.\n\n<!-- speaker: Emily White -->\n\nHis.\n\n"
		+ "<!-- speaker: Judge -->\n\nOverruled.")
	_ok(_ed._cast._names == PackedStringArray(["Narrator", "Emily White", "Judge"]),
		"the tabs are not the script's names in order: %s" % [_ed._cast._names])
	_ok(_ed._cast._shown.cards().size() == 3, "one entry per name, got %d" % _ed._cast._shown.cards().size())
	var emily := _ed._cast._shown.cards()[1] as EntryCard
	_ok(emily.name_label.text == "Emily White", "the entry is not labeled with the name")
	_ok(not emily.is_ancestor_of(_ed._cast.voice_pick), "THE CONTROL: a voice never opened holds the rows that edit one")
	emily.open = true
	emily.toggled.emit(true)
	_ok(_ed._cast.slot == 1 and emily.is_ancestor_of(_ed._cast.voice_pick) and emily.open
		and not (_ed._cast._shown.cards()[0] as EntryCard).open, "an opened voice is not the one edited, alone and in its entry")
	_ed._cast._select_tab(0)
	_ok(_ed._cast.slot == 0 and absf(float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]) - 0.20) < 0.001,
		"the voice on screen moved when names were added")

	_ed._cast._on_tab_selected(1)
	_ok(absf(float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]) - 0.20) < 0.001,
		"a new name did not start as a copy of the first voice")
	_ed._cast._slot_write("arc", 0.90)                      # ...and Emily by
	_ed._cast.pick(5, "")                            # the reader, as the Lab picks it

	_ed._cast._on_tab_selected(0)
	_ok(absf(float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]) - 0.20) < 0.001,
		"the narrator came back holding %.2f, which is Emily's" % float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]))
	_ok(_ed._cast.speaker_now() == 0, "the narrator came back holding Emily's reader")
	_ed._cast._on_tab_selected(1)
	_ok(absf(float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]) - 0.90) < 0.001, "Emily came back holding %.2f"
		% float(_ed._cast.slot_cfg(_ed._cast.slot)["arc"]))
	_ok(_ed._cast.speaker_now() == 5, "Emily came back holding reader %d" % _ed._cast.speaker_now())

	# switching tabs must not repace the reading
	_ed._stream.chunks = [{"tokens": [], "words": []}]
	_ed._stream._epoch = 0
	_ed._cast._on_tab_selected(0)
	_ed._cast._on_tab_selected(1)
	_ok(_ed._stream._epoch == 0, "looking at another tab regenerated the reading")
	_ed._stream.chunks = []

	# A name that leaves keeps its voice. Rewrite Emily out, then back in.
	_ed._cast.refresh("Opening.\n\n<!-- speaker: Judge -->\n\nOverruled.")
	_ok(_ed._cast._names == PackedStringArray(["Narrator", "Judge"]),
		"a name no longer cued is still a tab: %s" % [_ed._cast._names])
	_ok(_ed._cast.tab_name() == "Narrator", "the tab on screen did not fall back when its name left")
	_ok(_ed._cast.cfg_of("Emily White")["arc"] > 0.8,
		"a name that left the script lost its settings: %s" % [_ed._cast.cfg_of("Emily White")])
	_ed._cast.refresh("Opening.\n\n<!-- speaker: Emily White -->\n\nHis.")
	var i := _ed._cast._names.find("Emily White")
	_ok(i >= 0 and absf(float(_ed._cast.slot_cfg(i)["arc"]) - 0.90) < 0.001 and int(_ed._cast.slot_cfg(i)["speaker"]) == 5,
		"Emily came back without the voice she left with: %s" % [_ed._cast.slot_cfg(i) if i >= 0 else {}])
	# ...and the cast written out carries every voice, shown or not
	_ok(_ed._cast.cast_dict().has("Judge") and _ed._cast.cast_dict().has("Emily White"),
		"the saved cast dropped a voice the script no longer shows")


## The reader is the first voice listed, whatever its name: the words before the first cue, and a cue
## naming the reader, are its; nothing is written in beside it and the voice on screen is not written.
## Control: a cast that lists Narrator first keeps it as the reader, and a Ryan as Ryan.
func _check_reader_is_first() -> void:
	_ed._text.text = "Just prose, no cues at all."
	_ed._cast.apply({"voices": {"Ryan": {"pace": 0.6}}})
	var cast: Dictionary = _ed._cast.capture()
	_ok(_ed._cast._names == PackedStringArray(["Ryan"]), "an uncued script is not read by the cast's own first voice: %s"
		% [_ed._cast._names])
	_ok((cast["voices"] as Dictionary).keys() == ["Ryan"], "a voice was written in beside the reader: %s"
		% [(cast["voices"] as Dictionary).keys()])
	_ok(not cast.has("tab"), "the voice on screen was written into the document (tab: %s)" % [cast.get("tab")])
	_ok(absf(float(_ed._cast.cfg_of(Manuscript.NARRATOR)["pace"]) - 0.6) < 0.001,
		"a cue for the reader did not reach Ryan's voice")
	# a cast with the old Narrator copy: the copy goes, the reader stays first
	_ed._cast.apply({"voices": {"Ryan": {"pace": 0.6}, "Narrator": {"pace": 1.4}}})
	_ok(_ed._cast.cast_dict().keys() == ["Ryan"], "the reader's old copy stayed in the cast: %s" % [_ed._cast.cast_dict().keys()])
	# a table reading: a familiar's line, then the reader cued back by the reader's cue
	_ed._text.text = "Opening.\n\n<!-- speaker: Mo -->\n\nBoo.\n\n<!-- speaker: Narrator -->\n\nBack."
	_ed._cast.apply({"voices": {"Ryan": {"pace": 0.6}, "Mo": {"pace": 1.2}}})
	_ok(_ed._cast._names == PackedStringArray(["Ryan", "Mo"]), "the reader's cue is not the first voice's tab: %s"
		% [_ed._cast._names])
	# ...and with the familiar written out, it keeps its place after the reader
	_ed._text.text = "Only the reader now."
	_ed._cast.refresh(_ed._cast_text())
	_ok(_ed._cast.cast_dict().keys() == ["Ryan", "Mo"], "a hidden voice went before the reader: %s"
		% [_ed._cast.cast_dict().keys()])
	# the control: Narrator listed first is the reader, and Ryan a voice of its own
	_ed._text.text = "Opening.\n\n<!-- speaker: Ryan -->\n\nHi."
	_ed._cast.apply({"voices": {"Narrator": {"pace": 0.9}, "Ryan": {"pace": 0.6}}})
	_ok(_ed._cast._names == PackedStringArray(["Narrator", "Ryan"]) and absf(float(_ed._cast.cfg_of("Ryan")["pace"]) - 0.6)
		< 0.001
			and absf(float(_ed._cast.cfg_of(Manuscript.NARRATOR)["pace"]) - 0.9) < 0.001,
		"control: a cast that lists Narrator first did not keep it as its reader: %s" % [_ed._cast._names])
	# nothing written yet is not a cast of one: an empty script keeps every voice the note has as a tab,
	# where words with no cue are the reader's alone
	_ed._text.text = ""
	_ed._cast.apply({"voices": {"Ryan": {"pace": 0.6}, "Mo": {"pace": 1.2}}})
	_ok(_ed._cast._names == PackedStringArray(["Ryan", "Mo"]), "an empty script hid a voice the note keeps: %s"
		% [_ed._cast._names])
	_ed._text.text = "Only the reader now."
	_ed._cast.refresh(_ed._cast_text())
	_ok(_ed._cast._names == PackedStringArray(["Ryan"]), "control: words with no cue are not the reader's alone: %s"
		% [_ed._cast._names])
	_ed._text.text = ""


## A voice renamed on the card ([method ReadingCast.rename_voice]): every cue naming it, in either form, names the new name and
## nothing else in the words changes (prose that says the name stays); the voice keeps its settings and its place, and the cast
## written out carries the new name alone. The reader, with no cue, is renamed by its place. Refused: a name already a voice
## (a hidden one too), an empty one, one with a cue's marks, Narrator for anyone but the reader, and any rename where the words
## read are an episode's script (the control: the same rename on the note's own words is done).
func _check_rename() -> void:
	_ed._text.text = "Opening.\n\n<!-- speaker: Emily -->\n\nEmily speaks.\n\n[speaker: Judge]\n\nOrder.\n\n  [ speaker : Emily ]  \n\nAgain."
	_ed._cast.apply({"voices": {"Ryan": {"pace": 0.7}, "Emily": {"pace": 1.3}, "Judge": {"pace": 0.9}, "Gone": {"pace": 1.1}}})
	_ed._cast.refresh(_ed._cast_text())
	_ok(_ed._cast._names == PackedStringArray(["Ryan", "Emily", "Judge"]), "the fixture's tabs: %s" % [_ed._cast._names])
	_ok(_ed._cast.rename_voice("Emily", "Emma").is_empty(), "a rename was refused")
	var t := _ed._text.text
	_ok(t.contains("<!-- speaker: Emma -->") and t.contains("  [ speaker : Emma ]  ") and not t.contains("speaker: Emily")
			and t.contains("Emily speaks.") and t.contains("[speaker: Judge]"),
		"the cues were not renamed in their own forms, or prose changed: %s" % t)
	_ed._cast.refresh(_ed._cast_text())
	var cast := _ed._cast.cast_dict()
	_ok(_ed._cast._names == PackedStringArray(["Ryan", "Emma", "Judge"]) and absf(float(_ed._cast.cfg_of("Emma")["pace"]) - 1.3)
		< 0.001
			and not cast.has("Emily") and cast.keys().find("Emma") == 1,
		"the voice lost its settings or its place, or the old name stayed: %s %s" % [_ed._cast._names, cast.keys()])
	_ok(_ed._cast.rename_voice("Ryan", "Ada").is_empty() and _ed._cast.reader() == "Ada" and _ed._text.text == t
			and absf(float(_ed._cast.cfg_of(Manuscript.NARRATOR)["pace"]) - 0.7) < 0.001,
		"the reader was not renamed by its place, or the words changed for it")
	_ok(not _ed._cast.rename_refused("Emma", "Judge").is_empty(), "a name already a voice was taken")
	_ok(not _ed._cast.rename_refused("Emma", "Gone").is_empty(), "a hidden voice's name was taken")
	_ok(not _ed._cast.rename_refused("Emma", "  ").is_empty(), "an empty name was taken")
	_ok(not _ed._cast.rename_refused("Emma", "a] b").is_empty() and not _ed._cast.rename_refused("Emma", "x --> y").is_empty(),
		"a name with a cue's marks was taken")
	_ok(not _ed._cast.rename_refused("Emma", Manuscript.NARRATOR).is_empty(),
		"Narrator was taken by a voice that is not the reader")
	var walk := _ed.walk
	_ed.walk = Elsewhere.new()
	_ok(not _ed._cast.rename_refused("Emma", "Em").is_empty(), "a rename of an episode's speaker was taken")
	_ed.walk = walk
	_ok(_ed._cast.rename_refused("Emma", "Em").is_empty(), "control: the same rename on the note's own words was refused")
	_ed._text.text = ""


## Only the note's own words add a voice to the note: words not the note's (an episode's script, made before a voice was renamed)
## cue a name no voice keeps, and it reads in a copy of the first voice, said on the panel, with nothing of it written into the
## note, stashed or handed to a show; renamed, or changed by a hand (its Actor), it is the note's. Control: the same words as the
## note's own add the voice.
func _check_borrowed() -> void:
	var walk := _ed.walk
	_ed.walk = Elsewhere.new()
	_ed._cast.apply({"voices": {"Spencer": {"pace": 0.8}, "Brogar": {"pace": 1.2}}})
	_ed._text.text = "Opening.\n\n[speaker: Uthal]\n\nHi.\n\n[speaker: Brogar]\n\nYo."
	_ed._cast.refresh(_ed._cast_text())
	var cast := _ed._cast.cast_dict()
	_ok(_ed._cast._names.has("Uthal") and _ed._cast.borrowed() == PackedStringArray(["Uthal"]),
		"a name no voice keeps, in words not the note's, has a tab of its own, borrowed: %s %s"
		% [_ed._cast._names, _ed._cast.borrowed()])
	_ok(absf(float(_ed._cast.cfg_of("Uthal")["pace"]) - 0.8) < 0.001, "it reads in a copy of the first voice")
	_ok(cast.keys() == ["Spencer", "Brogar"] and not (_ed._cast.capture()["voices"] as Dictionary).has("Uthal")
		and not _ed.cast_names().has("Uthal"),
		"and nothing of it is written into the note or handed to a show: %s" % [cast.keys()])
	_ok(_ed._status != null and _ed._status.text.contains("Uthal"), "the panel says so: %s"
		% (_ed._status.text if _ed._status != null else "no status line"))
	_ed._text.text = "Opening.\n\n[speaker: Brogar]\n\nYo."
	_ed._cast.refresh(_ed._cast_text())
	_ok(not _ed._cast._stash.has("Uthal") and not _ed._cast.cast_dict().has("Uthal"), "gone from the words, it is kept nowhere")
	_ed.walk = Renames.new()
	_ed._text.text = "Opening.\n\n[speaker: Uthal]\n\nHi."
	_ed._cast.refresh(_ed._cast_text())
	_ok(_ed._cast.rename_voice("Uthal", "Ulf").is_empty() and _ed._cast.cast_dict().has("Ulf")
		and _ed._cast.borrowed().is_empty(), "renamed, it is a voice the note keeps: %s" % [_ed._cast.cast_dict().keys()])
	_ed.walk = walk
	_ed._cast.apply({"voices": {"Spencer": {"pace": 0.8}, "Brogar": {"pace": 1.2}}})
	_ed._text.text = "Opening.\n\n[speaker: Uthal]\n\nHi."
	_ed._cast.refresh(_ed._cast_text())
	_ok(_ed._cast.cast_dict().has("Uthal") and _ed._cast.borrowed().is_empty(),
		"control: in the note's own words, a new name is a voice of the note's")
	_ed.walk = Elsewhere.new()
	_ed._cast.apply({"voices": {"Spencer": {"pace": 0.8}, "Brogar": {"pace": 1.2}}})
	_ed._text.text = "Opening.\n\n[speaker: Uthal]\n\nHi."
	_ed._cast.refresh(_ed._cast_text())
	_ed._cast._select_tab(_ed._cast._names.find("Uthal"))
	_ed._cast._slot_write("actor", "Ada")
	var kept: Dictionary = (_ed._cast.capture()["voices"] as Dictionary).get("Uthal", {})
	_ok(String(kept.get("actor", "")) == "Ada" and _ed._cast.borrowed().is_empty(),
		"a borrowed voice a hand changes is the note's, with the change: %s" % [kept])
	_ed.walk = walk
	_ed._text.text = ""


## The saved shape survives a ConfigFile round trip (numbers come back as floats, so ints must be
## restored for the host), and the old numbered tabs migrate to names: row N was cued N, row 1 was also the narrator.
func _check_saved_shape() -> void:
	_cast(["Narrator", "Emily White"])
	_ed._cast._slots[1]["tone"] = 3
	_ed._cast._slots[1]["speaker"] = 12
	_ed._cast._slots[1]["voice"] = "en_US-libritts-high"
	var path := "user://_multi_voice_probe.cfg"
	var w := ConfigFile.new()
	w.set_value("generative", "cast", _ed._cast.cast_dict())
	w.save(path)
	var r := ConfigFile.new()
	r.load(path)
	var back: Dictionary = _ed._cast._merge_cast(r.get_value("generative", "cast", {}))
	Files.remove(path)
	_ok(back.size() == 2, "two voices saved, %d came back" % back.size())
	if not back.has("Emily White"):
		_ok(false, "the voice came back without its name: %s" % [back.keys()])
		return
	var m: Dictionary = back["Emily White"]
	_ok(typeof(m["tone"]) == TYPE_INT and int(m["tone"]) == 3, "the tone came back as %s" % [m["tone"]])
	_ok(typeof(m["speaker"]) == TYPE_INT and int(m["speaker"]) == 12,
		"the reader id came back as %s" % [m["speaker"]])
	_ok(String(m["voice"]) == "en_US-libritts-high", "the voice id came back as %s" % [m["voice"]])
	# a slot written by an older build is short a key, not broken
	var old: Dictionary = _ed._cast._merge({"pace": 0.8})
	_ok(absf(float(old["pace"]) - 0.8) < 0.001 and absf(float(old["presence"]) - 1.0) < 0.001,
		"a slot missing keys did not fall back to the defaults")
	var mig: Dictionary = _ed._cast._cast_from_rows([{"pace": 0.7}, {"pace": 1.3}],
		"Intro.\n<!-- speaker: 1 -->\nOne.\n<!-- speaker: 2 -->\nTwo.")
	_ok(mig.has("Narrator") and mig.has("1") and mig.has("2")
			and absf(float(mig["Narrator"]["pace"]) - 0.7) < 0.001
			and absf(float(mig["2"]["pace"]) - 1.3) < 0.001,
		"the numbered tabs did not migrate to names: %s" % [mig])
	# ...and a single-voice chapter with no cues migrates to the narrator ALONE
	var solo: Dictionary = _ed._cast._cast_from_rows([{"pace": 0.6}], "Just prose, no cues.")
	_ok(solo.keys() == ["Narrator"], "an uncued chapter grew a phantom voice: %s" % [solo.keys()])


## A dial moved on a silent tab stays silent: the live chain follows the voice being heard, not the tab on screen.
func _check_silent_tabs_stay_silent() -> void:
	_slots(2)
	_ed._cast._slots[0]["echo"] = 0.3
	_ed._cast._slots[1]["echo"] = 0.9
	_ed._stream.fx = VoiceFX.new()
	_ed._stream._fx_live_name = "Narrator"             # voice 1 is on air
	_ed._cast.slot = 1                              # voice 2 is on screen
	_ed._stream.live_fx()
	_ok(_ed._stream.fx.echo_wet < 0.05,
		"a dial on a silent tab reached the voice on air (echo %.2f)" % _ed._stream.fx.echo_wet)
	_ed._cast.slot = 0                              # now the tab on screen IS on air
	_ed._stream.live_fx()
	_ok(absf(_ed._stream.fx.echo_wet - 0.3) < 0.001,
		"the speaking tab's own dial did not apply (echo %.2f)" % _ed._stream.fx.echo_wet)


## The handover rests longer than a sentence end: the seam before a chunk whose predecessor was another
## voice takes the Turn rest on top. Global, not per tab.
func _check_turn_rest() -> void:
	_slots(2)
	var chunks: Array = [{"speaker": "A"}, {"speaker": "A"}, {"speaker": "B"}, {"speaker": "B"}]
	var s: Dictionary = _ed._cast.slot_cfg(0)
	_ed._cast._cast_form.edit("turn", 1.0)
	var within := _ed._gap_before(chunks, 1, s)
	var across := _ed._gap_before(chunks, 2, s)
	_ok(across > within + 0.4,
		"a handover rested %.2fs against %.2fs inside one voice" % [across, within])
	_ok(_ed._gap_before(chunks, 3, s) == within, "the rest after a handover stayed long")
	_ok(_ed._gap_before(chunks, 0, s) == within, "the first chunk was given a seam")

	# 0 hands over on the same beat as any other sentence...
	_ed._cast._cast_form.edit("turn", 0.0)
	_ok(_ed._gap_before(chunks, 2, s) == within, "Turn 0 still lengthened the handover")
	# ...and the whole rest is capped however far it is pushed
	_ed._cast._cast_form.edit("turn", Delivery.MAX_TURN_SCALE)
	_ok(_ed._gap_before(chunks, 2, s) <= Delivery.TURN_CEILING + 0.001,
		"the handover ran past the ceiling: %.2fs" % _ed._gap_before(chunks, 2, s))
	_ok(_ed._gap_before(chunks, 2, s) > across, "the top of the dial is no longer than the middle")
	_ed._cast._cast_form.edit("turn", 1.0)


## A card reading in two voices: the script from [method MarkedScript.speakable] splits at the familiar's
## lines, the card after a quip opens in the reader's voice, and every rest the table moves in survives the
## split as a hold (a rest left alone on a passage with no words is dropped).
func _check_cards_familiar() -> void:
	_cast([Manuscript.NARRATOR, "Familiar"])
	var script := MarkedScript.of("table").compose([
		{"kind": "shuffle", "card": 0, "text": "Hello, my loves.\n<!-- speaker: Familiar -->\nHere we go again.\n<!-- speaker: Narrator -->\nShush. Let's shuffle."},
		{"kind": "draw", "card": 1,
			"text": "The Tower. Big changes for you.\n<!-- speaker: Familiar -->\nThere is always a tower."},
		{"kind": "draw", "card": 2, "text": "The Star. Hope, my loves."},
		{"kind": "spread", "card": 0, "text": "That is the reading. Go and do the thing."}])
	var segs: Array = _ed._split_speakers(MarkedScript.of("table").speakable(script))
	var n := Manuscript.NARRATOR
	_ok(_who(segs) == [n, "Familiar", n, "Familiar", n], "a card reading's voices go %s" % str(_who(segs)))
	var star := ""
	for sg: Variant in segs:
		if String((sg as Dictionary)["text"]).contains("Star"):
			star = String((sg as Dictionary)["speaker"])
	_ok(star == n, "the card after the familiar's quip is read by '%s'" % star)
	_ok(_rests(segs).size() == 5, "%d of the table's 5 rests (its settle and 4 actions) survived the voices"
		% _rests(segs).size())


## Each voice in colors of its own: a word carries who says it to the subtitles, voices take places by when
## each first speaks, the first lights across the whole rainbow, and each after it sweeps a band of its own
## without a jump. Control: the whole wheel for every voice leaves the second voice's band.
func _check_voice_colors() -> void:
	_cast([Manuscript.NARRATOR, "Familiar"])
	var was: Array = _ed._stream.chunks
	_ed._stream.chunks = _ed._build_chunks("Hello, my loves.\n<!-- speaker: Familiar -->\nHere we go again.")
	var said: Array = []
	for i in _ed._stream.chunks.size():
		var spans: Array = []
		for w: Variant in (_ed._stream.chunks[i] as Dictionary)["words"]:
			spans.append({"index": int((w as Dictionary)["index"]), "t0": 0.1, "t1": 0.2})
		said.append_array(_ed._stream.words_for(i, spans))
	_ed._stream.chunks = was
	var who: Array = []
	for w: Variant in said:
		if who.is_empty() or who.back() != String((w as Dictionary).get("speaker", "")):
			who.append(String((w as Dictionary).get("speaker", "")))
	_ok(who == [Manuscript.NARRATOR, "Familiar"], "subtitle words carry voices %s" % str(who))
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = said
	_ok(subs.voice_order(Manuscript.NARRATOR) == 0 and subs.voice_order("Familiar") == 1 and subs.voice_order("") == 0,
		"the voices' places are %d, %d" % [subs.voice_order(Manuscript.NARRATOR), subs.voice_order("Familiar")])
	subs.words = [{"speaker": "Familiar"}, {"speaker": Manuscript.NARRATOR}]
	_ok(subs.voice_order("Familiar") == 0 and subs.voice_order(Manuscript.NARRATOR) == 1,
		"a new reading kept the last one's order of voices")
	subs.free()
	var outside := 0
	var jumps := 0
	var old_outside := 0
	var wheel := true
	for order in range(0, Scheme.VOICE_BANDS.size() + 2):
		var prev := -1.0
		for i in 400:
			var phase := float(i) / 100.0 - 1.37
			var h := Scheme.voice_hue(phase, order)
			if prev >= 0.0 and absf(wrapf(h - prev, -0.5, 0.5)) > 0.04:
				jumps += 1
			prev = h
			if order == 0:
				wheel = wheel and absf(wrapf(h - phase, -0.5, 0.5)) < 1e-4
				continue
			var band: Array = Scheme.VOICE_BANDS[(order - 1) % Scheme.VOICE_BANDS.size()]
			var mid := (float(band[0]) + float(band[1])) * 0.5
			var half := absf(float(band[1]) - float(band[0])) * 0.5 + 1e-4
			outside += 1 if absf(wrapf(h - mid, -0.5, 0.5)) > half else 0
			if order == 1:
				old_outside += 1 if absf(wrapf(fposmod(phase, 1.0) - mid, -0.5, 0.5)) > half else 0
	_ok(wheel, "the first voice no longer lights across the whole rainbow")
	_ok(outside == 0, "%d hues left their voice's band" % outside)
	_ok(jumps == 0, "%d jumps in a voice's sweep" % jumps)
	_ok(old_outside > 100, "control: the whole wheel stays in the second voice's band (%d out)" % old_outside)


## A chapter file opens with its own metadata, which must not be announced: `title:` between two `---`
## rules is not read aloud, though its value is, once, before the chapter.
func _check_frontmatter() -> void:
	_slots(2)
	var chunks: Array = _ed._build_chunks(
		"---\ntitle: Charlotte's Web of Lies\n---\n\nThere is one report.\n\n"
		+ "<!-- speaker: Voice 2 -->\n\nI am the spider.")
	var said := ""
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			said += String((w as Dictionary)["text"]) + " "
	_ok(not said.to_lower().contains("title"), "the frontmatter was read aloud: %s" % said)
	# ...but the title's value is, once, before the chapter
	_ok(said.to_lower().begins_with("charlotte's web of lies") and said.to_lower().count("charlotte") == 1,
		"the title was not read once, first: %s" % said)
	_ok(said.to_lower().contains("report") and said.to_lower().contains("spider"),
		"the chapter itself went missing: %s" % said)
	# a blank line before the opening rule is still frontmatter
	var lead: Array = _ed._split_speakers("\n\n---\ntitle: A Chapter\n---\n\nThe text.")
	_ok(not String(lead[0]["text"]).contains("title:") and String(lead[0]["text"]).begins_with("# A Chapter"),
		"a blank line above the frontmatter defeated it: %s" % JSON.stringify(lead[0]["text"]))
	# a chapter that already opens on its title as a heading is not announced twice
	var twice: Array = _ed._split_speakers("---\ntitle: A Chapter\n---\n\n# A Chapter\n\nThe text.")
	_ok(String(twice[0]["text"]).count("A Chapter") == 1, "the title was read twice: %s" % JSON.stringify(twice[0]["text"]))
	# the title goes to the voice that OPENS the chapter - no phantom narrator before its cue
	var cued: Array = _ed._split_speakers("---\ntitle: A Chapter\n---\n\n<!-- speaker: Voice 2 -->\nThe text.")
	_ok(cued.size() == 1 and String(cued[0]["speaker"]) == "Voice 2" and String(cued[0]["text"]).begins_with("# A Chapter"),
		"the title was not given to the opening voice: %s" % JSON.stringify(cued))
	# ...and a rule in the middle of the text is a rule, not frontmatter
	var mid: Array = _ed._split_speakers("Before the line.\n\n---\n\nKeep this.")
	_ok(String(mid[0]["text"]).to_lower().contains("keep this"),
		"a horizontal rule mid-text swallowed what followed it")


## A template macro reads its default, never its own text (the rule is in [TextNorm]); this holds the
## editor's half: it survives the speaker split and the panel names macros with no default.
func _check_macros() -> void:
	_slots(2)
	var chunks: Array = _ed._build_chunks(
		"It has said so for ${CHAPTERS_BEFORE_IN_WORDS:twenty-one} chapters.\n\n"
		+ "<!-- speaker: Voice 2 -->\n\nAnd ${WORD_COUNT_IN_WORDS} of them.")
	var said := ""
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			said += String((w as Dictionary)["text"]) + " "
	_ok(said.contains("twenty-one"), "the default was not read: %s" % said)
	_ok(not said.contains("CHAPTERS") and not said.to_lower().contains("word_count")
		and not said.contains("$"),
		"the macro's own text reached the voice: %s" % said)
	_ok(_ed._plan_note.contains("WORD_COUNT_IN_WORDS"),
		"the plan did not name the macro with no default: %s" % _ed._plan_note)

	# A paragraph-length default survives the speaker split and paragraph placement, which read the raw passage text before
	# TextNorm expands it.
	_slots(1)
	var long_chunks: Array = _ed._build_chunks(
		"Before it.\n\n${BODY:First line of it.\n\nA whole second paragraph, at length.}\n\nAfter it.")
	var long_said := ""
	for c: Variant in long_chunks:
		for w: Variant in (c as Dictionary)["words"]:
			long_said += String((w as Dictionary)["text"]) + " "
	_ok(long_said.contains("First line of it") and long_said.contains("second paragraph")
		and long_said.contains("Before it") and long_said.contains("After it"),
		"a paragraph-length default did not come through whole: %s" % long_said)
	_ok(not long_said.contains("BODY") and not long_said.contains("$"),
		"the macro's own text reached the voice: %s" % long_said)
	_ok(_ed._plan_note.is_empty(), "a usable long default was reported: %s" % _ed._plan_note)
	for c: Variant in long_chunks:
		var u := float((c as Dictionary).get("plan_u", -1.0))
		_ok(u >= 0.0 and u <= 1.0, "paragraph placement came out %.2f on a long default" % u)

	# A macro inside an authoring note is not missing from the reading, and the plan note is rebuilt, not appended to.
	_ed._build_chunks("Plain text. <!-- todo: ${WORD_COUNT_IN_WORDS} -->")
	_ok(_ed._plan_note.is_empty(),
		"the note survived the text being fixed: %s" % _ed._plan_note)


## The page shows what the page said: `2009` is spoken "two thousand nine" but shown as `2009`. The rule is
## in [TextNorm] and [Phonemes] (norm_unit); this holds that one source run becomes one subtitle card covering the whole run.
func _check_subtitles_show_the_source() -> void:
	_slots(1)
	var chunks: Array = _ed._build_chunks(
		"He left the building in 2009. She paid $5 on the 1st.")
	var shown := ""
	var spoken := ""
	var reach := {}          # card text -> how many spoken words it covers
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			var d: Dictionary = w
			shown += String(d["text"]) + " "
			reach[String(d["text"])] = int(d.get("end", d["index"])) - int(d["index"]) + 1
		for t: Variant in (c as Dictionary)["tokens"]:
			spoken += String((t as Dictionary)["text"]) + " "
	_ok(shown.contains("2009.") and shown.contains("$5") and shown.contains("1st"),
		"the source spelling is not what the subtitle shows: %s" % shown)
	_ok(shown.contains("1st."), "the ordinal lost its full stop: %s" % shown)
	_ok(not shown.contains("two thousand") and not shown.contains("five dollars")
		and not shown.to_lower().contains("first"),
		"the spoken expansion reached the subtitle: %s" % shown)
	_ok(spoken.contains("two thousand nine") and spoken.contains("five dollars"),
		"the voice stopped saying the number: %s" % spoken)
	# A card reaches as far as its run is spoken: `2009` is three spoken words and `$5` two; `1st` is one (the control).
	_ok(int(reach.get("2009.", 0)) == 3, "the 2009 card covers %s spoken word(s), wanted 3"
		% [reach.get("2009.", 0)])
	_ok(int(reach.get("$5", 0)) == 2, "the $5 card covers %s spoken word(s), wanted 2"
		% [reach.get("$5", 0)])
	_ok(int(reach.get("1st.", 0)) == 1, "the 1st card covers %s spoken word(s), wanted 1 (cards: %s)"
		% [reach.get("1st.", 0), reach.keys()])
	_ok(not shown.contains("  "), "a blank card was emitted: %s" % JSON.stringify(shown))
	# no card may be empty, whatever the phonemizer did with the run
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			_ok(not String((w as Dictionary)["text"]).strip_edges().is_empty(),
				"an empty subtitle card was emitted")


## Hesitations: a `<!-- hesitation -->` is a rest at that point and never a word: not spoken, on the right
## word boundary (mid-sentence included), keeping a named length, a bare one as long as its speaker's Hesitations says, and
## removed for a voice that rests at none.
func _check_hesitations() -> void:
	_slots(2)
	_hesitate(Manuscript.NARRATOR, 1.5)
	_hesitate("Voice 2", 1.5)
	var chunks: Array = _ed._build_chunks(
		"She comes all the way around, <!-- hesitation --> and stops on me.\n\n"
		+ "<!-- speaker: Voice 2 -->\n\n<!-- hesitation: 2.5 -->\n\nHis.")
	var said := ""
	for c: Variant in chunks:
		for t: Variant in (c as Dictionary)["tokens"]:
			said += String((t as Dictionary)["text"]) + " "
	_ok(not said.to_lower().contains("hesitation") and not said.contains(TextNorm.HOLD_MARK),
		"the marker reached the voice: %s" % said)
	_ok(said.contains("around") and said.contains("stops") and said.to_lower().contains("his"),
		"words went missing around a hesitation: %s" % said)
	_ok(chunks.size() == 2, "a mid-sentence hesitation split the sentence: %d chunks" % chunks.size())
	if chunks.size() != 2:
		return
	var h0: Array = (chunks[0] as Dictionary).get("holds", [])
	_ok(h0.size() == 1, "the mid-sentence rest was not recorded: %s" % [h0])
	if h0.size() == 1:
		var tok := int(h0[0]["tok"])
		var toks: Array = (chunks[0] as Dictionary)["tokens"]
		_ok(String(toks[tok]["text"]).to_lower().begins_with("around") and not bool(h0[0]["before"]),
			"the rest sits after %s rather than after 'around'" % [toks[tok]["text"]])
		_ok(is_equal_approx(float(h0[0]["sec"]), 1.5), "a bare marker did not take the dial: %s" % [h0])
	var h1: Array = (chunks[1] as Dictionary).get("holds", [])
	_ok(h1.size() == 1 and int(h1[0]["tok"]) == 0 and bool(h1[0]["before"])
			and is_equal_approx(float(h1[0]["sec"]), 2.5),
		"a leading marker with its own length came out %s" % [h1])
	# the subtitle still shows the word without the sentinel
	for c: Variant in chunks:
		for w: Variant in (c as Dictionary)["words"]:
			_ok(not String((w as Dictionary)["text"]).contains(TextNorm.HOLD_MARK),
				"the sentinel reached a subtitle card")

	# each voice its own: the second at 0.4 rests 0.4 where the first rests 1.5
	_hesitate("Voice 2", 0.4)
	var each: Array = _ed._build_chunks("Around, <!-- hesitation --> and stops.\n\n<!-- speaker: Voice 2 -->\n\nAnd, <!-- hesitation --> on.")
	var secs: Array = []
	for c: Variant in each:
		for h: Variant in (c as Dictionary).get("holds", []):
			secs.append(snappedf(float((h as Dictionary)["sec"]), 0.01))
	_ok(secs == [1.5, 0.4], "each voice does not rest its own Hesitations: %s" % str(secs))
	# a voice at 0 rests at none, and still nothing spoken
	_hesitate(Manuscript.NARRATOR, 0.0)
	var off: Array = _ed._build_chunks("Around, <!-- hesitation --> and stops.")
	var any := 0
	var off_said := ""
	for c: Variant in off:
		any += ((c as Dictionary).get("holds", []) as Array).size()
		for t: Variant in (c as Dictionary)["tokens"]:
			off_said += String((t as Dictionary)["text"]) + " "
	_ok(any == 0, "a voice at 0 Hesitations still rested")
	_ok(not off_said.to_lower().contains("hesitation"), "a voice at 0 Hesitations spoke the marker: %s" % off_said)
	_hesitate(Manuscript.NARRATOR, 1.5)

	# a hesitation between two paragraphs rests after the first one's last word
	var para: Array = _ed._build_chunks("I will show up.\n\n<!-- hesitation -->\n\nI am here.")
	var h2: Array = (para[0] as Dictionary).get("holds", []) if para.size() > 0 else []
	_ok(para.size() == 2 and h2.size() == 1 and not bool(h2[0]["before"]),
		"a hesitation between paragraphs did not follow the first one: %s" % [h2])


## THE SPLICE. Silence of exactly the asked length goes in at the gap between the two words,
## every word after it moves by that much, and nothing before it moves at all.
func _check_hesitation_splice() -> void:
	var sr := 22050
	_ed._sr = sr
	var pcm := PackedFloat32Array()
	pcm.resize(sr)                 # one second
	pcm.fill(0.5)
	# three words: 0.0-0.3, 0.4-0.6, 0.7-0.95
	var spans: Array = [{"index": 0, "t0": 0.0, "t1": 0.3}, {"index": 1, "t0": 0.4, "t1": 0.6},
		{"index": 2, "t0": 0.7, "t1": 0.95}]
	var r: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 1.0, "before": false}], spans, 1.0, _ed._sr)
	var out: PackedFloat32Array = r["pcm"]
	_ok(absi(out.size() - 2 * sr) <= 1, "the take grew by %d samples, not one second" % (out.size() - sr))
	var cut := int(0.35 * sr)
	_ok(absf(out[cut + sr / 2]) < 1e-6, "the rest is not silence at the gap")
	_ok(absf(out[int(0.2 * sr)] - 0.5) < 1e-6, "audio before the rest changed")
	_ok(absf(out[int(1.5 * sr)] - 0.5) < 1e-6, "audio after the rest did not move by its length")
	var cuts: Array = r["cuts"]
	_ok(is_equal_approx(Splice.shifted(0.3, cuts, 1.0, false), 0.3),
		"the word before the rest moved")
	_ok(is_equal_approx(Splice.shifted(0.4, cuts, 1.0, true), 1.4),
		"the word after the rest did not move by it")
	# a rest before the first word opens the chunk
	var r2: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 0.5, "before": true}], spans, 1.0, _ed._sr)
	_ok(is_equal_approx(Splice.shifted(0.0, r2["cuts"], 1.0, true), 0.5),
		"a leading rest did not push the first word back")
	_ok(absf((r2["pcm"] as PackedFloat32Array)[int(0.25 * sr)]) < 1e-6, "a leading rest is not silence")
	# ...and one after the last word closes it, moving nothing
	var r3: Dictionary = Splice.chunk(pcm, [{"tok": 2, "sec": 0.5, "before": false}], spans, 1.0, _ed._sr)
	_ok(is_equal_approx(Splice.shifted(0.95, r3["cuts"], 1.0, false), 0.95)
			and (r3["pcm"] as PackedFloat32Array).size() == sr + sr / 2,
		"a trailing rest moved a word or was the wrong length")
	# the resample ratio divides the model's clock
	var r4: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 1.0, "before": false}], spans, 2.0, _ed._sr)
	_ok(is_equal_approx(Splice.shifted(0.4, r4["cuts"], 2.0, true), 1.2),
		"the splice ignored the resample ratio")
	# the host's rest wins over the midpoint of two spans (spans touch; the host knows where the quiet is)
	var placed: Array = spans.duplicate(true)
	(placed[0] as Dictionary)["rest"] = 0.37
	(placed[1] as Dictionary)["rest"] = 0.66
	var r5: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 0.5, "before": false},
		{"tok": 2, "sec": 0.5, "before": true}], placed, 1.0, _ed._sr)
	var c5: Array = r5["cuts"]
	_ok(c5.size() == 2 and is_equal_approx(float(c5[0]["t"]), 0.37)
			and is_equal_approx(float(c5[1]["t"]), 0.66),
		"a rest ignored the host's rest point: %s" % [c5])
	# The edges ramp for what is sounding: into a voice at full level the release runs tens of ms (20 ms
	# before the silence it is still well up, 3 ms before nearly gone); an edge already in silence keeps a 2 ms ramp.
	var at := int(0.35 * sr)
	var at20 := absf(out[at - int(0.020 * sr)])
	var at10 := absf(out[at - int(0.010 * sr)])
	_ok(at20 > 0.3 and at20 < 0.45 and at10 > 0.05 and at10 < 0.2,
		"no release into the silence: %.3f / %.3f 20 / 10 ms before it" % [at20, at10])
	_ok(absf(out[at - int(0.003 * sr)]) < 0.05,
		"the release did not reach silence: %.3f 3 ms before it" % absf(out[at - int(0.003 * sr)]))
	var hushed := pcm.duplicate()
	for i in range(int(0.31 * sr), int(0.39 * sr)):
		hushed[i] = 0.0
	var r6: Dictionary = Splice.chunk(hushed, [{"tok": 0, "sec": 0.5, "before": false}],
		spans, 1.0, _ed._sr)
	var o6: PackedFloat32Array = r6["pcm"]
	_ok(o6.slice(0, int(0.31 * sr)) == hushed.slice(0, int(0.31 * sr)),
		"a cut in silence reached into the word before it")


## A hum is held: "Hmm." renders at ~0.2 s and is lengthened by cycling its own pitch periods. The hum
## reaches its target length, the next word moves by what was added, and the stretch is steady (no dips).
func _check_hum_is_held() -> void:
	var chunks: Array = _ed._build_chunks("Hmm. Who looks like they want to speak?")
	var h: Array = (chunks[0] as Dictionary).get("holds", []) if chunks.size() > 0 else []
	_ok(h.size() == 1 and is_equal_approx(float((h[0] as Dictionary).get("hum", 0.0)), 0.75),
		"Hmm. was not marked to be held: %s" % [h])
	var sr := 22050
	_ed._sr = sr
	var pcm := PackedFloat32Array()
	pcm.resize(int(0.6 * sr))
	for i in int(0.2 * sr):
		pcm[i] = 0.5 * sin(TAU * 150.0 * float(i) / float(sr))       # the hum, 0.0-0.2 s
	for i in range(int(0.3 * sr), int(0.6 * sr)):
		pcm[i] = 0.3 * sin(TAU * 220.0 * float(i) / float(sr))       # the next word
	var spans: Array = [{"index": 0, "t0": 0.0, "t1": 0.2}, {"index": 1, "t0": 0.3, "t1": 0.6}]
	var r: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 0.0, "before": false, "hum": 0.75}], spans, 1.0, _ed._sr)
	var o: PackedFloat32Array = r["pcm"]
	var end := Splice.shifted(0.2, r["cuts"], 1.0, false)
	_ok(absf(end - 0.75) < 0.03, "the hum was held to %.3fs, wanted 0.75" % end)
	_ok(absf(Splice.shifted(0.3, r["cuts"], 1.0, true) - (0.3 + end - 0.2)) < 0.002,
		"the next word did not move by what the hum gained")
	# Steady until it starts to fade (settling softer as it is held), and only then does it die away.
	var cut: Dictionary = (r["cuts"] as Array)[0]
	var c0 := float(cut["at"]) / float(sr)
	var fade_at := c0 + Splice.HUM_FADE_FROM * (end - c0)
	var hop := int(0.01 * sr)
	var lo := 1e9
	for f in range(2, int(fade_at * 100.0)):
		var e := 0.0
		for k in hop:
			e += o[f * hop + k] * o[f * hop + k]
		lo = minf(lo, sqrt(e / float(hop)))
	# (it settles softer than its onset and wanders a little, by design: a dip is quieter than both allow)
	_ok(lo > 0.25 * Splice.HUM_SETTLE * (1.0 - Splice.HUM_SHIMMER),
		"the held hum dips before its fade (quietest 10 ms at %.3f of a 0.35 tone)" % lo)
	_check_hum_falls(cut["fill"], sr)
	_check_hum_is_smooth()


## The hum falls: a thinking "hmm" drops in pitch and dies away. The end of the fill is at least two
## semitones under its start and has decayed rather than stopping at full strength.
func _check_hum_falls(fill: PackedFloat32Array, sr: int) -> void:
	var n := int(0.02 * sr)
	var p0: Vector3 = Splice.period_of(fill, 0, n, _ed._sr)
	var p1: Vector3 = Splice.period_of(fill, int(0.8 * float(fill.size())) - n, n, _ed._sr)
	var semis := 12.0 * log(p1.x / maxf(p0.x, 1.0)) / log(2.0)
	_ok(p0.x > 0.0 and p1.x > 0.0 and semis > 2.0,
		"the held hum does not fall (%.1f semitones from its start to 80%% through)" % semis)
	var rms := func(i0: int) -> float:
		var e := 0.0
		for k in n:
			e += fill[i0 + k] * fill[i0 + k]
		return sqrt(e / float(n))
	var head: float = rms.call(0)
	var tail: float = rms.call(fill.size() - n)
	_ok(tail < 0.15 * head, "the held hum stops at %.2f of its level instead of dying away" % (tail / maxf(head, 1e-9)))


## A held hum is smooth on a hum shaped like a rendered one (gliding pitch, harmonics, a loud fry stretch an octave down): no step
## in the fill larger than the hum's own, settled, no loudness flutter past its own wander ([constant Splice.HUM_SHIMMER]), and
## the fill at the hum's pitch rather than the fry's.
func _check_hum_is_smooth() -> void:
	var sr := 22050
	_ed._sr = sr
	var pcm := PackedFloat32Array()
	pcm.resize(int(0.45 * sr))
	var ph := 0.0
	for i in int(0.3 * sr):
		var t := float(i) / float(sr)
		# fry fades in over 0.15-0.17 and out over 0.22-0.24, as a rendered one does
		var fry := clampf(minf((t - 0.15) / 0.02, (0.24 - t) / 0.02), 0.0, 1.0)
		var f0 := lerpf(205.0, 172.0, t / 0.3)
		ph += f0 / float(sr)
		var env := minf(1.0, t / 0.03) * minf(1.0, (0.3 - t) / 0.03)
		var v := 0.0
		for k in range(1, 7):
			v += sin(TAU * float(k) * ph) / float(k)
		# every other period louder and the ones between nearly gone: a subharmonic at f0 / 2
		v *= 1.0 + fry * (0.8 + 1.2 * sin(PI * ph))
		pcm[i] = 0.2 * env * v
	var spans: Array = [{"index": 0, "t0": 0.0, "t1": 0.3}]
	var r: Dictionary = Splice.chunk(pcm, [{"tok": 0, "sec": 0.0, "before": false, "hum": 0.9}], spans, 1.0, _ed._sr)
	var cuts: Array = r["cuts"]
	_ok(cuts.size() == 1 and (cuts[0] as Dictionary).has("fill"), "the gliding hum was not held")
	if cuts.size() != 1 or not (cuts[0] as Dictionary).has("fill"):
		return
	var fill: PackedFloat32Array = cuts[0]["fill"]
	var o: PackedFloat32Array = r["pcm"]
	var s0 := int(cuts[0]["at"])
	var step := func(x: PackedFloat32Array, i0: int, i1: int) -> float:
		var m := 0.0
		for i in range(maxi(1, i0), mini(i1, x.size() - 1)):
			m = maxf(m, absf(x[i + 1] - 2.0 * x[i] + x[i - 1]))
		return m
	var own: float = maxf(step.call(pcm, 0, int(0.15 * sr)), step.call(pcm, int(0.24 * sr), int(0.3 * sr)))
	_ok(s0 < int(0.15 * sr) or s0 >= int(0.24 * sr), "the hum was anchored in its fry (%.3f s)" % (float(s0) / float(sr)))
	var held: float = step.call(o, s0 - 2, s0 + fill.size() + 2)
	_ok(held <= own * 1.05, "the held hum has a step %.4f past the hum's own largest %.4f" % [held, own])
	var hop := int(0.01 * sr)
	var rms := []
	# (once settled, before its fade: it wanders by design, up to its shimmer)
	for i in range(int(Splice.HUM_SETTLE_BY * float(fill.size())), int(Splice.HUM_FADE_FROM * float(fill.size())) - hop, hop):
		var e := 0.0
		for k in hop:
			e += fill[i + k] * fill[i + k]
		rms.append(sqrt(e / float(hop)))
	var mean := 0.0
	for v: Variant in rms:
		mean += v
	mean /= float(rms.size())
	var dev := 0.0
	for v: Variant in rms:
		dev += (v - mean) * (v - mean)
	var flutter := sqrt(dev / float(rms.size())) / maxf(mean, 1e-9)
	_ok(flutter < 0.1 + Splice.HUM_SHIMMER, "the held hum flutters (10 ms loudness varies %.2f of its mean)" % flutter)
	var pc: Vector3 = Splice.period_of(fill, 0, int(0.02 * sr), _ed._sr)
	_ok(pc.x > 0.0 and float(sr) / pc.x > 150.0,
		"the hum was held in its fry (%.0f Hz)" % (float(sr) / maxf(pc.x, 1.0)))


## A time that opens a paragraph is followed by a rest as if the author had marked one: paragraph-opening
## times get the bare hesitation welded after the time; a mid-sentence time gets none; an author's own
## hesitation is not doubled; a reader at 0 Hesitations rests at none of the automatic ones.
func _check_timestamp_pauses() -> void:
	var body := "21:40 The subject has moved.\n\nWe met at 12:30 today.\n\n09:40 <!-- hesitation: 2 --> Arrived early.\n\n7:15 pm Dinner, alone."
	var was: float = float(_ed._cast.hesitation()["bare"])
	_hesitate(Manuscript.NARRATOR, 1.5)
	var bare: float = float(_ed._cast.hesitation()["bare"])
	var kept: Array = _ed._split_speakers(body)
	var holds: Array = _rests(kept)
	_ok(holds.size() == 3, "%d rests for three paragraph-opening times (one authored): %s" % [holds.size(), holds])
	if holds.size() == 3:
		_ok(is_equal_approx(float(holds[0]), bare) and is_equal_approx(float(holds[1]), 2.0)
			and is_equal_approx(float(holds[2]), bare),
			"the rests are not the bare hesitation, the author's own, the bare one: %s" % [holds])
	var text := String((kept[0] as Dictionary)["text"]) if not kept.is_empty() else ""
	_ok(text.contains("21:40" + TextNorm.HOLD_MARK) and text.contains("pm" + TextNorm.HOLD_MARK),
		"the rest is not welded right after the time (and its am/pm)")
	_ok(not text.contains("12:30" + TextNorm.HOLD_MARK), "a time mid-sentence got a rest")
	# a hesitation alone above a heading goes after the `#`s, or "##" is read as a word
	var head: Array = _ed._split_speakers("<!-- speaker: A -->\n<!-- hesitation: 2 -->\n\n## October 13, 2026\n\nText.")
	var ht := String(head[0]["text"]) if not head.is_empty() else ""
	_ok(ht.begins_with("## " + TextNorm.HOLD_MARK), "the rest landed before the heading's #s: %s" % JSON.stringify(ht))
	var said := ""
	for c: Variant in _ed._build_chunks("<!-- speaker: A -->\n<!-- hesitation: 2 -->\n\n## October 13, 2026\n\nText."):
		for w: Variant in (c as Dictionary)["words"]:
			said += String((w as Dictionary)["text"]) + " "
	_ok(not said.contains("#"), "a heading marker was spoken: %s" % said)
	_hesitate(Manuscript.NARRATOR, 0.0)
	var none := _rests(_ed._split_speakers(body))
	_ok(none.size() == 1 and is_equal_approx(float(none[0]), 2.0),
		"a reader at 0 Hesitations kept the automatic rests, or lost the author's own: %s" % [none])
	_hesitate(Manuscript.NARRATOR, was)


## A voice's ink survives the panel capturing the slot (a key the controls do not carry is erased on
## autosave), a hex color not on the Ink list is kept, and it reaches the page as the document's `inks`.
func _check_ink_travels() -> void:
	_ok(String(_ed._cast._merge({"ink": "blue"})["ink"]) == "blue", "the slot schema drops `ink`")
	_ok(String(_ed._cast._merge({})["ink"]) == "", "a voice with no ink is not the default black")
	var i: int = _ed._cast.slot
	var was: Dictionary = (_ed._cast._slots[i] as Dictionary).duplicate()
	_ed._cast._slots[i]["ink"] = "red"
	_ed._cast._apply_slot(i)
	_ed._cast.capture_slot()
	_ok(String(_ed._cast._slots[i]["ink"]) == "red", "capturing the slot lost its ink")
	_ed._cast._slots[i]["ink"] = "#335577"
	_ed._cast._apply_slot(i)
	_ed._cast.capture_slot()
	_ok(String(_ed._cast._slots[i]["ink"]) == "#335577", "a hex ink was replaced on capture")
	var doc: Dictionary = _ed.book_document("text")
	_ok((doc.get("inks", {}) as Dictionary).values().has("#335577"),
		"the ink does not travel with the document: %s" % [doc.get("inks")])
	_ed._cast._slots[i] = was
	_ed._cast._apply_slot(i)


## A word leaned on is sent leaned on: `*never*` reaches the host as `emph` on that token, `**must**` as
## the stronger level; an italic run longer than a stress is typography and is sent plain. The control is
## the plain sentence, whose tokens carry no `emph`.
func _check_stress_reaches_the_voice() -> void:
	_slots(1)
	var emph := func(text: String) -> Dictionary:
		var out := {}
		for c: Variant in _ed._build_chunks(text):
			for t: Variant in (c as Dictionary)["tokens"]:
				var d: Dictionary = t
				if d.has("emph"):
					out[String(d["text"])] = int(d["emph"])
		return out
	var leaned: Dictionary = emph.call("It was *never* about the card. You **must** rest.")
	_ok(int(leaned.get("never", 0)) == 1 and int(leaned.get("must", 0)) == 2 and leaned.size() == 2,
		"stress did not reach the request as marked: %s" % [leaned])
	var plain: Dictionary = emph.call("It was never about the card. You must rest.")
	_ok(plain.is_empty(), "an unmarked sentence sent emphasis: %s" % [plain])
	var long: Dictionary = emph.call("*It was a long time ago. The house was still there.* Then *she* came.")
	_ok(long.size() == 1 and int(long.get("she", 0)) == 1,
		"a long italic run was sent as stress, or the short one after it was not: %s" % [long])


## A delivery mark moves the words of its paragraph, token by token ([DeliveryBank]): eased in over its first syllables, let go
## after its paragraph, the paragraph before it untouched (the control); an unknown word is nothing; what a token carries
## reaches the request.
func _check_delivery_marks() -> void:
	_slots(1)
	_ed._cast._slots[0]["pace"] = 1.0
	_ed._cast._slots[0]["tone"] = 1                      # Warm: the voice's own
	_ed._cast._slots[0]["pause"] = 1.0
	var chunks: Array = _ed._build_chunks("Calm start here.\n\n<!-- delivery: excited -->\nOh wow. This is big. "
		+ "Really big.\n\nBack to calm now. And calmer and calmer, on and on, to the very end.\n\n<!-- delivery: nonsense -->\nStill the voice's own.")
	var rate := {}
	for c: Variant in chunks:
		for t: Variant in (c as Dictionary)["tokens"]:
			rate[String((t as Dictionary)["text"])] = float(((t as Dictionary).get("x", {}) as Dictionary).get("rate", 1.0))
	_ok(float(rate.get("start", 0.0)) == 1.0 and float(rate.get("here", 0.0)) == 1.0,
		"the paragraph before a delivery was moved: %s" % str(rate))
	_ok(1.0 < float(rate.get("oh", 1.0)) and float(rate.get("oh", 1.0)) < float(rate.get("really", 1.0)),
		"a delivery did not ease in over its first syllables: %s" % str(rate))
	_ok(float(rate.get("back", 1.0)) > 1.0 and float(rate.get("back", 1.0)) < float(rate.get("really", 1.0))
		and float(rate.get("end", 0.0)) == 1.0,
		"after its paragraph the delivery did not let go: %s" % str(rate))
	_ok(float(rate.get("still", 0.0)) == 1.0, "an unknown delivery word moved the voice: %s" % str(rate))
	var lit: Dictionary = _ed._request_args(_ed._cast.slot_cfg(0), chunks[3])
	var sent := false
	for t: Variant in lit["tokens"]:
		sent = sent or ((t as Dictionary).has("x") and float(((t as Dictionary)["x"] as Dictionary).get("pitch", 0.0)) > 0.0)
	_ok(sent and not lit.has("lean_semis"), "what a delivery says of a word does not reach the request: %s" % str(lit["tokens"]))
	_ok((DeliveryBank.parse("nonsense words")["unknown"] as Array) == ["nonsense words"]
			and is_equal_approx(float(DeliveryBank.parse("faster faster")["axes"]["rate"]), 2.0 * log(1.15)),
		"an unknown word was not reported, or a word said twice was not twice")
	# A passage that opens on something stripped (an authoring note): the delivery still starts on its own first word.
	var led: Array = _ed._build_chunks("<!-- a note -->\n\nCalm start here.\n\n<!-- delivery: excited -->\nOh wow. This is big.")
	var led_x := {}
	for c: Variant in led:
		for t: Variant in (c as Dictionary)["tokens"]:
			led_x[String((t as Dictionary)["text"])] = (t as Dictionary).has("x")
	_ok(not bool(led_x.get("here", true)) and bool(led_x.get("wow", false)) and bool(led_x.get("big", false)),
		"a delivery marked after a stripped opening did not start on its own first word: %s" % str(led_x))
	# VOLUME is level and effort: louder asks for both and no pitch at all
	var loud: Dictionary = DeliveryBank.parse("louder")
	_ok(float((loud["axes"] as Dictionary).get("volume", 0.0)) > 0.0 and float((loud["axes"] as Dictionary).get("effort", 0.0))
		> 0.0
		and not (loud["axes"] as Dictionary).has("pitch"), "louder moved the pitch, or not the level")
