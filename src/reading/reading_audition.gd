extends RefCounted
class_name ReadingAudition

## ReadingAudition - one voice heard on its own (the Voice card's Test): a fixed passage read in the voice on the
## selected tab - its tone, pace, pauses, delivery and room - and played straight out on the mixer's track for what is heard
## alone ([Mixer]), with no stage, subtitles or Director.
##
## Streamed, like a reading: sentences are asked of the host a few seconds ahead of what is heard ([method _ask_ahead]), each with
## the voice's settings as they are when it is asked - and a sentence already said in this voice as it is now lands at once, never
## asked again ([TakeCache], where every one the host says is kept). A change on the card that reaches the host (a share, Push,
## Breath, the noise, the pace, a pause) asks again what is not yet joined ([method _ask_again]), so it is heard once the few
## seconds already joined have played; one that only colors what is heard (the room, its echo, presence, ambience) asks nothing
## again and reaches the next piece of the room ([method _said_with]). Each is joined onto the stream the moment it and everything
## before it has arrived, and playback starts with the first sentence. A Stop cancels what is still asked ([method stop]).
##
## A part of its panel: its state is its own, and it asks the [ReadingPanel] it was
## made by for the host, a voice's settings and the request for a chunk. The sentences are joined by a
## [ReadingJoin], as a reading's and an export's are, so a voice is auditioned with the seams, rests and moves
## nearer it reads with.

## The words every voice is auditioned with: the same passage for every speaker, so voices are compared on
## identical material. It exercises what a chapter asks of a voice - a long sentence with commas, a colon, a
## semicolon, a question, an exclamation, a number, a list, a dash, quoted dialogue and a short sentence landing
## after a long one - and opens on a short sentence, since the first sound waits for the first sentence to be
## made. About six minutes long: long enough to work a voice's dials while it reads.
const PASSAGE := """The rain had not stopped. Since morning it had kept on, and the lamps along the river were already lit by four o'clock. I counted them from the window: twelve on this side, eleven on the other, one of them out.

"Are you coming, or not?" she asked from the doorway. I told her I would be a minute. It was closer to twenty.

Some evenings are like that. You mean to leave, and the room keeps you, and by the time you notice it is dark. Still, I went. I am glad I did!

The street was empty but for a man and his dog, and the dog was plainly in charge. They crossed at the bakery, where the windows had fogged over and someone had written a name in the steam - not mine, though for a moment I hoped it was.

"You took your time," she said when I arrived. I said that time had taken me; she did not find this as clever as I did. We ordered two coffees, a slice of lemon cake and, after a long look at the menu, a second slice. By nine the rain had eased to a hush, and we walked home the long way.

Halfway there she stopped under an awning and asked whether I remembered the house on Alder Street. I did. It had a blue door, a crooked gate and a garden nobody tended, and in the summer it smelled of mint and hot stone. "They are tearing it down," she said. "Next month, or the month after." I asked who had told her. Nobody had; she had seen the sign.

We stood there longer than we meant to. A bus went by, lit and nearly empty, and the driver lifted a hand to no one in particular. Across the road a shop was closing: the owner pulled the shutter halfway, thought better of it, and went back inside for something he had forgotten.

"Do you ever think about leaving?" she asked. Not the city, she meant, but everything: the work, the flat, the habits that had grown up around us like ivy. I said I thought about it every Tuesday and never on a Friday. She laughed at that, which was more than it deserved.

The rest of the walk was quiet. We passed the old cinema, which had become a church, and the church, which had become flats. We passed a dentist, a laundry, three cafes and a shop that sold only clocks - forty of them in the window, and no two agreeing on the hour. At the corner of Mill Lane a cat watched us from a wall with the patience of a judge.

By the time we reached her door it was after ten. She looked for her keys in one pocket, then another, then in her bag, and found them at last in the first pocket, where they had been all along. "Every time," she said. "Every single time."

I walked the last part alone. The rain had stopped for good, and the streets shone as if someone had polished them for an occasion that was called off. I thought about the house with the blue door. I thought about what she had said, and what I had said back, and whether either of us had meant it.

At home I made tea I did not want and sat by the window. The lamps along the river were still lit: twelve on this side, eleven on the other. The one that had been out all evening was burning again. Someone, somewhere, had climbed a ladder in the rain to fix it, and I would never know who.

In the morning there was a letter on the mat. It was from my brother, who writes twice a year and always as though no time has passed. He was well, he said. The boat was nearly finished; the roof was not. He had planted potatoes, onions, beans and, against all advice, a lemon tree. Would I come in the spring? I read it twice, then a third time, and then I put the kettle on and began to write back.

"Dear Tom," I wrote, and stopped. How do you begin a letter to someone who has never once asked how you are, and yet always seems to know? I tried again. I told him about the rain, the lamps and the cake. I did not tell him about the house on Alder Street. Some things are better said out loud, or not at all.

Spring came late that year, but it came. I took the early train on a Saturday in April, with a bag, a book I did not open and a jar of marmalade that had survived three moves. The fields went by, green and then gold and then green again. A man across the aisle counted cows out loud until he reached forty-seven and fell asleep.

Tom met me at the station in a coat that had been our father's. He looked older, and happier, and he had a scar on his hand I had never seen. "The boat," he said, before I could ask. "It won." We drove to the house with the windows down, and neither of us said much, and it was the best conversation we had had in years."""
## The room runs on a worker. VoiceFX is GDScript DSP at about 15 microseconds a sample (a third of the main
## thread per second of audio), so the dry audio goes through the chain on a worker, half a second at a time and
## one piece at a time (the chain is stateful, so pieces run in order), and the main thread only moves finished
## samples into the ring. A dial moved mid-test reaches the next piece: settings are taken when a piece starts.
const FX_PIECE := 0.5
## How far the room runs ahead of what is heard (seconds): a dial of the room moved is heard this soon, the speech already
## made never asked again.
const FX_AHEAD := 1.0
## Sentences are asked while less than LEAD seconds of joined audio wait unheard, at most AHEAD asked or decoding at
## once: far enough ahead that the voice never waits, near enough that a change on the card is heard soon.
const LEAD := 6.0
const AHEAD := 2

