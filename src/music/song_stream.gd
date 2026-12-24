extends Node
class_name SongStream

## SongStream - a composed Sound heard as it is made, the reading's sliding window ([ReadingStream]) for a
## song: the music host (hosts/music/host.py, kept running) makes the song WINDOW seconds at a time, on ahead of what is
## heard to the song's end, each part read from its kept stem where it has one and made where it has none; the voice
## host sings every line ahead, nearest first, every take kept as a bake keeps it ([SongBake.take_of]). What comes back
## is decoded on a worker and held to be pushed into the session's one stream. NOTHING CAPS HOW FAR AHEAD IT IS MADE -
## paused, it keeps making and singing, so a song left paused a while plays through without a stop (what is made is held
## in memory: about 85 MB a four-minute song).
##
## IT BUFFERS FOR ITS VOICES: no line is left out. A line of any voice not yet sung holds the windows back at the bar line before
## its take could begin (TAKE_LEAD); once what is made ahead of the ear runs out, the player pauses itself there (`buffering`,
## said on the status line) until the takes come and BUFFER_FULL seconds are made again, then plays on - the rail and the
## subtitles held while it waits. Only a line no voice can sing (the voice host gone, or the line refused) goes without, its words
## off the subtitles. Stopped, the lines ahead of where it would start are sung once the voice host is up, and a take a bake sings
## is heard as soon as it lands.
##
## It conducts the transport ([method Spectrum.conduct]): Play, pause, Stop, the rail's position and length, what is made
## ahead (drawn buffered on the rail; while it buffers, Play still shows playing), and a seek -
## the stream begun again from there (nothing behind the playhead is kept to seek within). A score handed while it plays
## ([method update]: a roll, a part changed) is the song from where the stream has been made to: what is queued and not
## yet pushed is let go, and the new song is heard a few seconds after the press. It hands the show the song's own grid
## ([member Spectrum.known]) and re-bases the subtitles on what has been heard, every frame.
##
## The stream itself is the panel's to open and close ([member begin_stream], [member end_stream]: main's), as a
## reading's is, under the song's own seed ([method SongBake.seed_of]) - its export's. Nothing heavy runs here: a
## window's samples become frames on a worker.

## What it is doing, a line.
signal said(text: String)
## A line's take is there now (sung here or by a bake).
signal sung
## Stopped: by Stop, or at the song's end.
signal stopped

const ENV := SoundEffects.ENV
const VENV := SoundEffects.VENV
const HOST := "res://hosts/music/host.py"
const RATE := 44100
## Seconds a window holds.
const WINDOW := 6.0
## Seconds made before the first sample is heard.
const PREROLL := 1.5
## The player buffers once less than BUFFER_LOW seconds of what is made are left to hear (what lies ahead not made yet:
## a voice's line not sung, or the host behind), and plays on once BUFFER_FULL seconds are made again.
const BUFFER_LOW := 0.25
const BUFFER_FULL := 3.0
## The most a take begins before its line's first note (seconds: a consonant sung ahead of the beat): a line not sung
## holds the windows back at the bar line this far before it, so none is made without its start.
const TAKE_LEAD := 1.0
## Seconds of the old song still heard after a score changes, while the host makes the new one: the queue is cut there,
## not emptied, so a roll is no gap of silence.
const KEEP := 6.0

## Heard alone ([method alone]): on a player of its own, the show's transport, clock and grid untouched - a card's Test.
var own: AudioStreamPlayer = null

## (fp: int, sr: int, words: Array) -> Dictionary {playback, subtitles}: the session's stream opened and the show put up
## (main's). Invalid, nothing is heard.
var begin_stream: Callable
## () -> void: the stream closed and the show taken down (main's).
var end_stream: Callable

var _bake: SongBake = null      # whose voice host sings the lines
var _score := {}
var _grid := {}                  # the score's grid, handed the show every frame
var _folder := ""
var _epoch := 0                  # bumped by every load: what comes back for an older one is let go

var _pid := -1
var _stdio: FileAccess = null
var _stderr: FileAccess = null
var _rx := ""
var _erx := ""
var _host := "idle"              # idle | provisioning | starting | up | dead
var _next_id := 1
var _pending := {}               # id -> {op, epoch, t0, t1}
var _ready_load := -1            # the epoch whose load the host has answered

