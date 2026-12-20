extends "res://tests/probe_case.gd"

## stage_process_check - THE SHOW PLAYS IN A PROCESS OF ITS OWN AND NEVER HOLDS THIS ONE UP ([StageFront], [StageMain]): the real
## app, a note with a song and a scene opened in it, and the stage it starts. It holds:
##
## - the note's picture is shown, in the room the window has for it, and none of it is drawn here (no stage, no show attached);
## - Play, Pause, a seek and Stop are shown as done the moment they are pressed, and the stage does them;
## - told that nobody sees it, the stage draws seldom, and all it can once told again;
## - the stage frozen (its process stopped), the window's frames go on, a press is still answered at once and it is said to be
##   busy; let go of, another takes its place and goes on from where the show was;
## - the note closed and opened again is shown again by the same stage;
## - the app's session ended, no stage is left running;
## - CONTROL: with the split not wanted, the same note is played here, no process started.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/stage_process_check.gd 400

const ROOT := "user://stage_process_check"
const App := preload("res://tests/app_reach.gd")
const SONG_S := 40
const RATE := 22050
## How many times over a wait may take what it takes with the machine to itself: it ends as what it waits for comes.
const SLACK := 4.0
## The longest a frame of the window's may take while the stage is frozen, let go of and started (ms): five of a 60 Hz screen's
## frames and what a busy machine adds.
const FRAME_MOST := 250

var _last := 0
var _longest := 0


func _ready() -> void:
	_run.call_deferred()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _last > 0:
		_longest = maxi(_longest, now - _last)
	_last = now


