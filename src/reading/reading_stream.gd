extends RefCounted
class_name ReadingStream

## ReadingStream - the reading on the stream: the sliding window. A chapter is too long to synthesize up front
## (at roughly 4x real time, twenty minutes of narration is five minutes of silence), so the text is planned into
## chunks at sentence boundaries ([ReadingPlan]) and only [constant LOOKAHEAD] of them are ever in flight. The
## first chunk plays while the second is made and each finished one pulls the next in, so first audio arrives in
## seconds and memory stays bounded.
##
## A part of its panel. It holds the reading on the stream - its plan, the requests in
## flight and the takes come back, the one continuous stream and its ring, the take being joined ([ReadingJoin]),
## the live effects chain and the place under the voice - and asks the [ReadingPanel] it is part of for the words,
## a voice's settings, the host and the requests. The panel asks it to play, stop, re-pace and seek, and, for the
## transport, where it is.
##
## What costs a loop over every sample runs on a worker, as the audition's does ([ReadingAudition]): a take's file is
## decoded and kept there ([method _land]), and the queue goes through the room a piece at a time ([method _pump_fx];
## [VoiceFX] is GDScript, a seventh of a second of this thread per second of audio with every dial up). This thread joins
## what comes back and copies finished frames into the ring, so a sentence landing on an empty queue costs it nothing.

## A sentence asked of the host: its chunk, the epoch it was asked in, when, and the key it is kept under ([TakeCache]).
class Asked:
	var idx := 0
	var epoch := 0
	var sent := 0
	var key := ""


## A take on its way to the push: read off the disk by a worker into [member box] ([method _land]), then, once read, queued
## in order ([method _drain_ready]).
class Take:
	var index := 0
	var spans: Array = []
	var phones: Array = []
	var epoch := 0
	var task := -1
	## What the worker reads, written only by it until its task is done: `[the take, its spread, and for one kept, its word
	## timings, its phones and its rate]` ([method _land_kept]).
	var box: Array = [PackedFloat32Array(), PackedFloat32Array(), [], [], 0]
	var pcm := PackedFloat32Array()
	## A sampled line the actor's recordings had nothing to say with, as the panel says it; "" for one said.
	var missed := ""
	## A line the actor never recorded, to be said by the voice's reader ([method _landed]).
	var unsaid := false


## A piece of the queue going through the room on a worker ([method _pump_fx]): its frames, and what the worker writes.
class Piece:
	var n := 0
	var task := -1
	var box: Array = [PackedVector2Array()]


## The [ReadingPanel] this is a part of: everything read through it is something this part is handed.
var panel: ReadingPanel

const LOOKAHEAD := 2           # chunks in flight; 1 would stall at every seam
## Seconds of sound the ring must have to play before a push waits for the bed's worker rather than render the bed itself.
const BED_IN_HAND := 0.25
# ...and a bound on how much finished audio may sit ahead of the playhead. LOOKAHEAD throttles concurrency, not
# depth: without this the whole chapter is decoded and queued within a minute, and a tone or pace change has
# nothing left to affect. It must comfortably exceed the generator's own ring (131071 frames, 5.94 s at 22050),
# or the ring drains while the next chunk is synthesized and playback stalls. The cost is switch latency, which is
# why chunks are single sentences: shallow in time, deep enough in seconds to never starve.
const LOOKAHEAD_SECONDS := 9.0
## Seconds of audio that must be queued before the first sample is heard, when there is no intro to serve as the
## lead. A short opening sentence (1.13 s measured) cannot cover the synthesis of a long second one (14.49 s). It
## is a lower bound on latency-to-first-word, so it is not larger.
const LIVE_PREROLL := 2.5
## The window follows the host. LOOKAHEAD_SECONDS is sized for Piper, which makes a take four to eleven times
## faster than it is heard; Kokoro makes one two to three times faster, so a long sentence could take longer to
## make than the audio ahead of it lasted. So the host's pace is measured from what comes back ([method _measure]:
## seconds taken per estimated second of each chunk) and the window keeps DEPTH_SAFETY times what the next
## LOOKAHEAD chunks will take to make ([method depth]), never less than LOOKAHEAD_SECONDS and never more than
## DEPTH_MOST (the latency a pace or tone change may cost). The lead before the first sample is as long as the
## next chunk will take to make ([method lead_for]). See tests/reading/stream_depth_check.gd.
const DEPTH_SAFETY := 1.5
const DEPTH_MOST := 45.0
## How much voice a paused reading makes ahead of the playhead (seconds, [method _depth_now]): the whole of any reading a show
## makes.
const BUFFER_PAUSED := 900.0
## How much of the queue goes through the room at a time, on a worker (seconds). The chain is stateful, so pieces run in
## order, one at a time; a dial moved while one is there reaches the next ([method dial]).
const FX_PIECE := 0.25

# The plan on the stream ([ReadingPlan])
var chunks: Array = []        # [{tokens, words, ...}] planned up front, cheap
## The take kept, playing whole as the session's audio ([method _play_take]): its wav, "" while the reading is said live.
var take_path := ""
var _rate := 0                  # the rate this reading is at, its first take's: every other is brought to it
var _voice_gain := 1.0          # the voices' gain the last slice ended at ([method ReadingCast.voice_gain])
## What is laid under it, heard beside it.
var under: UnderTake
## ...and it has played to its end: the reading is over ([method ReadingPanel.take_ended]).
var take_done := false
## The reading on the stream no longer matches the panel: the next Play reads it again.
var stale := false
## The reading is up and paused at its top, never yet played ([method cue]): its plan made, its voice made ahead while it waits
## ([constant BUFFER_PAUSED]) and its show standing on the stage, so Play only lets it go.
var cued := false
var _plan_held := false                  # ...the plan Play waits on is a cue's: the reading it starts begins held
## How many times Stop has ended a reading: the panel cues again after each ([method ReadingPanel._cue_tick]).
var stops := 0
## Play is pressed, or the bar has settled on a sentence, and it waits on a plan a worker is making ([method
## ReadingPanel.plan_ahead]): [method planned] carries on. Stop, or a reading begun any other way, lets go of it.
var _planning := false
var _held_ahead := false     # nothing more is said ahead until Play, or the words change ([method hold_ahead])
var _reading_take := false   # a cue waits for its take to be read ([method Spectrum.read_ahead])
var _plan_from := -1                     # ...the sentence a seek waits to read from, -1 for Play from the top
## The outro mark, live: how long the fade is (0 = no mark; where it starts is the join's, [member ReadingJoin.fade_at]).
var _fade_len := 0.0
# The predicted timeline: every chunk has a place on the bar before it is made, and each place moves toward the real one as
# the chunks before it are joined, rather than the bar growing with what has been decoded.
var _chunk_t := PackedFloat32Array()     # chunk -> its estimated start along the reading, s (n + 1): the window's pacing
## The bar's own scale (n + 1): where each chunk starts on the transport, the intro hold before the first and the outro hold
## after the last ([member _bar_outro]). A chunk on the stream spans what was joined of it, the seam before it included; one not
## yet made spans its estimate ([member _est]) times what its voice's joined chunks measured against theirs ([method _ratio]),
## so the length settles toward the real one sentence by sentence.
var _bar_t := PackedFloat32Array()
# chunk -> its estimated span: its words at its voice's pace, its rests, the seam before it
var _est := PackedFloat32Array()
var _real := PackedFloat32Array()        # chunk -> its span as joined (s), -1 not yet
var _bar_outro := 0.0
## What each voice's joined chunks measured against their estimates, `{who: Vector2(real s, estimated s)}`: kept from reading
## to reading as the host's cost is, held to [constant PRIOR_SECONDS] of weight as a reading begins so the new one soon leads.
var _measured := {}
const PRIOR_SECONDS := 60.0
## Live scrubbing, by sentence. A live reading is synthesized a sentence or two ahead, so there is no audio to
## seek within. The transport's rail (through the panel's conductor hooks, [method ReadingPanel.transport_hooks])
## seeks by sentence: its positions are estimated sentence starts, and a seek is Stop + Play from that sentence, a
## fresh reading synthesized from there on. The media start in the state they would be in at that point
## (book_document()["start_words"]). This never seeks a stream; it ends one and starts another.
var _start_chunk := 0
var _start_t := 0.0                      # where on the bar it started, held ([method start_time])
var _seek_k := -1                        # a seek waiting for the bar to settle

