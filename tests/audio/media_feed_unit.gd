extends "res://tests/unit_ok_case.gd"

## What an address plays, opened the way a media player opens one (src/audio/media_feed.gd): a unit of
## tests/audio/audio_units_check.gd (`-- --only=media_feed_unit`)
##
## - how an address is opened: a file on this machine, the address of media itself (by its end, past a query, or a stream's
##   scheme) read by ffmpeg, any other page found by yt-dlp first (control: words that are no address open nothing).
## - one address, one name kept under, its spaces aside; another address another name.
## - ffmpeg is asked for its sound alone, both ears at the kept rate, 16-bit, at most the longest kept, reconnecting where it
##   comes over the web (control: a file is read with no reconnecting).
## - yt-dlp is asked for the page's best sound, one video and no playlist, with what it says of it written beside it and the
##   runtime that answers a site's challenges where there is one (control: none, no runtime asked); a film with its picture too.
## - a name where an address says none: its file's, else its site's.
## - nothing is fetched in a read-only process, and a fetch of no address says why (control: neither begins a fetch); a stream
##   not kept has no words and none are heard for it.
## - a site's captions are its words: each word at its event's start plus its offset, ending where the next begins or its event
##   ends, blank segments left out; yt-dlp is asked for them beside the sound (control: words that are no captions give none).


