extends RefCounted
class_name BookKit

## BookKit - what a book and the parts beside it share ([BookPart], a pop-up book's, a notebook's, a tablet's): the page's size,
## how far its blocks stop short of the spine, how long a leaf turns, how a word lit as it is said fades, and the grime a desk's
## and a cloth's surfaces are drawn with.
##
## Test: tests/formats/popup_check.gd, tests/formats/notebook_check.gd.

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