# The window: what is asked of the host and what has come back
var _ready_takes: Array[Take] = []   # synthesized and decoded, awaiting the push
var _speakers := PackedStringArray()  # who says each chunk, read once as the reading is planned
var _wide := {}                # chunk index -> the spread of its take, where it was read for both ears (Splice.decode_take)
var _landing: Array[Take] = []       # takes a worker is decoding ([method _land])
var _left: Array = []          # workers on takes no longer wanted, waited for as they finish
var _next_to_request := 0
var _next_to_play := 0
var _in_flight := 0
var _req_chunk := {}           # request id -> its [Asked]
var _epoch := 0                # bumped on a pace change; stale replies are dropped
# the host's seconds per estimated second of a chunk, 0 unmeasured: the host's, kept from reading to reading
var _cost := 0.0
var _unmeasured := false       # the next reply waited on one let go of ([method _let_go]): it says nothing of the cost
var _voices := PackedStringArray()     # who speaks in the plan, each once
var _near_dials: Array = []    # each of their Near dials when the readers' moves were last planned ([method _plan_near])
var _near_from := -1           # ...and the chunk they were planned from, -1 not yet
var _done_ms := 0              # when the host last handed something back (it makes one at a time)

# The one continuous stream
var playback: AudioStreamGeneratorPlayback
var _stream_open := false      # explicit: a null playback must not retry forever
var _pending := PackedFloat32Array()   # decoded samples not yet through the room
var _read := 0                 # cursor into _pending (slicing it per frame would copy the whole queue)
var _through := 0              # frames handed to the room: the clock its marks and the voices over the line are in
var _fx_task: Piece = null     # the one piece going through the room right now
var _dial := {}                # a dial moved while a piece was on the worker, dialed in when it is back
var _wet := PackedVector2Array()       # through the room, waiting for the ring to have room
var _wet_read := 0             # cursor into _wet
var _pushed := 0               # frames handed to the ring, for the played-time clock
# the subtitle clock's base as held, and whether a change of it is doubted ([method Spectrum.steadied])
var _base := 0.0
var _base_doubted := false
var _base_set := false
var _ring_capacity := 0        # measured, never computed - see _drain_ready
var _lead_in := 0.0            # the intro seeded into _pending by plan, in seconds
var _outro_queued := false     # the outro's silence is on the stream (see the drain)
var _end_at := -1              # the frame the show ends at, once its outro is on the stream (-1: not yet, or an outro mark's)
var _fade_done := false        # the outro mark's fade has run out: the reading is cut
var _sub_words: Array = []     # shared BY REFERENCE with the Subtitles overlay
var _sub_phones: Array = []    # ...and the phones, the same way (Subtitles.phones)
## The take being joined ([ReadingJoin]): the frames queued on the stream from its first (the intro's silence
## included), the room's marks - when the room changes, in those frames: the effects chain is stateful across chunk
## boundaries, so a second speaker gets the same chain re-dialed at the frame their first sample is heard
## ([method _fx_admit] consumes them) - where each chunk starts and where the outro mark's fade does. A fresh one
## for every reading.
var _join := ReadingJoin.new()
var _head_body := ""           # the words read, where the show's head is performed ([HeadMarks]); "" where it is not
var _head_bank: Array = []     # the show's head phrases ([HeadBank])
var _head_feel := {}           # how gently the head is performed ([method ReadingPanel.head_feel])
var _head_plan := {}           # the head's plan as the words joined so far time its marks
var _head_words := -1          # how many joined words it was made from

# The live chain: the voice's room, run here rather than in the host
var fx := VoiceFX.new()
var _fx_live_name := ""        # which voice the live chain is currently dialed to

## The place under the voice (a [SoundBed]): the wind, the sea, the rain of where the reading is, mixed in after
## the voice's own effects - live here, and into the exported take by [method ReadingPanel.export_take]. A
## component that knows where its reading is says so through the panel's [member ReadingPanel.bed]; null when none does.
var _env: SoundBed = null
var _env_key := ""             # the place it was made from, to notice the place changing mid-reading
var _env_poll := 0.0


func _init(owner: ReadingPanel) -> void:
	panel = owner
	under = UnderTake.new(owner)


# --- playing, stopping, and reading from part way ---------------------------------------------

## Play: read the script from the top, or, while a reading plays, pause it and carry on. Speak is a toggle while
## a reading plays: Pause, then Resume, from where it was. Reading again from the top is Stop, then Play. [param held] begins
## the reading paused at its top ([method cue]).
func play(held := false) -> void:
	if _planning and _plan_from < 0:
		_plan_held = _plan_held and held      # pressed while a cue's plan is made: the reading it starts plays
		return                      # pressed again while the plan is made: it is coming
	if live():
		if held:
			return
		cued = false
		# (Play has the voice: a test still being made or heard ends, or the reading would wait behind it)
		if Spectrum.paused and panel._test_busy():
			panel._stop_test()
		Spectrum.set_paused(not Spectrum.paused)
		panel._set_status("Paused. Space or ▶ carries on; ■ ends the reading."
			if Spectrum.paused else "Resumed.")
		return
		# The real-time read: in sync mode this is the file as it is on disk right now, so the author can keep writing
		# in their own editor with ghost open beside it. Read once: every read hands the file's settings to the panel.
	var body := panel._reading_body().strip_edges()
		# A take kept for these words in these voices plays as it is, the host asked for nothing
	if not body.is_empty():
		panel._cast.refresh(body)
		if _play_take(panel.kept_take(body), held):
			return
	if not panel.can_say():
		return
	if body.is_empty():
		panel._set_status("Nothing to read yet: write the note's words on its Contents card, then press ▶.")
		return
		# The cast now, not at the next pause in typing: a name written a moment ago must read in its own voice.
	panel._cast.refresh(body)
	if panel._test_busy():
		panel._stop_test()
		# A long script's plan is a pass over every word, so a worker makes it and Play carries on from the top when it
		# is in hand ([method planned]); a short one, or one kept, is planned here.
	if panel.plan_ahead(body):
		_planning = true
		_plan_from = -1
		_plan_held = held
		panel._set_status("Getting the reading ready…" if held else "Planning the reading…")
		return
		# plan is a full teardown: stream closed, queues emptied, pending request ids dropped so replies for the old
		# text are discarded on arrival rather than spliced into the new reading.
	plan(body)
	if chunks.is_empty():
		panel._set_status("Nothing speakable in that text.")
		return
	stale = false
	Director.whole_about = length()
	Spectrum.set_stream_paused(held)
	cued = held
	_sync_speak_buttons()
	panel._set_status(("Getting %d chunk(s) ready to play…%s" if held else "Planned %d chunk(s). Synthesizing the first…%s")
		% [chunks.size(), panel._plan_note])
	_pump()


## The reading put up paused at its top before anyone presses Play ([member cued]): planned, its voice made ahead and its show
## stood on the stage while it waits, so Play starts it at once. Nothing while a reading is on the stream or planned, or the
## voice is not ready. A take kept is read on a worker first, so what puts it up does not read it on the app's thread.
func cue() -> void:
	if has_reading() or playback != null or _planning or _reading_take:
		return
	var take := panel.kept_take(panel._reading_body().strip_edges())
	if not take.is_empty() and not Spectrum.is_ahead(take):
		_reading_take = true
		var stood := panel.is_inside_tree()
		await Spectrum.read_ahead(take)
		_reading_take = false
		# (the note closed meanwhile, or Play pressed)
		if not is_instance_valid(panel) or panel.is_inside_tree() != stood or has_reading() or playback != null or _planning:
			return
	play(true)


## Whether the reading is up at its top and nothing would be ended by Stop: cued, or a cue's plan being made, of the words
## as they stand.
func at_top() -> bool:
	return (cued or (_planning and _plan_held)) and not stale


## What it is making by itself so that Play need not wait ([WarmUp]), "" at rest.
func warming() -> String:
	if _planning:
		return "its script being planned"
	if _reading_take:
		return "the kept take being read"
	if _req_chunk.is_empty() and _landing.is_empty():
		return ""
	return "being said: %d of %d sentences" % [mini(_next_to_request, chunks.size()), chunks.size()]


## Stop, of what it makes by itself: waiting at its top or paused, it says no more ahead until Play; playing, it ends.
func hold_ahead() -> void:
	if live() and not Spectrum.paused:
		stop()
		return
	_held_ahead = true
	yield_host()


## Whether Play waits on a plan being made ([member _planning]).
func planning() -> bool:
	return _planning


## The plan Play waits on is in hand: Play, from the top - the words read again as they stand now, so a script
## written on in the meantime is planned again.
func planned() -> void:
	if not _planning:
		return
	_planning = false
	if _plan_from < 0:
		play(_plan_held)
		return
	_seek_k = _plan_from
	_plan_from = -1
	seek_now()


