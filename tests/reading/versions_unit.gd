extends "res://tests/unit_ok_case.gd"

## An episode said in another language over the same picture (src/reading/versions.gd): a unit of
## tests/reading/reading_units_check.gd (`-- --only=versions_unit`)
##
## - each line begins when its written line does, one that comes in on the last waits it out with a rest between (control: a
##   short one before it moves nothing).
## - lines that run long are said faster, never past the most faster (control: lines with room are said as they are).
## - an actor's recording is kept where recordings are kept, and said in the language where every line is (control: a line with
##   nothing written for it is kept in both); a line begins where the written one does.
## - a line is known by its words, a comma aside (control: another word is another line), and what is kept is read back.
## - subtitles: a sentence a cue in order, a long one broken, a recording's shown by what is written for it, its marks taken out.
## - what a version is signed as turns on its lines, its readers and the written take.
## - a version is known by its language and its kind, and a name of none is the script as written.

func _init() -> void:
	_laid()
	_hurried()
	_chunks()
	_kept()
	_subtitles()
	_named()
	quit(1 if _fails > 0 else 0)


func _named() -> void:
	_ok(Versions.ids(["es", "fr"]) == PackedStringArray(["written", "es_mixed", "es_whole", "fr_mixed", "fr_whole"]),
		"every version in the languages there are")
	_ok(Versions.kind_of("fr_mixed") == Versions.MIXED and Versions.language_of("fr_mixed") == "fr", "known by both")
	_ok(Versions.kind_of("mixed") == Versions.WRITTEN and Versions.language_of("xx_mixed").is_empty(), "control: a name of none")
	_ok(Versions.take_of("d", "fr_whole") == "d/take_fr_whole.wav", "its take is named for it")
	var fr: Dictionary = Versions.LANGUAGES["fr"]
	_ok(Versions.spoken_by({"voice": fr["voice"], "speaker": 0}) == "fr", "its readers read it")


func _laid() -> void:
	var line := func(on: float, long: float) -> Dictionary: return {"on": on, "rest": 0.5, "long": long, "said": true}
	var at := Versions.laid([line.call(1.0, 2.0), line.call(5.0, 1.0)])
	_ok(is_equal_approx(at[0], 1.0) and is_equal_approx(at[1], 5.0), "each line begins on its own time (%s)" % at)
	at = Versions.laid([line.call(1.0, 5.0), line.call(5.0, 1.0)])
	_ok(is_equal_approx(at[1], 6.0 + ReadingJoin.REST_LEAST), "a line come in on waits, a rest between (%s)" % at)


func _hurried() -> void:
	var line := func(on: float, long: float) -> Dictionary: return {"on": on, "rest": 0.5, "long": long, "said": true}
	var fast := Versions.hurried([line.call(0.0, 2.0), line.call(5.0, 1.0)], 10.0)
	_ok(fast[0] == 1.0 and fast[1] == 1.0, "lines with room are said as they are (%s)" % fast)
	fast = Versions.hurried([line.call(0.0, 5.6), line.call(5.0, 1.0)], 10.0)
	_ok(fast[0] > 1.0 and fast[0] < Versions.FASTEST and fast[1] == 1.0, "a line that runs long is said faster (%s)" % fast)
	fast = Versions.hurried([line.call(0.0, 30.0), line.call(5.0, 1.0)], 10.0)
	_ok(is_equal_approx(fast[0], Versions.FASTEST), "and no faster than the most (%s)" % fast)


func _chunk(text: String, i: int) -> Dictionary:
	var words := []
	for w in text.split(" "):
		words.append({"text": w, "sentence": i})
	return {"text": text, "words": words, "speaker": "A"}


func _of(kind: String, lines: Dictionary) -> Versions.Wanted:
	var of := Versions.Wanted.new()
	of.kind = kind
	of.lines = lines
	return of


