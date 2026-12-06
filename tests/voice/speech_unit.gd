extends "res://tests/unit_case.gd"

## Test for who is speaking and how open their mouth is ([Speech]), on made words and phones - two speakers, one line each,
## then a line of the first's that overlaps the second's:
##
## - A MOUTH OPENS ON ITS OWN VOICE: through the first speaker's line their mouth is open on its open vowels and shut on its
##   P B M, and it opens and shuts more than once. CONTROL: the second speaker's mouth is shut all through it.
## - A DRAWN MOUTH SAYS THE SOUND ([method Speech.shape]): on Ann's open vowel the wide mouth, on her B the closed one, and Bo's
##   long vowel wide too; its mouth is one of [constant PoseBank.MOUTHS] at every moment. CONTROL: Bo through Ann's line, and
##   anyone before a word, says `rest`.
## - SILENCE IS SHUT: before anyone speaks and in the rest between the lines, every mouth is shut.
## - A MOUTH IS A DRAWING: read at [constant Speech.DRAWN] a second, two moments within one drawn frame have the same mouth.
## - LINES: a speaker's words closer than [constant Speech.LINE_GAP] are one line, farther apart two; each line names its
##   speaker. Where two voices overlap, the phones there are both of theirs (each mouth may open).
## - TAKEN AS IT GROWS: words and phones handed in two parts give the same answers as handed whole; handed shorter, it starts
##   over.
##
## Run: a unit of tests/voice/voice_units_check.gd (`-- --only=speech_unit`)

var _fails: Array = []


func _init() -> void:
	var words: Array = []
	var phones: Array = []
	# Ann: "pa ba ma", 1.0 - 2.24 s, as three words; Bo: "aaaaa", 3.0 - 4.0; Ann again 3.6 - 4.6, over Bo's end
	_word(words, phones, "Ann", 1.0, ["p", "a"])
	_word(words, phones, "Ann", 1.5, ["b", "a"])
	_word(words, phones, "Ann", 2.0, ["m", "a"])
	_word(words, phones, "Bo", 3.0, ["a", "a", "a", "a", "a"])
	_word(words, phones, "Ann", 3.6, ["a", "a", "a", "a", "a"])
	var s := Speech.new()
	s.take(words, phones)

	# A MOUTH OPENS ON ITS OWN VOICE
	var opened := 0
	var shut := 0
	var flips := 0
	var was := false
	var bo_open := false
	var t := 1.0
	while t < 2.24:
		var o := s.open("Ann", t)
		opened += 1 if o else 0
		shut += 0 if o else 1
		flips += 1 if o != was else 0
		was = o
		bo_open = bo_open or s.open("bo", t)
		t += 1.0 / Speech.DRAWN
	_check(opened > 0 and shut > 0 and flips >= 3, "Ann's mouth opens and shuts through her line (%d open, %d shut, %d changes)"
		% [opened, shut, flips])
	_check(s.open("Ann", 1.17), "her mouth is open on a vowel (%.2f)" % s.mouth("Ann", 1.17))
	_check(not s.open("Ann", 1.51), "and shut on a B (%.2f)" % s.mouth("Ann", 1.51))
	_check(not bo_open, "CONTROL: Bo's mouth is shut all through Ann's line")

	# A DRAWN MOUTH SAYS THE SOUND
	_check(s.shape("Ann", 1.17) == "wide", "on Ann's open vowel, the wide mouth (%s)" % s.shape("Ann", 1.17))
	_check(s.shape("Ann", 1.51) == "closed", "on her B, the closed one (%s)" % s.shape("Ann", 1.51))
	_check(s.shape("Bo", 3.3) == "wide", "Bo's long vowel, wide (%s)" % s.shape("Bo", 3.3))
	var known := true
	t = 0.5
	while t < 5.0:
		known = known and PoseBank.MOUTHS.has(s.shape("Ann", t)) and PoseBank.MOUTHS.has(s.shape("Bo", t))
		t += 0.05
	_check(known, "every moment's mouth is one of the drawn mouths")
	_check(s.shape("Bo", 1.17) == "rest" and s.shape("Ann", 0.5) == "rest",
		"CONTROL: Bo through Ann's line, and anyone before a word, says rest")

	# SILENCE IS SHUT
	_check(not s.open("Ann", 0.5) and not s.open("Bo", 0.5), "before anyone speaks, every mouth is shut")
	_check(not s.open("Ann", 2.7) and not s.open("Bo", 2.7), "in the rest between lines, every mouth is shut")
	_check(not s.speaking("Ann", 2.7) and s.speaking("Ann", 1.5) and s.speaking("Bo", 3.5), "speaking is when their words are")

	# A MOUTH IS A DRAWING
	var f0 := floorf(1.6 * Speech.DRAWN) / Speech.DRAWN
	_check(is_equal_approx(s.mouth("Ann", f0 + 0.001), s.mouth("Ann", f0 + 0.9 / Speech.DRAWN)),
		"two moments in one drawn frame have the same mouth")

	# LINES
	var lines := s.lines()
	_check(lines.size() == 3, "three lines: Ann's, Bo's, Ann's again (%d)" % lines.size())
	if lines.size() == 3:
		_check(String(lines[0]["who"]) == "ann" and String(lines[1]["who"]) == "bo" and String(lines[2]["who"]) == "ann",
			"each names its speaker, in order")
		_check(is_equal_approx(float(lines[0]["t0"]), 1.0) and float(lines[0]["t1"]) > 2.2, "Ann's first words are one line")
	var both := false
	t = 3.6
	while t < 4.0:
		both = both or (s.open("Ann", t) and s.open("Bo", t))
		t += 1.0 / Speech.DRAWN
	_check(both, "where Ann comes in over Bo, both mouths open")

	# TAKEN AS IT GROWS
	var g := Speech.new()
	g.take(words.slice(0, 3), phones.slice(0, 6))
	g.take(words, phones)
	var same := g.lines().size() == lines.size()
	t = 0.5
	while t < 5.0:
		same = same and g.open("Ann", t) == s.open("Ann", t) and g.open("Bo", t) == s.open("Bo", t)
		t += 0.05
	_check(same, "taken in two parts, the same answers as taken whole")
	g.take(words.slice(0, 1), phones.slice(0, 2))
	_check(g.lines().size() == 1 and not g.speaking("Bo", 3.5), "handed shorter, it starts over")

	if _fails.is_empty():
		print("speech_unit: ALL OK")
		quit(0)
	else:
		for f: Variant in _fails:
			print("speech_unit: FAIL  " + f)
		quit(1)


## A word of [param who] at [param at] made of [param sounds], each 0.2 s (a P B M 0.04 s), its phones beside it.
func _word(words: Array, phones: Array, who: String, at: float, sounds: Array) -> void:
	var t := at
	for p: Variant in sounds:
		var d := 0.04 if String(p) in ["p", "b", "m"] else 0.2
		phones.append({"p": p, "t0": t, "t1": t + d})
		t += d
	words.append({"text": "".join(sounds), "t0": at, "t1": t, "speaker": who})


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