## The take kept at [param path], played whole: the file a render plays, through the
## session a render opens (its bookend and words its sidecar's), so what is heard and seen is the export's, a seek
## lands at once, paused or not, and the voice host makes nothing. False for no take, or one the owner could not
## play: then the reading is said live.
func _play_take(path: String, held := false) -> bool:
	if path.is_empty() or not panel.begin_take.is_valid():
		return false
	if has_reading() or playback != null:
		_reset_playback()
	if not bool(panel.begin_take.call(path)):
		return false
	if held:
		Spectrum.set_paused(true)
	# (what the show is drawn with is the note as it stands now, never as it stood when the take was made)
	panel.freshen_document()
	take_path = path
	under.of(path)
	take_done = false
	stale = false
	cued = held
	panel._set_status(("The kept take (%s) is ready: ▶ plays it." if held else
		"Playing the kept take (%s): what the export will be, and a seek lands where it is asked.")
		% Clock.text(Spectrum.song_length()))
	return true


## The take kept playing heard from [param path] instead, where it is and held if it is: another version of the same episode,
## as long as it and timed on the same words ([Versions]), so the show goes on.
func swap(path: String) -> void:
	if take_path.is_empty() or not Spectrum.swap(path):
		return
	take_path = path
	under.of(path)
	if panel.subtitles != null and is_instance_valid(panel.subtitles):
		panel.subtitles.call(&"say_again", path)


## Whether there is a reading on the transport: one planned to be said, or a take kept playing.
func has_reading() -> bool:
	return not chunks.is_empty() or not take_path.is_empty()


## Tear the stream down and read again from the top. plan clears the pending request map, so replies still in
## flight for the old voice are dropped on arrival.
func restart() -> void:
	var body := panel._reading_body().strip_edges()
	if body.is_empty():
		return
	panel._cast.refresh(body)
	var held := cued
	plan(body)
	if chunks.is_empty():
		return
	stale = false
	Director.whole_about = length()
	Spectrum.set_stream_paused(held)
	cued = held
	_sync_speak_buttons()
	panel._set_status("Voice changed - reading again from the start…%s" % panel._plan_note)
	_pump()


## Stop: end the reading and hand the stage back (the panel cues it again at its top, [method ReadingPanel._cue_tick]).
## Tearing down the stream is the half the editor cannot do alone: the playback, the Director's attachment to the stage
## and the subtitle overlay belong to the owner, so `end_stream` is wired beside `begin_stream` (see
## main._end_generative_stream).
func stop() -> void:
	if cued and not stale and not _planning:
		return                      # up at its top, never played: already where Stop would leave it
	stops += 1
	if _planning:
		_planning = false
		_plan_from = -1
		_seek_k = -1
		panel._set_status("Stopped. Space or ▶ reads again from the top.")
	if not has_reading() and playback == null:
		return
	Spectrum.set_stream_paused(false)
	_reset_playback()
	if panel.end_stream.is_valid():
		panel.end_stream.call()
	_sync_speak_buttons()
	panel._set_status("Stopped. Space or ▶ reads again from the top.")


## Plan a reading: tear the old one down, then cut the text into chunks.
func plan(body: String) -> void:
	_reset_playback()
		# The intro, seeded here rather than when the stream opens - see the note in _reset_playback's lead-in block.
	_lead_in = maxf(0.0, Director.intro_hold)
	if _lead_in > 0.0:
		_pending.resize(int(_lead_in * float(panel._sr)))
		_join.frames = _pending.size()
	var made := panel._plan_of(body)
	_head_bank = panel.head_bank()
	_head_feel = panel.head_feel()
	_head_body = body if not _head_bank.is_empty() else ""
	_head_plan = {}
	_head_words = -1
	chunks = made["chunks"]
	_speakers = PackedStringArray()
	for c: Variant in chunks:
		var who := String((c as Dictionary).get("speaker", ""))
		_speakers.append(who)
		if not _voices.has(who):
			_voices.append(who)
	_fade_len = float(made["fade"])
	panel._cast.tell_lines(chunks)
	_start_chunk = 0
	Director.part_way = false
	_seek_k = -1
	_chunk_t = ReadingPlan.timeline(chunks)
	_real = PackedFloat32Array()
	_real.resize(chunks.size())
	_real.fill(-1.0)
	_bar_outro = maxf(0.0, Director.outro_hold)
	for who: Variant in _measured:
		var m: Vector2 = _measured[who]
		if m.y > PRIOR_SECONDS:
			_measured[who] = m * (PRIOR_SECONDS / m.y)
	_estimate()


## Every piece of state a reading owns, put back. Split out of [method plan] so that stopping and re-planning
## cannot drift apart. The pending request map matters most: what the host has still to make of it is taken out of its
## line ([method _let_go]), and the reply to the one being made is discarded on arrival. The host's measured pace stays.
func _reset_playback() -> void:
	_planning = false
	_plan_from = -1
	_plan_held = false
	_held_ahead = false
	cued = false
	chunks = []
	_speakers = PackedStringArray()
	take_path = ""
	under.stop()
	take_done = false
	_ready_takes = []
	_wide = {}
	_let_go()
	_epoch += 1                 # its takes are files of its own: the one being made for the last writes elsewhere
	_next_to_request = 0
	_next_to_play = 0
	_voices = PackedStringArray()
	_near_dials = []
	_near_from = -1
	_done_ms = 0
	_stream_open = false
	playback = null
	_pushed = 0
	_base_set = false
	_ring_capacity = 0
	_pending = PackedFloat32Array()
	_read = 0
		# The chain is the next reading's too, so a piece on the worker is waited for (a fraction of a second, as the
		# audition's Stop does) and the dial that waited on it goes in; a take being decoded is left to finish.
	if _fx_task != null:
		WorkerThreadPool.wait_for_task_completion(_fx_task.task)
	_fx_task = null
	if not _dial.is_empty():
		Delivery.apply_fx(fx, _dial)
	_dial = {}
	for l: Take in _landing:
		_left.append(l.task)
	_landing = []
	_wet = PackedVector2Array()
	_wet_read = 0
	_through = 0
	_fx_live_name = ""
		# The intro silence belongs to a reading that is starting, so it is seeded in plan and only cleared here. The
		# join's frames are the clock every word span and seam is measured against, so starting them at the end of that
		# silence offsets the whole reading, subtitles included. Inserting it later would put it after the first sentence.
	_lead_in = 0.0
	_close_environment()
	_outro_queued = false
	_end_at = -1
	_fade_done = false
	Director.live_fade = 1.0
	_sub_words.clear()          # cleared in place: Subtitles holds this by reference
	_sub_phones.clear()
	_rate = 0
	_join = ReadingJoin.new(panel._sr, _sub_words)
	_join.phones = _sub_phones


## Play and Stop, from one place: two buttons whose enabled state is set at several points would disagree.
func _sync_speak_buttons() -> void:
	if not has_reading():
		stale = false


## Read from sentence [param k]: Stop, then Play from there. The old stream is ended (the voice stops at once and
## the stage is handed back), then a fresh reading is planned and requested from [param k] on, with no intro. The
## media start where it starts ([method start_words]). Where the words have changed since the plan in hand was made,
## a worker plans them first and this is asked again when it has ([method planned]).
func speak_from(k: int) -> void:
	_seek_k = -1
	if not panel.can_say():
		panel._set_status("The voice is not ready yet - wait for it, then scrub.")
		return
	var body := panel._reading_body().strip_edges()
	if body.is_empty():
		return
	panel._cast.refresh(body)
		# Words written since the plan in hand was made are planned by a worker, as Play's are: the reading on the stream
		# plays on, the bar waiting where it was put, and [method planned] reads from there.
	if panel.plan_ahead(body):
		_planning = true
		_plan_from = k
		_seek_k = k
		panel._set_status("Planning the reading…")
		return
	if has_reading() or playback != null:
		Spectrum.set_stream_paused(false)
		_reset_playback()
		if panel.end_stream.is_valid():
			panel.end_stream.call()
	if panel._test_busy():
		panel._stop_test()
	plan(body)
	if chunks.is_empty():
		panel._set_status("Nothing speakable in that text.")
		return
	k = _start_at(k)
	stale = false
	Spectrum.set_stream_paused(false)
	_sync_speak_buttons()
	panel._set_status("Reading from sentence %d of %d…%s" % [k + 1, chunks.size(), panel._plan_note])
	_pump()


## A planned reading made to start at chunk [param k]: requested and played from there, with no
## intro. Returns the chunk it will start at.
func _start_at(k: int) -> int:
	k = clampi(k, 0, maxi(0, chunks.size() - 1))
	_start_chunk = k
	_start_t = _bar_t[k] if k > 0 and k < _bar_t.size() else 0.0
	Director.part_way = k > 0
	Director.part_from = _start_t
	Director.whole_about = length()
	if k > 0:
		_pending = PackedFloat32Array()
		_read = 0
		_lead_in = 0.0
		_join.frames = 0
		_next_to_request = k
		_next_to_play = k
	return k


