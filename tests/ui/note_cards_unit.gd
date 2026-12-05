extends "res://tests/unit_case.gd"

## NoteCards' Copy code and Paste code ([method NoteCards.code_of], [method NoteCards.pasted]): a card's code pastes back as its
## block, typed in either case or with dashes. The control: a code for another card, a code cut short and words that are no code
## give nothing.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=note_cards_unit`)

var _checks := 0
var _failed := 0


func _init() -> void:
	var block := {"filters": {"grain": 0.3, "noir": 0.0}, "tonemap": "agx", "subtitles": "karaoke"}
	var code := NoteCards.code_of("look", block)
	_ok(NoteCards.pasted("look", code) == block, "a card's code pastes back as its block (%s)" % code)
	_ok(NoteCards.pasted("look", " " + code.to_upper() + "\n") == block, "...read in either case, round the edges")
	_ok(NoteCards.pasted("camera", code).is_empty(), "control: a code for another card gives nothing")
	_ok(NoteCards.pasted("look", code.left(code.length() - 2)).is_empty(), "control: a code cut short gives nothing")
	_ok(NoteCards.pasted("look", "look: {tonemap: agx}").is_empty(), "control: words that are no code give nothing")
	print("note_cards_unit: %d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("ok    " + what)
	else:
		_failed += 1
		print("FAIL  " + what)
