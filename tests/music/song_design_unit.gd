extends "res://tests/unit_ok_case.gd"

## song_design_unit - what a song composed for an episode may be, and what its composer is told it makes ([SongDesign]). No
## renderer, no agent.
##
##   a unit of tests/music/music_units_check.gd (`-- --only=song_design_unit`)
##
## - Settings a composer would write are playable: an instrumental song with no words, and one sung (control: each wrong field is
##   refused, and says what is wrong - words that are no text, a tempo out of range, a key no song is in, no parts, a part no song
##   has, a pattern or an instrument another part plays).
## - What it is told it makes is the score's: its tempo and key, its sections in order with their bars and only the song's own
##   parts in them, each part with its pattern and instrument (control: another tempo and instrument are told so).
## - A part left without a pattern has one drawn, and is told.

const PLAIN := {"words": "", "tempo": 90.0, "key": "D minor",
	"parts": {"pad": {"pattern": "held", "instrument": "warm_pad"}, "bass": {"pattern": "drone", "instrument": "sub_bass"}}}


func _initialize() -> void:
	print("song_design_unit")
	_playable()
	_told()
	print("song_design_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _with(field: String, v: Variant) -> Dictionary:
	var p := PLAIN.duplicate(true)
	if v == null:
		p.erase(field)
	else:
		p[field] = v
	return p


func _playable() -> void:
	_ok(SongDesign.problem(PLAIN).is_empty(), "an instrumental song with no words is playable (%s)" % SongDesign.problem(PLAIN))
	var sung := _with("words",
		"<!-- verse -->\nDown in the hollow of the log\nwe wait until it rains\n<!-- chorus -->\nRain, rain")
	(sung["parts"] as Dictionary)["vocal"] = {}
	_ok(SongDesign.problem(sung).is_empty(), "a sung song is playable (%s)" % SongDesign.problem(sung))
	var wrong := {
		"words that are no text": _with("words", 7),
		"a tempo out of range": _with("tempo", 400.0),
		"a key no song is in": _with("key", "H minor"),
		"no parts": _with("parts", {}),
		"a part no song has": _with("parts", {"kazoo": {}}),
		"a pattern the part does not play": _with("parts", {"bass": {"pattern": "backbeat"}}),
		"an instrument the part does not play": _with("parts", {"pad": {"instrument": "kit_808"}}),
	}
	for what: String in wrong:
		var why := SongDesign.problem(wrong[what])
		_ok(not why.is_empty(), "THE CONTROL: %s is refused (%s)" % [what, why])


func _told() -> void:
	var said := SongDesign.told(PLAIN)
	_ok(said.begins_with("90 beats a minute, D minor"), "its tempo and key are told: %s" % said.get_slice("\n", 0))
	var intro := said.find("- intro")
	var outro := said.find("- outro")
	_ok(intro >= 0 and outro > intro and said.contains("bars 1-") and not said.contains("drums"),
		"its sections are told in order, with their bars and only its own parts")
	_ok(said.contains("pad: held on warm_pad") and said.contains("bass: drone on sub_bass"),
		"each part is told with its pattern and instrument")
	var other := _with("tempo", 120.0)
	(other["parts"] as Dictionary)["pad"] = {"pattern": "held", "instrument": "glass_pad"}
	var said2 := SongDesign.told(other)
	_ok(said2.begins_with("120 beats a minute") and said2.contains("pad: held on glass_pad"),
		"THE CONTROL: another tempo and instrument are told so")
	var drawn := _with("parts", {"keys": {}})
	_ok(SongDesign.problem(drawn).is_empty() and SongDesign.told(drawn).contains("- keys: "),
		"a part left without a pattern has one drawn, and is told")