## About where those words are ([method ReadingPlan.start_index]) - -1 for a reading from the top.
func start_index() -> int:
	return ReadingPlan.start_index(chunks, _start_chunk)


## How far into the reading it starts (seconds, the scrub bar's estimated scale, as it stood when the reading started there) - 0
## from the top: what a format keeping the reading's own time (a clock on the table, a head performed on the whole reading's
## clock) is set to. Held for the reading: the bar's estimates move as its sentences join.
func start_time() -> float:
	return _start_t if _start_chunk > 0 else 0.0


## Where a reading started part way begins, as [method HeadMarks.plan] takes it: `{words, index, time}`; {} from the top.
func _start_of() -> Dictionary:
	return {"words": start_words(), "index": start_index(), "time": start_time()} if _start_chunk > 0 else {}


## The first words of the chunk a reading starts at, normalized ([method ReadingPlan.start_words]) -
## how a format finds its place. Empty for a reading from the top.
func start_words() -> PackedStringArray:
	return ReadingPlan.start_words(chunks, _start_chunk)


## A reading that is still going: planned, and not yet played out to the end. A generated stream never announces
## its end, so "every chunk played and the buffer drained" is the end, and then Play reads again from the top.
func live() -> bool:
	if not take_path.is_empty():
		return not take_done and Spectrum.has_audio()
	if chunks.is_empty():
		return false
	if _next_to_play < chunks.size() or _pending.size() > _read or playback == null:
		return true
	if _fx_task != null or _wet.size() > _wet_read:
		return true
	return _ring_capacity - int(playback.get_frames_available()) > 256


## What Play does now, in a word - for the status line and the tests. The transport draws its
## own button from the conductor's `playing`.
func play_label() -> String:
	var label := "Play"
	if live():
		label = "Resume" if Spectrum.paused else "Pause"
	return label + (" ●" if stale and has_reading() else "")


## The reading on the stream no longer matches the panel: the same dot the text box raises, since the cast changed
## under what is playing.
func mark_stale() -> void:
	if has_reading():
		stale = true


## Re-generate everything not yet committed to the stream, at the new pace. Audio already pushed, and audio decoded
## and waiting in _pending, is finished: its subtitles are placed and the join has moved past it. Everything from
## the next un-drained chunk onward is thrown away and re-requested, so the new pace lands within a chunk or two.
func repace() -> void:
	if not take_path.is_empty():
		stale = true                # a take kept is as it was said: Stop, then Play, says it live
		return
	if chunks.is_empty() or _next_to_play >= chunks.size():
		return
	_epoch += 1                     # in-flight replies from the old pace are now stale
	_ready_takes.clear()
	_wide.clear()
	_let_go()
	_next_to_request = _next_to_play
	_estimate()
	panel._set_status("%s at pace %.2fx, pause %.2fx - regenerating from chunk %d…"
		% [panel._cast.tab_name(), float(panel._cast.slot_cfg(panel._cast.slot)["pace"]),
			Delivery.pause_scale_of(panel._cast.slot_cfg(panel._cast.slot)), _next_to_play + 1])
	_pump()


# --- the scrub --------------------------------------------------------------------------------
# Seeking a live generator is not offered. A generator's ring cannot be cleared while playback is active, so every
# seek had to stop and restart the stream, and repeated restarts left the voice doubling; and the Director is a
# simulation, not a function of time (its scene choice and hold schedule evolve from the events it has seen), so a
# seek would show the scene that happens to be up rather than the one the export will have. To inspect a moment
# of the export, render the take and open the file: a file boot is seekable for real (see Spectrum.seek) and
# replays the same deterministic show from the same seed. `--scene <name>` inspects one scene.

## The scrub bar's length: the whole reading, the intro and outro holds included - what is joined as it is, the rest
## estimated ([member _bar_t]).
func length() -> float:
	if not take_path.is_empty():
		return Spectrum.song_length()
	return _bar_t[_bar_t.size() - 1] + _bar_outro if not _bar_t.is_empty() else 0.0


## The scrub bar's position: where a waiting seek is going, else how much of the stream has been heard, from where on
## the bar the reading started (the intro's first frame for one from the top, so the bar moves through the intro).
func position() -> float:
	if not take_path.is_empty():
		return Spectrum.current.time - Spectrum.stepped
	var n := _bar_t.size() - 1
	if n <= 0:
		return 0.0
	if _seek_k >= 0:
		return _bar_t[clampi(_seek_k, 0, n)]
	var from := _bar_t[clampi(_start_chunk, 0, n)] if _start_chunk > 0 else 0.0
	if playback == null or _ring_capacity <= 0:
		return from
	var heard := _pushed - maxi(0, _ring_capacity - int(playback.get_frames_available()))
	return minf(from + float(maxi(heard, 0)) / float(maxi(panel._sr, 1)), length())


## The scrub bar asks to go to [param t] (seconds on the bar): remember the sentence there and
## restart from it once the bar settles.
func seek(t: float) -> void:
	if not take_path.is_empty():
		take_done = false
		Spectrum.seek_file(t)
		return
	var k := 0
	for i in _bar_t.size() - 1:
		if _bar_t[i] <= t:
			k = i
	_seek_k = k
	if panel._seek_timer != null and panel._seek_timer.is_inside_tree():
		panel._seek_timer.start()


## Every chunk's estimated span ([member _est]): its words and rests ([method ReadingPlan.timeline]) at its voice's pace, and
## the seam the join rests before it ([method Delivery.gap_before], the voice's Pause and the Turn dial in it) - then the bar.
## A loop over the chunks, never their samples.
func _estimate() -> void:
	var n := chunks.size()
	_est = PackedFloat32Array()
	_est.resize(n)
	var cfgs := {}
	var turn := panel._cast.turn_scale()
	for k in n:
		var who := String((chunks[k] as Dictionary).get("speaker", ""))
		if not cfgs.has(who):
			cfgs[who] = panel._cast.cfg_of(who)
		var cfg: Dictionary = cfgs[who]
		var pace := 1.0
		if cfg.has("pace") and cfg.has("tone"):
			pace = maxf(float(cfg["pace"]) * float(Delivery.preset_of(cfg).get("pace", 1.0)), 0.1)
		var said := (_chunk_t[k + 1] - _chunk_t[k]) / pace if k + 1 < _chunk_t.size() else 0.2
		_est[k] = said + (Delivery.gap_before(chunks, k, cfg, turn) if k > 0 and cfg.has("pace") else 0.0)
	_rebar()


## Chunk [param k] joined onto the stream, [param secs] of it with the seam before it: its span on the bar, and what its
## voice measures against the estimate - a chunk over another's words adds only what runs past them, so it says nothing of it.
func _joined(k: int, secs: float) -> void:
	if k < 0 or k >= _real.size():
		return
	_real[k] = secs
	var ch: Dictionary = chunks[k] if k < chunks.size() else {}
	if k < _est.size() and _est[k] > 0.0 and not ReadingJoin.overlaps(ch):
		var who := String(ch.get("speaker", ""))
		_measured[who] = (_measured.get(who, Vector2.ZERO) as Vector2) + Vector2(secs, _est[k])
	_rebar()


## What [param who]'s estimates are worth: their joined chunks' seconds over their estimated ones, every voice's together
## for one not heard yet, 1 before anything is.
func _ratio(who: String) -> float:
	var m: Vector2 = _measured.get(who, Vector2.ZERO)
	if m.y >= 1.0:
		return m.x / m.y
	var all := Vector2.ZERO
	for v: Variant in _measured.values():
		all += v as Vector2
	return all.x / all.y if all.y >= 1.0 else 1.0


## The bar laid again ([member _bar_t]): the intro hold first, then each chunk's span, joined or estimated.
func _rebar() -> void:
	var n := mini(chunks.size(), _est.size())
	_bar_t = PackedFloat32Array()
	_bar_t.resize(n + 1)
	var ratios := {}
	var at := maxf(0.0, Director.intro_hold)
	for k in n:
		_bar_t[k] = at
		if k < _real.size() and _real[k] >= 0.0:
			at += _real[k]
		else:
			var who := String((chunks[k] as Dictionary).get("speaker", ""))
			if not ratios.has(who):
				ratios[who] = _ratio(who)
			at += _est[k] * float(ratios[who])
	_bar_t[n] = at


