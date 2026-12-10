extends RefCounted
class_name Parallax

## Parallax - how far a layer of a page is drawn shifted as its camera moves off the page's middle, so what is far passes slower
## than the cast and what is near passes faster ([StickerBook], an angle's `parallax`). A layer that passes at [param speed] (a
## share of how fast the cast at the middle depth passes: the place's painting its angle's `parallax`, a person or a thing its
## size against the middle depth's) is drawn shifted by `(frame's middle - page's middle) * (1 - speed)`: at the page's middle
## nothing shifts, at speed 1 nothing ever does, and a layer slower than the cast follows the camera part of the way.
##
## Worked by hand: the camera 0.3 right of the page's middle and the painting's `parallax` 0.5 - the painting is drawn 0.15 to
## the right, so the cast passes 0.3 and the place behind them 0.15. Its edges stay outside the frame while the frame stays on
## the set: a frame wholly on a set `wide` across has its middle at most `(wide - its width) / 2` off the page's middle, the
## painting is shifted at most half that, and so lies past the frame's edge on both sides.
##
## A pure function: test tests/stage/parallax_unit.gd.


## How far a layer passing at [param speed] is drawn shifted (set units, + right) with the frame's middle at [param frame_mid]
## and the page's middle at [param page_mid].
static func shift(frame_mid: float, page_mid: float, speed: float) -> float:
	return (frame_mid - page_mid) * (1.0 - speed)