## The panel this is a part of: the host, the voices' settings and the requests are its.
var panel: ReadingPanel
## The voice being auditioned, by name - fixed when Test was pressed.
var voice := ""
## The passage's chunks, a sentence each ([method ReadingPlan.cut]).
var chunks: Array = []

var _player: AudioStreamPlayer
var _sr := 22050
var _req := {}                 # host request id -> chunk index
var _keys := {}                # host request id -> what its sentence is kept under ([TakeCache]) once it lands
var _parts := {}               # chunk index -> {wav, spans}, as they arrive
var _tasks := {}               # chunk index -> {box, task}: decoding on a worker
var _next := 0                 # the next sentence to join onto the stream
var _asked := 0                # the next sentence to ask the host for
## Seconds asked ahead of what is heard ([constant LEAD]); a test with no one listening widens it.
var lead := LEAD
## Seconds the room runs ahead of what is heard ([constant FX_AHEAD]); a test with no one listening widens it too.
var fx_ahead := FX_AHEAD
# what reaches the host of the voice's settings ([method _said_with]) the sentences not yet joined were asked with
var _asked_with := 0
var _round := 0                # how many times the sentences were asked again: a take's file is its round's
var _join: ReadingJoin = null  # the dry take: seams, rests, where the reader moves
var _dry := PackedFloat32Array()   # joined audio waiting for the room (see _pump_fx)
var _dry_at := 0               # the frame _dry[0] is
var _fx: VoiceFX = null
var _fx_task := {}             # the one piece going through the room right now: {box, task}
var _hold := PackedVector2Array()   # wet frames not yet pushed
var _read := 0                 # cursor into _hold: what has been pushed
var _pushed := 0
var _cap := 0                  # the generator's ring, measured empty
var _on := false               # from the press until it is stopped or has played out: what [method busy] says


func _init(owner: ReadingPanel) -> void:
	panel = owner


## Read [param passage] in the voice named [param name]: its first sentences asked of the host, the rest as it plays.
func start(passage: String, name: String) -> void:
	var cut: Array = ReadingPlan.cut(passage, 0)["chunks"]
	ReadingPlan.place(cut, passage)
	start_chunks(cut, name)


## Read chunks [param plan] (a plan's, [method ReadingPlan.make] or [method ReadingPlan.cut]) in the voice named [param name]: a
## delivery's Lab hears its words so, their deliveries laid on.
func start_chunks(plan: Array, name: String) -> void:
	stop()
	_on = true
	voice = name
	chunks = plan
	for c: Variant in chunks:
		(c as Dictionary)["speaker"] = name
	panel._plan_near(chunks, 0, name)
	_sr = panel._sr
	_join = ReadingJoin.new(_sr)
	_next = 0
	_asked = 0
	_dry_at = 0
	_fx = null
	_ask_ahead()


