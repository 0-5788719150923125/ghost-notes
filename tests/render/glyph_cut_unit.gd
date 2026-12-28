extends "res://tests/unit_ok_case.gd"

## glyph_cut_unit - words cut from a font as shapes ([GlyphCut]):
##
##   a unit of tests/render/render_units_check.gd (`-- --only=glyph_cut_unit`)
##
## - Words cover what a [TextMesh] of them covers and stand where it stands, every triangle a front; their outlines enclose what
##   their triangles fill, holes and all (control: the holes left out, they enclose more).
## - Every letter is whole, one whose strokes cross themselves with the rest (control: a [TextMesh] leaves that one out, with an
##   engine error).
## - Two lines stand one over the other; no words give nothing.

## Letters whose strokes cross themselves, by the font that draws them so.
const CROSSED := {"res://data/fonts/cards/EBGaramond-Variable.ttf": "g", "res://data/fonts/cards/Cinzel-Variable.ttf": "8",
	"res://data/fonts/hands/Caveat-Variable.ttf": "y"}


func _initialize() -> void:
	print("glyph_cut_unit")
	var plain := ThemeDB.fallback_font
	var cut := GlyphCut.of("Be ready, 8 go", plain, 64, 1.5)
	var tm := TextMesh.new()
	tm.font = plain
	tm.font_size = 64
	tm.pixel_size = 1.0
	tm.depth = 0.0
	tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tm.text = "Be ready, 8 go"
	var box := _box(cut["fill"])
	var its := tm.get_aabb()
	_ok(absf(box.position.x - its.position.x) < 1.0 and absf(box.position.y - its.position.y) < 1.0
		and absf(box.size.x - its.size.x) < 1.0 and absf(box.size.y - its.size.y) < 1.0,
		"words stand where a TextMesh's do (%s, its %s)" % [box, its])
	var filled := _filled(cut["fill"])
	var ringed := 0.0
	var outer := 0.0
	for ring: PackedVector2Array in cut["rings"]:
		ringed += GlyphCut._area(ring)
		outer += maxf(GlyphCut._area(ring), 0.0)
	_ok(filled.y == 0.0 and absf(filled.x - ringed) < filled.x * 0.002,
		"every triangle is a front, and they fill the outlines (%.0f of %.0f)" % [filled.x, ringed])
	_ok(outer > filled.x * 1.05, "control: the holes left out, the outlines enclose more")
	_whole()
	var two := _box(GlyphCut.of("no\nno", plain, 64, 1.5)["fill"])
	var one := _box(GlyphCut.of("no", plain, 64, 1.5)["fill"])
	_ok(two.size.y > one.size.y * 2.0 and absf(two.size.x - one.size.x) < 1.0 and (GlyphCut.of("", plain, 64, 1.5)["fill"]
		as PackedVector2Array).is_empty(), "two lines stand one over the other, and no words give nothing")
	print("glyph_cut_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## Every letter of [constant CROSSED]'s fonts and of the hands' own, each against what its outlines enclose.
func _whole() -> void:
	var fonts := PackedStringArray(CROSSED.keys())
	for file: String in DirAccess.get_files_at("res://data/fonts/hands"):
		if file.get_extension() == "ttf":
			fonts.append("res://data/fonts/hands/" + file)
	var bad := PackedStringArray()
	for path in fonts:
		var font := load(path) as Font
		for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789&".split(""):
			var got := GlyphCut.of(c, font, 64, 1.5)
			var ringed := 0.0
			for ring: PackedVector2Array in got["rings"]:
				ringed += GlyphCut._area(ring)
			var fill := _filled(got["fill"])
			if fill.x < 20.0 or fill.y > 0.0 or absf(fill.x - ringed) > fill.x * 0.02:
				bad.append("%s in %s (%.0f of %.0f)" % [c, path.get_file(), fill.x, ringed])
	_ok(bad.is_empty() and fonts.size() > CROSSED.size(), "every letter is whole (%s)" % ", ".join(bad))
	for path: String in CROSSED:
		var tm := TextMesh.new()
		tm.font = load(path) as Font
		tm.font_size = 64
		tm.pixel_size = 1.0
		tm.depth = 0.0
		tm.text = CROSSED[path]
		_ok((tm.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 12,
			"control: a TextMesh leaves out the %s of %s" % [CROSSED[path], path.get_file()])


## What triangles [param v] cover, and how many are not wound as a front.
func _filled(v: PackedVector2Array) -> Vector2:
	var out := Vector2.ZERO
	for t in range(0, v.size(), 3):
		var a := (v[t + 1] - v[t]).cross(v[t + 2] - v[t])
		out += Vector2(absf(a) * 0.5, float(a > 0.0))
	return out


func _box(v: PackedVector2Array) -> Rect2:
	var out := Rect2(v[0], Vector2.ZERO)
	for p in v:
		out = out.expand(p)
	return out
