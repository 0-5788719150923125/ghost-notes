extends RefCounted
class_name MediaFeed

## MediaFeed - what an address plays, opened the way a media player opens one, and kept: a file on this machine, or the address of
## media itself (a song, a radio station, an HLS or DASH stream: [method opened_by] by its end or its scheme), is read by ffmpeg;
## a page a site carries a video or a broadcast on (YouTube and the many others yt-dlp knows) is found by yt-dlp first. Its sound
## is kept once in [constant DIR] as a WAV (48 kHz, both ears, 16-bit: what [SongBed] reads where it lies), with what it is
## ([method about]: its address, its title and its length), so Play, a scrub and an export hear the same sound, and a stream gone
## from the web still plays. An endless one keeps its first [constant MOST] seconds.
##
## Fetched in the background ([method fetch]), never in a read-only process, a test or a probe: one step at a time, each a
## program started and watched from the app's thread ([Subprocess]: nothing it starts outlives ghost), the download environment
## built first where a page needs it and it is not ([Provision], [constant ENV]). [method look] moves a fetch along and says where
## it is - whoever shows one asks it as they draw; a fetch that failed says why until it is asked again.
##
## ITS WORDS ARE HEARD ONCE IT IS KEPT ([method hear]): the site's own captions where it has them (fetched with its sound, read on
## a worker), else Whisper (hosts/speech/transcribe.py, in [constant HEAR_ENV]), each word and its time, in the stream's own
## seconds, beside its sound (`<key>.words.json`, [method words_of]), for subtitles and an actor's bank ([SampleBank]). Captions
## timed a line at a time do for subtitles and not for cutting ([method timed_in_lines]): asked for each word, Whisper hears them
## too.
##
## ITS PICTURE IS KEPT THE SAME WAY, ASKED FOR AS A FILM ([param film] in [method fetch] and [method look]): the whole video as
## one file ([method film_of]), no larger than [constant FILM_LINES] on its short side, as the site has it - nothing is encoded
## again. Every web address is found by yt-dlp, media too, which says whether it ever ends: a live one keeps its first [constant
## LIVE_MOST] seconds. What plays it reads its size and sound off the file ([FilmFiles]).
##
## Test: tests/audio/media_feed_unit.gd.

## Where what is fetched is kept, the rate and the longest kept of an endless stream (seconds).
const DIR := "user://streams"
const RATE := 48000
const MOST := 3600.0
## The most of a film's short side (pixels), and how much of a live one is kept (seconds).
const FILM_LINES := 1080
const LIVE_MOST := 600.0
## What a film is kept under beside its address's sound: the address's name with this after it.
const FILM := "_film"
## The environment yt-dlp runs in, and its folder (as [Deps] keeps it).
const ENV := "ytdlp_venv"
## The captions fetched beside a page's sound: its own English, else the site's made ones.
const CAPTION_LANGS := "en,en-orig,en.*"
const ENV_DIR := "user://ytdlp_venv"
## The ends of an address that name media itself, read by ffmpeg with no page between; and the schemes of a stream.
const MEDIA := ["mp3", "ogg", "oga", "opus", "aac", "m4a", "wav", "flac", "m3u8", "m3u", "pls", "mpd", "webm", "mp4", "mkv",
	"mka", "mov", "aif", "aiff"]
const STREAMS := ["rtmp", "rtmps", "rtsp", "rtp", "mms", "mmsh", "srt", "udp", "icecast"]
## How many lines of a failed step's log are said.
const SAID := 3

## Where what is fetched is kept now: [constant DIR], or a test's own folder.
static var root := DIR

# key -> {address, step ("env", "page", "decode"), pid, log, error, src}; touched on the app's thread alone
static var _jobs := {}
static var _films := {}           # address -> the file its film is kept in, once found
static var _hearing := {}         # address -> {pid, log, spec}: its words being heard, or {failed}: why they were not
static var _in_lines := {}        # a file of words -> [when it was written, whether it is timed in lines]
## The share of a file's words that are several under one time, over which it is timed a line at a time.
const LINES_SHARE := 0.2
## The environment Whisper runs in, and its folder (as [Deps] keeps it).
const HEAR_ENV := "speech_venv"
const HEAR_DIR := "user://speech_venv"


