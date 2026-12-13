extends "res://tests/unit_ok_case.gd"

## lit_words_unit - words lit as a voice says them ([LitWords]): a departures board of three names, two voices calling them.
##
## - The word being called is lit as far as the voice has come and no further (control: called through, its last letter is lit);
##   one called before has cooled, and one never called is not lit at all.
## - Called again, a word's letters past the voice keep what its last call left.
## - Each letter's hue follows the running text, so a name begins where the last ended, and a second voice lights in a band of its
##   own (control: the first voice, the same letter).
## - It is the same light only with everything alike.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=lit_words_unit`)


func _init() -> void:
	var board := _board()
	_ok(board.any() and board.lights(0) and board.lights(1) and not board.lights(2) and not LitWords.new().any(),
		"what has been called is lit (control: nothing called)")
	var half := board.letter(1, 7, 8)
	board.frac = 1.0
	_ok(board.letter(1, 0, 8) > 0.5 and half == 0.0 and board.letter(1, 7, 8) > 0.9,
		"a name is lit as far as the voice has come (control: called through, to its last letter)")
	board.frac = 0.5
	_ok(board.letter(0, 0, 4) < board.letter(0, 3, 4) and board.letter(0, 3, 4) < board.letter(1, 3, 8),
		"one called before cools, its first letter first")
	board.said[1] = Vector2(3.0, 3.6)
	_ok(board.letter(1, 7, 8) > 0.0 and board.letter(1, 7, 8) < board.letter(1, 3, 8),
		"called again, the letters ahead of the voice keep what its last call left")
	var first := board.color(0, 4, 1.0)
	_ok(first.is_equal_approx(board.color(1, 0, 1.0)), "the hue runs on from name to name")
	board.voice_of = PackedInt32Array([0, 1, 0])
	var band := board.color(1, 0, 1.0).h
	var ends: Array = Scheme.VOICE_BANDS[0]
	_ok(not first.is_equal_approx(board.color(1, 0, 1.0)) and (band >= float(ends[1]) - 0.01 or band < 0.01),
		"a second voice lights in its own band (control: the first voice) (%.2f)" % band)
	var other := _board()
	_ok(other.same(_board()) and not other.same(board) and not other.same(null), "the same light only with everything alike")
	quit(0 if _fails == 0 else 1)


func _board() -> LitWords:
	var out := LitWords.new()
	out.said = {0: Vector2(3.0, 3.8)}
	out.front = 1
	out.span = Vector2(4.0, 5.0)
	out.frac = 0.5
	out.now = 4.5
	out.char0 = PackedInt32Array([0, 4, 12])
	out.hue0 = LitWords.hue_of(9)
	return out
