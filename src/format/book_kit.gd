extends RefCounted
class_name BookKit

## BookKit - what a book's parts and the parts beside them share ([BookPagesPart], [BoundBookPart], [BookPagePart], a pop-up
## book's, a hand's, clipped photos', a tablet's): the page's size, how far its blocks stop short of the spine, how long a leaf
## turns, how a word lit as it is said fades, a clipped photo's border and its clip, a session's paper, ink and cloth, the
## grime a desk's and a cloth's surfaces are drawn with, and a sketch's picture as ink and the size it is laid out at.
##
## Test: tests/format/popup_check.gd, tests/format/notebook_check.gd.

## World size of one page: 1 wide, 1.5 tall, spine along z at x = 0, the reader at +z.
const PAGE_H := BookLayout.PAGE.y / BookLayout.PAGE.x
## How far the page blocks stop short of the spine: the gutter the leaves dip into.
const STACK_GAP := 0.09
## Seconds a leaf takes to turn, and how long before the new spread's first word it starts.
const TURN_TIME := 1.6
const TURN_LEAD := 1.1
## The highlight is a trail that decays in time: each word lights in its own rainbow hue the moment it is spoken and fades back
## to ink over [constant TRAIL_TAU] seconds, whatever the sentence boundaries, so the color follows the voice down the page and
## cools behind it. A word's hue is fixed by its position (it only fades); words not yet spoken are plain ink. Darkened from the
## overlay's values to read as ink on paper.
const HUE_STEP := 0.011      # hue per LETTER along the text - the subtitles' HUE_SPAN
const TRAIL_TAU := 2.6       # seconds for a spoken word's color to fall to about a third
const TRAIL_OVER := TRAIL_TAU * 4.0       # ...and to be ink again
## A clipped photo's white border, in page pixels.
const PHOTO_BORDER := 18.0
## A paper clip's length, and how far its outer loop stands off the page edge it grips - a clip is pushed on from the edge, so
## its end is always past it. Drawn in the page target's margin (the page drawn's `page_pad`), which must be wider than this.
const CLIP_LEN := 150.0
const CLIP_OVERHANG := 6.0
## The dark colors books are bound in, one a session ([method roll]).
const CLOTHS := [Color(0.34, 0.07, 0.06), Color(0.07, 0.19, 0.14), Color(0.08, 0.11, 0.24), Color(0.25, 0.15, 0.07),
	Color(0.16, 0.16, 0.17)]


## How lit a letter the voice has reached is at [param now], 1 to 0: one standing [param at] of the way through a word said over
## [param span] (from, to). THE TRAIL'S ONE LAW: a letter cools by the clock from when the voice passed it, whatever is said or
## not said after it. Pure.
static func trail(at: float, span: Vector2, now: float) -> float:
	return exp(-maxf(now - lerpf(span.x, span.y, at), 0.0) / TRAIL_TAU)


