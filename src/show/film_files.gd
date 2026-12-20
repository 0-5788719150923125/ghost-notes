extends RefCounted
class_name FilmFiles

## FilmFiles - what a video file or an address is to whoever plays it ([ScreenFilm]): where its picture is, its sound, its size,
## rate and length. An address is fetched once and kept ([method MediaFeed.film_of]); a file is played where it lies. Either is
## read once, kept under [constant FILES]: its size, rate and length probed and its sound taken out as an OGG (an hour of it held
## in memory is a few tens of megabytes) - or, where it has none, a silence as long as it, so it can time a show.
##
## Begun by itself as it is asked after ([method record_of]), each step a program of its own nobody waits for; [method pump] lands
## them, called each frame by whoever asks. A read-only process begins nothing and finds what the app kept.
##
## Test: tests/show/film_over_unit.gd.

const FILES := "user://screen_films"
const JSON_NAME := "film.json"
const SOUND := "sound.ogg"
## The extensions read as a video file.
const EXTS := ["mp4", "mkv", "webm", "mov", "avi", "ogv", "m4v"]
## Raised when how a file is read changes: every file is read again.
const VERSION := 2

## What is being read: what -> `{step, pid, ...}`. Static, so it outlives the card that asked.
static var _jobs := {}
static var _failed := {}
static var _held := {}           # what -> {stamp, record}: as it was last read off the disk


## Whether [param what] names a video: an address, or a file on this machine.
static func names_one(what: String) -> bool:
	return what.begins_with("~") or EXTS.has(what.get_extension().to_lower()) or not MediaFeed.opened_by(what).is_empty()


## What [param what] is, to be played: `{what, kind: "file", title, ready, failed, why, secs}` and, ready, `{video, sound, track,
## size, fps, cut}` - `sound` "" for a silent one, `track` what times a show by it either way, `cut` where only its first stretch
## is kept. Not ready, what it waits for is
## begun, and `why` says what that is, or what stands in the way (`failed`).
static func record_of(what: String) -> Dictionary:
	var out := {"what": what, "kind": "file", "title": MediaFeed.title_of(what), "ready": false, "failed": false, "secs": 0.0,
		"why": ""}
	var f := file_of(what)
	if is_fetched(what):
		out["title"] = String(MediaFeed.about(what, true).get("title", out["title"]))
		if f.is_empty():
			var at := MediaFeed.look(what, true)
			if at["step"] == "":
				MediaFeed.fetch(what, true)
				at = MediaFeed.look(what, true)
			out["failed"] = at["step"] == "failed"
			out["why"] = String(at["said"]) if at["step"] != "" else "Waiting to be fetched"
			return out
	if not FileAccess.file_exists(f):
		out["failed"] = true
		out["why"] = "there is no file at %s" % f
		return out
	var stamp := _stamp(f)
	var held: Dictionary = _held.get(what, {})
	if String(held.get("stamp", "")) == stamp:
		return (held["record"] as Dictionary).duplicate()
	var dir := folder_of(f)
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(JSON_NAME))) \
		if FileAccess.file_exists(dir.path_join(JSON_NAME)) else null
	if kept is Dictionary and String((kept as Dictionary).get("from", "")) == stamp:
		var k: Dictionary = kept
		out["video"] = f
		out["track"] = dir.path_join(SOUND)
		out["sound"] = out["track"] if bool(k.get("heard", false)) else ""
		out["secs"] = float(k.get("secs", 0.0))
		out["fps"] = float(k.get("fps", 30.0))
		out["size"] = DataPath.copy(k.get("size", [640, 480]))
		out["ready"] = float(out["secs"]) > 0.0
		if is_fetched(what):
			# (one that never ends, or that its site hands over only as it plays, is kept as far as [constant
			# MediaFeed.LIVE_MOST])
			var told := MediaFeed.about(what, true)
			out["cut"] = bool(told.get("live", false)) or float(out["secs"]) > MediaFeed.LIVE_MOST - 5.0 \
				and (float(told.get("length", 0.0)) > float(out["secs"]) + 5.0 or MediaFeed.opened_by(what) == "media"
					and float(told.get("length", 0.0)) <= 0.0)
		_held[what] = {"stamp": stamp, "record": out.duplicate()}
		return out
	if _failed.has(what):
		out["failed"] = true
		out["why"] = String(_failed[what])
		return out
	if not _jobs.has(what) and not Settings.is_read_only():
		_read(what, f, dir)
	out["why"] = String(_failed[what]) if _failed.has(what) else "Reading its size and its sound, once"
	out["failed"] = _failed.has(what)
	return out


## [param what] fetched and read again where it failed.
static func again(what: String) -> void:
	_failed.erase(what)
	if is_fetched(what) and MediaFeed.film_of(what).is_empty():
		MediaFeed.fetch(what, true)


## Whether [param what] is an address, kept once it is fetched, rather than a file.
static func is_fetched(what: String) -> bool:
	return MediaFeed.opened_by(what) in ["page", "media"]


## The video file [param what] names, absolute ("~" its owner's home): an address's as it is kept, "" until it is.
static func file_of(what: String) -> String:
	if is_fetched(what):
		return MediaFeed.film_of(what)
	if what.begins_with("~"):
		return OS.get_environment("HOME").path_join(what.substr(1).trim_prefix("/"))
	return MediaFeed.file_of(what)


