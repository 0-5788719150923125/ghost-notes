extends "res://tests/unit_ok_case.gd"

## song_parts_unit - a pitched pattern is lanes ([SongParts], played by [method Composer._lanes]). It holds:
##
## - every pitched pattern's lanes speak the lanes' words, and a pattern with none names a play there is a row of ([method
##   SongParts.pattern_problems]); the control, made-up rows each wrong once - a field no lane reads, a rhythm short of a
##   bar, a `?` with no chance, a pitch rule there is none of, a spread nothing draws, a lift its part never draws, a play
##   with no row, a quiet pattern of another part - is reported row by row;
## - a lane plays what its row says: the root-and-fifth bass sounds each bar's chord root on one and its fifth on three
##   (the control: the walking bass, on the same song, leaves them);
## - a pattern's play settings are its own where it writes them, else its play's: the lament dwells three steps up, its root
##   the flute's (the control: the flute song, writing none, dwells on the flute's five).
##
##   a unit of tests/music/music_units_check.gd (`-- --only=song_parts_unit`)


func _init() -> void:
	_rows()
	_played()
	_settings()
	print("song_parts_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rows() -> void:
	var problems := SongParts.pattern_problems()
	_ok(problems.is_empty(), "every pitched pattern's lanes speak the lanes' words (%s)" % str(problems))
	var bass := {"part": "bass"}
	var made := {
		"field": bass.merged({"lanes": [{"on": "x...............", "lenght": 1.0}]}),
		"short": bass.merged({"lanes": [{"on": "x..."}]}),
		"chance": bass.merged({"lanes": [{"on": "?..............."}]}),
		"rule": bass.merged({"lanes": [{"on": "x...............", "pitch": ["seventh"]}]}),
		"spread": bass.merged({"lanes": [{"on": "spread"}]}),
		"lift": {"part": "keys", "lanes": [{"on": "x...............", "pitch": [{"is": 0, "or": 12, "chance": "lift"}]}]},
		"play": bass.merged({"play": "harp"}),
		"quiet": bass.merged({"quiet": "held", "lanes": [{"on": "x..............."}]}),
		"fine": bass.merged({"lanes": [{"on": "x...............", "pitch": [0, "third"], "len": "chord", "within": "bar"}]}),
	}
	var said := SongParts.pattern_problems(made, {"bass": {"lane": {}}, "keys": {"lane": {}}})
	var named := said.map(func(p: String) -> String: return p.get_slice(":", 0))
	named.sort()
	_ok(named == ["chance", "field", "lift", "play", "quiet", "rule", "short", "spread"],
		"the control: made-up rows each wrong once are reported, the right one not (%s)" % str(said))


func _played() -> void:
	var block := {"seed": 4, "tempo": 100.0, "key": "C major", "parts": {"drums": {"pattern": "backbeat"}, "bass": {}}}
	var off := func(pattern: String) -> int:
		block["parts"]["bass"]["pattern"] = pattern
		var sc := Composer.score(block, {"lyrics": []})
		var bass: Dictionary = (sc["parts"] as Array).filter(func(p: Dictionary) -> bool: return p["key"] == "bass")[0]
		var wrong := 0
		for n: Dictionary in bass["notes"]:
			var beat := (float(n["t"]) - float(sc["start"])) / float(sc["beat"])
			var root := 0
			for c: Dictionary in sc["chords"]:
				if int(c["bar"]) * 4 + int(c["beat"]) <= int(floor(beat + 0.01)):
					root = int(c["root"])
			var want := root if posmod(roundi(beat), 4) == 0 else root + 7
			var thin := float(Registry.field(SongParts.SECTIONS, _section_at(sc, beat), "energy", 0.7)) < 0.5
			wrong += 0 if thin or posmod(int(n["midi"]) - want, 12) == 0 else 1
		return wrong
	var fifth: int = off.call("root_fifth")
	var walking: int = off.call("walking")
	_ok(fifth == 0, "the root-and-fifth bass sounds each chord's root on one and its fifth on three (%d notes off)" % fifth)
	_ok(walking > 0, "...the control: the walking bass on the same song leaves them (%d notes off)" % walking)


func _section_at(sc: Dictionary, beat: float) -> String:
	for s: Dictionary in sc["sections"]:
		if beat >= int(s["bar"]) * 4 and beat < (int(s["bar"]) + int(s["bars"])) * 4:
			return String(s["kind"])
	return ""


func _settings() -> void:
	_ok(int(SongParts.setting("flute_lament", "top")) == 3 and int(SongParts.setting("flute_lament", "root")) == 66,
		"the lament dwells three steps up, its root the flute's")
	_ok(int(SongParts.setting("flute_song", "top")) == int(SongParts.PLAYS["flute"]["top"])
		and SongParts.setting("flute_song", "nothing") == null,
		"...the control: the flute song writes none and dwells on the flute's, a setting no play has is none")