## How [param address] is opened: `file` (one on this machine), `media` (ffmpeg reads it), `page` (yt-dlp finds what it carries),
## "" for no address.
static func opened_by(address: String) -> String:
	var a := address.strip_edges()
	if a.is_empty():
		return ""
	if a.begins_with("file://") or a.begins_with("/") or a.begins_with("user://") or a.begins_with("res://") \
			or (a.length() > 2 and a[1] == ":" and (a[2] == "\\" or a[2] == "/")):
		return "file"
	var scheme := a.get_slice("://", 0).to_lower() if a.contains("://") else ""
	if scheme in STREAMS:
		return "media"
	if scheme != "http" and scheme != "https":
		return ""
	var path := a.get_slice("://", 1).get_slice("?", 0).get_slice("#", 0)
	var tail := path.get_slice("/", path.get_slice_count("/") - 1)
	if tail.contains(".") and tail.get_extension().to_lower() in MEDIA:
		return "media"
	return "page"


## The name [param address] is kept under in [constant DIR].
static func key_of(address: String) -> String:
	return address.strip_edges().sha256_text().substr(0, 16)


static func folder() -> String:
	return ProjectSettings.globalize_path(root)


## The WAV [param address]'s sound is kept in, "" until it is.
static func kept(address: String) -> String:
	var p := folder().path_join(key_of(address) + ".wav")
	return p if not address.strip_edges().is_empty() and FileAccess.file_exists(p) else ""


## The video file [param address] plays: the one it names on this machine, or its film as it is kept, "" until it is.
static func film_of(address: String) -> String:
	if opened_by(address) == "file":
		var f := file_of(address)
		return f if FileAccess.file_exists(f) else ""
	var held := String(_films.get(address, ""))
	if not held.is_empty() and held.begins_with(folder()) and FileAccess.file_exists(held):
		return held
	var file := String(about(address, true).get("file", ""))
	var p := folder().path_join(file)
	if file.is_empty() or not FileAccess.file_exists(p):
		return ""
	_films[address] = p
	return p


## What [param address] is, as kept beside its sound: `{address, title, length}` (its length in seconds), {} until it is kept.
## [param film], beside its film: `{address, title, file, live, length}`, its length as its page says it (0 where none does).
static func about(address: String, film := false) -> Dictionary:
	var p := folder().path_join(key_of(address) + (FILM if film else "") + ".json")
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
	return got if got is Dictionary else {}


## The file [param address] names on this machine, absolute.
static func file_of(address: String) -> String:
	var a := address.strip_edges()
	if a.begins_with("file://"):
		a = a.trim_prefix("file://").uri_decode()
	return ProjectSettings.globalize_path(a) if a.begins_with("user://") or a.begins_with("res://") else a


## ffmpeg's words reading [param from] (a file or the address of media) into [param to], as [constant DIR] keeps one: its sound
## alone, both ears at [constant RATE], 16-bit, its first [constant MOST] seconds.
static func decode_args(from: String, to: String) -> PackedStringArray:
	var args := PackedStringArray(["-nostdin", "-hide_banner", "-loglevel", "error", "-y"])
	if from.contains("://") and not from.begins_with("file://"):
		args.append_array(PackedStringArray(["-reconnect", "1", "-reconnect_streamed", "1", "-reconnect_delay_max", "5"]))
	args.append_array(PackedStringArray(["-i", from, "-t", str(int(MOST)), "-vn", "-ac", "2", "-ar", str(RATE), "-c:a",
		"pcm_s16le", "-f", "wav", to]))
	return args


## yt-dlp's words finding what page [param address] carries and keeping its sound beside [param stem] (its own end added), with a
## JavaScript runtime [param runtime] (`name:path`, "" for none) to answer a site's challenges. With [param ffmpeg] (the program),
## its whole film rather than its sound: the sharpest of [constant FILM_LINES] or under and the best sound put in one file.
static func page_args(address: String, stem: String, runtime := "", ffmpeg := "") -> PackedStringArray:
	var args := PackedStringArray(["-u", "-m", "yt_dlp", "-f", "bestaudio/best" if ffmpeg.is_empty() else "bv*+ba/b/bv*",
		"--no-playlist", "--newline", "--write-info-json", "--throttled-rate", "100K", "--concurrent-fragments", "4"])
	if not ffmpeg.is_empty():
		# (only what never ends is fetched by ffmpeg itself: told to stop, it ends the file properly)
		args.append_array(PackedStringArray(["-S", "res:%d" % FILM_LINES, "--merge-output-format", "mkv", "--ffmpeg-location",
			ffmpeg, "--downloader-args", "ffmpeg_o:-t %d" % int(LIVE_MOST)]))
	if not runtime.is_empty():
		args.append_array(PackedStringArray(["--js-runtimes", runtime]))
	# (its captions, where the site has them, beside it: the words heard without Whisper, [method hear]; captions refused, such as
	# a site's "too many requests", are passed by, and the sound is fetched and heard by Whisper)
	args.append_array(PackedStringArray(["--ignore-errors", "--write-subs", "--write-auto-subs", "--sub-langs", CAPTION_LANGS,
		"--sub-format",
		"json3", "-o", "subtitle:" + stem + ".captions.%(ext)s"]))
	args.append_array(PackedStringArray(["-o", stem + ".src.%(ext)s", address.strip_edges()]))
	return args