## Where what is read of the file at [param f] is kept.
static func folder_of(f: String) -> String:
	return ProjectSettings.globalize_path(FILES).path_join(f.md5_text().substr(0, 12))


## Whether anything is being fetched or read for [param what].
static func busy(what: String) -> bool:
	return _jobs.has(what) or is_fetched(what) and MediaFeed.look(what, true)["step"] in ["env", "page", "decode"]


## What is being read now, for the Pipeline card ([WarmUp]).
static func reading() -> PackedStringArray:
	return PackedStringArray(_jobs.keys())


static func _stamp(f: String) -> String:
	return "%d:%s:%d:%d" % [VERSION, f, FileAccess.get_modified_time(f), size_of(f)]


# The file at [param f] probed, its sound taken out once that is known.
static func _read(what: String, f: String, dir: String) -> void:
	if not Deps.has("ffmpeg"):
		Provision.ensure("ffmpeg")
		_failed[what] = Deps.hint("ffmpeg")
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var probe := dir.path_join("probe.json")
	var pid := Subprocess.start_logged("ffprobe", probe_args(f), probe, "film probe")
	if pid <= 0:
		_failed[what] = "ffprobe could not be started"
		return
	_jobs[what] = {"step": "probe", "src": f, "dir": dir, "probe": probe, "pid": pid}


static func probe_args(f: String) -> PackedStringArray:
	return PackedStringArray(["-v", "error", "-show_entries",
		"stream=codec_type,width,height,avg_frame_rate,r_frame_rate:stream_side_data=rotation:stream_disposition=attached_pic:"
			+ "format=duration", "-of", "json", f])


## What ffprobe said ([param got]) as a film is kept: `{secs, size, fps, heard}`, {} where it has no picture. One filmed on its
## side is as it stands upright.
static func read_probe(got: Variant) -> Dictionary:
	if not (got is Dictionary):
		return {}
	var picture := {}
	var heard := false
	for s: Variant in (got as Dictionary).get("streams", []):
		var st: Dictionary = s
		heard = heard or String(st.get("codec_type", "")) == "audio"
		# (a song's cover is a picture that never moves)
		if picture.is_empty() and String(st.get("codec_type", "")) == "video" \
				and int((st.get("disposition", {}) as Dictionary).get("attached_pic", 0)) == 0:
			picture = st
	if picture.is_empty():
		return {}
	var fps := 0.0
	for key: String in ["avg_frame_rate", "r_frame_rate"]:
		var rate := String(picture.get(key, "")).split("/")
		if fps <= 0.0 and rate.size() == 2 and float(rate[1]) > 0.0:
			fps = float(rate[0]) / float(rate[1])
	var size := [int(picture.get("width", 640)), int(picture.get("height", 480))]
	for side: Variant in picture.get("side_data_list", []):
		if absi(int((side as Dictionary).get("rotation", 0))) % 180 == 90:
			size.reverse()
	return {"secs": float(((got as Dictionary).get("format", {}) as Dictionary).get("duration", 0.0)), "size": size,
		"fps": clampf(fps if fps > 0.0 else 30.0, 1.0, 60.0), "heard": heard}


## What ffmpeg is told to take the sound of [param f] out into [param to], or ([param heard] false) to write [param secs] of none.
static func sound_args(f: String, to: String, heard: bool, secs: float) -> PackedStringArray:
	var from := PackedStringArray(["-i", f, "-map", "0:a:0", "-vn"]) if heard \
		else PackedStringArray(["-f", "lavfi", "-i", "anullsrc=r=44100:cl=stereo", "-t", "%.3f" % secs])
	return PackedStringArray(["-y", "-nostdin", "-loglevel", "error"]) + from \
		+ PackedStringArray(["-ac", "2", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", "-f", "ogg", to])


## What ended, landed. Called each frame by whoever lists them.
static func pump() -> void:
	for what: String in _jobs.keys():
		var job: Dictionary = _jobs[what]
		if Subprocess.alive(int(job["pid"])):
			continue
		Subprocess.forget(int(job["pid"]))
		var dir := String(job["dir"])
		var part := dir.path_join(SOUND + ".part")
		if String(job["step"]) == "probe":
			var film := read_probe(JSON.parse_string(FileAccess.get_file_as_string(String(job["probe"]))))
			if film.is_empty() or float(film["secs"]) <= 0.0:
				_jobs.erase(what)
				_failed[what] = "it has no picture FFmpeg can read"
				continue
			job["film"] = film
			job["step"] = "sound"
			job["pid"] = Subprocess.start("ffmpeg",
				sound_args(String(job["src"]), part, bool(film["heard"]), float(film["secs"])),
				"film sound")
			if int(job["pid"]) > 0:
				continue
		_jobs.erase(what)
		if size_of(part) <= 0 or not Files.put_in_place(part, dir.path_join(SOUND)).is_empty():
			_failed[what] = "its sound could not be read"
			continue
		var kept: Dictionary = job["film"]
		kept["from"] = _stamp(String(job["src"]))
		Files.write_text(dir.path_join(JSON_NAME), JSON.stringify(kept, "\t"))


static func size_of(path: String) -> int:
	if path.is_empty() or not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else 0