func _run() -> void:
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	DirAccess.make_dir_recursive_absolute(ROOT + "/notes")
	get_window().size = Vector2i(1600, 900)
	var path := _note()
	StageFront.for_test = true
	var main := App.made()
	add_child(main)
	var front: StageFront = main._front
	_ok(front != null, "the app starts a stage of its own")
	if front == null:
		get_tree().quit(1)
		return
	var said := PackedStringArray()
	front.said.connect(func(t: String) -> void: said.append(t))
	App.open(main, path)
	_ok(await _until(func() -> bool: return front.visible and Spectrum.scrub_length() > 0.0, 45.0), "the note's picture comes")
	_ok(Spectrum.scrub_length() >= SONG_S and Spectrum.scrub_length() < SONG_S + 20.0,
		"the bar is as long as the song and what holds it (%.1f s)" % Spectrum.scrub_length())
	_ok(absf(front.size.aspect() - 16.0 / 9.0) < 0.01 and front.size.x > 400.0, "in its room, at its own shape (%s)" % front.size)
	_ok(main._stage == null or not main._stage_view.visible, "nothing of it is drawn in this process")

	# the transport
	Spectrum.transport_play()
	_ok(Spectrum.transport_playing(), "Play is shown as done at once")
	_ok(await _until(func() -> bool: return bool(front.state["playing"]) and Spectrum.scrub_position() > 1.0, 10.0), "...and it plays")
	Spectrum.seek(20.0)
	_ok(front.texture != null and not _flat(front.texture.get_image()), "...a picture of something")
	_ok(absf(Spectrum.scrub_position() - 20.0) < 0.01, "a seek is shown as done at once")
	_ok(await _until(func() -> bool: return float(front.state["position"]) > 20.5, 10.0), "...and the show goes on from there")
	Spectrum.transport_pause()
	_ok(not Spectrum.transport_playing(), "Pause is shown as done at once")
	_ok(await _until(func() -> bool: return not bool(front.state["playing"]), 5.0), "...and it is paused")
	Spectrum.transport_play()
	await _until(func() -> bool: return bool(front.state["playing"]) and float(front.state["position"]) > 22.0, 10.0)

	# for a window nobody sees: drawn seldom, and then as before
	front.seldom(true)
	await get_tree().create_timer(1.0).timeout
	var few := await _pictures(front, 2.0)
	front.seldom(false)
	await get_tree().create_timer(1.0).timeout
	var many := await _pictures(front, 2.0)
	_ok(few >= 1 and few <= 8 and many > few * 2, "told to, it draws seldom, and all it can again (%d, then %d in 2 s)"
		% [few, many])

	# frozen
	var was := front.stage_pid
	# (what a frame takes on this machine as it is now, with nothing wrong: a busy one's are long by themselves)
	_longest = 0
	await get_tree().create_timer(4.0).timeout
	var most := maxi(FRAME_MOST, _longest * 2)
	var at := Spectrum.scrub_position()
	OS.execute("kill", ["-STOP", str(was)])
	front._process_of.hung_s = 5.0
	front._process_of.fell.connect(func(_why: String) -> void: front._process_of.hung_s = 45.0)
	_longest = 0
	_ok(await _until(func() -> bool: return not said.is_empty(), 6.0), "a stage whose frames stopped is said to be busy")
	Spectrum.transport_pause()
	_ok(not Spectrum.transport_playing(), "...and a press is answered meanwhile")
	Spectrum.transport_play()
	_ok(await _until(func() -> bool: return front.stage_pid != was and front.visible and bool(front.state.get("playing", false)) \
		and float(front.state.get("position", 0.0)) > 5.0, 45.0), "another takes its place and plays on")
	_ok(absf(Spectrum.scrub_position() - at) < 8.0, "...from where the show was (%.1f, then %.1f)"
		% [at, Spectrum.scrub_position()])
	_ok(_longest < most, "the window's frames went on all the while (the longest %d ms of %d)" % [_longest, most])
	_ok(not _alive(was), "the frozen one is gone")

	# left and opened again
	var same := front.stage_pid
	main.leave_mode()
	await get_tree().process_frame
	_ok(not front.visible, "the note left, its picture is gone")
	_ok(await _until(func() -> bool: return App.notes(main) != null, 5.0), "...and the list is back")
	App.open(main, path)
	_ok(await _until(func() -> bool: return front.visible and Spectrum.scrub_length() > 0.0, 30.0) and front.stage_pid == same,
		"opened again, the same stage shows it")

	# the end
	main.queue_free()
	await get_tree().create_timer(1.5).timeout
	_ok(not _alive(same), "the app gone, so is its stage")

	# the control
	StageFront.for_test = false
	var one := App.made()
	add_child(one)
	_ok(one._front == null, "CONTROL: not wanted, no stage is started")
	App.open(one, path)
	_ok(await _until(func() -> bool: return one._stage_view != null and one._stage_view.visible, 30.0),
		"CONTROL: ...and the show is drawn in this process")
	print("stage_process_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


# The different pictures shown in [param seconds].
func _pictures(front: StageFront, seconds: float) -> int:
	var seen := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await get_tree().process_frame
		if front.texture != null:
			seen[hash(front.texture.get_image().get_data())] = true
	return seen.size()


func _until(so: Callable, most: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(most * SLACK * 1000.0):
		if so.call():
			return true
		await get_tree().process_frame
	return false


# Whether process [param pid] runs, or is stopped but there.
func _alive(pid: int) -> bool:
	return DirAccess.dir_exists_absolute("/proc/%d" % pid) \
		and not FileAccess.get_file_as_string("/proc/%d/stat" % pid).contains(") Z ")


func _flat(im: Image) -> bool:
	var first := im.get_pixel(0, 0)
	for y in range(0, im.get_height(), 17):
		for x in range(0, im.get_width(), 17):
			if not im.get_pixel(x, y).is_equal_approx(first):
				return false
	return true


# A note with a song of its own making and a scene shown full frame.
func _note() -> String:
	var wav := ROOT + "/song.wav"
	var pcm := PackedByteArray()
	pcm.resize(SONG_S * RATE * 2)
	for i in SONG_S * RATE:
		pcm.encode_s16(i * 2, int(9000.0 * sin(TAU * 220.0 * i / RATE) * (0.5 + 0.5 * sin(TAU * 2.0 * i / RATE))))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = pcm
	s.save_to_wav(wav)
	var path := ROOT + "/notes/apart.md"
	Files.write_text(path, "---\ntitle: Apart\nghost:\n  song:\n    path: %s\n  format:\n    use: full\n---\nA note.\n"
		% ProjectSettings.globalize_path(wav))
	return path