var _from := 0.0                 # the song second the stream began at
var _asked := 0.0                # song seconds asked for, from _from
var _asking := 0                 # windows asked and not yet landed
var _inflight := 0.0             # seconds of them
var _seq := 0                    # each window's place in what is heard
var _landing: Array = []         # windows being decoded ([Landing])
var _queue: Array = []           # windows landed, in order ([Landed])
var _segments: Array = []        # what is pushed, in order ([Segment])
var _missed := {}                # lines gone without their take, no voice able to sing them (by line id)
var _pushed := 0                 # frames pushed since the stream began
var _ring := 0
var _playback: AudioStreamGeneratorPlayback = null
var _subtitles: Node = null
var _open := false               # the stream is open (begun and not ended)
var _want_play := false          # Play is pressed
var _prerolling := false         # held silent until PREROLL of it is pushed
var _buffering := false          # held paused until BUFFER_FULL of it is made again
var _waiting_said := ""          # what the status line last said it waits for
## Windows of the song now (the last score loaded) come back from the host.
var landed := 0

var _takes := {}                 # line id ("key:i", [method SongBake.lines_of]) -> {wav, at, voice}
var _singing := ""               # the take being sung (its path), "" for none
var _failed := {}                # takes the voice host could not sing: not waited for, not asked again
var _sing_id := -1
var _length := 0.0               # the score's length (s)
var _held: Array = []            # the score's lines as a frame reads them ([Line]), in its order...
var _sing_order: Array = []      # ...and in the order they are sung, nearest first ([method _sung_before])


## A line of the score as a frame reads it ([method _hold_lines]): its id, its voice's key and row, its phrase and words, when it
## begins, whether it leads, how long it is sung, its words as text, where its take is kept, and its singer and style as written.
class Line:
	var id := ""
	var key := ""
	var voice := {}
	var phrase := {}
	var words: Array = []
	var at := 0.0
	var lead := false
	var length := 0.0
	var text := ""
	var take := ""
	var singer: Variant = {}
	var style: Variant = {}


## A window of the song landed ([method window_of]): its place in what is heard, its seconds, its frames still to push and
## whether its first are pushed.
class Landed:
	var seq := 0
	var t0 := 0.0
	var t1 := 0.0
	var frames := PackedVector2Array()
	var started := false


## A window being decoded on a worker: its task, the load it is of, its place and seconds, and its frames once decoded.
class Landing:
	var task := -1
	var epoch := 0
	var seq := 0
	var t0 := 0.0
	var t1 := 0.0
	var frames := PackedVector2Array()


## What is pushed from one window on: the frame it begins at and its song second.
class Segment:
	var at := 0
	var t0 := 0.0


## A window landed as the stream keeps it: [param seq] its place, [param t0]..[param t1] its seconds, [param frames] its samples.
static func window_of(seq: int, t0: float, t1: float, frames: PackedVector2Array) -> Landed:
	var out := Landed.new()
	out.seq = seq
	out.t0 = t0
	out.t1 = t1
	out.frames = frames
	return out


## [param score] ([method Composer.score]) to stream from [param folder] (the Sound's own, where its takes and stems are
## kept), its voice sung by [param bake]'s host.
func setup(score: Dictionary, folder: String, bake: SongBake) -> void:
	_score = score
	_grid = SongBake.grid_of(score)
	_folder = ProjectSettings.globalize_path(folder)
	_hold_lines()
	_bake = bake
	_bake.take_sung.connect(_on_take)
	DirAccess.make_dir_recursive_absolute(_folder.path_join("stream"))
	DirAccess.make_dir_recursive_absolute(_folder.path_join("takes"))
	_read_takes()
	conduct()


## The score's length and lines held as a frame reads them, as a score is handed.
func _hold_lines() -> void:
	_length = float(_score.get("length", 0.0))
	_held = []
	for line: Variant in SongBake.lines_of(_score):
		var p: Dictionary = line["phrase"]
		var l := Line.new()
		l.id = String(line["id"])
		l.key = String(line["key"])
		l.voice = line["voice"]
		l.phrase = p
		l.words = p["words"]
		l.at = float(p["at"])
		l.lead = bool(p.get("lead", false))
		l.length = _phrase_length(p)
		l.text = String(p.get("text", ""))
		l.take = SongBake.take_of(_folder, l.voice, p)
		l.singer = l.voice.get("singer", {})
		l.style = l.voice.get("style", {})
		_held.append(l)
	_sing_order = _held.duplicate()
	_sing_order.sort_custom(_sung_before)


