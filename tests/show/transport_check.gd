extends Node

## transport_check - one transport for every mode, driven through the bar.
##
##   tests/run_boot_probe.sh tests/show/transport_check.gd 120
##
## A song: play, pause, seek and stop through the bar's own buttons and rail, and the clock stands still
## while paused, inside the held intro and the tail as well as in the music (the control: the same pause
## with the bookend counters left running moves the clock).
##
## A reading: the Generative panel conducts (Spectrum.conduct), and the bar's play, pause, seek and stop
## reach it; after Stop nothing is left on the rail, and once the panel is gone no hook is left.
##
## Waiting is not a pause ([method Spectrum.set_waiting]: a table's physics behind a live show): the clock
## stands still in the intro and the music, the transport still plays and says it is catching up, and a
## pause taken while it waits outlasts the wait (the control: the wait over, the clock runs).
##
## A show never goes on into a stall ([constant Spectrum.DRAWN]): a stream begun is held, its player with it, until frames in
## a row have come in time - a long one starts the count again, another wait stops it, and the last wait let go takes the hold
## again - and never for more frames than its most (the controls: frames in time let it go; a render is never held).
##
## Paused, an arrow walks the picture a frame and a held one runs it, the sound staying where it was; played, a song goes on from
## the frame walked to (the control: while it plays an arrow skips ten seconds). A stream is walked no further ahead than its
## sound is made, and goes on from where it was paused.
##
## Space plays and pauses through the transport, even with a button focused.
##
## What is buffered ([method Spectrum.ready_ahead]): the least of what the conductor has made ahead (a
## reading's voice) and what every part that draws ahead has baked (a table's physics); none said, none
## shown; a negative figure takes a part's off.

const FixtureAudio := preload("res://tests/fixture_audio.gd")
const LEAD := 3.0
const TAIL := 2.0
const LEN := 10.0