## The bar has settled: read from the sentence a seek waits on. A seek while paused stays paused:
## the voice is made from there while nobody listens, and plays on Play.
func seek_now() -> void:
	var k := _seek_k
	if k >= 0:
		var hold := Spectrum.paused
		# (its take kept since it began: played from there, as every seek after it)
		var body := panel._reading_body().strip_edges()
		panel._cast.refresh(body)
		var t := _bar_t[k] if k < _bar_t.size() else 0.0
		if _play_take(panel.kept_take(body), hold):
			cued = false
			_seek_k = -1
			Spectrum.seek_file(t)
			return
		speak_from(k)
		if hold:
			Spectrum.set_stream_paused(true)


# --- the window: what is asked of the host ----------------------------------------------------

## How far ahead of the playhead the voice is made (seconds): what is decoded and waiting, the ring's too - and,
## once the last sentence is made, to the end ([method ReadingPanel.transport_hooks]'s `ahead`).
func ahead() -> float:
	if not take_path.is_empty():
		return INF
	if _next_to_play >= chunks.size() and _outro_queued:
		return INF
	return _buffered_seconds()


## How much finished audio is waiting to be heard: decoded but not yet pushed (in the queue, in the room or past it),
## plus whatever is in the ring.
func _buffered_seconds() -> float:
	var queued := 0
	if playback != null and _ring_capacity > 0:
		queued = maxi(0, _ring_capacity - int(playback.get_frames_available()))
	var in_room := (_fx_task.n if _fx_task != null else 0) + _wet.size() - _wet_read
	return float(maxi(_pending.size() - _read, 0) + in_room + queued) / float(maxi(panel._sr, 1))


## Seconds of voice made but waiting on a sentence before it ([method _drain_ready]): not audio the playhead can reach
## yet, but made, so the window counts it. Uncounted, a run of sentences kept ([TakeCache]) behind one the host has still
## to make is pulled in whole, and lands at once when that one does.
func _ready_seconds() -> float:
	var n := 0
	for t: Take in _ready_takes:
		n += t.pcm.size()
	return float(n) / float(maxi(panel._sr, 1))


## Let go of every request the host still has of this reading's ([method VoiceHost.cancel]): the host makes one at a time,
## in order, so those in its line are taken out and never made, and the sentence asked next waits at most on the one being
## made, never on a line of sentences nobody will hear. That one's reply is dropped on arrival ([method owns]); the first
## reply after it waited on it too, so it is not measured ([method _measure]).
func _let_go() -> void:
	var ids := _req_chunk.keys()
	_req_chunk = {}
	_in_flight = 0
	if ids.is_empty():
		return
	_unmeasured = true
	if panel._host != null and panel._host.is_up():
		panel._host.cancel(ids)


## Something heard as it is made wants the host (Test, the Lab's Sing): what this reading has in the host's line is let
## go and asked again from its first, so that waits on at most the sentence being made. A reading paused makes voice
## ahead ([constant BUFFER_PAUSED]); left in line, its sentences would go before every one of Test's.
func yield_host() -> void:
	if _req_chunk.is_empty():
		return
	var first := chunks.size()
	for id: Variant in _req_chunk:
		first = mini(first, (_req_chunk[id] as Asked).idx)
	_let_go()
	_next_to_request = mini(_next_to_request, first)
	# a later sentence already in, from the take cache, comes in again when asked
	for i in range(_ready_takes.size() - 1, -1, -1):
		if _ready_takes[i].index >= first:
			_ready_takes.remove_at(i)
	for l: Take in _landing:
		if l.index >= first:
			l.epoch = -1


## Keep LOOKAHEAD chunks in flight and start playback as soon as the chunk we are waiting for exists. Nothing is asked
## while Test plays: it has the host ([method yield_host]).
func _pump() -> void:
	if (panel._cast.voice_meta.is_empty() and not panel.nobody_speaks()) or panel._test_busy():
		return
	if _held_ahead:
		if Spectrum.paused:
			return
		_held_ahead = false
	var at_rest := _req_chunk.is_empty()
		# The intro is not lookahead: it is seeded as silence before anything is requested, so counting it would let an
		# Intro of LOOKAHEAD_SECONDS or more look like a full buffer and nothing would be requested. Only the speech
		# queued counts; the intro still to be pushed is taken off.
	var intro_left := maxf(0.0, _lead_in - float(_pushed) / float(maxi(panel._sr, 1)))
	var planned := false
		# A take being decoded is in the window as one the host is making is: it is not in the queue yet
	while _in_flight + _landing.size() < LOOKAHEAD and _next_to_request < chunks.size() \
			and _buffered_seconds() + _ready_seconds() - intro_left < _depth_now():
		var idx := _next_to_request
		if not planned:
			planned = true
			_plan_near(idx)
		_next_to_request += 1
		var s := panel._cast.cfg_of(_speaker(idx))
		var args: Dictionary = panel._request_args(s, chunks[idx])
		var key: String = panel.take_key(s, args)
				# A sentence said before ([TakeCache]) lands as the host's reply would - no host asked - read by the worker where
				# it is kept, its reply with it: nothing of it is read on this thread
		# a speaker the Voice card's Actor samples says the line in that actor's own recording ([SampledTake])
		if not _land_sampled(s, idx):
			_ask_said(s, idx, args, key)
	if at_rest and not _req_chunk.is_empty():
		WorkWatch.moved()


## Chunk [param idx] said by the voice of settings [param s]: as it is kept under [param key], else asked of the host with [param
## args].
func _ask_said(s: Dictionary, idx: int, args: Dictionary, key: String) -> void:
	if TakeCache.has(key):
		_land_kept(key, idx)
		return
	_in_flight += 1
	var id := panel._host.request("", panel._cast.voice_id_of(s),
		ReadingPanel.TAKE_DIR + "/chunk_%d_%d.wav" % [idx, _epoch], args, null)
	var asked := Asked.new()
	asked.idx = idx
	asked.epoch = _epoch
	asked.sent = Time.get_ticks_msec()
	asked.key = key
	_req_chunk[id] = asked


## Where each reader is from chunk [param from] on ([method ReadingPanel._plan_near]), each voice's Near dial as it is
## now: planned again only when a dial has moved or the reading is asked from further back. The plan is a pass over
## every word of the reading, and the pump asks at every sentence.
func _plan_near(from: int) -> void:
	var dials: Array = []
	for who in _voices:
		dials.append(float(panel._cast.cfg_of(who)["near"]))
	if dials == _near_dials and _near_from >= 0 and from >= _near_from:
		return
	_near_from = from if dials != _near_dials or _near_from < 0 else mini(_near_from, from)
	_near_dials = dials
	panel._plan_near(chunks, from)


## How deep the window is now: [method depth] over the chunks the pump would ask for next - and, while the reading
## is paused, [constant BUFFER_PAUSED]: the voice goes on being made while nobody listens, so what follows plays with
## the host idle and the transport shows it buffered. What is made stays made: playing on, the window is as deep as
## it was, and the host is asked again only as the made voice runs down to it.
func _depth_now() -> float:
	if Spectrum.paused:
		return BUFFER_PAUSED
	var up := PackedFloat32Array()
	for k in range(_next_to_request, mini(_next_to_request + LOOKAHEAD, _chunk_t.size() - 1)):
		up.append(_chunk_t[k + 1] - _chunk_t[k])
	return depth(_cost, up)


## Seconds of audio the window keeps ahead of the playhead: DEPTH_SAFETY times what the chunks [param upcoming]
## (their estimated seconds) will take to make at [param cost], held between LOOKAHEAD_SECONDS and DEPTH_MOST.
## Unmeasured ([param cost] 0), LOOKAHEAD_SECONDS.
static func depth(cost: float, upcoming: PackedFloat32Array) -> float:
	var make := 0.0
	for s in upcoming:
		make += s
	return clampf(DEPTH_SAFETY * cost * make, LOOKAHEAD_SECONDS, DEPTH_MOST)


## The host's cost after one more chunk was seen to cost [param seen]: believed at once when it rises (a busy
## machine starves the stream the first time), let go of slowly when it falls.
static func cost_after(cost: float, seen: float) -> float:
	if cost <= 0.0:
		return seen
	return lerpf(cost, seen, 0.5 if seen > cost else 0.2)


## A reply came back: what it cost the host, from when the host could start on it (when it was asked, or when the
## reply before it came back, whichever is later - the host makes one at a time) to now, per estimated second of
## its chunk. A reply from before a re-pace frees the host all the same, but says nothing about the cost.
func _measure(meta: Asked) -> void:
	var now := Time.get_ticks_msec()
	var began := maxi(meta.sent, _done_ms)
	_done_ms = now
	if _unmeasured:
		_unmeasured = false
		return
	var k := meta.idx
	if meta.epoch != _epoch or k < 0 or k + 1 >= _chunk_t.size():
		return
	var est := _chunk_t[k + 1] - _chunk_t[k]
	if est >= 0.5:
		_cost = cost_after(_cost, float(now - began) / 1000.0 / est)