## Whether line [param a] is sung before [param b]: the earlier first, a section's lead before the voices singing with it.
static func _sung_before(a: Line, b: Line) -> bool:
	return a.at < b.at if not is_equal_approx(a.at, b.at) else a.lead and not b.lead


func _ready() -> void:
	set_process(true)


func _exit_tree() -> void:
	if own == null:
		Spectrum.release_conductor(self)
	close()
	if _pid > 0:
		if _host == "up":
			_send({"op": "shutdown"})
		Subprocess.stop(_pid)
	_pid = -1


## This stream as what the transport drives.
func conduct() -> void:
	if own != null:
		return
	Spectrum.conduct(self, {
		"play": play, "pause": pause, "stop": stop_song,
		"playing": playing, "ahead": func() -> float: return made_ahead() if _open else -1.0,
		"can_play": func() -> bool: return not _score.is_empty(),
		"can_stop": func() -> bool: return _open,
		"position": position, "length": func() -> float: return _length,
		"seek": seek,
	})


## The song second being heard now.
func position() -> float:
	var seg := _segment()
	return _from if seg == null else seg.t0 + float(_heard() - seg.at) / RATE


## Whether the player is held for its voices ([constant BUFFER_FULL]).
func buffering() -> bool:
	return _buffering


## Whether the song is playing, as the transport shows it: Play pressed and not paused by the author - held to buffer
## or to make its start (PREROLL), it is still playing.
func playing() -> bool:
	return _want_play and _open and (not _paused() or _buffering or _prerolling)


## Seconds of the song made past what is heard - pushed and landed, not what is still being made: what the rail
## shows buffered ([method Spectrum.ready_ahead]).
func made_ahead() -> float:
	var frames := _pushed - _heard()
	for q: Variant in _queue:
		frames += (q as Landed).frames.size()
	return float(maxi(frames, 0)) / RATE


## Frames heard since the stream began.
func _heard() -> int:
	if _playback == null:
		return 0
	return maxi(0, _pushed - maxi(0, _ring - int(_playback.get_frames_available())))


## The segment being heard (null before the first).
func _segment() -> Segment:
	if not _open or _segments.is_empty():
		return null
	var heard := _heard()
	var seg: Segment = _segments[0]
	for s: Variant in _segments:
		if (s as Segment).at > heard:
			break
		seg = s
	return seg


## The song second where what is pushed ends.
func _pushed_to() -> float:
	if _segments.is_empty():
		return _from
	var last: Segment = _segments[_segments.size() - 1]
	return last.t0 + float(_pushed - last.at) / RATE


func play() -> void:
	_want_play = true
	if not _open:
		_begin(_from)  # heard once PREROLL of it is made ([method _push])
		return
	_hold(false)


func pause() -> void:
	_prerolling = false
	_buffering = false
	_hold(true)


## Stop: the stream ended, the song back at its start.
func stop_song() -> void:
	_want_play = false
	close()
	stopped.emit()
	_from = 0.0


## The song heard from second [param t]: the stream begun again there, paused where it was paused.
func seek(t: float) -> void:
	var was := _want_play and (not _paused() or _prerolling or _buffering)
	_from = clampf(t, 0.0, maxf(_length - 0.5, 0.0))
	if _open:
		close()
		_want_play = was
		_begin(_from)
		_prerolling = was


## A new score for the song while it plays (a roll, a part changed): the host loads it, what is queued past KEEP seconds
## ahead of the ear is let go, and the song is made again from there.
func update(score: Dictionary) -> void:
	_score = score
	_grid = SongBake.grid_of(score)
	_hold_lines()
	_read_takes()
	_missed.clear()
	if not _open:
		return
	var end := _pushed_to()
	var ahead := float(_pushed - _heard()) / RATE
	var kept: Array = []
	for q: Variant in _queue:
		if ahead >= KEEP:
			break
		kept.append(q)
		ahead += float((q as Landed).frames.size()) / RATE
		end = (q as Landed).t1
	_queue = kept
	_epoch += 1
	_asking = 0
	_inflight = 0.0
	_asked = end - _from
	_load()
	_show_words()


