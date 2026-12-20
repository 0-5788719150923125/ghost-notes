extends RefCounted
class_name ScreenFilm

## ScreenFilm - a film played on a screen in a scene (a Dispatch desk's terminal, its little monitors) or over the whole frame
## ([FilmOver]): its picture a texture of the frame at a moment of the film, its sound heard in step. A pure function of the
## film's time: a scrub lands on the frame there, and a render shows the frame a live show showed.
##
## The picture is decoded by FFmpeg, piped as raw frames into a thread of its own from the moment asked for ([constant AHEAD]
## frames ahead of it at most); the app's thread only puts the frame due into the texture. A moment behind what is decoded, or far
## past it, starts the decoder again there, no more often than every [constant AGAIN_MS] live: a drag along the rail asks for
## many. A render ([param wait] in [method frame_at]) waits for the frame due; live, the newest decoded before it is up until it
## comes.
##
## [member planar], a frame is the video's own: its light, and under it its color at half the size (NV12), in one gray texture a
## shader puts together (shaders/film_over.gdshader) - a third of the bytes, which is what lets a whole frame at full size keep
## up.
##
## ITS PICTURE MAY END BEFORE ITS LENGTH SAYS (its sound goes on): the decoder's own end is the last frame there is
## ([member _last]), held from there on and never waited past.
##
## The sound is a WAV or an OGG beside the film, loaded on a worker, played by a player of its own on the mixer's track for what
## the show makes, under the node its scene hands it ([method hear]), kept to the film's time ([method Mixer.follow]).
##
## A film is `{video, sound, secs, size, fps}` (absolute paths, seconds, pixels, frames a second) - what [NoteFilm] makes of a
## note, or what [FilmFiles] reads of a video file or an address.

## Frames decoded ahead of the one due, at most; how far past what is decoded a moment may be before the decoder starts again
## there (frames); how long a render waits for a frame (ms).
const AHEAD := 30
const JUMP := 45
const WAIT_MOST := 8000
## The least between two beginnings of the decoder, live (ms); the most read off its pipe at once (bytes: what a pipe holds).
const AGAIN_MS := 150
const READ := 65536
## How far before where nothing was left the picture's end is looked for (frames; under [constant AHEAD]).
const BACK := 20
## The largest a picture is decoded at (px): a screen in a scene is never larger in the frame.
const LARGEST := Vector2i(960, 720)

var video := ""
var sound := ""
var secs := 0.0
var fps := 30.0
var size := Vector2i.ZERO
## Its frames as the video has them, light and color apart, rather than as colors.
var planar := false
## How loud it is heard, over its own (dB).
var level := 0.0

var _tex: ImageTexture = null
var _shown := -1                 # the frame in the texture
var _thread: Thread = null
var _lock := Mutex.new()
var _frames := {}                # frame index -> Image, decoded
var _from := -1                  # the earliest frame it can still give: where the decoder began, or the last taken
var _hi := -1                    # the last frame it decoded
var _due := 0                    # the frame due now, which the decoder keeps ahead of
var _quit := false
var _pid := -1
var _player: AudioStreamPlayer = null
var _stream: AudioStream = null
var _loading := -1               # the sound's load on a worker
var _loaded: Array = []          # ...what it loaded
var _began_ms := -AGAIN_MS       # when the decoder was last begun
var _last := -1                  # the last frame there is, as the decoder came to it (-1 until it has)
var _back := -1                  # where the picture's end is looked for, while it is (-1 while it need not be)
var _broken := false             # the decoder had nothing to give, even from the film's beginning
var _took := -1                  # the frame last taken off it


