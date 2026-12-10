extends RefCounted
class_name StandApart

## StandApart - where a page's cast stands at an angle that stands it a frame apart ([StickerBook], an angle's `apart`), so each
## is alone in a single: left to right across the painting, evenly, all at the middle depth, their middles at least one frame's
## width apart where the painting is wide enough. With more than can stand so (more than three, on most paintings) they are
## spread evenly across it and overlap.
##
## A pure function: test tests/stage/parallax_unit.gd.


## The middles of [param n] standing apart across a painting [param wide] across (set units), a single's frame [param frame_w]
## wide: evenly across it, at least a frame apart where [param n] frames fit on it, round its middle.
static func middles(n: int, wide: float, frame_w: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if n <= 0:
		return out
	var step := wide / float(n)
	if step < frame_w and float(n) * frame_w <= wide:
		step = frame_w
	for j in n:
		out.append(wide * 0.5 + (float(j) - float(n - 1) * 0.5) * step)
	return out