## Ask the host for the next sentences while less than [constant LEAD] seconds wait unheard (joined, not yet pushed to
## the ring) and fewer than [constant AHEAD] are asked or decoding. Each takes the voice's settings as they are now.
func _ask_ahead() -> void:
	while _asked < chunks.size() and _req.size() + _tasks.size() < AHEAD \
			and float(_dry_at + _dry.size() - _pushed) < lead * float(_sr):
		var s := panel._cast.cfg_of(voice)
		_asked_with = _said_with(s)
		var args: Dictionary = panel._request_args(s, chunks[_asked])
		var key: String = panel.take_key(s, args)
		var to := panel.take_dir + "/test_%d_%d.wav" % [_round, _asked]
		# said before in this voice as it is now: it lands as the host's reply would, no host asked
		var kept := TakeCache.reply(key)
		var copy := TakeCache.copy_out(key, to) if not kept.is_empty() else ""
		if not copy.is_empty():
			_asked += 1
			_landed(_asked - 1, copy, kept, "")
			continue
		var id := panel._host.request("", panel._cast.voice_id_of(s), to, args, null)
		_req[id] = _asked
		_keys[id] = key
		_asked += 1


## What of voice settings [param s] reaches the host, as one number: the voice and every argument a sentence is asked with
## ([method ReadingPanel._request_args]), never the room it is heard in - a change to this alone asks a sentence again.
func _said_with(s: Dictionary) -> int:
	return [panel._cast.voice_id_of(s), panel._request_args(s, {"tokens": []})].hash()


## The voice changed on the card while sentences were still being made: those asked with the old settings are
## cancelled on the host and dropped (their takes deleted), and asked again from the first not yet joined, so a
## change is heard as soon as what is already joined has played.
func _ask_again() -> void:
	if not _req.is_empty() and panel._host != null:
		panel._host.cancel(_req.keys())
	_req = {}
	_keys = {}
	for k: Variant in _tasks:
		WorkerThreadPool.wait_for_task_completion(int((_tasks[k] as Dictionary)["task"]))
	_tasks = {}
	for k: Variant in _parts:
		_forget(String((_parts[k] as Dictionary)["wav"]))
	_parts = {}
	_round += 1
	_asked = _next
	_ask_ahead()


## Whether an audition is being made or heard: from its start until it is stopped or has played out, the moments
## between included (a kept take decoding, the room's first piece, before the player starts), so a press then stops it.
func busy() -> bool:
	return _on


## Where the passage is now being heard across its paragraph ([method place_at] the moment playing, the ring and the
## output's latency taken off what was pushed) - -1 when nothing plays.
func place_now() -> float:
	if _player == null or not _player.playing or _join == null or _sr <= 0:
		return -1.0
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return -1.0
	var queued := maxi(0, _cap - pb.get_frames_available())
	return place_at(float(_pushed - queued) / float(_sr) - AudioServer.get_output_latency())


## Where second [param heard] of the audition stands across its paragraph, as the voice's curves read it: its sentence's
## `plan_span` gone through steadily from the sentence's start to the next's, the rest after its last word included, so a
## playhead never stops while the voice plays (a paragraph's spans meet end to end; the next paragraph starts again at
## 0). The last sentence joined so far goes through its span by its words. -1 before the first sentence.
func place_at(heard: float) -> float:
	if _join == null:
		return -1.0
	var at := -1
	var start := 0.0
	for k: Variant in _join.chunk_at:
		var s := float(_join.chunk_at[k]) / float(_join.sr)
		if s <= heard and (at < 0 or s > start):
			at = int(k)
			start = s
	if at < 0 or at >= chunks.size():
		return -1.0
	var end := INF
	for k: Variant in _join.chunk_at:
		var s := float(_join.chunk_at[k]) / float(_join.sr)
		if s > start and s < end:
			end = s
	if is_inf(end):
		end = start
		for w: Variant in _join.words:
			if float((w as Dictionary)["t0"]) >= start - 0.001:
				end = maxf(end, float(w["t1"]))
	var ch: Dictionary = chunks[at]
	var u := float(ch.get("plan_u", 0.5))
	var span: Array = ch.get("plan_span", [u, u])
	var f := 1.0 if end <= start else clampf((heard - start) / (end - start), 0.0, 1.0)
	return lerpf(float(span[0]), float(span[1]), f)


