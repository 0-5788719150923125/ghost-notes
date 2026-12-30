extends "res://tests/unit_ok_case.gd"

## Words as Morse (src/audio/morse_code.gd): a unit of tests/audio/audio_units_check.gd (`-- --only=morse_code_unit`)
##
## - A word is its letters' signs, and keyed to the code's own times: PARIS and the quiet after it is fifty dots (control: another
##   word is not).
## - What has no sign takes no time, and its word keeps its place.
## - The tone is heard while the key is down and silent while it is up, comes in with no step, and any stretch made alone is the
##   same samples (control: another stretch is not).

const RATE := 11025.0


func _init() -> void:
	_ok(MorseCode.written("cq de Fold") == "-.-. --.- / -.. . / ..-. --- .-.. -..", "written: %s"
		% MorseCode.written("cq de Fold"))
	_ok(is_equal_approx(MorseCode.keyed("paris").length + MorseCode.WORD, 50.0),
		"PARIS is fifty dots, the quiet after it counted")
	_ok(not is_equal_approx(MorseCode.keyed("london").length + MorseCode.WORD, 50.0), "THE CONTROL: another word is not")
	var odd := MorseCode.keyed("a * b")
	_ok(odd.words.size() == 3 and odd.words[1].x == odd.words[1].y
		and is_equal_approx(odd.length, MorseCode.keyed("a b").length), "a word with no sign takes no time and keeps its place")
	var m := MorseCode.keyed("cq de fold")
	var one := MorseCode.dot(12.0)
	_ok(is_equal_approx(one, 0.1), "a dot at twelve words a minute is a tenth of a second")
	var all := MorseCode.tone(m, one, 500.0, 0.0, int(m.length * one * RATE), RATE)
	var down := 0.0
	var up := 0.0
	var step := 0.0
	var k := 0
	for i in all.size():
		var t := i / RATE / one
		while k < m.ends.size() and m.ends[k] <= t:
			k += 1
		if k < m.ends.size() and t >= m.begins[k]:
			down = maxf(down, absf(all[i]))
		else:
			up = maxf(up, absf(all[i]))
		step = maxf(step, absf(all[i] - all[i - 1]) if i > 0 else 0.0)
	_ok(down > 0.99 and up == 0.0, "heard while the key is down (%.2f), silent while it is up (%.4f)" % [down, up])
	_ok(step < TAU * 500.0 / RATE * 1.05, "no step as a mark comes in or goes: the most between two samples %.3f" % step)
	var from := 4000
	var piece := MorseCode.tone(m, one, 500.0, from / RATE, 3000, RATE)
	var apart := 0.0
	var other := 0.0
	for i in piece.size():
		apart = maxf(apart, absf(piece[i] - all[from + i]))
		other = maxf(other, absf(piece[i] - all[from + 700 + i]))
	_ok(piece.size() == 3000 and apart < 1e-4 and other > 0.5,
		"a stretch made alone is the same (%.6f; THE CONTROL: another %.2f)"
		% [apart, other])
	print("morse_code_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
