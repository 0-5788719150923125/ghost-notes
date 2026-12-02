extends "res://tests/unit_case.gd"

## Does the one way ink becomes visible hold ([InkPicture], `shaders/ink_shown.gdshaderinc` through [method InkPicture.shown]):
## a picture drawn once, shown as far as the pen has got.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=ink_picture_unit`)
##
## - A stroke appears as its nib passes, never wiped by where it lies: a stroke drawn right to left shows its right end first,
##   ink up to the nib and none past it (the control: its left end, where a wipe across the page would begin, is not shown).
## - Writes go in turn: with the pen half way through write 1, write 0 is shown whole and write 1 only behind the nib; write 2
##   none (the control: at the page's start, nothing is shown).
## - Where strokes cross, a point keeps the most ink and the earliest time (the control: the later stroke alone is later).
## - Filtered or made smaller, a point keeps its ink's time (premultiplied: the control, the time unweighted, is not).
## - A write in a pen's ink names its slot; an empty picture has no ink (the control).

const SHARP := 1000.0


func _init() -> void:
	_nib()
	_turns()
	_crossing()
	_filtered()
	_slots()
	quit(0 if _fails == 0 else 1)
	print("ink_picture_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))


var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("ink_picture_unit: FAIL - " + what)


## One stroke from [param from] to [param to] (TeX points), taking a second.
static func _stroke(from: Vector2, to: Vector2) -> Dictionary:
	return {"strokes": [{"points": PackedVector2Array([from, from.lerp(to, 0.25), from.lerp(to, 0.5), from.lerp(to, 0.75), to]),
		"t0": 0.0, "t1": 1.0, "width": 1.0}], "length": 1.0}


func _nib() -> void:
	var pic := InkPicture.new(120, 20)
	var sched := _stroke(Vector2(100.0, 5.0), Vector2(10.0, 5.0))
	pic.schedule(sched, Vector2.ZERO, 1.0, 0, InkPicture.PAGE_NIB)
	var img := pic.image()
	var st: Dictionary = (sched["strokes"] as Array)[0]
	var nib := Ink.nib_on(st, 0.4)
	var written := InkPicture.LAST * 0.4
	var right := InkPicture.shown(img.get_pixel(98, 5), written, SHARP)
	var behind := InkPicture.shown(img.get_pixel(int(nib.x) + 4, 5), written, SHARP)
	var ahead := InkPicture.shown(img.get_pixel(int(nib.x) - 4, 5), written, SHARP)
	var left := InkPicture.shown(img.get_pixel(12, 5), written, SHARP)
	_ok(right > 0.9 and behind > 0.9 and ahead < 0.01,
		"a stroke shows its ink up to the nib at x %.1f and none past it (%.2f at its start, %.2f behind, %.2f ahead)"
			% [nib.x, right, behind, ahead])
	_ok(left < 0.01, "CONTROL: its far end, where a wipe from the left would begin, is shown %.2f" % left)


func _turns() -> void:
	var pic := InkPicture.new(120, 60)
	for k in 3:
		pic.schedule(_stroke(Vector2(10.0, 10.0 + 20.0 * k), Vector2(100.0, 10.0 + 20.0 * k)), Vector2.ZERO, 1.0, k,
			InkPicture.PAGE_NIB)
	var img := pic.image()
	var w := 1.0 + InkPicture.LAST * 0.5
	var first := InkPicture.shown(img.get_pixel(98, 10), w, SHARP)
	var second_start := InkPicture.shown(img.get_pixel(12, 30), w, SHARP)
	var second_end := InkPicture.shown(img.get_pixel(98, 30), w, SHARP)
	var third := InkPicture.shown(img.get_pixel(12, 50), w, SHARP)
	_ok(first > 0.9 and second_start > 0.9 and second_end < 0.01 and third < 0.01,
		"half way through write 1: write 0 whole (%.2f), write 1 behind its nib (%.2f) and not ahead (%.2f), write 2 none (%.2f)"
			% [first, second_start, second_end, third])
	_ok(InkPicture.shown(img.get_pixel(12, 10), 0.0, SHARP) < 0.01, "CONTROL: at the page's start something is shown")


func _crossing() -> void:
	var pic := InkPicture.new(40, 40)
	pic.segment(Vector2(5.0, 20.5), Vector2(35.0, 20.5), 1.5, 0.1, 0.2)
	pic.segment(Vector2(20.5, 5.0), Vector2(20.5, 35.0), 1.5, 1.1, 1.2)
	var img := pic.image()
	var mid := InkPicture.at(img, 20, 20)
	var later := InkPicture.at(img, 20, 30)
	_ok(mid.x > 0.99 and absf(mid.y - 0.15) < 0.01, "a crossing keeps the most ink (%.2f) and the earliest time (%.3f)"
		% [mid.x, mid.y])
	_ok(later.y > 1.1, "CONTROL: the later stroke alone is put down later (%.3f)" % later.y)


func _filtered() -> void:
	var pic := InkPicture.new(64, 64)
	pic.segment(Vector2(10.0, 31.5), Vector2(50.0, 31.5), 0.7, 3.5, 3.5)
	var small := pic.floats()
	small.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	var best := Vector2.ZERO
	var naive := 0.0
	for y in 16:
		for x in 16:
			var c := small.get_pixel(x, y)
			if c.r > best.x:
				best = Vector2(c.r, (c.g + c.b) / c.r)
				naive = c.g + c.b
	_ok(best.x > 0.0 and best.x < 0.9 and absf(best.y - 3.5) < 0.01,
		"made smaller, a point a little inked (%.2f) keeps its ink's time (%.3f)" % [best.x, best.y])
	_ok(absf(naive - 3.5) > 0.3, "CONTROL: the time unweighted by its ink is %.2f" % naive)


func _slots() -> void:
	var pic := InkPicture.new(20, 20)
	_ok(not pic.inked(), "CONTROL: an empty picture has ink")
	pic.segment(Vector2(2.0, 10.0), Vector2(18.0, 10.0), 1.0, 0.0, 0.5, 1.0, 2)
	var img := pic.image()
	_ok(pic.inked() and int(round(img.get_pixel(10, 10).a)) == 2, "a write in a pen's ink names its slot (%.1f)"
		% img.get_pixel(10, 10).a)
	var colors := InkPicture.colors(PackedStringArray(["", "blue"]), Color(0.1, 0.1, 0.1))
	_ok(colors.size() == InkPicture.INKS and colors[0].is_equal_approx(Vector3(0.1, 0.1, 0.1))
		and not colors[1].is_equal_approx(colors[0]), "slot 0 is the surface's own ink, slot 1 the pen's it names")