## The film [param film] (`{video, sound, secs, size, fps}`), decoded at [param largest] pixels at most, [param as_planes] its
## frames [member planar].
func _init(film: Dictionary, largest := LARGEST, as_planes := false) -> void:
	planar = as_planes
	video = String(film.get("video", ""))
	sound = String(film.get("sound", ""))
	secs = float(film.get("secs", 0.0))
	fps = maxf(float(film.get("fps", 30.0)), 1.0)
	var s: Variant = film.get("size", Vector2i(640, 480))
	var want := Vector2i(s) if s is Vector2i \
		else (Vector2i(int((s as Array)[0]), int((s as Array)[1])) if s is Array and (s as Array).size() >= 2
		else Vector2i(640, 480))
	var k := minf(1.0, minf(float(largest.x) / float(maxi(want.x, 1)), float(largest.y) / float(maxi(want.y, 1))))
	size = Vector2i(maxi(2, int(want.x * k) / 2 * 2), maxi(2, int(want.y * k) / 2 * 2))


## Whether it has a picture to play.
func playable() -> bool:
	return not video.is_empty() and FileAccess.file_exists(video) and secs > 0.0


## How many frames it has.
func frames() -> int:
	return maxi(1, int(ceil(secs * fps)))


## The frame at [param t] seconds into the film (its first before it, its last after it), as a texture - the one up until the
## frame due is decoded, unless [param wait] (a render: the frame due, waited for). Null before any frame is decoded.
func frame_at(t: float, wait := false) -> Texture2D:
	if not playable():
		return null
	var i := index_at(t)
	if i == _shown and _tex != null:
		return _tex
	var img := image_at(t, wait)
	if img == null:
		return _tex
	if _tex == null or Vector2i(_tex.get_size()) != img.get_size():
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	_shown = _took
	return _tex


## The frame's index at [param t] seconds into the film.
func index_at(t: float) -> int:
	return clampi(int(floor(maxf(t, 0.0) * fps)), 0, _last if _last >= 0 else frames() - 1)


## The frame at [param t] seconds into the film as decoded ([method frame_at]'s), null where it is not decoded yet (waited for
## where [param wait]).
func image_at(t: float, wait := false) -> Image:
	if not playable():
		return null
	var img := _image_now(t, wait)
	var till := Time.get_ticks_msec() + WAIT_MOST
	while img == null and wait and not _broken and Time.get_ticks_msec() < till:
		OS.delay_msec(4)
		img = _image_now(t, wait)
	return img


# The frame at [param t] if it is there now, the decoder begun where it is behind it.
func _image_now(t: float, wait: bool) -> Image:
	var i := index_at(t)
	_lock.lock()
	var ending := _last < 0 and _back >= 0
	if ending:
		i = _back
	var behind := _thread == null or i < _from or i > _hi + JUMP
	_due = i
	_lock.unlock()
	if behind and not _broken:
		if not wait and Time.get_ticks_msec() - _began_ms < AGAIN_MS:
			return null
		_start(i)
	return _take(i, not wait) if not ending else null


## Its sound at [param t] seconds into the film under [param host] while [param on] (silent while not), held while [param paused]:
## started there, sought where it strays. [param wait]: loaded here and now (a render), never waited for live.
func hear(t: float, host: Node, on: bool, paused := false, wait := false) -> void:
	if sound.is_empty() or not FileAccess.file_exists(sound):
		return
	if _stream == null:
		_load_sound(wait)
		if _stream == null:
			return
	if _player == null:
		_player = Mixer.player(&"made", host, _stream, "Film sound")
	_player.volume_db = level
	Mixer.follow(_player, t, on, paused)


## Stop decoding and hearing it, and let go of what it holds.
func stop() -> void:
	_end_decoder()
	if _loading >= 0:
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
	if _player != null and is_instance_valid(_player):
		_player.stop()
		_player.queue_free()
	_player = null


# --- the decoder ---------------------------------------------------------------------------------------------------------

## The decoder begun again at frame [param i].
func _start(i: int) -> void:
	_end_decoder()
	_began_ms = Time.get_ticks_msec()
	_lock.lock()
	_frames = {}
	_from = i
	_hi = i - 1
	_due = i
	_quit = false
	_lock.unlock()
	var info := Subprocess.start_with_pipe("ffmpeg", args_for(video, float(i) / fps, fps, size, planar), "film frames")
	_pid = int(info.get("pid", -1))
	var pipe: FileAccess = info.get("stdio")
	if _pid <= 0 or pipe == null:
		return
	_thread = Thread.new()
	_thread.start(_decode.bind(pipe, i))


