extends "res://tests/unit_ok_case.gd"

## export_list_unit - the videos a note is exported as ([ExportList]), on an upright show 175 s long:
##
## - a block that says `upload`, `targets` and `wide` comes to the same videos as entries (control: one that uploads nothing,
##   none);
## - a longer one is the show played on, and the show's own length is never cut (control: none longer, nothing played on);
## - each goes where it says and nowhere else, one of another shape with a record and a file name of its own (control: only saved,
##   nothing to send);
## - a quality is its shape's: another shape picked lets go of it.
##
##   a unit of tests/export/export_units_check.gd (`-- --only=export_list_unit`)

const UP := "portrait"


func _init() -> void:
	var was := ExportList.read({"upload": true, "targets": ["youtube", "tiktok"], "wide": true, "wide_length": 260.0})
	_ok(was == [{"to": ["youtube", "tiktok"]}, {"frame": "landscape", "sides": true, "length": 260.0, "to": ["youtube"]}],
		"an older block's two videos: %s" % str(was))
	_ok(ExportList.read({"upload": false, "targets": ["youtube"]}).is_empty(), "CONTROL: one that uploaded nothing lists none")
	_ok(ExportList.read({"exports": [], "upload": true}).is_empty(), "...and a list emptied stays empty")
	var short := {"to": ["tiktok"], "length": 60.0}
	var wide := {"frame": "landscape", "quality": "1440p", "length": 178.0, "fade": 0.8, "to": ["youtube"]}
	_ok(ExportList.longest([short, wide], 175.0) == {"length": 178.0, "fade": 0.8} and ExportList.length_of(short, 175.0)
		== 175.0,
		"the show plays on to the longest, and a shorter one is the whole show")
	_ok(ExportList.longest([short], 175.0).is_empty(), "CONTROL: none longer, it ends where it does")
	_ok(ExportList.longest([short, wide], 0.0).is_empty(), "...nor where the show has no length set: its words end it")
	var meta := {"title": "t", "targets": ["youtube", "tiktok"], "tiktok": {"privacy": "x"}, "record": "/e/youtube.json"}
	var up := ExportList.meta_of(meta, wide, UP)
	_ok(up["targets"] == ["youtube"] and not up.has("tiktok") and up["record"] == "/e/youtube_wide.json" and up["title"] == "t",
		"the wide one goes to YouTube alone, its record its own: %s" % str(up))
	_ok(ExportList.meta_of(meta, short, UP)["record"] == "/e/youtube.json" and ExportList.meta_of(meta, {}, UP).is_empty()
		and ExportList.meta_of({"refused": "no"}, wide, UP).is_empty(),
			"CONTROL: the show's own shape keeps the note's record, one only saved sends nothing")
	_ok(ExportList.beside("/nowhere/A Show.mp4", short, wide, UP) == "/nowhere/A Show (horizontal).mp4"
		and ExportList.beside("/nowhere/A Show (horizontal).mp4", wide, short, UP) == "/nowhere/A Show.mp4"
		and ExportList.beside("/nowhere/A Show.mp4", short, short, UP) == "/nowhere/A Show 2.mp4",
			"each is a file of its own beside the first")
	_ok(int(ExportList.quality_of(wide, UP)["w"]) == 2560 and int(ExportList.quality_of({"quality": "1440p"}, UP)["h"]) == 1920,
		"a quality is found in its shape's list, the usual one where it is another shape's")
	_ok(not (ExportList.put([wide], 0, "frame", null)[0] as Dictionary).has("quality") and wide.has("quality"),
		"another shape picked lets go of its quality")
	_ok(ExportList.put([short], 0, "youtube", true)[0]["to"] == ["youtube", "tiktok"]
		and not (ExportList.put([short], 0, "tiktok", false)[0] as Dictionary).has("to"), "sent to one more, and to none")
	_ok(ExportList.sides({"frame": "landscape", "sides": true}, UP)
		and not ExportList.sides({"frame": "landscape", "sides": true}, "landscape"),
		"only an upright show has sides to ghost")
	quit(0 if _fails == 0 else 1)
