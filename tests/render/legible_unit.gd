extends "res://tests/unit_ok_case.gd"

## legible_unit - words kept readable on what they are printed on ([Legible]), on a subtitle's bar, a map's sea and a chalk board.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=legible_unit`)
##
## An ink that reads is left alone and one that does not is moved until it does; a veil is never heavier than asked, reads over
## any picture, and is the least that does; a light ink stays light. Control: a veil a little thinner reads over some picture
## not at all, and cream on teal planned as they are needs a band all but opaque.


func _init() -> void:
	var chalk := Color("#f2f0e6")
	var board := Color("#1f3b2d")
	_ok(Legible.ink_on(chalk, board, Legible.BODY) == chalk, "chalk on a board reads, and is left as it is")
	var sea := Color("#7fa8b8")
	var name := Legible.ink_on(Color("#8fb3c0"), sea, Legible.BODY)
	_ok(Colors.contrast(name, sea) >= Legible.BODY, "a name the sea's own blue is moved until it reads (%.1f)"
		% Colors.contrast(name, sea))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var heavy := 0
	var weak := 0
	var turned := 0
	for i in 200:
		var ink := Color(rng.randf(), rng.randf(), rng.randf())
		var bar := Color(rng.randf(), rng.randf(), rng.randf())
		var v := Legible.veil_under(ink, bar, Legible.BODY, 0.6)
		heavy += 1 if v.alpha > 0.6 + 1e-6 else 0
		weak += 1 if Legible.over_any(v.ink, v.color, v.alpha) < Legible.BODY - 1e-4 else 0
		turned += 1 if (Colors.luminance(v.ink) > Colors.luminance(v.color)) != (Colors.luminance(ink) > Colors.luminance(bar)) \
			else 0
	_ok(heavy == 0 and weak == 0 and turned == 0, "200 bars: none too heavy, none unreadable, none turned (%d, %d, %d)"
		% [heavy, weak, turned])
	var one := Legible.veil_under(Color.WHITE, Color("#204060"), Legible.CLEAR, 0.8)
	_ok(Legible.over_any(one.ink, one.color, one.alpha - 0.02) < Legible.CLEAR,
		"control: a little less of it reads over some picture no more")
	_ok(Legible.over_any(Color(0.5, 0.5, 0.5), Color.BLACK, 0.1) == 1.0, "control: a grey under a thin veil matches some picture")
	_ok(Legible.alpha_for(Color("#e8dcc0"), Color("#2f5d62"), Legible.BODY) > 0.9,
		"control: cream on teal as they are needs a band all but opaque")
	print("legible_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)
