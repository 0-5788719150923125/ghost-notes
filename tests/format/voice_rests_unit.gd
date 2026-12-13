extends "res://tests/unit_ok_case.gd"

## voice_rests_unit - where a voice rests for what is done beside it ([VoiceRests]): a recipe read while a cook works.
##
## - It may rest after a sentence's last word, and with blocks after a heading's or a margin note's too (control: without).
## - A rest is written before the word the voice says for the printed one, its comments and frontmatter left as they are; before a
##   word it never says, it goes before the next it does; two before one word are one, as long as both (control: no rests, the
##   text itself).
##
##   a unit of tests/format/format_units_check.gd (`-- --only=voice_rests_unit`)

const BODY := "---\ntitle: Soup\n---\n\nChop the onion. <!-- image: an onion --> Then stir it."


func _init() -> void:
	var lines := [{"kind": "line", "bold": true, "words": [{"text": "Soup", "index": 0}]},
		{"kind": "line", "words": [{"text": "Chop", "index": 1}, {"text": "it.", "index": 2}, {"text": "Stir", "index": 3}]},
		{"kind": "sketch"}, {"kind": "line", "margin": true, "words": [{"text": "9:15", "index": -1}]}]
	_ok(VoiceRests.stops(lines, 4, true) == [true, false, true, false] and VoiceRests.stops(lines, 4, false)
		== [false, false, true, false],
		"after a sentence, and a heading where asked (control: not asked)")
	var norms := PackedStringArray(["chop", "the", "onion", "finely", "then", "stir", "it"])
	var got := VoiceRests.rested(BODY, norms, {4: 1.5, 3: 0.5, 0: 2.0})
	_ok(got == "---\ntitle: Soup\n---\n\n<!-- hesitation: 2.0 --> Chop the onion. <!-- image: an onion --> <!-- hesitation: 2.0 --> Then stir it.",
		"each before the word the voice says for it (%s)" % got.replace("\n", "|"))
	_ok(VoiceRests.rested(BODY, norms, {}) == BODY, "control: no rests, the text itself")
	quit(0 if _fails == 0 else 1)