## ffmpeg's words keeping the stream [param from] (one no page is about: [constant STREAMS]) whole in [param to], as it comes.
static func film_args(from: String, to: String) -> PackedStringArray:
	return PackedStringArray(["-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-i", from, "-t", str(int(LIVE_MOST)),
		"-c", "copy", "-f", "matroska", to])


## Fetching [param address] begun where it is not kept and not being fetched: "" begun or under way or kept, else why not (no
## address, a read-only process). A fetch that failed is begun again. [param film]: its film, not its sound.
static func fetch(address: String, film := false) -> String:
	var a := address.strip_edges()
	var how := opened_by(a)
	if how.is_empty():
		return "this is no address of something that plays: a page's address (https://...), a stream's, or a file's"
	if not (film_of(a) if film else kept(a)).is_empty():
		return ""
	var key := key_of(a) + (FILM if film else "")
	if _jobs.has(key) and String((_jobs[key] as Dictionary).get("error", "")).is_empty():
		return ""
	if Settings.is_read_only():
		return "nothing is fetched in a read-only session"
	if how == "file" and not FileAccess.file_exists(file_of(a)):
		return "there is no file at %s" % file_of(a)
	DirAccess.make_dir_recursive_absolute(folder())
	var paged := how == "page" or (film and a.to_lower().begins_with("http"))
	_jobs[key] = {"address": a, "film": film, "step": "env" if paged else "decode", "pid": -1, "error": "", "src": ""}
	look(a, film)
	return ""


## Where fetching [param address] is, moved along: `{step, said}` - `step` is "kept", "env" (the download environment being
## built), "page" (yt-dlp at work), "decode" (ffmpeg at work), "failed" (`said` why) or "" (never asked); `said` is a line for
## the person. [param film]: its film's. On the app's thread.
static func look(address: String, film := false) -> Dictionary:
	var a := address.strip_edges()
	if not (film_of(a) if film else kept(a)).is_empty():
		return {"step": "kept", "said": ""}
	var key := key_of(a) + (FILM if film else "")
	if not _jobs.has(key):
		return {"step": "", "said": ""}
	var job: Dictionary = _jobs[key]
	if not String(job["error"]).is_empty():
		return {"step": "failed", "said": String(job["error"])}
	var stem := folder().path_join(key)
	match String(job["step"]):
		"env":
			var why := Provision.unsupported(ENV)
			if not why.is_empty():
				return _failed(job, "pages cannot be read on this machine: " + why)
			var ffmpeg := Deps.resolve("ffmpeg") if film else ""
			if film and ffmpeg.is_empty():
				Provision.ensure("ffmpeg")
				return _failed(job, "ffmpeg is not here: " + Deps.hint("ffmpeg"))
			if Provision.ensure(ENV):
				var runtime := ""
				var deno := Deps.venv_bin(ENV_DIR, "deno")
				if FileAccess.file_exists(deno):
					runtime = "deno:" + deno
				else:
					for rt: String in ["deno", "node"]:
						if not Deps.resolve(rt).is_empty():
							runtime = rt + ":" + Deps.resolve(rt)
							break
				Provision.hold(ENV, "a stream's fetch")
				job["log"] = stem + ".page.log"
				job["pid"] = Subprocess.start_logged(Deps.venv_bin(ENV_DIR, "python"), page_args(a, stem, runtime, ffmpeg),
					String(job["log"]), "stream")
				job["step"] = "page"
				if int(job["pid"]) <= 0:
					Provision.release(ENV, "a stream's fetch")
					return _failed(job, "yt-dlp could not be started")
				return {"step": "page", "said": "Finding what the page carries…"}
			var s := Provision.state(ENV)
			if not bool(s.get("running", false)) and (s.has("error") or not Provision.can_install()):
				return _failed(job, Deps.hint(ENV))
			return {"step": "env", "said": "Getting ready to read pages - " + Provision.describe(ENV, s)}
		"page":
			if Subprocess.alive(int(job["pid"])):
				return {"step": "page", "said": "Fetching - " + _last_line(String(job["log"]))}
			Provision.release(ENV, "a stream's fetch")
			var src := _fetched(key)
			if src.is_empty():
				return _failed(job, "the page gave nothing that plays - " + _last_line(String(job["log"]), SAID))
			job["src"] = src
			return _keep_film(job, src, stem) if film else _decode(job, src, stem)
		"decode":
			if int(job["pid"]) <= 0:
				return _decode(job, file_of(a) if opened_by(a) == "file" else a, stem)
			if film:
				return {"step": "decode", "said": "Keeping its first %s…" % Clock.text(LIVE_MOST)} \
					if Subprocess.alive(int(job["pid"])) else _keep_film(job, stem + ".part.mkv", stem)
			if Subprocess.alive(int(job["pid"])):
				var info := HeardWave.wav_info(stem + ".part.wav")
				var got := float(info.get("frames", 0)) / float(RATE) if not info.is_empty() else 0.0
				return {"step": "decode", "said": "Keeping its sound - %s so far" % Clock.text(got) if got > 0.0
					else "Keeping its sound…"}
			return _keep(job, key, stem)
	return {"step": "", "said": ""}


