extends "res://tests/unit_ok_case.gd"

## written_script_unit - a script written by hand as it is read ([WrittenScript], [WrittenWords], [HandLines], [PenWaits]), its
## definition a lab notebook's: a small sheet, a quick writer who decides for a second, a drawing kept close - nothing a letter's
## says.
##
## - The words written and the words said are two readings of one paragraph: a struck word is both, one unspoken is only written,
##   a thought only said.
## - Its lines fit the sheet's own width (control: the legal pad's lines run past it), each word of it written once.
## - The marks stop the writer as long as the definition says (control: a letter's defaults stop them longer), the voice resting.
## - A voice handed the rests never says a paragraph's first words before they can be written (control: with no rest it would).
## - A steady voice's words, starts and rests are one clock; a bare hesitation is as long as it is told.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=written_script_unit`)

const LAB := {"sheet": "legal", "decide": 1.0, "strike": 0.3, "tap_hold": 0.5, "fill": {"below": 0.5, "head": 0}}
const NOTES := """Batch nine went in at *noon*, and the oven read <!-- struck: ninety --> seventy degrees.

*It was never seventy.*

<!-- unspoken: See page four. -->

<!-- hesitation -->

The second tray came out pale. <!-- color: red --> Repeat it.

<!-- strike -->
"""


func _init() -> void:
	_words()
	_lines()
	_walk()
	_voice()
	print("written_script_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _words() -> void:
	var got := WrittenWords.marked("The oven read <!-- struck: ninety --> seventy <!-- unspoken: (sic) --> degrees.", "")
	var text := String(got["text"])
	var put := WrittenWords.written(text).map(func(w: Dictionary) -> String: return w["text"])
	_ok(put == ["The", "oven", "read", "ninety", "seventy", "(sic)", "degrees."]
		and WrittenWords.said(text) == PackedStringArray(["the", "oven", "read", "ninety", "seventy", "degrees"])
		and int((got["cuts"] as Array)[0]["struck"]) == 1 and int(got["cuts"][0]["at"]) == 4,
		"a struck word is written and said, one unspoken only written (%s)" % [put])
	_ok(WrittenWords.is_thought("*It was never seventy.*") and not WrittenWords.is_thought("It was *never* seventy."),
		"a thought is a paragraph whole in italics (control: a word in italics is none)")


func _lines() -> void:
	var card := 420.0
	var text := "Batch nine went in at noon and came out at one, pale at the edges and raw in the middle."
	var lines := HandLines.lay(text, 5, 1, 0, false, Handwriting.DEFAULT, card)
	var wide := 0.0
	var said := 0
	for l: Dictionary in lines:
		wide = maxf(wide, float(l["w_pt"]) * Handwriting.PX_PER_PT)
		said += int(l["span"])
	var legal := HandLines.lay(text, 5, 1, 0, false, Handwriting.DEFAULT, Pad.page("legal").room(Pad.page("legal").left))
	var over := float((legal[0] as Dictionary)["w_pt"]) * Handwriting.PX_PER_PT
	_ok(wide <= card + 1.0 and over > card and said == WrittenWords.said(text).size() and int((lines[0] as Dictionary)["after"])
		== 5,
		"%d lines none wider than %.0f px (%.0f; control: the legal pad's, %.0f), every word in one"
			% [lines.size(), card, wide, over])


func _walk() -> void:
	var lab := WrittenScript.How.new(LAB)
	var d := WrittenScript.parse(NOTES, 1, {}, {}, {}, Handwriting.DEFAULT, lab)
	var letter := WrittenScript.parse(NOTES)
	var strikes := (d["actions"] as Array).filter(func(a: Dictionary) -> bool: return String(a["kind"]) == "strike")
	_ok(strikes.size() >= 2 and float(strikes[0]["decide"]) == 1.0 and float(strikes[0]["write"]) == lab.strike
		and strikes[0].has("x0")
		and not strikes.back().has("x0"), "words struck in a line, and the whole of one after it, as long as the notebook says")
	var kinds := (d["actions"] as Array).map(func(a: Dictionary) -> String: return a["kind"])
	_ok(kinds.count("swap") == 1 and d["pens"] == PackedStringArray(["", "red"]) and d["pauses"].size() == 1,
		"the pen changed once for the red, the writer stopped once (%s)" % [kinds])
	_ok(_rested(d) < _rested(letter) - 2.0, "the voice rests %.1f s (control: a letter's writer, %.1f)"
		% [_rested(d), _rested(letter)])
	var seen := PackedStringArray()
	for a: Dictionary in d["actions"]:
		if String(a["kind"]) == "pad-text":
			seen.append(String(a["text"]))
	_ok(not " ".join(seen).contains("never") and " ".join(seen).contains("See page four.")
		and not String(d["speakable"]).contains("page four") and String(d["speakable"]).contains("never seventy"),
		"a thought is said and not written, a line unspoken written and not said")


func _voice() -> void:
	var d := WrittenScript.parse(NOTES, 1, {}, {}, {}, Handwriting.DEFAULT, WrittenScript.How.new(LAB))
	var words := SteadyVoice.words(d, 0.3, 0.3, 2.0, 1.25)
	var starts := SteadyVoice.starts(d)
	var rests := SteadyVoice.rests(d, 1.25)
	var pause := int((d["pauses"] as Array)[0]) + 1
	_ok(words.size() == (d["spoken"] as PackedStringArray).size() and starts.size() == words.size() and rests.size()
		== words.size() + 1
		and is_equal_approx(float(words[0]["t0"]), 2.0 + rests[0]) and rests[0] >= PenPlan.BLANK_PAGE,
		"one clock: the first word after the blank page's rest (%.1f s)" % float(words[0]["t0"]))
	var shorter := SteadyVoice.rests(d, 0.25)
	_ok(is_equal_approx(rests[pause] - shorter[pause], 1.0), "a bare hesitation as long as it is told (%.2f, %.2f)"
		% [rests[pause], shorter[pause]])
	# the first paragraph's second word is on the page before the voice says it
	var line: Dictionary = (d["actions"] as Array)[0]
	var ends: PackedFloat32Array = line["ends"]
	var ready := PenPlan.BLANK_PAGE + ends[1] / PenPlan.QUICKEST
	_ok(rests[0] > ready and PenPlan.BLANK_PAGE < ready,
		"it waits for two words on the page (%.2f s, they are at %.2f; control: the blank page alone, %.1f)"
		% [rests[0], ready, PenPlan.BLANK_PAGE])


static func _rested(d: Dictionary) -> float:
	var all := 0.0
	for r in SteadyVoice.rests(d):
		all += r
	return all