## The lead the stream waits for before its first sample, beyond its own floor: as long as the next
## chunk to be heard will take to make. 0 until the host's cost is known.
func _make_next() -> float:
	if _next_to_play + 1 >= _chunk_t.size():
		return 0.0
	return lead_for(_cost, _chunk_t[_next_to_play + 1] - _chunk_t[_next_to_play])


## How long a chunk of [param next_len] estimated seconds will take a host of [param cost] to make
## (at most DEPTH_MOST): what the audio ahead of the first sample must cover. 0 at an unknown cost.
static func lead_for(cost: float, next_len: float) -> float:
	return minf(DEPTH_MOST, maxf(0.0, cost) * next_len)


## Whether the host's reply [param id] is a chunk of the reading on the stream - or one it asked for
## before a re-pace or a jump, which is dropped on arrival.
func owns(id: int) -> bool:
	return _req_chunk.has(id)


## A chunk the reading asked for came back: decoded on a worker ([method _land]), then into the queue, in order
## ([method _drain_ready]).
func arrived(id: int, result: Dictionary) -> void:
	var meta: Asked = _req_chunk[id]
	_req_chunk.erase(id)
	_measure(meta)
		# The slot is freed whether or not the result is wanted, before the epoch check: a reply this reading still
		# owns held a slot. One let go of ([method _let_go]) is no longer owned and never reaches here.
	_in_flight = maxi(0, _in_flight - 1)
	if meta.epoch != _epoch:
				# Superseded by a pace change or a jump. Nothing to keep, but the pump may now have room.
		_pump()
		return
	var idx := meta.idx

	var wav := String(result.get("wav", ""))
	if wav.is_empty():
		panel._set_status("The host returned no audio.")
		_pass_over(idx)
		_pump()
		return
	var from := int(result.get("sample_rate", panel._sr))
	_rate = from if _rate <= 0 else _rate
	panel._sr = _rate
	# ...kept, so it is never asked for again ([TakeCache]): the worker's own copy of the reply, written as it reads the take
	var key := meta.key if Settings.keeps_made() else ""
	_land(wav, idx, result.get("tokens", []), result.get("phones", []), key,
		result.duplicate(true) if not key.is_empty() else {}, from)
	_pump()


## A request the host could not make: its slot in the window is free again.
func failed() -> void:
	_in_flight = maxi(0, _in_flight - 1)


## The host could not make reply [param id]'s chunk ([signal VoiceHost.refused]; its slot freed by [method failed]): passed
## over, unheard, so the reading goes on past it.
func refused(id: int) -> void:
	var meta: Asked = _req_chunk.get(id)
	if meta == null:
		return
	_req_chunk.erase(id)
	if meta.epoch == _epoch:
		_pass_over(meta.idx)
	_pump()


## Chunk [param idx] in the queue with nothing to hear: the takes after it are joined in order ([method _drain_ready])
## and none waits for a take that will never come.
func _pass_over(idx: int) -> void:
	var take := Take.new()
	take.index = idx
	take.epoch = _epoch
	_ready_takes.append(take)
	_drain_ready()


## Chunk [param idx]'s take at [param wav], read on a worker: decoded ([method Splice.decode_wav], a loop over every
## sample) and, under a [param key], kept with the host's [param reply] ([method TakeCache.put], which lists the cache).
## [method _landed] takes it from there.
func _land(wav: String, idx: int, spans: Array, phones: Array, key := "", reply := {}, from := 0) -> void:
	var take := Take.new()
	take.index = idx
	take.spans = spans
	take.phones = phones
	take.epoch = _epoch
	var box := take.box
	var s := panel._cast.cfg_of(_speaker(idx))
	var rate := panel._sr
	var ch: Dictionary = chunks[idx]
	var read := func() -> void:
		if not key.is_empty():
			TakeCache.put(key, wav, reply)
		var got := Splice.decode_take(wav)
		SampledTake.at_rate(got, from, rate)
		AutoTune.onto(got, rate, ch, spans, phones)
		SampledTake.placed(got, rate, s, false)
		box[0] = got[0]
		box[1] = got[1]
	take.task = WorkerThreadPool.add_task(read, true, "a reading's take")
	_landing.append(take)


## Chunk [param idx]'s take kept under [param key] ([TakeCache]), read on a worker with the reply it was kept with: its word and
## phone timings and its rate come back with its audio ([method _landed]).
func _land_kept(key: String, idx: int) -> void:
	var take := Take.new()
	take.index = idx
	take.epoch = _epoch
	var box := take.box
	var s := panel._cast.cfg_of(_speaker(idx))
	var to := _rate
	var ch: Dictionary = chunks[idx]
	var read := func() -> void:
		var found := TakeCache.find(key)
		var out: Dictionary = found.get("out", {})
		box[2] = out.get("tokens", [])
		box[3] = out.get("phones", [])
		box[4] = int(out.get("sample_rate", 0))
		var got := Splice.decode_take(String(found.get("wav", "")))
		if to > 0 and int(box[4]) > 0:
			SampledTake.at_rate(got, box[4], to)
			box[4] = to
		AutoTune.onto(got, box[4], ch, box[2], box[3])
		SampledTake.placed(got, box[4], s, false)
		box[0] = got[0]
		box[1] = got[1]
	take.task = WorkerThreadPool.add_task(read, true, "a reading's kept take")
	_landing.append(take)


## Chunk [param idx] said by the actor speaker [param s] samples, in their own recording, read on a worker as a kept take is:
## false where it samples none. A line the bank has no words for is said by the voice's reader once that is known ([method
## _landed]) where its Other lines are said ([constant SampledTake.GAPS]), else silence as long as the words would take, and says
## so.
func _land_sampled(s: Dictionary, idx: int) -> bool:
	var actor := String(s.get("actor", ""))
	var ch: Dictionary = chunks[idx]
	if actor.is_empty() or ch.has("still"):
		return false
	var take := Take.new()
	take.index = idx
	take.epoch = _epoch
	var box := take.box
	var rate := _rate if _rate > 0 else panel._sr
	var n := (ch.get("tokens", []) as Array).size()
	var text := SampledTake.text_of(ch)
	var said := SampledTake.words_of(ch)
	var said_else := not String(s.get("gaps", "")).is_empty()
	var read := func() -> void:
		var line := SampledTake.said_for(s, text)
		var got := SampledTake.made(line, said, rate) if not line.is_empty() else [PackedFloat32Array(), PackedFloat32Array(), []]
		if (got[0] as PackedFloat32Array).is_empty() and said_else:
			take.unsaid = true
			return
		AutoTune.onto(got, rate, ch, got[2], [])
		SampledTake.placed(got, rate, s, true)
		if (got[0] as PackedFloat32Array).is_empty():
			take.missed = ("%s has no recording of \"%s\": silent here. Write the line from %s's own (the Dex, Voices)."
				% [actor, text, actor]) if line.is_empty() else \
				("%s's line for \"%s\" has no sound here (its stream is not kept): silent." % [actor, text])
			push_warning("ghost: SampledTake - " + take.missed)
			var quiet := PackedFloat32Array()
			quiet.resize(int(rate * 0.35 * maxi(n, 1)))
			got[0] = quiet
		box[0] = got[0]
		box[1] = got[1]
		box[2] = got[2]
		box[3] = []
		box[4] = rate
	take.task = WorkerThreadPool.add_task(read, true, "a reading's sampled line")
	_landing.append(take)
	return true


