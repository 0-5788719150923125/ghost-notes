extends "res://tests/unit_ok_case.gd"

## An invented alphabet (src/geometry/glyphs.gd):
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=glyph_set_unit`)
##
## - The same seed is the same alphabet, as many signs as it is told, no two alike. Control: another seed is another.
## - A pen lays a sign down a stroke at a time: what is traced grows with the ink, none at the start and all of it at the end.
## - The sign chosen follows the chord: the same chord the same sign, a held one walks on. Control: another chord another sign.
## - An [GlyphSet.Inked] holds what it is given and no more once cleared; a hairline is one quad, fainter than its signs.


func _init() -> void:
	var a := _alphabet(3)
	var same := _alphabet(3)
	_ok(a.count() == 20 and a.glyphs.size() == same.glyphs.size() and _all(a) == _all(same), "a seed is one alphabet of 20 signs")
	_ok(_all(a) != _all(_alphabet(4)), "control: another seed is another")
	var shapes := {}
	for g in a.glyphs:
		shapes[g.verts] = true
	_ok(shapes.size() == a.count(), "no two signs are alike (%d of %d)" % [shapes.size(), a.count()])
	var grows := true
	var was := 0
	for i in 11:
		var n := a.trace(0, float(i) / 10.0).verts.size()
		grows = grows and n >= was and n % 4 == 0
		was = n
	_ok(grows and a.trace(0, 0.0).verts.is_empty() and was == a.glyphs[0].verts.size(),
		"a sign is laid down stroke by stroke, to the whole")
	_ok(a.trace(99, 1.0).verts.is_empty(), "control: no such sign, nothing laid down")
	var chord := _chord(2)
	_ok(a.key(chord) >= 0 and a.pick(chord, 0) == a.pick(chord.duplicate(), 0), "a chord that comes back asks for the same sign")
	var walked := {}
	for i in 6:
		walked[a.pick(chord, i)] = true
	_ok(walked.size() == 6, "a held one walks the alphabet on")
	_ok(a.key(_chord(7)) != a.key(chord), "control: another chord is another key")
	var ink := GlyphSet.Inked.new()
	ink.add(a.glyphs[0].verts, a.glyphs[0].uvs, Color.RED)
	var n := ink.quads()
	ink.join(Vector2.ZERO, Vector2(10, 0), 1.0, Color(1, 0, 0, 1))
	_ok(n == a.glyphs[0].verts.size() / 4 and ink.quads() == n + 1 and ink._cols[ink._cols.size() - 1].a < 0.6,
		"ink holds the sign and one faint quad for a hairline")
	ink.join(Vector2.ZERO, Vector2(0.01, 0), 1.0, Color.RED)
	_ok(ink.quads() == n + 1, "control: no hairline between signs that touch")
	ink.clear()
	_ok(ink.quads() == 0, "cleared, it holds none")
	print("glyph_set_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _alphabet(sv: int) -> GlyphSet:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return GlyphSet.new(r, {"count": 20})


func _all(s: GlyphSet) -> PackedVector2Array:
	var out := PackedVector2Array()
	for g in s.glyphs:
		out.append_array(g.verts)
	return out


func _chord(note: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(16)
	out[note] = 1.0
	out[(note + 4) % 12] = 0.6
	return out