# The step a fetch is at said failed with [param why]; the job kept, so it is said until the fetch is asked again.
static func _failed(job: Dictionary, why: String) -> Dictionary:
	job["error"] = why
	push_warning("ghost: MediaFeed - %s: %s" % [String(job["address"]), why])
	return {"step": "failed", "said": why}


# ffmpeg started reading [param from] into the job's part file.
static func _decode(job: Dictionary, from: String, stem: String) -> Dictionary:
	var ffmpeg := Deps.resolve("ffmpeg")
	if ffmpeg.is_empty():
		return _failed(job, "ffmpeg is not here: " + Deps.hint("ffmpeg"))
	var film := bool(job.get("film", false))
	job["log"] = stem + ".decode.log"
	job["pid"] = Subprocess.start_logged(ffmpeg, film_args(from, stem + ".part.mkv") if film
		else decode_args(from, stem + ".part.wav"), String(job["log"]), "stream")
	job["step"] = "decode"
	if int(job["pid"]) <= 0:
		return _failed(job, "ffmpeg could not be started")
	return {"step": "decode", "said": "Keeping it…" if film else "Keeping its sound…"}


# What the page says of what it carries, as yt-dlp wrote it beside [param stem]; {} for nothing.
static func _told(stem: String) -> Dictionary:
	var told: Variant = JSON.parse_string(FileAccess.get_file_as_string(stem + ".src.info.json")) \
		if FileAccess.file_exists(stem + ".src.info.json") else null
	return told if told is Dictionary else {}


# The video in [param src] kept as the address's film, what it is written beside it.
static func _keep_film(job: Dictionary, src: String, stem: String) -> Dictionary:
	if not FileAccess.file_exists(src):
		return _failed(job, "nothing that plays came of it - " + _last_line(String(job["log"]), SAID))
	var to := stem + "." + src.get_extension()
	if not Files.move(src, to).is_empty():
		return _failed(job, "the video could not be kept")
	var told := _told(stem)
	var title := String(told.get("title", ""))
	Files.write_json(stem + ".json", {"address": String(job["address"]), "file": to.get_file(),
		"title": title if not title.is_empty() else title_of(String(job["address"])),
		"live": told.get("is_live") == true, "length": float(told.get("duration", 0.0) if told.get("duration") != null else 0.0)})
	for f: String in [stem + ".src.info.json", stem + ".page.log", stem + ".decode.log"]:
		if FileAccess.file_exists(f):
			Files.remove(f)
	_jobs.erase(stem.get_file())
	print("ghost: MediaFeed - kept %s as %s" % [String(job["address"]), to])
	return {"step": "kept", "said": ""}


