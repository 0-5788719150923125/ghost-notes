extends "res://tests/unit_ok_case.gd"

## stretched_unit - a word spelled with a letter held ([Stretched]) and what a reading makes of it. It holds:
##
## - the plain word is found: a function word over its doubled twin ("sooo" is so, not Soo), a real pair kept ("gooood" is
##   good), a listed single ("gooo" is go), every run of a word with several, and a capital kept;
## - more letters hold longer, up to a most;
## - the vowel held is the one the letters stand in;
## - a word with no letter held, a hum, a shush, a Roman numeral and letters said by name are not stretched (the controls);
## - parsed, the word is said as the plain word and shown as the page has it, and a `say:` mark on the stretched spelling does not
##   change a word the dictionary has (control: it does one no dictionary has);
## - a reading's token carries the plain word and the hold, and a plain word's token none.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=stretched_unit`)

const PLAIN := {"sooo": "so", "soooooo": "so", "heeeey": "hey", "heeeyyy": "hey", "guuuys": "guys", "nooo": "no", "gooo": "go",
	"gooood": "good", "soooon": "soon", "looong": "long", "waaay": "way", "pleeease": "please", "toooo": "too", "seeee": "see",
	"loooove": "love", "yesss": "yes", "ohhh": "oh", "ahhh": "ah", "reeeally": "really", "riiight": "right", "moooore": "more",
	"whaaat": "what", "stoppp": "stop", "oooh": "ooh", "amaaazing": "amazing", "sweeeet": "sweet", "okaaay": "okay",
	"sooorry": "sorry", "niiice": "nice", "wooow": "wow", "stilll": "still", "awww": "aw", "baaack": "back", "free": "", "so": "",
		"good": "", "hmmm": "",
	"shhhh": "", "aaa": "", "www": ""}


func _init() -> void:
	for w: String in PLAIN:
		var got := String(Stretched.of(w).get("word", ""))
		_ok(got == String(PLAIN[w]), "%s is %s (%s)" % [w, PLAIN[w] if PLAIN[w] != "" else "not stretched", got])
	_ok(Stretched.of("iii", "III").is_empty(), "a Roman numeral is not stretched")
	var three := float(Stretched.of("sooo")["sec"])
	var five := float(Stretched.of("sooooo")["sec"])
	_ok(is_equal_approx(three, Stretched.SHORTEST) and five > three, "more letters hold longer (%.2f, %.2f)" % [three, five])
	_ok(is_equal_approx(Stretched.seconds(60), Stretched.LONGEST), "and never past the longest")
	for pair: Array in [["amaaazing", 1], ["reeeally", 0], ["okaaay", 1], ["sorryyyy", 1], ["pleeease", 0], ["yesss", 0],
			["everybodyyy", 3]]:
		_ok(int(Stretched.of(String(pair[0]))["vowel"]) == int(pair[1]), "%s holds vowel %d (%d)"
			% [pair[0], pair[1], int(Stretched.of(String(pair[0]))["vowel"])])

	var said := Phonemes.said_as("sooo = S UW1; Zogooo = Z OW1 G UW0")
	var words: Array = Phonemes.parse("I'm sooo glad, Heeeey Zogooo so.", said)[0]
	_ok(words[1]["text"] == "so" and words[1]["phones"] == ["S", "OW"] and words[1]["display"] == "sooo",
		"sooo is said so and shown sooo, whatever a say mark makes of it (%s, %s)" % [words[1]["phones"], words[1]["display"]])
	_ok(words[3]["cased"] == "Hey" and words[3]["display"] == "Heeeey", "a capital is kept (%s)" % words[3]["cased"])
	_ok(words[4]["phones"] == ["Z", "OW", "G", "UW"], "CONTROL: a word no dictionary has is said as its mark says (%s)"
		% [words[4]["phones"]])
	_ok(not (words[5] as Dictionary).has("held") and words[5]["text"] == "so", "CONTROL: a plain so is not held")

	var toks: Array = ReadingPlan.cut("I'm sooo glad.", 0)["chunks"][0]["tokens"]
	_ok(toks[1]["text"] == "so" and is_equal_approx(_hold(toks[1]), three)
		and not (toks[2] as Dictionary).has("held"), "a token carries the plain word and its hold, a plain word's none")
	_ok(FormantVoice.text_of(toks) == "I'm sooo glad.", "ghost's own voice is told the spelling (%s)"
		% FormantVoice.text_of(toks))
	var spec := FormantVoice.spec_of(FormantVoice.voice_of({}))
	var long := float(Voice.render("I'm sooooooo glad.", spec).dur) - float(Voice.render("I'm so glad.", spec).dur)
	_ok(long > 0.25, "ghost's own voice holds it (%.2f s longer)" % long)

	for pair: Array in [["hmm", "hum", "hmm"], ["hmmmmmm", "hum", "hmmm"], ["mmmm", "hum", "mmm"], ["shhhhhh", "shush", "shhhh"]]:
		_ok(String(Stretched.hum_of(String(pair[0])).get(String(pair[1]), "")) == String(pair[2]),
			"%s is a %s said as %s" % pair)
	for w: String in ["him", "ssh", "m", "mum", "so"]:
		_ok(Stretched.hum_of(w).is_empty(), "CONTROL: %s is neither a hum nor a shush" % w)
	_ok(float(Stretched.hum_of("hmmmmmm")["sec"]) > float(Stretched.hum_of("hmmm")["sec"]), "more letters hum longer")
	var hum: Dictionary = ReadingPlan.cut("Hmmmmm, so.", 0)["chunks"][0]
	var ht: Dictionary = hum["tokens"][0]
	_ok((ht["arpa"] as Array).size() == 3 and String(ht["arpa"][1]).begins_with("M"), "a long hum is said as a hum (%s)"
		% [ht["arpa"]])
	_ok(float(ht["held"]["to"]) == float(hum["holds"][0]["hum"]) and ht["held"]["as"] == ["HH0", "AH0", "M0"],
		"its token says how long it lasts in all, and how a voice that holds it says it")
	print("stretched_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


func _hold(tok: Dictionary) -> float:
	var held: Dictionary = tok.get("held", {})
	return float(held.get("sec", 0.0))