## Whether the host's reply [param id] is one of this audition's.
func owns(id: int) -> bool:
	return _req.has(id)


## Stop: the sentences not yet made are cancelled on the host ([method VoiceHost.cancel]) and the one being made
## is dropped on arrival; a worker still decoding is waited for (a fraction of a second). Otherwise every
## sentence would still be made and the next Test would wait behind them.
func stop() -> void:
	if not _req.is_empty() and panel._host != null:
		panel._host.cancel(_req.keys())
	for k: Variant in _tasks:
		WorkerThreadPool.wait_for_task_completion(int((_tasks[k] as Dictionary)["task"]))
	_tasks = {}
	if not _fx_task.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_fx_task["task"]))
	_fx_task = {}
	_dry = PackedFloat32Array()
	_req = {}
	_keys = {}
	_asked = chunks.size()
	for k: Variant in _parts:
		_forget(String((_parts[k] as Dictionary)["wav"]))
	_parts = {}
	_hold = PackedVector2Array()
	_read = 0
	_pushed = 0
	_on = false
	if _player != null:
		_player.stop()


## One sentence of the audition arrived. Join everything now contiguous from the front (the seam, the voice's
## room through one effects chain so the room carries across the joins) and hand it to the stream.
func take(id: int, result: Dictionary) -> void:
	var i := int(_req[id])
	_req.erase(id)
	# kept where this process may keep the author's things (a test reads the cache, never adds to it)
	var key := String(_keys.get(id, "")) if Settings.keeps_made() else ""
	_keys.erase(id)
	_landed(i, String(result.get("wav", "")), result, key)
	_ask_ahead()


## Sentence [param i]'s take at [param wav] (the host's [param result], or one kept), decoded on a worker - and kept under
## [param key] first where it came from the host, so it is never asked again in this voice as it is now.
func _landed(i: int, wav: String, result: Dictionary, key: String) -> void:
	_parts[i] = {"wav": wav, "spans": result.get("tokens", [])}
	# the host's rate is the panel's to know: every take after this one is at it
	_sr = int(result.get("sample_rate", _sr))
	panel._sr = _sr
	_join.sr = _sr
	if _fx == null:
		_fx = VoiceFX.new()
		_fx.pad_seed = hash(panel._test_passage())
		_fx.setup(_sr)
		Delivery.apply_fx(_fx, panel._cast.cfg_of(voice))
	# Decode off the main thread: a per-sample GDScript loop over several hundred thousand samples for a long
	# sentence. A pure function of the file, so a worker can do it; the join below waits for it.
	var box := [PackedFloat32Array(), PackedFloat32Array()]
	var twice := SampledTake.made_twice(panel._cast.cfg_of(voice))
	var rate := _sr
	var ch: Dictionary = chunks[i]
	_tasks[i] = {"box": box, "task": WorkerThreadPool.add_task(func() -> void:
		if not key.is_empty():
			TakeCache.put(key, wav, result)
		var got := Splice.decode_take(wav)
		AutoTune.onto(got, rate, ch, result.get("tokens", []), result.get("phones", []))
		Doubled.onto(got, rate, twice)
		box[0] = got[0]
		box[1] = got[1])}
	_join_parts()


## Every frame: join what the workers finished, keep the room going, feed the ring a frame's worth of finished
## (wet) samples, and end the audition once everything has been pushed and has played out (a generator never
## finishes by itself).
func tick() -> void:
	if not _tasks.is_empty():
		_join_parts()
	if (not _req.is_empty() or not _tasks.is_empty()) and _said_with(panel._cast.cfg_of(voice)) != _asked_with:
		_ask_again()
	if _asked < chunks.size():
		_ask_ahead()
	if not _fx_task.is_empty() or not _dry.is_empty():
		_pump_fx()
	if _player == null or not _player.playing:
		return
	# heard at the Voice card's Level, as the reading is, the moment it moves
	_player.volume_db = panel._cast.level_db()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var n := mini(_hold.size() - _read, pb.get_frames_available())
	if n > 0:
		pb.push_buffer(_hold.slice(_read, _read + n))
		_pushed += n
		_read += n
		# reclaim the consumed head only when it is worth it, not every frame
		if _read > 4 * _sr:
			_hold = _hold.slice(_read)
			_read = 0
		return
	if _req.is_empty() and _next >= chunks.size() and _dry.is_empty() and _fx_task.is_empty() \
			and pb.get_frames_available() >= _cap - 64:
		_on = false
		_player.stop()
		panel._show_testing(false)
		panel._set_status("Tested %s - %.1fs." % [voice, float(_pushed) / float(_sr)])