# The part file kept as the sound, what it is written beside it, what yt-dlp fetched let go.
static func _keep(job: Dictionary, key: String, stem: String) -> Dictionary:
	var part := stem + ".part.wav"
	var info := HeardWave.wav_info(part) if FileAccess.file_exists(part) else {}
	if info.is_empty() or int(info.get("frames", 0)) <= 0:
		return _failed(job, "nothing that plays came of it - " + _last_line(String(job["log"]), SAID))
	if not Files.move(part, stem + ".wav").is_empty():
		return _failed(job, "its sound could not be kept")
	var title := String(_told(stem).get("title", ""))
	if title.is_empty():
		title = title_of(String(job["address"]))
	Files.write_json(stem + ".json", {"address": String(job["address"]), "title": title,
		"length": float(info["frames"]) / maxf(float(info["rate"]), 1.0)})
	for f: String in [String(job["src"]), stem + ".src.info.json", stem + ".page.log", stem + ".decode.log"]:
		if not f.is_empty() and FileAccess.file_exists(f):
			Files.remove(f)
	_jobs.erase(key)
	print("ghost: MediaFeed - kept %s as %s" % [String(job["address"]), stem + ".wav"])
	return {"step": "kept", "said": ""}


# The file yt-dlp fetched for [param key], "" for none: its one file, never a picture or a sound it was still to put together.
static func _fetched(key: String) -> String:
	for f in DirAccess.get_files_at(folder()):
		if f.begins_with(key + ".src.") and not f.ends_with(".info.json") and not f.ends_with(".part") \
				and not f.ends_with(".ytdl") and not f.trim_prefix(key + ".src.").contains("."):
			return folder().path_join(f)
	return ""


## A name for [param address] where it says none of its own: its file's name, else its site's.
## The file of [param address]'s words as Whisper heard them (`{words: [{text, t0, t1}]}`, its own seconds), "" until heard.
static func words_of(address: String) -> String:
	var p := folder().path_join(key_of(address) + ".words.json")
	return p if not address.strip_edges().is_empty() and FileAccess.file_exists(p) else ""


## [param address]'s words heard, moved along: "" once they are kept ([method words_of]), else what is happening ("hearing",
## "waiting" while its sound is not kept or the environment is being built) or why it cannot ("failed: ..."). Nothing in a
## read-only process. The words are written by a process of their own, nobody waiting for it. [param each] asks for every word's
## own time: words timed in lines are heard by Whisper too, and stand until it is done. One that failed is not tried again until
## [param again].
static func hear(address: String, each := false, again := false) -> String:
	var have := words_of(address)
	if not have.is_empty() and not (each and timed_in_lines(have)):
		return ""
	var sound := kept(address)
	if sound.is_empty() or Settings.is_read_only():
		return "waiting"
	var job: Dictionary = _hearing.get(address, {})
	if job.has("failed"):
		if not again:
			return String(job["failed"])
		_hearing.erase(address)
		job = {}
	# a site's own captions are its words: read on a worker, Whisper never started
	if job.has("task"):
		if not WorkerThreadPool.is_task_completed(int(job["task"])):
			return "hearing"
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		_hearing.erase(address)
		if words_of(address).is_empty():
			return _unheard(address, "failed: its captions hold no words")
		return hear(address, each)
	var captions := captions_of(address) if have.is_empty() and not job.has("pid") else ""
	if not captions.is_empty():
		var out := folder().path_join(key_of(address) + ".words.json")
		_hearing[address] = {"task": WorkerThreadPool.add_task(func() -> void: _caption_words(captions, out),
			false, "a stream's captions")}
		return "hearing"
	if job.has("pid"):
		if Subprocess.alive(int(job["pid"])):
			return "hearing"
		Provision.release(HEAR_ENV, "a stream's words")
		_hearing.erase(address)
		have = words_of(address)
		if have.is_empty() or (each and timed_in_lines(have)):
			return _unheard(address, "failed: " + _last_line(String(job["log"]), SAID))
		return ""
	if not Provision.ensure(HEAR_ENV):
		return "waiting"
	var model := Provision.file_path("whisper_model")
	if model.is_empty() or not FileAccess.file_exists(model):
		return "failed: the speech model is not fetched"
	var ffmpeg := Deps.resolve("ffmpeg")
	if ffmpeg.is_empty():
		return "failed: ffmpeg is not here"
	var stem := folder().path_join(key_of(address))
	var spec := stem + ".hear.json"
	var length := float(about(address).get("length", MOST))
	Files.write_json(spec, {"video": ProjectSettings.globalize_path(sound), "spans": [[0.0, length]],
		"out": ProjectSettings.globalize_path(stem + ".words.json")})
	var log := stem + ".hear.log"
	Provision.hold(HEAR_ENV, "a stream's words")
	var pid := Subprocess.start_logged(Deps.venv_bin(HEAR_DIR, "python"), PackedStringArray(["-I",
		BundledHosts.path("res://hosts/speech/transcribe.py"), "--ffmpeg", ffmpeg, "--model",
		ProjectSettings.globalize_path(model.get_base_dir()), "--spec", ProjectSettings.globalize_path(spec)]), log,
		"a stream's words")
	if pid <= 0:
		Provision.release(HEAR_ENV, "a stream's words")
		return "failed: Whisper could not be started"
	_hearing[address] = {"pid": pid, "log": log}
	return "hearing"