## The stream ended: what is queued let go, the show taken down.
func close() -> void:
	if _open and end_stream.is_valid():
		end_stream.call()
	_open = false
	_playback = null
	_subtitles = null
	_queue.clear()
	_segments.clear()
	_asking = 0
	_inflight = 0.0
	_asked = 0.0
	_epoch += 1
	if own == null:
		Spectrum.known = {}


## Heard alone on [param player] (its stream an [AudioStreamGenerator] at [constant RATE] made here): [member begin_stream] and
## [member end_stream] are its own, and nothing of the show's is touched.
func alone(player: AudioStreamPlayer) -> void:
	own = player
	begin_stream = func(_fp: int, _sr: int, _words: Array) -> Dictionary:
		var g := AudioStreamGenerator.new()
		g.mix_rate = RATE
		g.buffer_length = 1.0
		player.stream = g
		player.play()
		return {"playback": player.get_stream_playback(), "subtitles": null}
	end_stream = func() -> void:
		if is_instance_valid(player):
			player.stop()


## The stream held ([param on]) or let play: the session's, or its own player's.
func _hold(on: bool) -> void:
	if own != null:
		if is_instance_valid(own):
			own.stream_paused = on
		return
	Spectrum.set_stream_paused(on)


## Whether the stream is held now.
func _paused() -> bool:
	if own != null:
		return is_instance_valid(own) and own.stream_paused
	return Spectrum.paused


func _begin(from: float) -> void:
	_from = from
	_asked = 0.0
	_asking = 0
	_inflight = 0.0
	_pushed = 0
	_queue.clear()
	_segments.clear()
	_missed.clear()
	_buffering = false
	_epoch += 1
	if not begin_stream.is_valid():
		return
	if own == null:
		Spectrum.lead_in = 0.0
		Spectrum.tail = 0.0
		Director.part_way = from > 0.0
	var got: Dictionary = begin_stream.call(SongBake.seed_of(_score), RATE, SongBake.words_of(_score))
	_playback = got.get("playback") as AudioStreamGeneratorPlayback
	_subtitles = got.get("subtitles")
	if _playback == null:
		return
	_ring = int(_playback.get_frames_available())
	_open = true
	conduct()
	# held until PREROLL of it is made: a stream that starts empty is heard starting late
	_hold(true)
	_prerolling = _want_play
	_load()


# --- the host -----------------------------------------------------------------------------------------

func _load() -> void:
	if _host != "up":
		_start_host()
		return
	var spec := Composer.render_spec(_score, _known_takes(), _folder, "mix.wav", true)
	var id := _send({"op": "load", "spec": spec})
	_pending[id] = {"op": "load", "epoch": _epoch}


## The music host started, once its environment is installed (asked again each frame until it is).
func _start_host() -> void:
	if _host in ["starting", "up"]:
		return
	if not Provision.unsupported(ENV).is_empty():
		_host = "dead"
		said.emit("⚠  the music environment cannot be installed here: " + Provision.unsupported(ENV))
		return
	if not Provision.ensure(ENV):
		if _host != "provisioning":
			said.emit(Provision.installing(ENV))
		_host = "provisioning"
		return
	var py := Deps.venv_bin(VENV, "python")
	var script := BundledHosts.path(HOST)
	if not FileAccess.file_exists(py) or script.is_empty():
		_host = "dead"
		said.emit("⚠  the music environment is not installed")
		return
	var piped := Subprocess.start_piped(py, ["-u", script], "music host")
	if piped == null:
		_host = "dead"
		said.emit("⚠  the music host could not start")
		return
	_pid = piped.pid
	_stdio = piped.stdio
	_stderr = piped.stderr
	_host = "starting"


func _send(msg: Dictionary) -> int:
	var id := _next_id
	_next_id += 1
	msg["id"] = id
	if _stdio != null:
		_stdio.store_string(JSON.stringify(msg) + "\n")
		_stdio.flush()
	return id


func _drain() -> void:
	if _stdio != null and _stdio.get_length() > _stdio.get_position():
		_rx += _stdio.get_as_text()
	while true:
		var nl := _rx.find("\n")
		if nl < 0:
			break
		var line := _rx.substr(0, nl).strip_edges()
		_rx = _rx.substr(nl + 1)
		if not line.is_empty():
			_handle(line)
	if _stderr != null and _stderr.get_length() > _stderr.get_position():
		_erx += _stderr.get_as_text()
		while true:
			var nl := _erx.find("\n")
			if nl < 0:
				break
			var line := _erx.substr(0, nl)
			_erx = _erx.substr(nl + 1)
			if not line.strip_edges().is_empty():
				print("ghost/music: " + line)


