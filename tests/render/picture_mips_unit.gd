extends "res://tests/unit_case.gd"

## picture_mips_unit - a cut-out picture made smaller never takes its ground's color ([PictureMips]).
##
##   a unit of tests/render/render_units_check.gd (`-- --only=picture_mips_unit`)
##
## On a made picture - a green disc, its edge soft, cut out of a magenta ground left in what is clear:
## - every level of its mipmaps holds no magenta in anything seen, nor in what is clear beside it (control: the engine's own
##   mipmaps of the same picture do), and the levels are the sizes the engine's are;
## - made small it holds none (control: the same picture resized does);
## - a picture with nothing clear gets the engine's own mipmaps, byte for byte.

const GROUND := Color(1.0, 0.0, 1.0, 0.0)
const INK := Color(0.1, 0.6, 0.2, 1.0)

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("picture_mips_unit")
	var cut := _disc()
	var plain := cut.duplicate() as Image
	plain.generate_mipmaps()
	var made := cut.duplicate() as Image
	PictureMips.make(made)
	_ok(made.has_mipmaps() and made.get_mipmap_count() == plain.get_mipmap_count()
		and made.get_data().size() == plain.get_data().size(),
		"its mipmaps are the engine's sizes (%d levels)" % made.get_mipmap_count())
	var worst := 0.0
	var worst_plain := 0.0
	for l in made.get_mipmap_count() + 1:
		worst = maxf(worst, _ground_in(_level(made, l)))
		worst_plain = maxf(worst_plain, _ground_in(_level(plain, l), false))
	_ok(worst < 0.08 and worst_plain > 0.3,
		"no level holds the ground in what is seen or beside it (%.3f; control: the engine's own, in what is seen alone, %.3f)"
			% [worst, worst_plain])
	var small := cut.duplicate() as Image
	PictureMips.small(small, 40)
	var resized := cut.duplicate() as Image
	resized.resize(40, 40, Image.INTERPOLATE_LANCZOS)
	_ok(small.get_size() == Vector2i(40, 40) and _ground_in(small) < 0.08 and _ground_in(resized, false) > 0.3,
		"made small it holds none (%.3f; control: resized, in what is seen alone, %.3f)"
			% [_ground_in(small), _ground_in(resized, false)])
	var whole := Image.create(64, 48, false, Image.FORMAT_RGB8)
	whole.fill(INK)
	whole.set_pixel(3, 4, Color.WHITE)
	var own := whole.duplicate() as Image
	own.generate_mipmaps()
	PictureMips.make(whole)
	_ok(whole.get_format() == Image.FORMAT_RGB8 and whole.get_data() == own.get_data(),
		"a picture with nothing clear gets the engine's own mipmaps")
	print("picture_mips_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A green disc with a soft edge on a clear ground that kept its magenta, 320 px a side.
func _disc() -> Image:
	var img := Image.create(320, 320, false, Image.FORMAT_RGBA8)
	img.fill(GROUND)
	for y in 320:
		for x in 320:
			var d := Vector2(x - 160, y - 150).length()
			if d < 102.0:
				img.set_pixel(x, y, Color(INK.r, INK.g, INK.b, clampf((102.0 - d) / 2.0, 0.0, 1.0)))
	return img


## Level [param l] of [param img] as a picture of its own.
func _level(img: Image, l: int) -> Image:
	var at := img.get_mipmap_offset(l)
	var w := maxi(img.get_width() >> l, 1)
	var h := maxi(img.get_height() >> l, 1)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, img.get_data().slice(at, at + w * h * 4))


## The most of the ground's color (how far red and blue stand over green) in a pixel of [param img] that is seen, or with
## [param beside] is clear beside one that is: what a filter reaches.
func _ground_in(img: Image, beside := true) -> float:
	var most := 0.0
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var near := false
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] if beside \
					else [Vector2i(0, 0)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and img.get_pixelv(q).a > 0.02:
					near = true
			if near:
				var c := img.get_pixel(x, y)
				most = maxf(most, minf(c.r, c.b) - c.g)
	return most