## Session [param seed]'s `{paper, ink, cloth}`: paper cream, never white; ink a warm near-black; the cloth one of [constant
## CLOTHS]. Pure, so the page drawn and the bound book each roll the same.
static func roll(seed: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed ^ 0xB00C
	var paper := Color.from_hsv(r.randf_range(0.09, 0.13), r.randf_range(0.07, 0.14), r.randf_range(0.93, 0.97))
	var ink := Color.from_hsv(r.randf_range(0.04, 0.10), r.randf_range(0.15, 0.35), r.randf_range(0.08, 0.13))
	return {"paper": paper, "ink": ink, "cloth": CLOTHS[r.randi() % CLOTHS.size()]}


## Session [param seed]'s white paper, with the faintest warmth: a ruled pad's or a composition book's.
static func white_paper(seed: int) -> Color:
	var r := RandomNumberGenerator.new()
	r.seed = seed ^ 0x40E8
	return Color.from_hsv(r.randf_range(0.10, 0.14), r.randf_range(0.02, 0.06), r.randf_range(0.955, 0.985))


## A seamless, low-contrast noise texture around mid-gray: [param freq] sets the blotch size (per pixel of
## a 512 texture), [param octaves] how much finer detail rides on it, [param contrast] how far it strays
## from gray. Built synchronously (a NoiseTexture2D generates on a thread and an export's first frames
## would show the bare color).
static func grime(seed: int, freq: float, octaves: int, contrast: float) -> Texture2D:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.fractal_gain = 0.55
	var img := n.get_seamless_image(512, 512)
	img.convert(Image.FORMAT_RGB8)
	img.adjust_bcs(1.0, contrast, 1.0)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## [param img] as ink of color [param ink] on transparency: white (>= 235) is paper, black (<= 60) is full ink, between is a
## lighter stroke; shrunk first (a pass over every pixel; a page never shows it larger than half its width) and cropped to the
## ink with a hair of margin, as the white border an image model draws would make every sketch look small in its space.
static func ink_image(img: Image, ink: Color) -> Image:
	img = img.duplicate()
	var s := minf(1.0, 900.0 / float(maxi(img.get_width(), img.get_height())))
	if s < 1.0:
		img.resize(int(img.get_width() * s), int(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_L8)
	var lum := img.get_data()
	var out := PackedByteArray()
	out.resize(lum.size() * 4)
	var r := ink.r8
	var g := ink.g8
	var b := ink.b8
	for i in lum.size():
		out[i * 4] = r
		out[i * 4 + 1] = g
		out[i * 4 + 2] = b
		out[i * 4 + 3] = clampi((235 - int(lum[i])) * 255 / 175, 0, 255)
	var ink_img := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, out)
	var used := ink_img.get_used_rect()
	if used.size.x > 8 and used.size.y > 8:
		ink_img = ink_img.get_region(used.grow(6).intersection(Rect2i(Vector2i.ZERO, ink_img.get_size())))
	return ink_img


## The size picture [param key] is laid out at, as a book's pages measure it: a sketch's ink, cropped ([method ink_image]), any
## other picture whole; none without a picture. Kept by file (a picture painted again is a new file), so a walk sizing the voice's
## rests by the layout measures each once.
static var _laid_sizes := {}

static func laid_size(key: String) -> Vector2:
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return Vector2.ZERO
	var inked := String(Illustrations.entry(key).get("placement", "")) == "sketch"
	var held := "%s|%s" % [path, inked]
	if not _laid_sizes.has(held):
		var img := Image.load_from_file(path)
		_laid_sizes[held] = Vector2.ZERO if img == null or img.is_empty() \
			else Vector2(ink_image(img, Color.BLACK).get_size() if inked else img.get_size())
	return _laid_sizes[held]


# --- what a frame asks ----------------------------------------------------------------------------------------------------
# The answers a book's parts ask of each other every frame, typed: each made where its answer changes and read by its fields.

## Where the bound book's leaf is, as the page a pen writes in it has it as the pen's plan turns it: the spread lying open, and
## while the leaf turns the spread it turns [member to] and [member k] of its way over (0 to 1); -1 for each lying open.
class LeafTurn:
	var spread := 0
	var to := -1
	var k := -1.0

	func _init(s := 0, t := -1, f := -1.0) -> void:
		spread = s
		to = t
		k = f

	## Whether it says what [param s], [param t] and [param f] say.
	func says(s: int, t: int, f: float) -> bool:
		return spread == s and to == t and k == f

	func _to_string() -> String:
		return "{spread %d, to %d, k %.3f}" % [spread, to, k]


## Where a pen writes the open spread, as the page it writes has it: the leaf ([member page]) and how far down it ([member y], px)
## of the line it writes or last wrote, a drawing's middle.
class WritingAt:
	var page := 0
	var y := 0.0

	func _init(p := 0, at := 0.0) -> void:
		page = p
		y = at


## The frame of a book of frames being read (`book_reading_at`): its page, its rect (page px), which shot this is (one a cut) and
## whether it must be seen whole.
class FrameRead:
	var page := 0
	var rect := Rect2()
	var shot := 0
	var contain := false

	func _init(p := 0, r := Rect2(), s := 0, whole := false) -> void:
		page = p
		rect = r
		shot = s
		contain = whole

	## Whether it says what [param p], [param r], [param s] and [param whole] say.
	func says(p: int, r: Rect2, s: int, whole: bool) -> bool:
		return page == p and rect == r and shot == s and contain == whole


## What stands on a spread lying open (the bound book's `standing`, a pop-up book's scene): the top edge of each panel of
## everything standing on it, in pairs ([member edges]: x across from the spine, y up off the page, z toward the reader; the
## book's units), the highest of them ([member tallest]) and how far behind the spine the desk under the book reaches before the
## room past it ([member desk_reach]; INF where it is not known). Made where the scene or the desk changes, never a frame.
class Standing:
	var edges := PackedVector3Array()
	var tallest := 0.0
	var desk_reach := INF


## A book camera's view of the spread (`book_wide_view`, `book_local_view`, `book_cover_view`): how far the eye stands (the
## book's units), how steeply it looks down (degrees) and where it aims (the book's units, from the spread's middle).
class View:
	var dist := 0.0
	var pitch := 0.0
	var aim := Vector3.ZERO

	func _init(d := 0.0, p := 0.0, a := Vector3.ZERO) -> void:
		dist = d
		pitch = p
		aim = a
