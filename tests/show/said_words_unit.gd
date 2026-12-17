extends "res://tests/unit_ok_case.gd"

## A voice saying its corpus alone in the voices reveal (src/show/subtitles.gd `said_words`, `said_name`): a unit of
## tests/show/show_units_check.gd (`-- --only=said_words_unit`).
##
## - Its words are heard where [Chorus] has the voice say each line - the moments the chorus bed says them, drawn with its seed -
##   each line said its own sentence, none begun past the reading's end (control: another seed, other moments; a reading that
##   ends at once, nothing).
## - It ranks among the reading's voices by the seconds it says times its copy's level, so a fourth voice is shown where four are
##   (control: the same voice far under the voices falls out of the four).
## - It is named by its voice, or by its copy where a voice of the reading has that name.


func _init() -> void:
	var said := {"who": "Dora", "key": "notes/spanish.md", "level": -6.0, "speaks": {"act": "steady", "every": 6.0},
		"seed": 1234, "lines": [
			{"length": 1.0, "words": [{"text": "Hola,", "t0": 0.1, "t1": 0.4, "sentence": 0},
				{"text": "amigo.", "t0": 0.45, "t1": 0.9, "sentence": 0}]},
			{"length": 2.0, "words": [{"text": "¿Qué", "t0": 0.2, "t1": 0.6, "sentence": 0},
				{"text": "tal?", "t0": 0.6, "t1": 1.1, "sentence": 0}]}]}
	var until := 60.0
	var words := Subtitles.said_words(said, until)
	var turns := Chorus.turns(said["speaks"], PackedFloat32Array([1.0, 2.0]), 1234, 0.0, until)
	_ok(not turns.is_empty() and words.size() == turns.size() * 2, "every line said is heard: %d words, %d lines said"
		% [words.size(), turns.size()])
	var at_turns := true
	var sentences := {}
	for k in turns.size():
		var first: Dictionary = words[k * 2]
		var line: Dictionary = (said["lines"] as Array)[turns[k].line]
		at_turns = at_turns and is_equal_approx(float(first["t0"]), turns[k].at + float(line["words"][0]["t0"])) \
			and turns[k].at < until
		sentences[int(first["sentence"])] = true
	_ok(at_turns, "each line's words from the moment the chorus says it, none begun past the reading's end")
	_ok(sentences.size() == turns.size(), "each line said is a sentence of its own")
	var other := Subtitles.said_words(said.merged({"seed": 99}, true), until)
	_ok(not other.is_empty() and float(other[0]["t0"]) != float(words[0]["t0"]), "control: another seed, other moments")
	_ok(Subtitles.said_words(said, 0.0).is_empty(), "control: a reading that ends at once hears none of it")

	var reading := {"Narrator": [{"t0": 0.0, "t1": 9.0}], "Host": [{"t0": 0.0, "t1": 4.0}], "Guest": [{"t0": 0.0, "t1": 2.0}],
		"Bystander": [{"t0": 0.0, "t1": 0.5}]}
	var all := reading.duplicate()
	var loud := {}
	var name := Subtitles.said_name(said, all)
	all[name] = words
	loud[name] = db_to_linear(float(said["level"]))
	_ok(Subtitles.voices_of(all, loud, 4).has("Dora"), "ranked among the reading's voices: %s"
		% [Subtitles.voices_of(all, loud, 4)])
	loud[name] = db_to_linear(-60.0)
	_ok(not Subtitles.voices_of(all, loud, 4).has("Dora"), "control: far under the voices, it falls out of the four")

	_ok(Subtitles.said_name(said, reading) == "Dora", "named by its voice")
	_ok(Subtitles.said_name(said, {"Dora": []}) == "spanish" and Subtitles.said_name(said.merged({"who": ""}, true), {})
		== "spanish", "...or by its copy where the reading has a voice of that name, or it names none")
	print("said_words_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
