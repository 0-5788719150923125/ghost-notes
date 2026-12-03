extends RefCounted
class_name PageDrift

## PageDrift - a reading camera's floating move over one spread ([BookFramingPart] `close_on: page`): four close looks fitted at
## its corners - a stretch of the spread at its left end and one at its right, each with the reading at the top of its page's
## words and at their foot - and the look at any moment mixed from them by how far across the spread the reading has come
## ([method across_at]) and how far down its page ([method down_at]). The framing fits the looks as its fits are made; the mix is
## a pure function of the reading, so a render frames what the live reading framed and a seek lands where the show was.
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


## How far across a spread the close look has drifted at [param at] (the words' clock, as far ahead as the camera looks): a
## steady drift eased in and out from the spread's first word said ([param from]) to where its reading ends ([param to]),
## mixed with the step the reading takes onto the right page at [param right] by [param firm] (1: wholly that step), and with
## that step alone by [param drift] (0: the page read held, crossing as the reading does). The right page with no words to read
## ([param right] INF) holds the left end; the left with none ([param from] after [param right]) the right. Pure.
static func across_at(at: float, from: float, to: float, right: float, firm: float, drift: float) -> float:
	if right == INF:
		return 0.0
	var step := 1.0 if at >= right else 0.0
	if from >= right:
		return 1.0
	var ramp := smoothstep(from, maxf(to, from + 0.01), at) if to < INF else 0.0
	return lerpf(step, lerpf(ramp, step, firm), drift)


## How far down its page's words the reading is, at word [param at] of the page's [param top] to [param foot] (layout indices),
## as much as [param drift] lets it count (0: the page held whole, its foot). Pure.
static func down_at(at: float, top: float, foot: float, drift: float) -> float:
	var v := clampf((at - top) / (foot - top), 0.0, 1.0) if foot > top + 1e-4 else 1.0
	return lerpf(1.0, v, drift)


## The look [param v] (the book's units) moved across so the book's sides, [param from] to [param to] across, cover the frame's
## where they can - centered where the book is narrower than the frame, else neither side standing inside it short of the
## frame's [param edge] (no bare desk beside the book) - never moving the stretch [param keep] (from, to across) past that edge.
## [param half] is the lens's spread, [param deep] the paper's half depth. In place.
static func compose(v: BookKit.View, half: Vector2, from: float, to: float, keep: Vector2, deep: float, edge: float) -> void:
	for _i in COMPOSE_STEPS:
		var eye := PageShot.eye_at(v.aim, v.dist, v.pitch, 0.0, 0.0)
		var fwd := (v.aim - eye).normalized()
		var across := fwd.cross(Vector3.UP).normalized()
		var book := _spread_x(eye, fwd, across, half.x, from, to, deep)
		var held := _spread_x(eye, fwd, across, half.x, keep.x, keep.y, deep)
		var shift := 0.0
		var z := 0.0
		if book.y - book.x <= 2.0 * edge:
			shift = (book.x + book.y) * 0.5
			z = book.z
		elif book.x > -edge:
			shift = minf(book.x + edge, maxf(held.x + edge, 0.0))
			z = book.z
		elif book.y < edge:
			shift = maxf(book.y - edge, minf(held.y - edge, 0.0))
			z = book.w
		if absf(shift) < 1e-4:
			return
		v.aim += across * shift * half.x * z


## How many times [method compose] measures and moves.
const COMPOSE_STEPS := 3


## Where the paper from [param from] to [param to] across lands in the frame across (shares of its half width, the middle at 0)
## seen from [param eye] looking along [param fwd]: `(least, most, depth of the least, depth of the most)`.
static func _spread_x(eye: Vector3, fwd: Vector3, across: Vector3, tan_x: float, from: float, to: float, deep: float) -> Vector4:
	var out := Vector4(INF, -INF, 1.0, 1.0)
	for p in [Vector3(from, 0.0, -deep), Vector3(from, 0.0, deep), Vector3(to, 0.0, -deep), Vector3(to, 0.0, deep)]:
		var r: Vector3 = (p as Vector3) - eye
		var z := maxf(r.dot(fwd), 1e-4)
		var s := r.dot(across) / (z * tan_x)
		if s < out.x:
			out.x = s
			out.z = z
		if s > out.y:
			out.y = s
			out.w = z
	return out