func _handle(line: String) -> void:
	var msg: Variant = JSON.parse_string(line)
	if not (msg is Dictionary):
		return
	var m: Dictionary = msg
	if String(m.get("event", "")) == "ready":
		_host = "up"
		if _open:
			_load()
		return
	var meta: Dictionary = _pending.get(int(m.get("id", -1)), {})
	_pending.erase(int(m.get("id", -1)))
	if meta.is_empty():
		return
	if not bool(m.get("ok", false)):
		said.emit("⚠  the music host: %s" % String(m.get("error", "")))
		if String(meta["op"]) == "window" and int(meta["epoch"]) == _epoch:
			_asking = maxi(_asking - 1, 0)
			_inflight = maxf(0.0, _inflight - (float(meta["t1"]) - float(meta["t0"])))
		return
	match String(meta["op"]):
		"load":
			if int(meta["epoch"]) == _epoch:
				_ready_load = _epoch
				landed = 0
				said.emit("")
		"window":
			if int(meta["epoch"]) != _epoch:
				return
			var path := String(m["wav"])
			var l := Landing.new()
			l.epoch = _epoch
			l.seq = int(meta["seq"])
			l.t0 = float(meta["t0"])
			l.t1 = float(meta["t1"])
			l.task = WorkerThreadPool.add_task(_decode.bind(l, path), true)  # heard as it is made
			_landing.append(l)


## A window's samples decoded into [param l] from [param path] ([method _frames_of]), on a worker.
static func _decode(l: Landing, path: String) -> void:
	l.frames = _frames_of(path)


## A window's samples as frames: the host's raw float32, left and right interleaved.
static func _frames_of(path: String) -> PackedVector2Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PackedVector2Array()
	var raw := f.get_buffer(f.get_length()).to_float32_array()
	f.close()
	Files.remove(path)
	var out := PackedVector2Array()
	out.resize(raw.size() / 2)
	for i in out.size():
		out[i] = Vector2(raw[2 * i], raw[2 * i + 1])
	return out


# --- the window -----------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_drain()
	if _host == "provisioning":
		_start_host()
	if _pid > 0 and _host in ["starting", "up"] and not Subprocess.alive(_pid) and not Subprocess.closing():
		_host = "dead"
		said.emit("⚠  the music host stopped - see the ghost/music lines in the log")
	_landed()
	_sing()
	if not _open or _playback == null:
		return
	_ask()
	_push()
	_buffer()
	var heard := position()
	if own != null:
		if heard >= _length - 0.05 and _queue.is_empty() and _asked + _from >= _length:
			stop_song()
		return
	Spectrum.known = _grid
	var now := Spectrum.current.time - Spectrum.stepped
	Spectrum.known_origin = now - heard
	if _subtitles != null and is_instance_valid(_subtitles):
		_subtitles.set("time_base", now - heard)
	if heard >= _length - 0.05 and _queue.is_empty() and _asked + _from >= _length:
		stop_song()


## Windows asked of the host, on to the song's end, each ending on a bar. A line of any voice not yet sung holds them back at the
## bar line before its take could begin until its take comes - what is made then runs out and the player buffers ([method
## _buffer]); a line no voice can sing goes without.
func _ask() -> void:
	if _ready_load != _epoch or _host != "up":
		return
	var length := _length
	while _from + _asked < length - 0.001 and _asking < 2:
		var made_to := _from + _asked
		var t1 := minf(_bar_at(made_to + WINDOW, true), length)
		var wait := _unready(made_to, t1)
		if wait != null:
			if not _voice_alive():
				_miss(wait.id)  # nobody left to sing it
				continue
			var stop := _bar_at(wait.at - TAKE_LEAD, false)
			if stop <= made_to + 0.01:
				return
			t1 = stop
		_window(made_to, t1)
		_asked = t1 - _from


