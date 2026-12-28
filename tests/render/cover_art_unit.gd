extends "res://tests/unit_ok_case.gd"

## A book's cover from a design (src/render/cover_art.gd, data/covers/): a unit of tests/render/render_units_check.gd
## (`-- --only=cover_art_unit`)
##
## - every design draws on every binding, for a short title and a long one, with nothing outside its sheet.
## - a title across the mass's edge is light where it is over the mass and dark where it is not (control: with the mass taken
##   out of the design it is dark on both sides).
## - the back's words stay clear of the barcode.
## - a color and a knob set are the design's from then on, the design itself unchanged; one that is not there is passed by.

const SHORT := {"title": "Low Tides", "subtitle": "A Year of Salt", "author": "Ann Other", "blurb": "One.\n\nTwo."}


func _init() -> void:
	var long := {"title": "The Extraordinarily Long and Winding Account of a Harbor", "subtitle": "with several additions",
		"author": "Ann Other",
		"blurb": "A line of words that goes on for some while about the sea. ".repeat(30)}
	var designs := CoverArt.all()
	var bindings := Binding.all()
	for d: String in designs:
		for b: String in bindings:
			var on := Binding.sheet(bindings[b], "6x9", "white", 200)
			for words: Dictionary in [SHORT, long]:
				var out := _outside(CoverArt.draw(designs[d], on, words), on.size)
				_ok(out < 0.5, "%s on %s: nothing outside its sheet (%.1f pt)" % [d, b, out])
	_reversed(designs["split"], bindings["ebook"])
	_column(designs["split"], bindings["paperback"], long)
	_tuned(designs["split"])
	print("cover_art_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# How far any mark of the sheet reaches past its edges (points).
static func _outside(s: PrintSheet, size: Vector2) -> float:
	var out := 0.0
	for m in s._marks:
		for r in m.rings:
			for p in r:
				out = maxf(out, maxf(maxf(-p.x, p.x - size.x), maxf(-p.y, p.y - size.y)))
	return out


func _reversed(design: Dictionary, binding: Dictionary) -> void:
	var on := Binding.sheet(binding, "6x9", "white", 0)
	var words := {"title": "HHHHHHHH"}
	var with := CoverArt.draw(design, on, words).image(800)
	var bare := design.duplicate(true)
	bare.erase("mass")
	var without := CoverArt.draw(bare, on, words).image(800)
	var y := roundi((1.0 - 0.618) * 1280.0)
	_ok(_light(with, 60, 200, y) > 0.05 and _dark(with, 600, 740, y) > 0.05 and _light(with, 60, 200, 1200) == 0.0,
		"letters over the mass are light and off it dark")
	_ok(_dark(without, 60, 200, y) > 0.05 and _dark(without, 600, 740, y) > 0.05,
		"control: with no mass they are dark on both sides")


static func _dark(img: Image, x0: int, x1: int, y: int) -> float:
	return _share(img, x0, x1, y, false)


static func _light(img: Image, x0: int, x1: int, y: int) -> float:
	return _share(img, x0, x1, y, true)


static func _share(img: Image, x0: int, x1: int, y: int, light: bool) -> float:
	var n := 0
	for x in range(x0, x1):
		n += int((img.get_pixel(x, y).r > 0.9) if light else (img.get_pixel(x, y).r < 0.1))
	return float(n) / float(x1 - x0)


func _column(design: Dictionary, binding: Dictionary, words: Dictionary) -> void:
	var on := Binding.sheet(binding, "6x9", "white", 200)
	var img := CoverArt.draw(design, on, words).image(1300)
	var by := 1300.0 / on.size.x
	var foot := on.back.position + Vector2(Binding.BARCODE_IN, Binding.BARCODE_IN) * PrintSheet.PT
	var clear := true
	for x in range(int(foot.x * by), int((foot.x + Binding.BARCODE.x * PrintSheet.PT) * by), 2):
		for y in range(int(foot.y * by), int((foot.y + Binding.BARCODE.y * PrintSheet.PT) * by), 2):
			clear = clear and img.get_pixel(x, img.get_height() - 1 - y).r < 0.05
	_ok(clear, "the back's words are clear of the barcode")


func _tuned(design: Dictionary) -> void:
	var was := JSON.stringify(design)
	var t := CoverArt.tuned(design, {"ink_ink": "#112233", "rise": 0.6, "nothing": 3.0, "ink_paper": "no color"})
	_ok(String(t["inks"]["ink"]) == "#112233" and is_equal_approx(float(t["mass"]["under"][1]["from"]["at"][1]), 0.6)
		and t["inks"]["paper"] == design["inks"]["paper"], "a color and a knob set, what is not one passed by")
	_ok(JSON.stringify(design) == was, "the design itself is unchanged")
	_ok(CoverArt.rows_of(design).has("rise") and is_equal_approx(float(CoverArt.rows_of(design)["rise"]["default"]), 0.78),
		"a knob's row begins at the design's own")
