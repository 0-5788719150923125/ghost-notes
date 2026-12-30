extends "res://tests/unit_ok_case.gd"

## A script read out in Morse (src/voice/morse_voice.gd): a unit of tests/voice/voice_units_check.gd (`--
## --only=morse_voice_unit`)
##
## - each word has when it is sent, in order, none over the next, and is heard then. CONTROL: between words nothing is.
## - twice the pace, half the length; a higher Tone, a higher note at the same length.
## - words it has no sign for are refused, never a silent take.


func _init() -> void:
	var tokens := [{"text": "come", "cased": "Come", "punct": ""}, {"text": "", "punct": ""},
		{"text": "in", "cased": "in", "punct": "."}]
	var one := _said(tokens, {"length_scale": 1.0, "play_ratio": 1.0})
	var spans: Array = one["tokens"]
	_ok(spans.size() == 2 and int(spans[0]["index"]) == 0 and int(spans[1]["index"]) == 2, "each word by its place: %s" % [spans])
	_ok(float(spans[0]["t1"]) < float(spans[1]["t0"]), "one after the other")
	var x: PackedFloat32Array = Splice.decode_take(String(one["wav"]))[0]
	var gap := x.slice(int((float(spans[0]["t1"]) + 0.02) * MorseVoice.RATE),
		int((float(spans[1]["t0"]) - 0.02) * MorseVoice.RATE))
	var first := x.slice(int(float(spans[0]["t0"]) * MorseVoice.RATE), int(float(spans[0]["t1"]) * MorseVoice.RATE))
	_ok(_most(first) > 0.05, "a word is heard when it says it is: %.3f" % _most(first))
	_ok(_most(gap) < 0.001, "CONTROL: nothing between words: %.4f" % _most(gap))
	var quick := _said(tokens, {"length_scale": 0.5, "play_ratio": 1.0})
	_ok(absf((float(one["duration"]) - MorseVoice.TAIL) / (float(quick["duration"]) - MorseVoice.TAIL) - 2.0) < 0.02,
		"twice the pace, half as long")
	var high := _said(tokens, {"length_scale": 1.5, "play_ratio": 1.5})
	_ok(absf(float(high["duration"]) - float(one["duration"])) < 0.01, "a higher note is no quicker")
	_ok(not bool(_said([{"text": "—", "punct": ""}], {})["ok"]), "words with no sign are refused")
	print("morse_voice_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _said(tokens: Array, args: Dictionary) -> Dictionary:
	return MorseVoice.say(tokens, args, OS.get_cache_dir().path_join("ghost_morse_%d.wav" % OS.get_process_id()))


func _most(x: PackedFloat32Array) -> float:
	var out := 0.0
	for v in x:
		out = maxf(out, absf(v))
	return out
