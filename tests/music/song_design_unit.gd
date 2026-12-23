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
## - A song in MOVEMENTS (`then`) is one score, each movement after the one before's last bar: its tempo and key its own, its
##   parts its own keys (`pad_m2`) with their notes after it begins, its beats laid at its own tempo, its sections numbered on,
##   what it does not set taken from the one before; told with where each movement starts (control: one movement is told no
##   movements, and a `then` that is no list of objects is refused).
## - Words of marks alone give a song nobody sings its form exactly: each mark a section of its bars, in order, nothing round
##   them (control: no words, the app's own form, longer).

const PLAIN := {"words": "", "tempo": 90.0, "key": "D minor",
	"parts": {"pad": {"pattern": "held", "instrument": "warm_pad"}, "bass": {"pattern": "drone", "instrument": "sub_bass"}}}


func _initialize() -> void:
	print("song_design_unit")
	_playable()
	_told()
	_movements()
	_played()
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


func _movements() -> void:
	var two := PLAIN.duplicate(true)
	two["then"] = [{"tempo": 132.0, "key": "G major", "parts": {"bells": {}, "drums": {}}}]
	_ok(SongDesign.problem(two).is_empty(), "a song in two movements is playable (%s)" % SongDesign.problem(two))
	_ok(not SongDesign.problem(_with("then", [3])).is_empty(), "THE CONTROL: a `then` that is no list of objects is refused")
	var one := SongDesign.score_of(PLAIN)
	var sc := SongDesign.score_of(two)
	var moves: Array = sc.get("movements", [])
	_ok(moves.size() == 2, "two movements, each where it starts (%d)" % moves.size())
	if moves.size() != 2:
		return
	var at := float(moves[1]["at"])
	_ok(is_equal_approx(at, float(one["start"]) + int(one["bars"]) * int(one["meter"]) * float(one["beat"])),
		"the second starts where the first's last bar ends (%s)" % at)
	_ok(roundi(float(moves[1]["tempo"])) == 132 and roundi(float(moves[0]["tempo"])) == 90, "each at its own tempo")
	var keys := (sc["parts"] as Array).map(func(p: Dictionary) -> String: return String(p["key"]))
	_ok(keys.has("pad") and keys.has("bells_m2") and keys.has("drums_m2") and not keys.has("pad_m2"),
		"each movement's parts its own (%s)" % ", ".join(keys))
	var late := (sc["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["key"]).ends_with("_m2"))
	_ok(late.all(func(p: Dictionary) -> bool: return (p["notes"] as Array).all(func(n: Dictionary) -> bool:
		return float(n["t"]) >= at - 0.05)), "a later movement's notes come after it begins")
	var beats: Array = sc["beat_times"]
	var after := beats.filter(func(t: float) -> bool: return t >= at)
	_ok(after.size() > 2 and is_equal_approx(snappedf(float(after[1]) - float(after[0]), 0.001), snappedf(60.0 / 132.0, 0.001)),
		"its beats are laid at its own tempo")
	_ok(int((sc["sections"] as Array).back()["bar"]) >= int(one["bars"]), "its sections are numbered on from the first's bars")
	var said := SongDesign.told(two)
	_ok(said.contains("movements:") and said.contains("132 beats a minute, G major"), "told where each movement starts")
	_ok(not SongDesign.told(PLAIN).contains("movements:"), "THE CONTROL: one movement is told none")
	_ok(said.contains("[\"intro\"]"), "each section told by the key a part's `sections` names it by")


func _played() -> void:
	var marked := _with("words", "<!-- intro: 4 -->\n<!-- break: 8 -->\n<!-- verse: 8 -->\n<!-- ending: 9 -->")
	_ok(SongDesign.problem(marked).is_empty(), "a song of marks alone is playable (%s)" % SongDesign.problem(marked))
	var sc := SongDesign.score_of(marked)
	var kinds := (sc["sections"] as Array).map(func(d: Dictionary) -> String: return "%s %d" % [d["kind"], int(d["bars"])])
	_ok(kinds == ["intro 4", "break 8", "verse 8", "outro 9"], "its form is the marks' exactly (%s)" % ", ".join(kinds))
	_ok(int(sc["bars"]) == 29, "its length is theirs: 29 bars (%d)" % int(sc["bars"]))
	_ok(int(SongDesign.score_of(PLAIN)["bars"]) > 29, "THE CONTROL: with no words, the app's own form, longer (%d bars)"
		% int(SongDesign.score_of(PLAIN)["bars"]))
