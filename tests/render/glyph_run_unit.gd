extends "res://tests/unit_ok_case.gd"

## glyph_run_unit - a word's letters one by one ([GlyphRun]), the engine's own font. No renderer.
##
## - They stand where the word drawn whole has them: in order, each from a letter of its own, the last ending at the word's width.
## - A bigger size stands them further apart (control: the same size again is the same letters, shaped once).
## - Nothing to write is no letters.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=glyph_run_unit`)


func _init() -> void:
	var font := ThemeDB.fallback_font
	var sign := GlyphRun.of(font, "PLATFORM 4", 40)
	_ok(sign.size() == 10, "every letter has its glyph (%d)" % sign.size())
	var ordered := true
	for i in range(1, sign.size()):
		ordered = ordered and sign[i].pos.x > sign[i - 1].pos.x and sign[i].start == sign[i - 1].start + 1
	_ok(ordered and sign[0].start == 0, "in order, each from its own letter")
	var last := font.get_string_size("4", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var whole := font.get_string_size("PLATFORM 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	_ok(absf(sign[9].pos.x + last - whole) < 1.0, "the last ends where the word does (%.1f of %.1f)"
		% [sign[9].pos.x + last, whole])
	_ok(GlyphRun.of(font, "PLATFORM 4", 80)[9].pos.x > sign[9].pos.x * 1.8 and is_same(GlyphRun.of(font, "PLATFORM 4", 40), sign),
		"a bigger size stands them further apart (control: the same size, the same letters)")
	_ok(GlyphRun.of(font, "", 40).is_empty(), "nothing to write is no letters")
	quit(0 if _fails == 0 else 1)