var _fails: Array = []
var _bar: Transport


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_bar = preload("res://src/show/transport.gd").new()
	add_child(_bar)
	await _frames(2)
	_ok(not _bar._root.visible, "with nothing loaded the show is untimed and there is no transport")
	await _song()
	await _reading()
	_buffered()
	_drawn()
	Spectrum.stop()
	Spectrum.lead_in = 0.0
	Spectrum.tail = 0.0
	if _fails.is_empty():
		print("transport_check: ALL OK")
		get_tree().quit(0)
		return
	print("transport_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)


## A show held until its picture is drawn at pace: the frames handed to the clock one by one, never the machine's own.
func _drawn() -> void:
	var quick := Spectrum.LONG_FRAME * 0.1
	var slow := Spectrum.LONG_FRAME * 5.0
	Spectrum.stop()
	Spectrum.begin_stream(7, 24000)
	_ok(Spectrum.waiting() and Spectrum._player.stream_paused and Spectrum.transport_playing(),
		"a stream begun plays before its picture is drawn")
	for i in Spectrum.STEADY - 1:
		Spectrum._tick_drawn(quick)
	_ok(Spectrum.waiting(), "a stream goes on before %d frames have come in time" % Spectrum.STEADY)
	# a long frame: the count from the top
	Spectrum._tick_drawn(slow)
	for i in Spectrum.STEADY - 1:
		Spectrum._tick_drawn(quick)
	_ok(Spectrum.waiting(), "a long frame among them does not start the count again")
	Spectrum._tick_drawn(quick)
	_ok(not Spectrum.waiting() and not Spectrum._player.stream_paused, "control: frames in time do not let the show go on")
	# another wait holds it, and let go, the hold is taken again
	Spectrum.set_waiting("check", true)
	Spectrum.set_waiting("check", false)
	_ok(Spectrum.waiting() and Spectrum._player.stream_paused, "the last wait let go, the show goes on before a frame is drawn")
	Spectrum.set_waiting("check", true)
	for i in Spectrum.STEADY + 1:
		Spectrum._tick_drawn(quick)
	Spectrum.set_waiting("check", false)
	_ok(Spectrum.waiting(), "frames drawn while a part still waits count toward the picture's")
	# every frame long: held for its most, never for good
	for i in Spectrum.STEADY_MOST - 1:
		Spectrum._tick_drawn(slow)
	_ok(Spectrum.waiting(), "frames all long let the show go before its most")
	Spectrum._tick_drawn(slow)
	_ok(not Spectrum.waiting(), "a machine whose every frame is long never plays")
	# control: a render's frames are not the wall clock's
	Spectrum.stop()
	Spectrum.render_clock = true
	Spectrum.begin_stream(7, 24000)
	_ok(not Spectrum.waiting(), "control: a render is held for its picture")
	Spectrum.render_clock = false
	Spectrum.stop()


## What is buffered: the least of the parts' and the conductor's, nothing when none says, a part's taken off by a negative figure.
func _buffered() -> void:
	var owner := Node.new()
	_ok(Spectrum.ready_ahead() < 0.0, "the control: nothing says it is ready ahead, and the transport is shown %.1f s buffered"
		% Spectrum.ready_ahead())
	Spectrum.set_ready("table", 12.0)
	_ok(is_equal_approx(Spectrum.ready_ahead(), 12.0), "a table baked 12 s ahead is shown %.1f s buffered"
		% Spectrum.ready_ahead())
	Spectrum.conduct(owner, {"ahead": func() -> float: return 5.0})
	_ok(is_equal_approx(Spectrum.ready_ahead(), 5.0),
		"the voice made 5 s ahead and the table 12, the transport is shown %.1f s buffered - the least" % Spectrum.ready_ahead())
	Spectrum.set_ready("table", -1.0)
	_ok(is_equal_approx(Spectrum.ready_ahead(), 5.0), "the table's taken off, the voice's 5 s is shown %.1f s"
		% Spectrum.ready_ahead())
	Spectrum.release_conductor(owner)
	_ok(Spectrum.ready_ahead() < 0.0, "nothing left saying it is ready, the transport is still shown %.1f s buffered"
		% Spectrum.ready_ahead())
	owner.free()


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Over [param s] seconds, how far the show clock moved.
func _moved(s: float) -> float:
	var t0 := Spectrum.current.time
	await _seconds(s)
	return Spectrum.current.time - t0


func _song() -> void:
	print("-- a song")
	var wav: String = FixtureAudio.silence(LEN)
	_ok(not wav.is_empty(), "the fixture is written")
	Spectrum.lead_in = LEAD
	Spectrum.tail = TAIL
	Spectrum.begin(wav)
	await _frames(20)
	_ok(_bar._root.visible, "a loaded song is timed: the transport shows (Auto and Manual have one now)")
	_ok(Spectrum.transport_playing(), "and the song is playing")
	_ok(Spectrum._held, "inside the held intro to begin with")
	# pause inside the intro, through the bar
	_bar._play.pressed.emit()
	await _frames(2)
	_ok(Spectrum.paused and not Spectrum.transport_playing(), "the bar's ❚❚ pauses it")
	var still := await _moved(0.6)
	_ok(absf(still) < 0.001, "and the clock stands still inside the intro while paused (moved %.3fs)" % still)
	# the control: the intro counter does run when it is not paused
	_bar._play.pressed.emit()
	await _frames(2)
	_ok(Spectrum.transport_playing(), "▶ plays it again")
	var ran := await _moved(0.5)
	_ok(ran > 0.3, "control: unpaused, the intro clock runs (%.2fs in 0.5s)" % ran)
	# waiting holds the intro too, unpaused
	Spectrum.set_waiting("check", true)
	await _frames(2)
	still = await _moved(0.5)
	_ok(absf(still) < 0.001 and not Spectrum.paused, "waiting, the intro clock stands still, unpaused (moved %.3fs)" % still)
	Spectrum.set_waiting("check", false)
	# seek through the rail: a click at three quarters
	var r := _bar._rail()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(r.position.x + r.size.x * 0.75, r.position.y + r.size.y * 0.5)
	click.global_position = click.position
	# In local coordinates: a pointer event pushed as window coordinates is moved through the window's
	# stretch and never reaches the rail.
	get_viewport().push_input(click, true)
	var up := click.duplicate() as InputEventMouseButton
	up.pressed = false
	get_viewport().push_input(up, true)
	await _frames(3)
	var want := 0.75 * Spectrum.scrub_length()
	_ok(absf(Spectrum.scrub_position() - want) < 0.5,
		"a click on the rail seeks there (%.2fs, want %.2fs)" % [Spectrum.scrub_position(), want])
	# pause in the music
	_bar._play.pressed.emit()
	await _frames(2)
	still = await _moved(0.5)
	_ok(Spectrum.paused and absf(still) < 0.001, "paused in the music, the clock stands still (moved %.3fs)" % still)
	await _walked()
	_bar._play.pressed.emit()
	# Waiting is not a pause ([method Spectrum.set_waiting]): the clock stands still, the transport still
	# plays and says it is catching up, and a pause taken meanwhile outlasts the wait
	await _frames(2)
	Spectrum.set_waiting("check", true)
	await _frames(2)
	still = await _moved(0.5)
	_ok(absf(still) < 0.001, "waiting in the music, the clock stands still (moved %.3fs)" % still)
	_ok(not Spectrum.paused and Spectrum.transport_playing(), "and waiting is not paused: the transport still plays")
	_ok(_bar._label.text.contains("catching up"), "and its time says it is catching up: %s" % _bar._label.text)
	Spectrum.transport_pause()
	Spectrum.set_waiting("check", false)
	await _frames(2)
	still = await _moved(0.3)
	_ok(Spectrum.paused and absf(still) < 0.001, "paused while it waited, the wait over, it stays paused (moved %.3fs)" % still)
	Spectrum.transport_play()
	await _frames(2)
	ran = await _moved(0.5)
	_ok(ran > 0.3 and not _bar._label.text.contains("catching up"),
		"control: the wait over and played, the clock runs (%.2fs in 0.5s)" % ran)
	# Into the tail, then pause there
	Spectrum.seek(LEAD + LEN - 0.15)
	var waited := 0.0
	while not Spectrum._tailing and waited < 3.0:
		await _seconds(0.05)
		waited += 0.05
	_ok(Spectrum._tailing, "the song runs into its tail")
	if Spectrum._tailing:
		Spectrum.transport_pause()
		await _frames(2)
		still = await _moved(0.5)
		_ok(absf(still) < 0.001, "and the clock stands still in the tail while paused (moved %.3fs)" % still)
		Spectrum.transport_play()
	# stop through the bar: back to the start, waiting there
	_bar._stop.pressed.emit()
	await _frames(3)
	_ok(Spectrum.paused and Spectrum.scrub_position() < 0.05,
		"■ goes back to the start and waits there (at %.2fs)" % Spectrum.scrub_position())
	# Space plays it, with a button holding the focus
	var b := Button.new()
	add_child(b)
	b.grab_focus()
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	get_viewport().push_input(space)
	await _frames(2)
	_ok(Spectrum.transport_playing(), "Space plays it, with a button focused")
	b.queue_free()
	Spectrum.stop()
	await _frames(3)
	_ok(not _bar._root.visible or not Spectrum.timed(), "a stopped session is untimed again")


## An arrow key [param way] pressed or let go ([param on]).
func _arrow(way: int, on: bool) -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_LEFT if way < 0 else KEY_RIGHT
	k.pressed = on
	get_viewport().push_input(k)


## Paused in the music: the arrows walk the picture.
func _walked() -> void:
	var frame := 1.0 / Spectrum.STEP_FPS
	var at := Spectrum.current.time
	for way: int in [1, 1, -1, -1, -1]:
		var was := Spectrum.current.time
		_arrow(way, true)
		_arrow(way, false)
		await _frames(2)
		var by := Spectrum.current.time - was
		# (the first lands on a whole frame, up to half of one more or less)
		_ok(absf(by - float(way) * frame) < frame * 0.51 and absf(Spectrum.current.time * Spectrum.STEP_FPS
			- roundf(Spectrum.current.time * Spectrum.STEP_FPS)) < 0.01,
			"paused, an arrow walks the picture a frame (%+.4fs, %s)" % [by, _bar._label.text])
	_ok(absf(Spectrum.mixed_time() - at) < 0.001 and Spectrum.paused, "and what is heard stays where it was paused")
	var was := Spectrum.current.time
	_arrow(-1, true)
	await _seconds(Transport.ROLL_AFTER + 0.5)
	_arrow(-1, false)
	await _frames(2)
	var ran := was - Spectrum.current.time
	_ok(ran > 0.2 and ran < 1.2, "held, it runs back at the show's pace (%.2fs in half a second)" % ran)
	var still := await _moved(0.3)
	_ok(absf(still) < 0.001, "let go, it stands (moved %.3fs)" % still)
	was = Spectrum.current.time
	Spectrum.transport_play()
	await _frames(1)
	_ok(not Spectrum.stepping() and absf(Spectrum.current.time - was) < 0.3 and absf(was - at) > 0.2,
		"played, a song goes on from the frame walked to (%.2fs, from %.2fs)" % [Spectrum.current.time, was])
	was = Spectrum.current.time
	_arrow(1, true)
	_arrow(1, false)
	await _frames(2)
	_ok(Spectrum.current.time - was > 2.0 or Spectrum._tailing, "control: playing, an arrow skips ten seconds")
	Spectrum.seek(LEAD + LEN * 0.5)
	await _frames(2)
	Spectrum.transport_pause()
	await _frames(2)


func _reading() -> void:
	print("-- a reading")
	Spectrum.lead_in = 0.0
	Spectrum.tail = 0.0
	var ed: ReadingPanel = ReadingPanel.new()
	ed._build_panel()
	ed._doc._sync = false
	ed._doc._fields = {}
	# the panel goes IN the tree, as speak_stop_check puts it: a Range outside it emits nothing
	ed.remove_child(ed._panel)
	add_child(ed._panel)
	var ended := [0]
	ed.end_stream = func() -> void: ended[0] += 1
	# what _ready does (it would start the voice host, which nothing here needs)
	Spectrum.conduct(ed, ed.transport_hooks())
	await _frames(2)
	_ok(_bar._root.visible, "a panel with a voice is timed before anything plays: the transport shows")
	_ok(_bar._play.disabled, "and its Play waits for a voice to load")
	ed._can_play = true
	ed._text.text = "The first sentence is here. The second one follows it. A third ends the reading."
	ed._stream.plan(ed._text.text)
	ed._stream._sync_speak_buttons()
	await _frames(2)
	_ok(Spectrum.seekable() and Spectrum.scrub_length() > 0.0, "a planned reading is on the rail")
	_ok(Spectrum.transport_playing(), "and reads as playing")
	_bar._play.pressed.emit()
	await _frames(1)
	_ok(Spectrum.paused and not Spectrum.transport_playing(), "the bar's ❚❚ pauses the reading")
	var heard := ed._stream.position()
	for i in 3:
		Spectrum.step_frames(1)
	await _frames(1)
	_ok(is_equal_approx(ed._stream.position(), heard) and Spectrum.stepped <= maxf(ed._stream.ahead(), 0.0) + 0.001,
		"a reading is walked no further than its voice is made (%.3fs on, %.3fs made)" % [Spectrum.stepped, ed._stream.ahead()])
	_bar._play.pressed.emit()
	await _frames(1)
	_ok(not Spectrum.paused and Spectrum.transport_playing(), "▶ carries it on")
	_ok(Spectrum.stepped == 0.0, "from where it was paused")
	var t := Spectrum.scrub_length() * 0.6
	Spectrum.seek(t)
	_ok(ed._stream._seek_k >= 0, "a seek on the rail goes to the reading, by sentence (to %d)" % ed._stream._seek_k)
	ed._stream._seek_k = -1
	_bar._stop.pressed.emit()
	await _frames(1)
	_ok(ended[0] == 1, "■ ends the reading and hands the stage back (end_stream %d)" % ended[0])
	_ok(not Spectrum.seekable() and Spectrum.scrub_length() == 0.0,
		"after a stop nothing is left on the rail")
	_ok(not Spectrum.conductor().is_empty(), "the panel still conducts: ▶ reads again from the top")
	# Leaving: the panel goes, and its hooks with it
	ed._panel.free()
	ed.free()
	await _frames(2)
	_ok(Spectrum.conductor().is_empty(), "the panel gone, no hook is left")
	_ok(not Spectrum.timed(), "and the show is untimed")
	await _seconds(1.0)
	_ok(not _bar._root.visible, "so the transport has gone too")
