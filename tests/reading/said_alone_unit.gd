extends "res://tests/unit_ok_case.gd"

## A corpus said by one voice alone, handed to the voices reveal (src/reading/chorus_bank.gd `said_alone`, `alone_in`,
## `joined_words`, `spread_words`; reading_plan.gd `spoken_in`): a unit of tests/reading/reading_units_check.gd
## (`-- --only=said_alone_unit`).
##
## - A line's words are on the line's own clock: each piece's from where its take begins in the line (control: a piece the
##   host did not time leaves the line's words untimed), and a line kept without them has its words spread over it by their
##   letters.
## - What an episode keeps hands on its voices that say a corpus alone - never a crowd's member - each drawn with the seed the
##   chorus bed draws it with, its lines as long as the bed hears them; read again only as the file changes (control: the same
##   file is the same list).
## - A voice reading Spanish has its lines planned in Spanish (`spoken_in`): its words as written, none sent `rare` (control:
##   planned without it, the same line is spelled in English words).

const ROOT := "user://said_alone_unit"
const SR := 24000


func _init() -> void:
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	_joined()
	_alone()
	_planned()
	Files.remove_tree(ROOT)
	print("said_alone_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _joined() -> void:
	var pieces := [[{"text": "Hola,", "t0": 0.1, "t1": 0.4, "sentence": 0}],
		[{"text": "¿qué", "t0": 0.05, "t1": 0.3, "sentence": 1}, {"text": "tal?", "t0": 0.3, "t1": 0.7, "sentence": 1}]]
	var got := ChorusBank.joined_words(pieces, PackedFloat32Array([0.0, 1.25]))
	_ok(got.size() == 3 and is_equal_approx(float(got[1]["t0"]), 1.3) and is_equal_approx(float(got[2]["t1"]), 1.95)
		and int(got[2]["sentence"]) == 1, "each piece's words from where its take begins in the line: %s" % [got])
	_ok(ChorusBank.joined_words([pieces[0], []], PackedFloat32Array([0.0, 1.25])).is_empty(),
		"control: a piece the host did not time leaves the line untimed")
	var spread := ChorusBank.spread_words("uno dos tres", 3.0)
	_ok(spread.size() == 3 and is_equal_approx(float(spread[0]["t0"]), 0.0) and float(spread[1]["t0"]) > float(spread[0]["t1"])
		and float(spread[2]["t1"]) < 3.0 and float(spread[2]["t1"]) > 2.5, "untimed, its words are spread by their letters: %s"
		% [spread])


func _alone() -> void:
	var dir := ROOT.path_join("episode")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join(ChorusBank.DIR)))
	var takes := {}
	for name: String in ["es_0_0", "es_0_1", "crowd_0_0"]:
		var frames := PackedVector2Array()
		frames.resize(int((1.5 if name == "es_0_1" else 0.8) * SR))
		frames.fill(Vector2(0.1, 0.1))
		var wav := Splice.write_wav(ROOT.path_join(name + ".wav"), frames, 1, SR)
		takes[name] = ChorusBank.placed([wav], [], ReadingPanel.SLOT_DEFAULTS.duplicate(true),
			dir.path_join(ChorusBank.DIR).path_join(name))
	var line := func(name: String, text: String, words: Variant) -> Dictionary:
		var d := {"text": text, "left": name + ".l.wav", "right": name + ".r.wav", "length": float(takes[name]["length"])}
		if words != null:
			d["words"] = words
		return d
	var chorus := {"sig": "s", "copies": [
		{"key": "spanish.md", "voices": [{"who": "Dora", "tier": "", "speaks": {"act": "steady", "every": 6.0}, "spread": 0.7,
			"level": -6.0, "lines": [line.call("es_0_0", "Hola.", [{"text": "Hola.", "t0": 0.1, "t1": 0.5, "sentence": 0}]),
				line.call("es_0_1", "Buenos días, señor.", null)]}]},
		{"key": "crowd.md", "voices": [{"who": "crowd.md 0", "tier": "far", "speaks": {"every": 9.0}, "spread": 0.0,
			"level": -30.0, "lines": [line.call("crowd_0_0", "Fresh fish!", null)]}]}]}
	Files.write_text(dir.path_join(ChorusBank.FILE), JSON.stringify(chorus))
	var kept := ChorusBank.said(dir)
	var alone := ChorusBank.said_alone(kept, 77)
	_ok(alone.size() == 1 and String(alone[0]["who"]) == "Dora" and String(alone[0]["key"]) == "spanish.md"
		and is_equal_approx(float(alone[0]["level"]), -6.0), "only a voice saying its corpus alone is handed on: %s" % [alone])
	var lines: Array = alone[0]["lines"] if not alone.is_empty() else []
	_ok(lines.size() == 2 and String(lines[0]["words"][0]["text"]) == "Hola." and (lines[1]["words"] as Array).size() == 3,
		"its lines' words as timed, or spread where it kept none")
	var bed: ChorusBed = ChorusBank.under(ReadingBed.Place.new("p", Callable()), kept, dir, 77).make.call(SR, 0.0)
	var heard: Dictionary = bed._voices[0]
	_ok(int(alone[0]["seed"]) == int(heard["seed"]) and is_equal_approx(float(lines[1]["length"]), (heard["lengths"] as
		PackedFloat32Array)[1]), "drawn with the seed the chorus bed draws it with, its lines as long as the bed hears them")
	_ok(int(ChorusBank.said_alone(kept, 78)[0]["seed"]) != int(heard["seed"]), "control: another episode's number, another draw")
	var first := ChorusBank.alone_in(dir, 77)
	_ok(is_same(first, ChorusBank.alone_in(dir, 77)), "read once while the file stands")
	((chorus["copies"] as Array)[0]["voices"][0] as Dictionary)["who"] = "Alex"
	Files.write_text(dir.path_join(ChorusBank.FILE), JSON.stringify(chorus, "\t"))
	_ok(String(ChorusBank.alone_in(dir, 77)[0]["who"]) == "Alex", "read again as the file changes")


func _planned() -> void:
	var ask := {"reader": "Narrator", "spoken_in": {"Narrator": "es"}}
	var plan: Array = ReadingPlan.make("¿Cómo estás? Tengo 25 años.", "", ask)["chunks"]
	var toks: Array = []
	var shown: Array = []
	for c: Dictionary in plan:
		toks.append_array((c["tokens"] as Array).map(func(t: Dictionary) -> String: return String(t["text"])))
		shown.append_array((c["words"] as Array).map(func(w: Dictionary) -> String: return String(w["text"])))
		for t: Dictionary in c["tokens"]:
			_ok(not t.has("rare") and not t.has("arpa"), "%s is sent as written, never rare or pinned" % String(t["text"]))
	_ok(toks == ["cómo", "estás", "tengo", "25", "años"] and String(shown[0]) == "¿Cómo",
		"planned in Spanish, its words as written: %s, shown %s" % [toks, shown])
	var english: Array = ReadingPlan.make("¿Cómo estás? Tengo 25 años.", "", {"reader": "Narrator"})["chunks"]
	var et: Array = []
	for c: Dictionary in english:
		et.append_array((c["tokens"] as Array).map(func(t: Dictionary) -> String: return String(t["text"])))
	_ok(et.has("twenty") and not et.has("25"), "control: planned without it, 25 is spelled in English words: %s" % [et])
