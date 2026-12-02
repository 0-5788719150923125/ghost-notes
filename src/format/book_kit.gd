extends RefCounted
class_name BookKit

## BookKit - what a book's parts and the parts beside them share ([BookPagesPart], [BoundBookPart], [BookPagePart], a pop-up
## book's, a hand's, clipped photos', a tablet's): the page's size, how far its blocks stop short of the spine, how long a leaf
## turns, how a word lit as it is said fades, a clipped photo's border and its clip, a session's paper, ink and cloth, and the
## grime a desk's and a cloth's surfaces are drawn with.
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
## A clipped photo's white border, in page pixels.
const PHOTO_BORDER := 18.0
## A paper clip's length, and how far its outer loop stands off the page edge it grips - a clip is pushed on from the edge, so
## its end is always past it. Drawn in the page target's margin (`book_page_pad`), which must be wider than this.
const CLIP_LEN := 150.0
const CLIP_OVERHANG := 6.0
## The dark colors books are bound in, one a session ([method roll]).
const CLOTHS := [Color(0.34, 0.07, 0.06), Color(0.07, 0.19, 0.14), Color(0.08, 0.11, 0.24), Color(0.25, 0.15, 0.07),
	Color(0.16, 0.16, 0.17)]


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
