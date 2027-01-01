extends "res://tests/unit_ok_case.gd"

## A voice's language and its words read in it (src/voice/delivery.gd `language_of`, text_norm.gd and phonemes.gd with a
## language): a unit of tests/voice/voice_units_check.gd (`-- --only=spoken_in_unit`).
##
## - A voice reads in the language of its reader's first letter, as the voice host reads it: Kokoro's Spanish voice (`kokoro-es`)
##   and an e reader in Spanish, a blend in its heaviest reader's unless it says an accent (control: an a or b reader, an English
##   blend, a blend that says british, a reader not named as Kokoro names them, all English).
## - Read in Spanish, the words go to the host as written: no number, time, abbreviation or sign spelled in English words, the
##   opening ¿ and ¡ shown and never looked up, no word dropped or pinned for want of an English reading (control: the same text
##   read in English is spelled out, drops what it cannot say and pins a capital A).


func _init() -> void:
	_language()
	_words()
	print("spoken_in_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _language() -> void:
	_ok(Delivery.language_of({"voice": Delivery.KOKORO_SPANISH, "speaker": 0}) == "es", "Dora reads Spanish")
	_ok(Delivery.language_of({"voice": Delivery.KOKORO_SPANISH, "speaker": 2}) == "es", "...and Santa")
	_ok(Delivery.language_of({"voice": Delivery.KOKORO_SPANISH, "speaker": 9}) == "es", "a number past the end is the last")
	_ok(Delivery.language_of({"voice": Delivery.KOKORO_FRENCH, "speaker": 0}) == "fr-fr", "Siwis reads French")
	_ok(Delivery.language_of({"voice": "kokoro", "speaker": 0}) == "", "control: Heart reads English")
	_ok(Delivery.language_of({"voice": "kokoro", "speaker": 20}) == "", "control: so does Emma")
	var names := ["af_heart", "ef_dora", "em_alex"]
	_ok(Delivery.language_of({"voice": "x", "speaker": 1}, names) == "es", "by the host's list: speaker 1 is Dora")
	_ok(Delivery.language_of({"voice": "x", "speaker": 0}, names) == "", "control: speaker 0 is Heart")
	_ok(Delivery.language_of({"voice": "x", "blend": "mix: ef_dora 2, af_heart 1"}, names) == "es",
		"a blend reads in its heaviest reader's language")
	_ok(Delivery.language_of({"voice": "x", "blend": "mix: ef_dora 1, af_heart 2"}, names) == "",
		"control: heavier on Heart, English")
	_ok(Delivery.language_of({"voice": "x", "blend": "mix british: ef_dora, em_alex"}, names) == "",
		"control: a blend that says british is English")
	_ok(Delivery.language_of({"voice": "x", "blend": "split: ef_dora 3 sound, af_heart 1 delivery"}, names) == "",
		"a split reads in its delivery's language: Heart's")
	_ok(Delivery.language_of({"voice": "x", "speaker": 1, "blend": "mix: ef_dora, bf_vale"}, names) == "es",
		"a blend of readers the voice does not hold is its speaker's")
	_ok(Delivery.language_of({"voice": "x", "speaker": 0}, ["e_speaker"]) == "",
		"control: a reader not named as Kokoro's is English")


func _words() -> void:
	var text := "¿Cómo estás? Tengo 25 años, Sr. Núñez; a las 10:30, ½ y 1º & más. Voy A casa."
	var es := String(TextNorm.normalize_marked(text, "es")["text"])
	_ok(es.contains("25") and es.contains("10:30") and es.contains("Sr.") and es.contains("½"),
		"read in Spanish, numbers, times, abbreviations and signs stay as written: %s" % es)
	var en := String(TextNorm.normalize_marked(text)["text"])
	_ok(en.contains("twenty five") and en.contains("senior") and en.contains("one half"),
		"control: read in English they are spelled in English words: %s" % en)
	var said := _flat(Phonemes.parse(text, {}, "es"))
	var bare: Array = said.map(func(w: Dictionary) -> String: return String(w["text"]))
	_ok(bare.has("cómo") and String(said[0]["display"]) == "¿Cómo", "the opening ¿ is shown and never looked up: %s" % [bare])
	_ok(bare.has("25") and bare.has("1º") and bare.has("&"), "no word dropped for want of an English reading")
	var cap: Dictionary = said[bare.rfind("a")]
	_ok(String(cap["display"]) == "A" and not bool(cap.get("literal", false)), "a capital A is a word, never the letter pinned")
	var english := _flat(Phonemes.parse("Voy A casa con 25.", {}))
	var eb: Array = english.map(func(w: Dictionary) -> String: return String(w["text"]))
	_ok(eb.has("twenty") and bool((english[1] as Dictionary).get("literal", false)),
		"control: read in English, 25 is spelled and the capital A pinned as the letter: %s" % [eb])


func _flat(sentences: Array) -> Array:
	var out: Array = []
	for s: Variant in sentences:
		out.append_array(s)
	return out
