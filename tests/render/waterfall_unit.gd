extends "res://tests/unit_ok_case.gd"

## waterfall_unit - a picture rolling down a row at a time ([Waterfall]), with no renderer, on a fixture: a row of looms, lit as
## each is threaded. It holds:
##
## - every waterfall of data/waterfalls/ is as its schema says; a palette's colors lie at their levels, eased between;
## - each row is laid one image row above the one before, round the ring, in the palette's colors; full from its first frame; run
##   on, the rows made stay;
## - a jump makes the rows before it again, with what was heard there and kept (the controls: one that never heard it, and one not
##   told to keep it, have none there);
## - its line goes toward each newest row by its `ease`.
##
##     a unit of tests/render/render_units_check.gd (`-- --only=waterfall_unit`)

const LOOMS := {"label": "Looms", "columns": 4, "rows": 12, "rate": 2, "ease": 0.25, "keeps": 100,
	"palette": [{"at": 0, "color": "#000000"}, {"at": 0.5, "color": "#ff0000"}, {"at": 1, "color": "#ffffff"}]}


func _init() -> void:
	var wrong := PackedStringArray()
	for name: String in Data.keys("waterfalls"):
		wrong.append_array(Schema.problems(JSON.parse_string(FileAccess.get_file_as_string("res://data/waterfalls/%s.json"
			% name)), Waterfall.SCHEMA, name))
	wrong.append_array(Schema.problems(LOOMS, Waterfall.SCHEMA, "looms"))
	var row: Dictionary = Schema.filled(LOOMS, Waterfall.SCHEMA)
	var lut := Waterfall.palette(row["palette"])
	_ok(wrong.is_empty() and _color(0.0, lut) == Color.BLACK and _color(1.0, lut) == Color.WHITE
		and absf(_color(0.25, lut).r - 0.5) < 0.02 and _color(0.25, lut).g == 0.0,
		"the waterfalls are as their schema says (%s), their colors at their levels" % ", ".join(wrong))
	var w := Waterfall.new(row)
	w.tick(10.0, _make)
	w.settle()
	var full := true
	for r: int in range(20 - 11, 21):
		for c in 4:
			full = full and w.image.get_pixel(c, w.row_y(r)) == _color(_make(r * 0.5, null)[c], lut)
	_ok(w.head == 20 and w.top() == w.row_y(20) and w.row_y(20) == posmod(w.row_y(19) - 1, 12) and full,
		"from its first frame every row is made, each in the palette's colors, round the ring")
	var line := w.trace[2]
	var was := w.image.get_pixel(1, w.row_y(20))
	w.tick(10.5, _make)
	_ok(w.head == 21 and w.image.get_pixel(1, w.row_y(20)) == was
		and is_equal_approx(w.trace[2], lerpf(line, _make(10.5, null)[2], 0.25)),
		"run on, the rows made stay, and its line goes toward the newest")
	var kept := _revisited(Waterfall.new(row), true)
	var not_kept := _revisited(Waterfall.new(row), false)
	var fresh := Waterfall.new(row)
	fresh.tick(34.0, _make)
	fresh.settle()
	var never := fresh.image.get_pixel(0, fresh.row_y(60))
	_ok(kept == _color(1.0, lut) and not_kept == never and never == _color(_make(30.0, null)[0], lut),
		"a jump makes the rows before it again with what was kept (controls, never heard and never kept: %s, %s)"
		% [never, not_kept])
	print("waterfall_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A row of looms at [param t]: each as far threaded as its turn says, the first lit by what is [param heard].
static func _make(t: float, heard: Variant) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for c in 4:
		out.append(fposmod(t * 0.3 + float(c) * 0.21, 0.9))
	if heard is float:
		out[0] = heard
	return out


## The first column at 30 s of [param w], heard there (kept where [param keep]), left and come back to.
static func _revisited(w: Waterfall, keep: bool) -> Color:
	w.tick(29.5, _make)
	w.settle()
	w.tick(30.0, _make, 1.0, keep)
	w.tick(5.0, _make)
	w.settle()
	w.tick(34.0, _make)
	w.settle()
	return w.image.get_pixel(0, w.row_y(60))


static func _color(level: float, lut: PackedByteArray) -> Color:
	var k := int(level * 255.0) * 4
	return Color8(lut[k], lut[k + 1], lut[k + 2])