## Every take a worker has finished reading, into the queue in order ([method _drain_ready]) - one asked for before a
## re-pace is dropped - and every worker left behind by a Stop, waited for now it is done.
func _landed() -> void:
	for k in range(_left.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(int(_left[k])):
			WorkerThreadPool.wait_for_task_completion(int(_left[k]))
			_left.remove_at(k)
	var any := false
	var i := 0
	while i < _landing.size():
		var l := _landing[i]
		if not WorkerThreadPool.is_task_completed(l.task):
			i += 1
			continue
		WorkerThreadPool.wait_for_task_completion(l.task)
		_landing.remove_at(i)
		if l.epoch != _epoch:
			continue
		if l.unsaid:
			var s := panel._cast.cfg_of(_speaker(l.index))
			var args: Dictionary = panel._request_args(s, chunks[l.index])
			_ask_said(s, l.index, args, panel.take_key(s, args))
			continue
		l.pcm = l.box[0]
		if not l.missed.is_empty():
			panel.status(l.missed)
		var rate: int = l.box[4]
		if rate > 0:
			_rate = rate if _rate <= 0 else _rate
			if rate != _rate:
				# (read before the reading's rate was known)
				SampledTake.at_rate(l.box, rate, _rate)
				l.pcm = l.box[0]
			panel._sr = _rate
			l.spans = l.box[2]
			l.phones = l.box[3]
		var wide: PackedFloat32Array = l.box[1]
		if not wide.is_empty():
			_wide[l.index] = wide
		_ready_takes.append(l)
		any = true
	if any:
		_drain_ready()
		_pump()


## Who says chunk [param idx], "" past the plan.
func _speaker(idx: int) -> String:
	return _speakers[idx] if idx >= 0 and idx < _speakers.size() else ""


## The chunks whose takes are read and waiting ([method ReadingJoin.overlaps_ready]).
func _ready_indices() -> PackedInt32Array:
	var out := PackedInt32Array()
	for t: Take in _ready_takes:
		out.append(t.index)
	return out


# --- the take: joined in order ----------------------------------------------------------------

## Append every chunk that is ready and next in order to the one stream. Out-of-order arrivals wait: audio goes
## out in the order it was written.
func _drain_ready() -> void:
	while true:
		if _fade_done:
			return                   # the outro mark's fade has run out: the reading is over
		var found := -1
		for i in _ready_takes.size():
			if _ready_takes[i].index == _next_to_play:
				found = i
				break
		if found < 0:
			return
				# ...and whatever comes in over it is in hand (next/tabletop.md): once a chunk is on the stream its frames are
				# gone, and a voice arriving late for them has nowhere to go
		if not ReadingJoin.overlaps_ready(chunks, _next_to_play, _ready_indices()):
			return
		var take := _ready_takes[found]
		_ready_takes.remove_at(found)
		var idx := take.index
		_next_to_play += 1

		var pcm := take.pcm
		if pcm.is_empty() or idx < 0 or idx >= chunks.size():
			continue
		var who := _speaker(idx)
				# One join, the export's too ([ReadingJoin]): the seam, the hesitations spliced in, the words in stream time
				# and where the fade starts. The room's marks are scheduled, never dialed here: this runs when a chunk is
				# decoded, seconds ahead of when it is heard, so the marks carry their frames and [method tick] dials each
				# as the push reaches it.
		_join.sr = panel._sr
		var before := _join.frames
		_pending.append_array(_join.add(chunks, idx, pcm, take.spans, panel._cast.cfg_of(who),
			panel._cast.turn_scale(),
			take.phones, _wide.get(idx, PackedFloat32Array())))
		_wide.erase(idx)
				# ...and the reading ends where the fade does: the rest of this chunk, and every chunk after it, is never heard
		var end := _join.fade_end(_fade_len)
		if end >= 0 and _join.frames >= end:
			_pending.resize(_pending.size() - _join.end_at(end))
			_fade_done = true
			_outro_queued = true
			chunks = chunks.slice(0, _next_to_play)
			_bar_outro = 0.0
		_joined(idx, float(maxi(_join.frames - before, 0)) / float(panel._sr))
				# The outro, after the last chunk: silence on the stream, as the intro is silence before the first. A stream
				# that simply runs dry stops the session clock, so the show would freeze on the last word.
		if _next_to_play >= chunks.size() and not _outro_queued:
			var outro := int(maxf(0.0, Director.outro_hold) * float(panel._sr))
			if end >= 0:
				# the text ran out inside the fade: silence to the fade's end, no more
				outro = maxi(0, end - _join.frames)
				_fade_done = true
			_pending.append_array(_join.pad(outro))
			_outro_queued = true
			_bar_outro = float(outro) / float(panel._sr)
			# the show's sound goes out over the last of the hold ([method ShowFeed.end_gain]); an outro mark's fade is its own
			_end_at = _join.frames if end < 0 else -1
			# ...and the show learns how long it is: what a format does in its outro hold (a book shut, the picture gone
			# out) it does live as its render does
			if _end_at >= 0:
				Spectrum.stream_length = Spectrum.stream_origin() + float(_end_at) / float(panel._sr)
			_rebar()
		panel._set_status("Chunk %d of %d - %.0fs of audio ready."
			% [_next_to_play, chunks.size(), float(_join.frames) / float(panel._sr)])
				# Hold the first sample until there is a lead. Chunks are one sentence each and sentence lengths are uneven
				# (1.13 s then 14.49 s on one chapter), so a stream opened on the first chunk drains it and starves while the
				# next is synthesized. The intro doubles as the lead (one condition, not two) and the floor covers an intro
				# turned off. Once open it stays open: a mid-reading stall is the pump's business.
		if not _stream_open:
			var have := float(_pending.size() - _read) / float(panel._sr)
			var lead := maxf(maxf(_lead_in, LIVE_PREROLL), _make_next())
			if have < lead and _next_to_play < chunks.size():
				continue          # keep accumulating; nothing is lost, it is all queued
						# same text, same music: the pad's note choices are seeded
			fx.pad_seed = hash(panel._fingerprint_text())
			fx.setup(panel._sr)
						# every dial onto the fresh chain, in one call, the preset's own nudge to the bed included. The opening
						# voice's, not the tab on screen's.
			_fx_live_name = _join.marks[0].speaker if not _join.marks.is_empty() and _join.marks[0].dials else who
			Delivery.apply_fx(fx, panel._cast.cfg_of(_fx_live_name))
						# the session opens on the first chunk and never again: one unbroken take, so the Director does not
						# re-cut and the harmonic seed does not re-derive every few sentences
			_stream_open = true
			if panel.begin_stream.is_valid():
				playback = panel.begin_stream.call(hash(panel._fingerprint_text()), panel._sr, _sub_words)
				# the phones ride beside the words, by reference too
				if panel.subtitles != null and is_instance_valid(panel.subtitles):
					panel.subtitles.set("phones", _sub_phones)
						# the place opens with the stream: its first sample is the stream's first, at the show time the stream's
						# frame 0 is heard at
			_open_environment(_show_time(0))
						# No scrub hooks here: seeking a live generator is not offered (see the note over the scrub, below).
						# Measure the ring, do not compute it: Godot sizes a generator's buffer to a power of two (131071 frames),
						# not STREAM_BUFFER * sample_rate, so a computed figure made `queued` negative. An empty ring reports its
						# whole capacity as available, and it is empty exactly here, before the first push.
			if playback != null:
				_ring_capacity = int(playback.get_frames_available())


## Chunk [param idx]'s words timed from the spans the host returned ([method ReadingPlan.words_for]), in the take's
## own seconds: the karaoke overlay (main._attach_subtitles picks up any take that has a sidecar).
func words_for(idx: int, spans: Array) -> Array:
	if idx < 0 or idx >= chunks.size():
		return []
	return ReadingPlan.words_for(chunks[idx], spans, "chunk %d" % idx)


# --- the ring: pushed a frame at a time, through the room -------------------------------------

## Feed the ring, every frame of a reading. The generator is the only thing keeping the session alive, so this
## must never fall behind; it is a few array copies a frame, the room's work a worker's ([method _pump_fx]).
func tick(delta: float) -> void:
	_landed()
	# (the place goes on under the show past the voices' end, as long as it is played: [method Director.played_length])
	if not take_path.is_empty() and (not take_done or Spectrum.current.time < Director.played_length()):
		under.tick(Spectrum.current.time, Spectrum.paused, panel.take_gain(), delta, panel)
	if playback == null:
		return
	_tick_environment(delta)
		# The picture fades with the voice: the gain of the sample being heard right now, so the outro mark's fade is one
		# fade, in sound and picture, whatever the buffer holds ahead
	if _join.fade_at >= 0 and _ring_capacity > 0:
		var heard := _pushed - maxi(0, _ring_capacity - int(playback.get_frames_available()))
		Director.live_fade = _fade_gain(heard)

		# Re-base the subtitle clock first, and unconditionally: it describes playback, which continues whether or not
		# there is new audio to hand over. Behind an early return on an empty queue, time_base would freeze once
		# synthesis got ahead and the overlay would draw nothing from then on.
	if panel.subtitles != null and is_instance_valid(panel.subtitles) and _ring_capacity > 0:
		var queued := _ring_capacity - int(playback.get_frames_available())
		var played := float(maxi(0, _pushed - maxi(queued, 0))) / float(panel._sr)
		# what is played is counted as the audio is mixed, a step each mix: set against the clock as last mixed, which steps
		# with it, and held where it stands - against the clock as the frames see it the words' time would go in fits
		var base := Spectrum.mixed_time() - played
		if not _base_set:
			_base = base
			_base_set = true
			_base_doubted = false
		else:
			var kept := Spectrum.steadied(_base, base, _base_doubted)
			_base = kept[0]
			_base_doubted = kept[1]
		panel.subtitles.set(&"time_base", _base)

		# The window has to be topped up as it drains, not only on chunk arrival (which stops at the buffer bound).
	if not chunks.is_empty() and _next_to_request < chunks.size():
		_pump()

	_pump_fx()
	var n := mini(int(playback.get_frames_available()), _wet.size() - _wet_read)
		# the place is rendered ahead on a worker ([method Soundscape.prefetch]); a frame takes at most half a second of
		# it, so filling the ring at the start is spread over frames - and, while the ring has [constant BED_IN_HAND] seconds
		# to play, no more than is rendered ([method SoundBed.ahead]): this thread never renders the bed or waits for it
	if _env != null:
		n = mini(n, panel._sr / 2)
		var in_hand := _ring_capacity - int(playback.get_frames_available())
		if _ring_capacity > 0 and float(in_hand) > BED_IN_HAND * float(panel._sr):
			n = mini(n, _env.ahead())
	if n <= 0:
		return
	var buf := _wet.slice(_wet_read, _wet_read + n)
		# the voices at their Level against what is laid under them, eased over the slice so a dial dragged never clicks
	var want := panel._cast.voice_gain()
	if not (is_equal_approx(want, 1.0) and is_equal_approx(_voice_gain, 1.0)):
		for i in n:
			buf[i] *= lerpf(_voice_gain, want, float(i + 1) / float(n))
	_voice_gain = want
		# the place after the room, so the room and the bed are the voice's and the wind is not
	if _env != null:
		buf = _env.mix(buf)
	if _join.fade_at >= 0 and _pushed + n > _join.fade_at:
		for i in n:
			buf[i] *= _fade_gain(_pushed + i)
	elif _end_at >= 0 and float(_end_at - _pushed - n) < ShowFeed.END_FADE * float(panel._sr):
		for i in n:
			buf[i] *= ShowFeed.end_gain(float(_end_at - _pushed - i) / float(panel._sr), _bar_outro)
	playback.push_buffer(buf)
	_pushed += n
	_wet_read += n
	if _wet_read == _wet.size() or _wet_read > panel._sr:
		_wet = _wet.slice(_wet_read)
		_wet_read = 0


## The next piece of the queue through the room, on a worker ([constant FX_PIECE]), and the piece before it, finished,
## onto what waits for the ring. The ambience runs here rather than in the host: it is stateful across chunk
## boundaries, so a seam must not reset the echo tail. Between two pieces the chain is this thread's: the marks the
## next piece has reached are dialed in ([method _fx_admit]) and the voices over it laid beside it ([ReadingJoin]).
## Never more than a piece past what the ring has room for, so a dial is heard as soon as the ring allows. The voice
## is heard as it is made, so its workers are high priority: the pool keeps the rest (a bake, a set being built) to a
## few of its threads, and a piece waiting behind one of those is a ring run dry.
func _pump_fx() -> void:
	if _fx_task != null:
		if not WorkerThreadPool.is_task_completed(_fx_task.task):
			return
		WorkerThreadPool.wait_for_task_completion(_fx_task.task)
		var wet: PackedVector2Array = _fx_task.box[0]
		_wet.append_array(wet)
		_fx_task = null
		if not _dial.is_empty():
			Delivery.apply_fx(fx, _dial)
			_dial = {}
	var piece_most := int(FX_PIECE * float(panel._sr))
	var left := _pending.size() - _read
	if left <= 0 or _wet.size() - _wet_read - int(playback.get_frames_available()) >= piece_most:
		return
	var n := mini(_fx_admit(left), piece_most)
	if n <= 0:
		return
	var chain := fx
	chain.side = _join.side_between(_through, _through + n, panel._cast.pan_of)
	chain.spread = _join.spread_between(_through, _through + n)
	# the voice where the head has it, performed on the words joined so far (a word is joined before its frames come)
	if not _head_body.is_empty():
		if _join.words.size() != _head_words:
			_head_words = _join.words.size()
			_head_plan = HeadMarks.plan(_head_body, _join.words, _head_bank, {}, _head_feel, _start_of())
		chain.place = HeadMarks.lane(_head_plan, _through, _through + n, panel._sr)
		chain.ears_at = HeadMarks.mouths(_head_plan, _through, _through + n, panel._sr)
	var piece := _pending.slice(_read, _read + n)
	_read += n
	_through += n
		# compact only when the consumed head is worth reclaiming: all of it, or most of what is held (a paused reading's
		# queue is minutes long, and a copy of it every few seconds is a frame lost)
	if _read == _pending.size() or (_read > 4 * panel._sr and _read * 2 > _pending.size()):
		_pending = _pending.slice(_read)
		_read = 0
	var away := Piece.new()
	away.n = n
	var box := away.box
	var run := func() -> void:
		box[0] = chain.process_stereo(piece)
	away.task = WorkerThreadPool.add_task(run, true, "a reading's room")
	_fx_task = away


## The room changes at a frame, not at a chunk. Dial in every scheduled change the chain has reached, and report
## how many frames may go through it before the next one. The coordinate is absolute frames handed to the chain
## ([member _through]), the only clock these marks can use: the ring runs seconds ahead of what is heard, but the
## chain transforms the samples at exactly these positions on their way out. Cut short at the next mark rather than
## crossing it, or a piece of one speaker is read in the other's room. Asked only while no piece is on the worker.
## Split out of [method _pump_fx] because this arithmetic can be wrong by a buffer.
func _fx_admit(avail: int) -> int:
	var marks := _join.marks
	while not marks.is_empty() and marks[0].at <= _through:
		var m: RoomMark = marks.pop_front()
		if m.dials:
			_fx_live_name = m.speaker
			fx.heard = m.heard
			Delivery.apply_fx(fx, panel._cast.cfg_of(_fx_live_name))
		m.move(fx)
	if marks.is_empty():
		return avail
	return mini(avail, maxi(0, marks[0].at - _through))


## The outro mark's fade at stream sample [param sample]: 1 before it starts, easing to 0 over
## [member _fade_len], 0 after.
func _fade_gain(sample: int) -> float:
	var at := _join.fade_at
	if at < 0 or sample < at:
		return 1.0
	var u := float(sample - at) / maxf(1.0, _fade_len * float(panel._sr))
	return 0.0 if u >= 1.0 else 0.5 + 0.5 * cos(PI * u)


## A dial moved on the panel, applied to the live chain, but only if the tab being edited is the voice currently
## sounding (reverb turned up on a character who has not spoken yet must not put the narrator in a cathedral). The
## setting is stored either way and arrives at that character's first word through the join's marks
## ([member ReadingJoin.marks]).
func live_fx() -> void:
	if not _fx_live_name.is_empty() and _fx_live_name != panel._cast.tab_name():
		return
	_fx_live_name = panel._cast.tab_name()
	dial(panel._cast.slot_cfg(panel._cast.slot))


## The live chain dialed to a voice's settings [param s] ([method Delivery.apply_fx]): now, or, while a piece is on
## the worker (the chain is the worker's until it is back), when it is. The last one asked is the one dialed.
func dial(s: Dictionary) -> void:
	if _fx_task == null:
		Delivery.apply_fx(fx, s)
	else:
		_dial = s


## Let go: every worker still on something of this reading's is let go, never waited for - each writes only into its box
## ([Workers]).
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if _fx_task != null:
		Workers.release(_fx_task.task)
	for l: Take in _landing:
		Workers.release(l.task)
	for t: Variant in _left:
		Workers.release(int(t))


# --- the place under the voice ----------------------------------------------------------------

## The show time frame [param n] of the stream is heard at. A reading begun part way counts its stream from 0 where it starts
## ([method start_time]); what is laid under it is on the whole show's clock.
func _show_time(n: int) -> float:
	return Spectrum.stream_origin() + start_time() + float(n) / float(panel._sr)


func _open_environment(t0: float) -> void:
	_close_environment()
	var place := panel.bed.of()
	_env_key = place.key
	_env_poll = 0.0
	var env := place.bed(panel._sr, t0)
	if env == null:
		return
	env.set_level(panel.bed.level())
	env.gain_db = panel.bed_gain()
	env.prefetch()
	_env = env


func _close_environment() -> void:
	if _env != null:
		_env.finish()
	_env = null


## Every frame of a reading: keep the place rendered ahead, follow the dial, and every couple of seconds see
## whether the place itself changed (live, the set dresser can hand a table in mid-reading) and, if so, carry on
## from here with the new one.
func _tick_environment(delta: float) -> void:
	if _env != null:
		_env.set_level(panel.bed.level())
		_env.gain_db = panel.bed_gain()
		_env.prefetch()
	if not _stream_open:
		return
	_env_poll += delta
	if _env_poll < 2.0:
		return
	_env_poll = 0.0
	if panel.bed.of().key != _env_key:
		_open_environment(_show_time(_pushed))
