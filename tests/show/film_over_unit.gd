extends "res://tests/unit_ok_case.gd"

## A video over the whole frame and what is read of its file (src/show/film_over.gd, src/show/film_files.gd): a unit of
## tests/show/show_units_check.gd (`-- --only=film_over_unit`)
##
## - one comes in at its moment, from its own, plays as long as it is told and is gone after (control: before it, nothing); looped
##   it goes round to the end; where two are up the later is seen, and one whole over the frame is all there is.
## - one that times the show runs from the end of the opening hold, its first frame held before and its last after.
## - a picture of another shape is laid whole with black beside it, or fills the frame (control: the frame's own shape, as it is).
## - a file is read for its moving picture, upright, and whether it is heard (control: a song with a cover is no video).
## - an address is a video as a file is, and a screen's mark keeps the whole of one (control: a note's title is neither).


func _init() -> void:
	_times()
	_lies()
	_read()
	_named()
	print("film_over_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _up(rows: Array, t: float, lead := 0.0) -> Array:
	return FilmOver.up_at(rows, t, lead).map(func(u: Dictionary) -> Array:
		return [u["i"], snappedf(float(u["at"]), 0.01), snappedf(float(u["alpha"]), 0.01)])


func _times() -> void:
	var one := {"secs": 60.0, "start": 10.0, "into": 20.0, "play": 5.0}
	_ok(_up([one], 9.9) == [], "control: nothing before its moment")
	_ok(_up([one], 12.0) == [[0, 22.0, 1.0]] and _up([one], 15.1) == [], "in at its moment, from its own, gone after its length")
	_ok(float(_up([one], 10.1)[0][2]) < 1.0 and float(_up([one], 14.9)[0][2]) < 1.0, "it comes in and goes over a moment")
	_ok(_up([{"secs": 60.0}], 0.0) == [[0, 0.0, 1.0]], "one that opens the show is whole at its first frame")
	_ok(_up([one.merged({"loop": true})], 12.0 + 5.0 * 7.0) == [[0, 22.0, 1.0]], "looped, the same stretch again")
	var over := {"secs": 4.0, "start": 12.0}
	_ok(_up([one.merged({"play": 30.0}, true), over], 14.0) == [[1, 2.0, 1.0]], "the later is seen where two are up")
	_ok(_up([one.merged({"play": 30.0}, true), over], 12.1).size() == 2, "...over the one under it as it comes in")
	var clock := {"secs": 30.0, "clock": true}
	_ok(_up([clock], 1.0, 4.0) == [[0, 0.0, 1.0]] and _up([clock], 10.0, 4.0) == [[0, 6.0, 1.0]]
		and _up([clock], 99.0, 4.0) == [[0, 30.0, 1.0]],
			"one that times the show runs from the end of the hold, held at its ends")


func _lies() -> void:
	var tall := Vector2(1080.0, 1920.0)
	var frame := Vector2(1920.0, 1080.0)
	var whole := FilmOver.laid(tall, frame, "whole")
	var fill := FilmOver.laid(tall, frame, "fill")
	_ok(is_equal_approx(whole.w, 1.0) and is_equal_approx(whole.z, 0.31640625) and is_equal_approx(whole.x * 2.0 + whole.z, 1.0),
		"a tall one whole, in the middle")
	_ok(is_equal_approx(fill.z, 1.0) and fill.w > 3.0 and is_equal_approx(fill.y * 2.0 + fill.w, 1.0), "...or filling the frame")
	_ok(FilmOver.laid(Vector2(1280.0, 720.0), frame, "whole").is_equal_approx(Vector4(0, 0, 1, 1)),
		"control: one of the frame's shape is the frame")


func _read() -> void:
	var said := {"streams": [{"codec_type": "audio"}, {"codec_type": "video", "width": 1920, "height": 1080,
		"avg_frame_rate": "30000/1001", "side_data_list": [{"rotation": -90}]}], "format": {"duration": "12.5"}}
	var film := FilmFiles.read_probe(said)
	_ok(film["size"] == [1080, 1920] and absf(float(film["fps"]) - 29.97) < 0.01 and film["heard"] and film["secs"] == 12.5,
		"a file's size upright, its rate, its length and that it is heard")
	(said["streams"] as Array).pop_front()
	_ok(not FilmFiles.read_probe(said)["heard"], "one with no sound is said silent")
	_ok(FilmFiles.read_probe({"streams": [{"codec_type": "audio"}, {"codec_type": "video", "disposition": {"attached_pic": 1}}]})
		.is_empty() and FilmFiles.read_probe(null).is_empty(), "control: a song with a cover is no video")
	_ok(FilmFiles.sound_args("/a.mp4", "/o", true, 3.0).has("/a.mp4")
		and not FilmFiles.sound_args("/a.mp4", "/o", false, 3.0).has("/a.mp4"), "a silent one is given a silence as long")


func _named() -> void:
	var address := "https://www.youtube.com/watch?v=a--b_c&t=3"
	_ok(FilmFiles.names_one(address) and FilmFiles.names_one("clip.mp4") and FilmFiles.names_one("~/a.mkv")
		and FilmFiles.is_fetched(address) and not FilmFiles.is_fetched("/a/b.mp4"), "an address is a video as a file is")
	_ok(not FilmFiles.names_one("ERROR ME FOUND"), "control: a note's title is not")
	_ok(Array(FilmsPart.films_in("Words.\n\n<!-- play (terminal): %s -->\n\nMore." % address, "dispatch")) == [address],
		"a screen's mark keeps the whole of an address")
