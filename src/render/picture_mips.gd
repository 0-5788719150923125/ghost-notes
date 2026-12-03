extends RefCounted
class_name PictureMips

## PictureMips - a cut-out picture made smaller without its ground: a picture cut out of a flat ground keeps the ground's color
## in what is clear, and whatever averages pixels - a mipmap, a resize - then tints the drawing's edge with it. Here what is
## clear beside the drawing takes the drawing's color before each halving, so no size of the picture holds the ground.
##
## Use: [method make] where a loaded picture would call `generate_mipmaps()`, [method small] where it would be resized down. A
## picture with nothing clear in it gets the engine's own. Both read every pixel: a worker's.
##
## Test: tests/render/picture_mips_unit.gd.


## [param img] given its mipmaps, in place: every level's clear pixels beside the drawing the drawing's color.
static func make(img: Image) -> void:
	if img == null or img.is_empty():
		return
	if not _cut(img):
		img.generate_mipmaps()
		return
	var w := img.get_width()
	var h := img.get_height()
	var level := img.duplicate() as Image
	level.clear_mipmaps()
	level.fix_alpha_edges()
	var data := level.get_data()
	var lw := w
	var lh := h
	while lw > 1 or lh > 1:
		lw = maxi(lw >> 1, 1)
		lh = maxi(lh >> 1, 1)
		level.resize(lw, lh, Image.INTERPOLATE_BILINEAR)
		level.fix_alpha_edges()
		data.append_array(level.get_data())
	img.set_data(w, h, true, Image.FORMAT_RGBA8, data)


## [param img] made no longer than [param side] on its longest side, in place (never larger): halved with its ground kept out
## ([method make]) until one resize ends it.
static func small(img: Image, side: int) -> void:
	if img == null or img.is_empty() or maxi(img.get_width(), img.get_height()) <= side:
		return
	var cut := _cut(img)
	img.clear_mipmaps()
	while cut and maxi(img.get_width(), img.get_height()) > side * 2:
		img.fix_alpha_edges()
		img.resize(maxi(img.get_width() >> 1, 1), maxi(img.get_height() >> 1, 1), Image.INTERPOLATE_BILINEAR)
	if cut:
		img.fix_alpha_edges()
	var k := float(side) / float(maxi(img.get_width(), img.get_height()))
	img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)),
		Image.INTERPOLATE_BILINEAR if cut else Image.INTERPOLATE_LANCZOS)


# Whether [param img] has anything clear in it; one that has is held as RGBA8, what its edges are mended in.
static func _cut(img: Image) -> bool:
	if img.is_compressed() or img.detect_alpha() == Image.ALPHA_NONE:
		return false
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return true
