extends Node
class_name ShowcaseRecorder

## ShowcaseRecorder - the README's recording, inside the second ghost that [Showcase] starts under Movie
## Maker with `--showcase <work>`. It makes the demo note ([method Showcase.make_demo_note]), opens it the way
## the notes list does, presses Play, and quits once [method Showcase.frames] frames have been drawn since.
## [Showcase] keeps the last of the frames Movie Maker wrote, so the boot and the note opening never show.
##
## Everything it writes is under the work folder: the song, the note (`NoteStore.root`) and, from its
## process environment, user:// itself. As it plays it collects the files the show has loaded ([method
## Showcase.loaded_files]), more than once because a freed resource leaves the cache, into `capture.json`.

## The song: 120 bpm, so the prisms have a beat to move on.
const BPM := 120.0
const RATE := 22050

var main: Node
var work := ""
var _left := -1
var _files := {}


func _ready() -> void:
	set_process(false)
	_run.call_deferred()


func _run() -> void:
	var notes := work.path_join("notes")
	Files.remove_tree(notes)
	DirAccess.make_dir_recursive_absolute(notes)
	NoteStore.root = notes
	NoteUpload.root = work.path_join("readings")
	var song := work.path_join("showcase.wav")
	if FileAccess.file_exists(song):
		Files.remove(song)
	var note := Showcase.make_demo_note(song)
	if note.is_empty():
		_fail("could not make the note")
		return
	main.call(&"open_note", note)
	#A first run opens the Setup panel (`[deps] open` defaults to true, and this user:// is new), and so
	#does any problem its probe finds later: closed now and after each, so the picture is the note and its show
	var ch: Chrome = main.get(&"_chrome")
	ch.set_environment_open(false, false)
	ch.environment.problem_found.connect(func() -> void: ch.set_environment_open(false, false))
	# the panel loads the song once its cards have applied the note's blocks
	for i in 120:
		if Spectrum.has_audio() and Director.is_attached():
			break
		await get_tree().process_frame
	if not Spectrum.has_audio() or not Director.is_attached():
		_fail("the note's song or picture did not come up")
		return
	# the first frames of a show build its scene: settled, then played
	for i in 10:
		await get_tree().process_frame
	# the Agents card stands beside the song and the format (they name roles) but shows nothing of the show: hidden,
	# its chip with it
	for n in get_tree().get_nodes_in_group(SidePanel.GROUP):
		for c: Card in (n as SidePanel).cards():
			if c.key == "agents":
				c.visible = false
	Spectrum.transport_play()
	_left = Showcase.frames()
	set_process(true)


func _process(_dt: float) -> void:
	_left -= 1
	if _left % Showcase.FPS == 0:
		_collect()
	if _left > 0:
		return
	set_process(false)
	_finish()


## The recording done: what was loaded written beside it, and the app quits.
func _finish() -> void:
	_collect()
	Files.write_text(work.path_join("capture.json"), JSON.stringify({"frames": Showcase.frames(), "files": _files.keys()}, "\t"))
	print("ghost showcase: recorded %d frames, %d files loaded" % [Showcase.frames(), _files.size()])
	get_tree().quit(0)


func _collect() -> void:
	for p in Showcase.loaded_files():
		_files[p] = true


func _fail(why: String) -> void:
	printerr("ghost showcase: " + why)
	get_tree().quit(1)


## A small song to [param path], [method Showcase.song] seconds: a soft kick on every beat, a
## tick between, and a low chord that swells and falls back each bar - made, not found, and the
## same every time. False when it could not be written.
static func write_song(path: String) -> bool:
	var length := Showcase.song()
	if length <= 0.0:
		return false
	var n := int(length * RATE)
	var beat := 60.0 / BPM
	var chord := [110.0, 130.81, 164.81, 220.0]          # A minor, low
	var noise := RandomNumberGenerator.new()
	noise.seed = 5
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var tb := fmod(t, beat)
		# the kick: a sine falling from 150 to 50 Hz, gone in a quarter of a beat
		var kick := sin(TAU * (50.0 * tb + 100.0 * (1.0 - exp(-tb * 30.0)) / 30.0)) * exp(-tb * 9.0)
		# the tick on the off-beat
		var to := fmod(t + beat * 0.5, beat)
		var tick := (noise.randf() * 2.0 - 1.0) * exp(-to * 60.0) * 0.18
		# the chord swells over each bar
		var bar := fmod(t, beat * 4.0) / (beat * 4.0)
		var pad := 0.0
		for hz: Variant in chord:
			pad += sin(TAU * float(hz) * t)
		pad *= 0.05 * sin(PI * bar)
		# the song fades in and out over a quarter second, so its loop has no click
		var edge := clampf(minf(t, length - t) / 0.25, 0.0, 1.0)
		var v := clampf((kick * 0.7 + tick + pad) * edge, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return Files.save_wav(wav, path).is_empty()