func _init() -> void:
	_opened()
	_keys()
	_asked()
	_titled()
	_refused()
	_captioned()
	print("media_feed_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _opened() -> void:
	var by := {"https://youtu.be/HT8ZEPVXSsE": "page", "https://www.youtube.com/watch?v=x": "page",
		"https://radio.example/live.mp3?listen=1": "media", "http://example.com/a/b/stream.m3u8": "media",
		"rtmp://example.com/live": "media", "/home/someone/song.flac": "file", "file:///tmp/a.wav": "file",
		"user://streams/x.wav": "file", "C:\\Music\\a.mp3": "file"}
	var wrong := PackedStringArray()
	for a: String in by:
		if MediaFeed.opened_by(a) != String(by[a]):
			wrong.append("%s: %s" % [a, MediaFeed.opened_by(a)])
	_ok(wrong.is_empty(), "each address is opened its own way (%s)" % ", ".join(wrong))
	_ok(MediaFeed.opened_by("just some words") == "" and MediaFeed.opened_by("") == "",
		"control: words that are no address open nothing")


func _keys() -> void:
	var a := MediaFeed.key_of("https://youtu.be/HT8ZEPVXSsE")
	_ok(a == MediaFeed.key_of("  https://youtu.be/HT8ZEPVXSsE ") and a.length() == 16, "one address, one name, spaces aside")
	_ok(a != MediaFeed.key_of("https://youtu.be/other"), "another address, another name")


func _asked() -> void:
	var web := MediaFeed.decode_args("https://radio.example/live.mp3", "/x/k.part.wav")
	var at := web.find("-i")
	_ok(at >= 0 and web[at + 1] == "https://radio.example/live.mp3" and web.has("-vn") and web[web.find("-ac") + 1] == "2"
		and web[web.find("-ar") + 1] == str(MediaFeed.RATE) and web[web.find("-c:a") + 1] == "pcm_s16le"
		and web[web.find("-t") + 1] == str(int(MediaFeed.MOST)) and web[web.size() - 1] == "/x/k.part.wav",
		"ffmpeg is asked for its sound alone, both ears at the kept rate, 16-bit, at most the longest kept")
	_ok(web.has("-reconnect") and web.find("-reconnect") < at, "reconnecting where it comes over the web")
	_ok(not MediaFeed.decode_args("/music/a.flac", "/x/k.part.wav").has("-reconnect"), "control: a file, no reconnecting")
	var page := MediaFeed.page_args("https://youtu.be/HT8ZEPVXSsE", "/x/k", "deno:/env/bin/deno")
	_ok(page[page.find("-f") + 1] == "bestaudio/best" and page.has("--no-playlist") and page.has("--write-info-json")
		and page[page.rfind("-o") + 1] == "/x/k.src.%(ext)s" and page[page.size() - 1] == "https://youtu.be/HT8ZEPVXSsE",
		"yt-dlp is asked for the page's best sound, one video, what it says of it beside it")
	_ok(page.has("--ignore-errors") and page.find("--ignore-errors") < page.find("--write-subs"),
		"captions refused are passed by, the sound still fetched")
	_ok(page[page.find("--js-runtimes") + 1] == "deno:/env/bin/deno", "with the runtime that answers a site's challenges")
	_ok(not MediaFeed.page_args("https://a.example/v", "/x/k").has("--js-runtimes"), "control: none, no runtime asked")
	var film := MediaFeed.page_args("https://youtu.be/HT8ZEPVXSsE", "/x/k_film", "", "/bin/ffmpeg")
	_ok(film[film.find("-f") + 1].begins_with("bv*+ba") and film[film.find("-S") + 1] == "res:%d" % MediaFeed.FILM_LINES
		and film[film.find("--ffmpeg-location") + 1] == "/bin/ffmpeg" and not page.has("-S"),
		"a film is asked for with its picture, no larger than is kept (control: a sound is not)")


func _titled() -> void:
	_ok(MediaFeed.title_of("https://radio.example/live/night_mix.mp3?x=1") == "night_mix"
		and MediaFeed.title_of("https://radio.example/") == "radio.example",
		"a name where an address says none: its file's, else its site's")


func _refused() -> void:
	# a folder of its own, never made: nothing kept there, whatever this machine keeps
	var was := MediaFeed.root
	MediaFeed.root = "user://media_feed_unit"
	_ok(not MediaFeed.fetch("https://youtu.be/HT8ZEPVXSsE").is_empty()
		and MediaFeed.look("https://youtu.be/HT8ZEPVXSsE")["step"] == "", "nothing is fetched in a read-only process")
	_ok(not MediaFeed.fetch("https://youtu.be/HT8ZEPVXSsE", true).is_empty() and MediaFeed.film_of("https://youtu.be/HT8ZEPVXSsE")
		== "",
		"...nor a film")
	_ok(MediaFeed.fetch("no address").contains("no address"), "a fetch of no address says why")
	_ok(MediaFeed.words_of("https://youtu.be/HT8ZEPVXSsE") == "" and MediaFeed.hear("https://youtu.be/HT8ZEPVXSsE") == "waiting",
		"a stream not kept has no words, and none are heard for it")
	MediaFeed.root = was


func _captioned() -> void:
	var events := {"events": [{"tStartMs": 1000, "dDurationMs": 2000, "segs": [{"utf8": "Hello"},
		{"utf8": " there", "tOffsetMs": 400}]}, {"tStartMs": 3000, "dDurationMs": 10, "segs": [{"utf8": "\n"}]},
		{"tStartMs": 5000, "dDurationMs": 1000, "segs": [{"utf8": "again"}]}]}
	var w := MediaFeed.caption_words_of(JSON.stringify(events))
	_ok(w.size() == 3, "three words, the blank left out (%d)" % w.size())
	if w.size() == 3:
		_ok(is_equal_approx(float(w[0]["t0"]), 1.0) and is_equal_approx(float(w[0]["t1"]), 1.4),
			"a word ends where the next begins")
		_ok(is_equal_approx(float(w[1]["t1"]), 3.0) and String(w[1]["text"]) == "there", "the last ends with its event")
		_ok(is_equal_approx(float(w[2]["t0"]), 5.0), "another event's word at its start")
	var file := "user://media_feed_unit_words.json"
	Files.write_json(file, {"words": w})
	_ok(not MediaFeed.timed_in_lines(file), "a word a time is timed a word at a time")
	Files.write_json("user://media_feed_unit_lines.json", {"words": [{"text": "A whole line of it", "t0": 0.0, "t1": 2.0}]})
	_ok(MediaFeed.timed_in_lines("user://media_feed_unit_lines.json"), "CONTROL: a line a time is not")
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute("user://media_feed_unit_lines.json")
	_ok(MediaFeed.caption_words_of("not captions").is_empty(), "control: words that are no captions give none")
	_ok(" ".join(MediaFeed.page_args("https://youtu.be/x", "/s/k")).contains("--write-auto-subs"), "captions asked beside it")