## Join every decoded sentence now contiguous from the front onto the audition (the seams, rests and moves nearer
## by the same join a reading takes) and a second of silence after the last, so the room rings out.
func _join_parts() -> void:
	var s := panel._cast.cfg_of(voice)
	while _tasks.has(_next):
		var t: Dictionary = _tasks[_next]
		if not WorkerThreadPool.is_task_completed(int(t["task"])):
			return
		WorkerThreadPool.wait_for_task_completion(int(t["task"]))
		_tasks.erase(_next)
		var part: PackedFloat32Array = (t["box"] as Array)[0]
		var wide: PackedFloat32Array = (t["box"] as Array)[1]
		var got: Dictionary = _parts.get(_next, {})
		_parts.erase(_next)
		_forget(String(got.get("wav", "")))
		if not part.is_empty():
			_dry.append_array(_join.add(chunks, _next, part, got.get("spans", []), s, panel._cast.turn_scale(), [], wide))
		_next += 1
		if _next >= chunks.size():
			_dry.append_array(_join.pad(_sr))
	_pump_fx()


## The next half second of dry audio through the room, on a worker, one piece at a time.
func _pump_fx() -> void:
	if not _fx_task.is_empty():
		if not WorkerThreadPool.is_task_completed(int(_fx_task["task"])):
			return
		WorkerThreadPool.wait_for_task_completion(int(_fx_task["task"]))
		_hold.append_array((_fx_task["box"] as Array)[0])
		_fx_task = {}
	if _dry.is_empty() or _fx == null:
		_start_playback()
		return
	# no further ahead of the ear than FX_AHEAD (once it plays): what is through the room is heard as the dials were
	if _player != null and _player.playing and float(_hold.size() - _read) > fx_ahead * float(_sr):
		return
	var n := mini(_dry.size(), int(FX_PIECE * float(_sr)))
	# a distance the piece has reached goes in before it; a piece stops at the next one (the voice
	# never changes - its own room is dialed onto every piece)
	var moved := false
	var near_c := 0.0
	var hush := 0.0
	var marks := _join.marks
	while not marks.is_empty() and marks[0].at <= _dry_at:
		var m: RoomMark = marks.pop_front()
		if m.moves:
			moved = true
			near_c = m.near_c
			hush = m.hush
	if not marks.is_empty():
		n = mini(n, marks[0].at - _dry_at)
	var piece := _dry.slice(0, n)
	_dry = _dry.slice(n)
	# ...the voices over this line, as the reading and the export have them ([ReadingJoin])
	var over := _join.side_between(_dry_at, _dry_at + n, panel._cast.pan_of)
	var wide := _join.spread_between(_dry_at, _dry_at + n)
	_dry_at += n
	var fx := _fx
	var cfg := panel._cast.cfg_of(voice)
	var box := [PackedVector2Array()]
	_fx_task = {"box": box, "task": WorkerThreadPool.add_task(func() -> void:
		Delivery.apply_fx(fx, cfg)
		if moved:
			fx.near_to(near_c, hush)
		fx.side = over
		fx.spread = wide
		box[0] = fx.process_stereo(piece))}
	_start_playback()


func _start_playback() -> void:
	var done := _next >= chunks.size() and _dry.is_empty() and _fx_task.is_empty()
	panel._set_status("Testing %s… %d of %d" % [voice, _next, chunks.size()])
	# Unlike a reading, the audition starts on its first sentence (a short one, see PASSAGE): a test is pressed to
	# hear a voice now, and a brief gap at one seam costs less than seconds of silence up front.
	var playing := _player != null and _player.playing
	if playing or (_hold.size() - _read <= 0 and not done):
		return
	if _player == null:
		_player = Mixer.player(&"alone", panel)
	# A short ring: the room is already applied (on a worker), so a frame only copies samples.
	_player.stream = Mixer.generator(_sr, 1.0)
	_player.volume_db = panel._cast.level_db()
	_player.play()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	# Measured, not computed: Godot rounds a generator's ring to a power of two, so "empty" is whatever it reports
	# before the first push (see ReadingStream._drain_ready).
	_cap = pb.get_frames_available() if pb != null else 0


## A take this audition is done with, off the disk.
func _forget(wav: String) -> void:
	if not wav.is_empty():
		Files.remove(wav)