## What FFmpeg is told: from [param from] seconds of [param path], at [param rate] frames a second and [param px] pixels, raw RGBA
## frames out of its standard output ([param as_planes], NV12 as the shader reads it: BT.709, its whole range), its sound left.
static func args_for(path: String, from: float, rate: float, px: Vector2i, as_planes := false) -> PackedStringArray:
	return PackedStringArray(["-nostdin", "-loglevel", "error", "-ss", "%.3f" % maxf(from, 0.0), "-i", path, "-an",
		"-vf", "fps=%s,scale=%d:%d:flags=bilinear" % [str(rate), px.x, px.y]
			+ (":out_color_matrix=bt709:out_range=full" if as_planes else ""),
		"-pix_fmt", "nv12" if as_planes else "rgba", "-f", "rawvideo", "pipe:1"])


## The decoder's thread: each frame read whole off [param pipe] from frame [param i] on, kept as an Image, no further than
## [constant AHEAD] past the one due; done at the pipe's end, which is the
## picture's ([member _last]), or when told to quit.
func _decode(pipe: FileAccess, i: int) -> void:
	@warning_ignore("integer_division")
	var tall := size.y * 3 / 2 if planar else size.y
	var need := size.x * tall * (1 if planar else 4)
	var buf := PackedByteArray()
	var k := i
	var ended := false
	while true:
		_lock.lock()
		var quit := _quit
		var ahead := k - _due
		_lock.unlock()
		if quit:
			break
		if ahead > AHEAD:
			OS.delay_msec(5)
			continue
		var got := pipe.get_buffer(mini(need - buf.size(), READ))
		if got.is_empty():
			if pipe.eof_reached() or pipe.get_error() != OK:
				ended = true
				break
			OS.delay_msec(2)
			continue
		buf.append_array(got)
		if buf.size() < need:
			continue
		var img := Image.create_from_data(size.x, tall, false, Image.FORMAT_L8 if planar else Image.FORMAT_RGBA8, buf)
		buf = PackedByteArray()
		_lock.lock()
		_frames[k] = img
		_hi = k
		_lock.unlock()
		k += 1
	_lock.lock()
	if ended and not _quit:
		# (begun past the picture's end there is nothing: looked for further back, until there is)
		if k > i:
			_last = k - 1
		elif i > 0:
			_back = maxi(0, i - BACK)
		else:
			_broken = true
	_lock.unlock()


## Frame [param i] if it is decoded (those before it dropped), else [param or_before] the newest before it, else null.
func _take(i: int, or_before := false) -> Image:
	_lock.lock()
	if or_before and not _frames.has(i):
		var newest := -1
		for key: int in _frames:
			if key < i:
				newest = maxi(newest, key)
		i = newest
	var img: Image = _frames.get(i)
	if img != null:
		for key: Variant in _frames.keys():
			if int(key) < i:
				_frames.erase(key)
		_from = i
		_took = i
	_lock.unlock()
	return img


func _end_decoder() -> void:
	_lock.lock()
	_quit = true
	_lock.unlock()
	if _pid > 0:
		Subprocess.stop(_pid)
		_pid = -1
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


# --- the sound -----------------------------------------------------------------------------------------------------------

## The sound loaded: on a worker live (taken once it lands), here when [param wait].
func _load_sound(wait: bool) -> void:
	if _loading < 0 and _loaded.is_empty():
		var box := _loaded
		var path := sound
		_loading = WorkerThreadPool.add_task(func() -> void: box.append(AudioStreamOggVorbis.load_from_file(path)
			if path.get_extension().to_lower() == "ogg" else AudioStreamWAV.load_from_file(path)))
	if _loading >= 0 and (wait or WorkerThreadPool.is_task_completed(_loading)):
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
	if not _loaded.is_empty():
		_stream = _loaded[0] as AudioStream
		_loaded.clear()
		if _stream == null:
			push_warning("ghost: the film's sound %s could not be read" % sound)
			sound = ""
