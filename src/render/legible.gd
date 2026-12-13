extends RefCounted
class_name Legible

## Legible - words kept readable on what they are printed on: an ink moved until it stands out from its stock ([method ink_on]),
## and, over a picture nobody has seen yet, the thinnest veil of the stock that keeps them readable whatever the picture is
## ([method veil_under]). Contrast is WCAG's ratio ([method Colors.contrast]); how much is enough is the caller's, [constant
## LARGE], [constant BODY] and [constant CLEAR] its usual floors.
##
## Pure, any thread. Test: tests/render/legible_unit.gd.

## The least contrast of large letters, of running text, and of running text over what nobody has seen.
const LARGE := 3.0
const BODY := 4.5
const CLEAR := 7.0


## A veil laid over a picture for type to stand on: the type's `ink`, the veil's `color` and how much of it is laid (`alpha`).
class Veil extends RefCounted:
	var ink: Color
	var color: Color
	var alpha := 1.0


## [param ink] as it is where it reads on [param stock] (contrast at least [param least]); otherwise moved toward white or black,
## whichever stands further from the stock, until it does.
static func ink_on(ink: Color, stock: Color, least := LARGE) -> Color:
	if Colors.contrast(ink, stock) >= least:
		return ink
	var to := Color.WHITE if Colors.contrast(Color.WHITE, stock) > Colors.contrast(Color.BLACK, stock) else Color.BLACK
	for i in range(1, 11):
		var c := ink.lerp(to, float(i) / 10.0)
		if Colors.contrast(c, stock) >= least:
			return c
	return to


## The veil type in [param ink] is set on over any picture, to read at [param least]: of [param stock]'s color, both taken apart
## together - the veil toward black or white, the ink the other way, an equal share of the way each - only as far as they must for
## no more than [param heaviest] of it to be laid. Planned on the two as they are, a mid-tone stock's veil comes out all but
## opaque, a band across the picture; taken apart one at a time, the veil goes to black before the ink moves. A light ink stays
## light and a dark one dark.
static func veil_under(ink: Color, stock: Color, least: float, heaviest: float) -> Veil:
	var lighter := Colors.luminance(ink) > Colors.luminance(stock)
	var ends: Array[Color] = [Color.WHITE if lighter else Color.BLACK, Color.BLACK if lighter else Color.WHITE]
	var got := _apart(ink, stock, ends, 0.0, least)
	if got.alpha <= heaviest:
		return got
	got = _apart(ink, stock, ends, 1.0, least)
	if got.alpha > heaviest:
		return got
	# the share taken apart only lowers the veil the type needs: halve toward the least that is enough
	var lo := 0.0
	var hi := 1.0
	for i in 10:
		var mid := (lo + hi) * 0.5
		var m := _apart(ink, stock, ends, mid, least)
		if m.alpha <= heaviest:
			hi = mid
			got = m
		else:
			lo = mid
	return got


## [param ink] and [param stock] taken [param share] of the way to [param ends] (the ink's, then the veil's).
static func _apart(ink: Color, stock: Color, ends: Array[Color], share: float, least: float) -> Veil:
	var out := Veil.new()
	out.ink = ink.lerp(ends[0], share)
	out.color = stock.lerp(ends[1], share)
	out.alpha = alpha_for(out.ink, out.color, least)
	return out


## How much of [param stock] (0..1) is laid over a picture under [param ink] for the type to read at [param least]: the least that
## does ([method over_any]), or all of it. Laid as a canvas lays it, in sRGB.
static func alpha_for(ink: Color, stock: Color, least: float) -> float:
	if over_any(ink, stock, 1.0) < least:
		return 1.0
	# more veil only narrows what the picture can show through it: halve toward the least that reads
	var lo := 0.0
	var hi := 1.0
	for i in 12:
		var mid := (lo + hi) * 0.5
		if over_any(ink, stock, mid) >= least:
			hi = mid
		else:
			lo = mid
	return hi


## The least contrast [param ink] can have against [param stock] laid at [param alpha] over any picture. The veil over black and
## over white bound every color it can come out as (a canvas mixes each channel as `paint + (stock - paint) * alpha`, and
## lightness rises with every channel); an ink whose lightness falls between them matches some picture, and reads not at all.
static func over_any(ink: Color, stock: Color, alpha: float) -> float:
	var dark := Colors.luminance(Color.BLACK.lerp(stock, alpha))
	var light := Colors.luminance(Color.WHITE.lerp(stock, alpha))
	var l := Colors.luminance(ink)
	if l >= dark and l <= light:
		return 1.0
	var near := dark if l < dark else light
	return (maxf(l, near) + 0.05) / (minf(l, near) + 0.05)