## A window of the song asked of the host: [param t0]..[param t1].
func _window(t0: float, t1: float) -> void:
	_seq += 1
	var id := _send({"op": "window", "t0": t0, "t1": t1,
		"out": _folder.path_join("stream").path_join("w%d_%d.f32" % [_epoch, _seq])})
	_pending[id] = {"op": "window", "epoch": _epoch, "t0": t0, "t1": t1, "seq": _seq}
	_asking += 1
	_inflight += t1 - t0


## THE PLAYER BUFFERS: playing with less than BUFFER_LOW seconds made left to hear and nothing more on its way, it pauses
## itself where it is (saying what it waits for); held so, it plays on once BUFFER_FULL seconds are made, or the song is
## made to its end. Pause and Play are the author's either way.
func _buffer() -> void:
	if not _open:
		return
	if _prerolling:
		# held from the start: what it waits for, while nothing more is on its way
		_say_waiting(_queue.is_empty() and _inflight <= 0.0)
		return
	var left := float(_pushed - _heard()) / RATE
	var made := left
	for q: Variant in _queue:
		made += float((q as Landed).frames.size()) / RATE
	var done := _from + _asked >= _length - 0.001 and _asking == 0
	if _buffering:
		if made >= BUFFER_FULL or (done and _inflight <= 0.0):
			_buffering = false
			_hold(false)
			_say_waiting(false)
		else:
			_say_waiting(true)
	elif _want_play and not _paused() and left < BUFFER_LOW and _queue.is_empty() and not done:
		_buffering = true
		_hold(true)
		_say_waiting(true)


## The status line: what the player waits for while it buffers ([param on]), and nothing once it plays on.
func _say_waiting(on: bool) -> void:
	var line := ""
	if on:
		var waiting := _unready(_from + _asked, _from + _asked + WINDOW)
		line = ("buffering: singing \"%s\"" % waiting.text) if waiting != null else "buffering"
	if line != _waiting_said:
		_waiting_said = line
		said.emit(line)


func _bar_len() -> float:
	return float(_score.get("beat", 0.5)) * int(_score.get("meter", Composer.METER))


## The bar line at or after (or before) song second [param t].
func _bar_at(t: float, after: bool) -> float:
	var start := float(_score.get("start", 0.0))
	var k := (t - start) / _bar_len()
	return start + (ceilf(k - 1e-4) if after else floorf(k + 1e-4)) * _bar_len()


func _landed() -> void:
	var still: Array = []
	for w: Landing in _landing:
		if not WorkerThreadPool.is_task_completed(w.task):
			still.append(w)
			continue
		WorkerThreadPool.wait_for_task_completion(w.task)
		if w.epoch != _epoch:
			continue
		_asking = maxi(_asking - 1, 0)
		_inflight = maxf(0.0, _inflight - (w.t1 - w.t0))
		landed += 1
		_queue.append(window_of(w.seq, w.t0, w.t1, w.frames))
	_landing = still
	_queue.sort_custom(_by_seq)


## Whether window [param a] is heard before [param b].
static func _by_seq(a: Landed, b: Landed) -> bool:
	return a.seq < b.seq


func _push() -> void:
	if _playback == null:
		return
	while _segments.size() > 1 and (_segments[1] as Segment).at <= _heard():
		_segments.pop_front()
	while not _queue.is_empty():
		var head: Landed = _queue[0]
		var frames := head.frames
		var room := int(_playback.get_frames_available())
		if room <= 0:
			return
		if not head.started:
			head.started = true
			var seg := Segment.new()
			seg.at = _pushed
			seg.t0 = head.t0
			_segments.append(seg)
		if frames.size() <= room:
			_playback.push_buffer(frames)
			_pushed += frames.size()
			_queue.pop_front()
		else:
			_playback.push_buffer(frames.slice(0, room))
			_pushed += room
			head.frames = frames.slice(room)
			break
	if _prerolling and _pushed >= int(PREROLL * RATE):
		_prerolling = false
		_hold(false)


# --- the voice ------------------------------------------------------------------------------------------

## Every line's kept take, read from the takes folder (a bake's and this stream's are one set).
func _read_takes() -> void:
	_takes.clear()
	for l: Line in _held:
		var wav := l.take
		var meta := wav.get_basename() + ".json"
		if FileAccess.file_exists(wav) and FileAccess.file_exists(meta):
			var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta))
			if got is Dictionary:
				_takes[l.id] = {"wav": wav, "at": l.at + float((got as Dictionary).get("start", 0.0)), "voice": l.key}


