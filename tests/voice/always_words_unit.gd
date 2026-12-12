extends "res://tests/unit_ok_case.gd"

## always_words_unit - words said one way wherever they come ([AlwaysWords], as [method ReadingPlan.make] plans them). It holds:
##
## - a word listed with a capital is stressed inside a sentence, whatever ending an apostrophe puts on it, and shown so; control:
##   at the start of a sentence or a quotation, in lower case, and inside a longer word, it is not;
## - one listed in lower case is found wherever it comes, and a run of words as a run, never over a sentence's end;
## - the rules the note tells ([param ask] `words`) hold for a text with none, the text's own over them;
## - what the script marks wins: `none` leaves the word plain, one with a pitch of its own keeps that, a longer mark that says
##   something else goes on under it;
## - a delivery the note made is said on the words that name it, and one nothing has is reported (control: only where the word
##   is);
## - an agent is told the words, and of capitals only where one has one.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=always_words_unit`)

const GOD := "<!-- always: He, Him, His = hit -->\n\n"


func _init() -> void:
	var said := "It's all Him. He said he will. He knows His way, and He's here. \"He is good.\" Then she said, \"He is.\" Ask Himself."
	_ok(_hit(GOD + said) == ["Him", "His", "He's"], "capitals inside a sentence, and no others (%s)" % [_hit(GOD + said)])
	_ok(_hit(said).is_empty(), "CONTROL: with no mark, none")
	var shown: Array = []
	for c: Dictionary in _plan(GOD + said)["chunks"]:
		for w: Dictionary in c["words"]:
			if int(w["emph"]) > 0:
				shown.append(w["text"])
	_ok(shown == ["Him.", "His", "He's"], "the subtitles have them stressed, and no mark of it (%s)" % [shown])

	_ok(_hit("<!-- always: fam = hit -->\n\nFam, listen. Love you, fam.") == ["Fam", "fam"], "one in lower case, anywhere")
	_ok(_hit("<!-- always: praise God = hit -->\n\nSo praise God now. I praise. God is good.") == ["praise", "God"],
		"a run of words as a run, never over a sentence's end")
	_ok(AlwaysWords.in_text("<!-- always: He,\nHim = hit; fam = drawn, held --> <!-- always: fam = hit; x = -->")
		== {"He": "hit", "Him": "hit", "fam": "hit"}, "the later of two rules on a word, one with no delivery none")

	_ok(_hit("It's all Him.", {"He": "hit", "Him": "hit"}) == ["Him"], "the note's rules hold for a text with none")
	_ok(_hit("<!-- always: Him = none -->\n\nIt's all Him, not His.", {"Him": "hit", "His": "hit"}) == ["His"],
		"the text's own over the note's")

	_ok(_hit(GOD + "It's all [Him]{none}, and His.") == ["His"], "marked plain, it is plain")
	_ok(_hit(GOD + "[He]{hit} shut their mouths.") == ["He"], "marked at a sentence's start, it is said")
	_ok(_hit(GOD + "[It's all Him]{louder}, and more.") == ["Him"], "a mark that says something else goes on under it")
	var rise := {"Him": "fall"}
	_ok(_acts("It's all [Him]{rise} now.", rise) == {"him": ["rise"]}, "a mark's own pitch stands in its place (%s)"
		% [_acts("It's all [Him]{rise} now.", rise)])
	_ok(_acts("It's all Him now.", rise) == {"him": ["fall"]}, "CONTROL: unmarked, the word's")

	var mine := {"deliveries": {"tuned": {"mine": {"curves": [{"of": "word", "at": "whole",
		"points": [[0.0, 0.0], [1.0, 3.0]]}]}}}}
	var plan := _plan("It's all Him now.", {"Him": "mine"}, mine)
	var toks: Array = plan["chunks"][0]["tokens"]
	_ok((toks[2] as Dictionary).has("curves") and not (toks[1] as Dictionary).has("curves") and String(plan["note"]).is_empty(),
		"a delivery the note made is said on its word alone (%s)" % [plan["note"]])
	_ok(String(_plan("It's all Him.", {"Him": "wibbly"})["note"]).contains("wibbly")
		and String(_plan("It's all me.", {"Him": "wibbly"})["note"]).is_empty(), "one nothing has is reported, where the word is")

	var told := DeliveryBank.listed({"words": {"He": "hit"}})
	_ok(told.contains("- He: hit") and told.contains("[He]{hit}"), "an agent is told the words, and of a sentence's start")
	var lower := DeliveryBank.listed({"words": {"fam": "hit"}})
	_ok(lower.contains("- fam: hit") and not lower.contains("[He]{hit}"), "CONTROL: of capitals only where one has one")
	_ok(not DeliveryBank.listed().contains("wherever they come"), "CONTROL: nothing of it where none is")
	print("always_words_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


func _plan(text: String, words := {}, more := {}) -> Dictionary:
	return ReadingPlan.make(Manuscript.delivered_as_marks(text), "", {"reader": "Ann", "words": words}.merged(more))


## The words of [param text] that are stressed, as written.
func _hit(text: String, words := {}) -> Array:
	var out: Array = []
	for c: Dictionary in _plan(text, words)["chunks"]:
		for t: Dictionary in c["tokens"]:
			if int(t.get("emph", 0)) > 0:
				out.append(String(t["cased"]))
	return out


## {word: its acts' names} of [param text].
func _acts(text: String, words: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in _plan(text, words)["chunks"]:
		for t: Dictionary in c["tokens"]:
			if t.has("acts"):
				out[String(t["text"])] = (t["acts"] as Array).map(func(a: Array) -> String: return a[0])
	return out