static func _unheard(address: String, why: String) -> String:
	_hearing[address] = {"failed": why}
	return why


## Whether the words kept in [param file] ([method words_of]) are timed a line at a time, as captions a person wrote are: several
## words under one time.
static func timed_in_lines(file: String) -> bool:
	var made := FileAccess.get_modified_time(file)
	var known: Array = _in_lines.get(file, [])
	if known.is_empty() or int(known[0]) != made:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		var words: Array = (d as Dictionary).get("words", []) if d is Dictionary else []
		var several := words.filter(func(w: Variant) -> bool:
			return w is Dictionary and String((w as Dictionary).get("text", "")).strip_edges().contains(" ")).size()
		known = [made, several > LINES_SHARE * words.size()]
		_in_lines[file] = known
	return bool(known[1])


## The captions kept beside [param address]'s sound (its own before a site's made ones), "" for none.
static func captions_of(address: String) -> String:
	var key := key_of(address)
	var found := ""
	for f in DirAccess.get_files_at(folder()):
		if f.begins_with(key + ".captions.") and f.ends_with(".json3") and (found.is_empty() or not f.contains("-orig")):
			found = folder().path_join(f)
	return found


## The words of a site's captions (json3: events, each with segments offset from its start) as Whisper's are kept:
## `{words: [{text, t0, t1}], seconds}`, each word ending where the next begins or its event ends.
static func caption_words_of(text: String) -> Array[Dictionary]:
	var d: Variant = JSON.parse_string(text)
	var words: Array[Dictionary] = []
	if not d is Dictionary:
		return words
	for e: Variant in ((d as Dictionary).get("events", []) as Array):
		if not e is Dictionary or not (e as Dictionary).has("segs"):
			continue
		var ev := e as Dictionary
		var at := float(ev.get("tStartMs", 0.0)) / 1000.0
		var ends := at + float(ev.get("dDurationMs", 0.0)) / 1000.0
		for g: Variant in (ev["segs"] as Array):
			var w := String((g as Dictionary).get("utf8", "")).strip_edges()
			if w.is_empty():
				continue
			var t0 := at + float((g as Dictionary).get("tOffsetMs", 0.0)) / 1000.0
			if not words.is_empty() and float(words[-1]["t1"]) > t0:
				words[-1]["t1"] = maxf(t0, float(words[-1]["t0"]))
			words.append({"text": w, "t0": t0, "t1": maxf(ends, t0)})
	return words


static func _caption_words(from: String, to: String) -> void:
	var words := caption_words_of(FileAccess.get_file_as_string(from))
	if not words.is_empty():
		Files.write_json(to, {"words": words, "seconds": float(words[-1]["t1"])})


static func title_of(address: String) -> String:
	var a := address.strip_edges().get_slice("?", 0)
	var tail := a.get_file().get_basename()
	return tail if not tail.is_empty() else a.get_slice("://", 1).get_slice("/", 0)


# The last [param n] lines of the log at [param path] that say something, joined.
static func _last_line(path: String, n := 1) -> String:
	if path.is_empty() or not FileAccess.file_exists(path):
		return "connecting"
	var lines := FileAccess.get_file_as_string(path).replace("\r", "\n").split("\n", false)
	var said := PackedStringArray()
	for i in range(lines.size() - 1, -1, -1):
		if said.size() >= n:
			break
		if not lines[i].strip_edges().is_empty():
			said.insert(0, lines[i].strip_edges())
	return " ".join(said) if not said.is_empty() else "connecting"