## The takes folder changed under it (a bake sang lines): what is kept there is read again and the host told.
func takes_changed() -> void:
	_read_takes()
	if _host == "up":
		_send({"op": "takes", "takes": _known_takes()})


func _known_takes() -> Array:
	var out: Array = []
	for i: Variant in _takes:
		out.append(_takes[i])
	return out


## The earliest line of any voice sung in [param t0]..[param t1] with no take yet ([Line]), null for none (a line the voice host
## could not sing, or that has gone without, is waited for no more).
func _unready(t0: float, t1: float) -> Line:
	var first: Line = null
	for l: Line in _held:
		if l.at >= t1 + TAKE_LEAD or l.at + l.length <= t0 or _takes.has(l.id) or _missed.has(l.id):
			continue
		if _failed.has(l.take):
			continue
		if first == null or l.at < first.at:
			first = l
	return first


## Line [param i] (its id) goes without its take, no voice able to sing it: its words leave the subtitles.
func _miss(i: String) -> void:
	_missed[i] = true
	_show_words()


## The subtitles' words: every line that is sung or still to be.
func _show_words() -> void:
	if _subtitles == null or not is_instance_valid(_subtitles):
		return
	var words: Array = SongBake.words_of(_score)
	if not _missed.is_empty():
		words = words.filter(func(w: Dictionary) -> bool: return not _missed.has(String(w.get("line", ""))))
	_subtitles.set("words", words)


func _voice_alive() -> bool:
	return _bake != null and _bake.voice_alive()


static func _phrase_length(p: Dictionary) -> float:
	var end := 0.0
	for w: Variant in p["words"]:
		for n: Variant in w["notes"]:
			end = maxf(end, float(n["t"]) + float(n["len"]))
	return end


## The next line ahead of the ear sung, one at a time, nearest first (a section's lead before the voices
## singing with it): every voice's lines are waited for alike.
func _sing() -> void:
	if not _singing.is_empty() or _bake == null or _bake.busy():
		return
	# stopped, it sings ahead of where it would start only once the voice host is up (never started just for that)
	if not _open and not _bake.voice_up():
		return
	var now := position()
	for line: Variant in _sing_order:
		var l: Line = line
		# a line whose stretch is made already is not heard: the window went without it
		if _takes.has(l.id) or l.at + l.length < maxf(now, _from + _asked):
			continue
		var wav := l.take
		if _missed.has(l.id) or _failed.has(wav):
			continue
		var host := _bake.voice()
		if not _bake.voice_up():
			return
		if not host.synthesized.is_connected(_on_sung):
			host.synthesized.connect(_on_sung)
			host.failed.connect(_on_failed)
		var singer := SongBake.singer_of(l.singer)
		_singing = wav
		_sing_id = host.sing(l.words, SongBake.voice_of(singer), _singing, SongBake.params_of(singer), l.style)
		return


func _on_failed(stage: String, why: String) -> void:
	if stage != "sing" or _singing.is_empty():
		return
	_failed[_singing] = true
	_singing = ""
	_sing_id = -1
	said.emit("⚠  a line could not be sung: %s" % why)


## A take a bake sang ([signal SongBake.take_sung]): every line of the score now that it serves.
func _on_take(wav: String, start: float) -> void:
	_serve(wav, start)


## Every line of the score now whose take is [param wav] given it, and the host told.
func _serve(wav: String, start: float) -> void:
	for l: Line in _held:
		if l.take == wav:
			_takes[l.id] = {"wav": wav, "at": l.at + start, "voice": l.key}
	if _host == "up":
		_send({"op": "takes", "takes": _known_takes()})
	sung.emit()


## A take sung: its timing kept beside it, and every line of the score now that it serves (a line sung
## again is one take; a score changed while it was sung may have none).
func _on_sung(id: int, msg: Dictionary) -> void:
	if id != _sing_id or _singing.is_empty():
		return
	var wav := _singing
	_singing = ""
	_sing_id = -1
	if not bool(msg.get("ok", true)) or not FileAccess.file_exists(wav):
		return
	Files.write_text(wav.get_basename() + ".json",
		JSON.stringify({"start": float(msg.get("start", 0.0)), "duration": float(msg.get("duration", 0.0))}))
	_serve(wav, float(msg.get("start", 0.0)))
