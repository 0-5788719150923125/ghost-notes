extends RefCounted
class_name PageDrift

## PageDrift - a reading camera's floating move over one spread ([BookFramingPart] `close_on: page`): four close looks fitted at
## its corners - a stretch of the spread at its left end and one at its right, each with the reading at the top of its page's
## words and at their foot - and the look at any moment mixed from them by how far across the spread the reading has come ([method
## across_words]) and how far down its page the framing holds it. The framing fits the looks as its fits are made; the mix is a
## pure function of the reading, so a render frames what the live reading framed and a seek lands where the show was.
##
## Test: tests/format/popup_check.gd (the pure parts), tests/format/popup_camera_check.gd (the move on the mounted book).

## The four looks: the left end with the reading at the top of its words and at their foot, then the right end's two.
var looks: Array[BookKit.View] = []
## The look mixed last ([method mix]), filled in place.
var now := BookKit.View.new()


## The look [param across] of the way from the left end to the right and [param down] of the way down the words: each end's
## two looks mixed by [param down], then the ends by [param across]; held in [member now].
func mix(across: float, down: float) -> BookKit.View:
	if looks.size() < 4:
		return now
	var l0 := looks[0]
	var l1 := looks[1]
	var r0 := looks[2]
	var r1 := looks[3]
	now.aim = l0.aim.lerp(l1.aim, down).lerp(r0.aim.lerp(r1.aim, down), across)
	now.dist = lerpf(lerpf(l0.dist, l1.dist, down), lerpf(r0.dist, r1.dist, down), across)
	now.pitch = lerpf(lerpf(l0.pitch, l1.pitch, down), lerpf(r0.pitch, r1.pitch, down), across)
	return now


## How far across a spread the close look has drifted at word [param at] (the layout's word the camera looks for, as far ahead of
## the voice as it looks): from [constant ENTER] of the way across before the spread's first word ([param first]) to the right end
## at its last ([param last]), at one speed through its words ([method steady]) - counted in words, known from the moment the page
## is laid out, never in the voice's times, which a streaming voice knows only as it speaks. Mixed with the step the reading takes
## onto the right page's first word ([param right]) by [param firm] (1: wholly that step), and with that step alone by
## [param drift] (0: the page read held, crossing as the reading does). A right page with no words ([param right] -1) holds the
## left end; a left with none ([param first] at or past [param right]) the right. Pure.
static func across_words(at: int, first: int, last: int, right: int, firm: float, drift: float) -> float:
	if right < 0:
		return 0.0
	if first < 0 or first >= right:
		return 1.0
	var step := 1.0 if at >= right else 0.0
	var ramp := ENTER + (1.0 - ENTER) * steady(float(at - first) / maxf(float(last - first), 1.0))
	return lerpf(step, lerpf(ramp, step, firm), drift)


## How far across the close look already stands as it closes in on a spread, before its first word: it lands short of the left
## end and pans on to the right, never spending its close-in moving left.
const ENTER := 0.2


## How far along a steady move is at [param t] (0 to 1 of its time): eased in over its first [constant EASE] and out over its
## last, one constant speed between, never the slow ends and quick middle of a smoothstep. Pure.
static func steady(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var top := 1.0 / (1.0 - EASE)
	if x < EASE:
		return top * x * x / (2.0 * EASE)
	if x > 1.0 - EASE:
		return 1.0 - top * (1.0 - x) * (1.0 - x) / (2.0 * EASE)
	return top * (x - EASE * 0.5)


## The share of a drift's time spent easing in, and again easing out.
const EASE := 0.08