func _chunks() -> void:
	var all := [_chunk("One recorded line.", 0), _chunk("One made line.", 1), _chunk("One left alone.", 2)]
	var parts := [{"wav": "a.wav", "sampled": {}}, {"wav": "b.wav"}, {"wav": "c.wav"}]
	var timed := {"starts": PackedFloat32Array([0.0, 3.0, 6.0]), "words": PackedFloat32Array([0.2, 3.2, 6.2])}
	var lines := {"one recorded line": {"line": "", "said": "Una frase grabada."},
		"one made line": {"line": "", "said": "Una frase hecha."}}
	var cfg_of := func(_who: String) -> Dictionary: return {"voice": "kokoro", "speaker": 0}
	var shape := func(kind: String) -> Array:
		return Versions.chunks(all, parts, timed, _of(kind, lines), {}, cfg_of).map(func(c: Dictionary) -> Array:
			return [c.has("part"), snappedf(float(c.get("on", -1.0)), 0.01)])
	var mixed: Array = shape.call(Versions.MIXED)
	var whole: Array = shape.call(Versions.WHOLE)
	_ok(mixed == [[true, 0.0], [false, 3.2], [true, 6.0]], "recordings kept: %s" % [mixed])
	_ok(whole == [[false, 0.2], [false, 3.2], [true, 6.0]], "every line said, but one nothing is written for: %s" % [whole])


func _kept() -> void:
	_ok(Versions.key_of("You moved, then.") == Versions.key_of("you moved then"), "a comma moved keeps the line")
	_ok(Versions.key_of("You moved.") != Versions.key_of("You stayed."), "another word is another line")
	var path := OS.get_temp_dir().path_join("ghost_versions_unit_%d.json" % OS.get_process_id())
	var lines := {"you moved": {"line": "You moved.", "said": "Te moviste."}}
	_ok(Versions.keep(path, lines).is_empty() and Versions.lines_in(path) == lines, "lines kept are read back")
	DirAccess.remove_absolute(path)
	_ok(Versions.lines_in(path).is_empty(), "no file, no lines")
	var sig := Versions.sig_of("w", Versions.MIXED, "es", lines, {})
	_ok(sig == Versions.sig_of("w", Versions.MIXED, "es", lines, {}), "the same makes the same")
	for other: String in [Versions.sig_of("x", Versions.MIXED, "es", lines, {}),
		Versions.sig_of("w", Versions.WHOLE, "es", lines, {}),
			Versions.sig_of("w", Versions.MIXED, "es", {}, {}),
				Versions.sig_of("w", Versions.MIXED, "es", lines, {"A": "em_alex"})]:
		_ok(sig != other, "another take, kind, line or reader is another version")


func _subtitles() -> void:
	var words := []
	for i in 2:
		var said := ["Deep", "down."] if i == 0 else ["Te", "moviste."]
		for k in 2:
			words.append({"text": said[k], "sentence": i, "t0": i * 3.0 + k, "t1": i * 3.0 + k + 0.8})
	var shown := Versions.shown(words, {"deep down": {"line": "", "said": "[En el fondo]{talkbox}, <!-- hesitation --> sí."}})
	var text := " ".join(PackedStringArray(shown.map(func(w: Dictionary) -> String: return String(w["text"]))))
	_ok(text == "En el fondo, sí. Te moviste.", "a recording is shown by what is written for it, no marks (%s)" % text)
	_ok(is_equal_approx(float(shown[0]["t0"]), 0.0) and is_equal_approx(float(shown[3]["t1"]), 1.8), "over the time it is heard")
	var srt := Versions.srt(shown)
	_ok(srt.begins_with("1\n00:00:00,000 --> 00:00:02,050\nEn el fondo, sí.\n\n2\n00:00:03,000 --> "), "a sentence a cue:\n%s"
		% srt)
	var long := []
	for i in 24:
		long.append({"text": "palabra" + ("," if i == 11 else ""), "sentence": 0, "t0": i * 0.4, "t1": i * 0.4 + 0.3})
	_ok(Versions.srt(long).count("-->") >= 3, "a long sentence is broken")
