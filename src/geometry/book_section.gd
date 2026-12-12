extends RefCounted
class_name BookSection

## BookSection - a bound book lying open, in section across its spine: how the page open on each side leaves the spine and comes
## to lie on its block, from how thick the two blocks are - and a book's sizes as a printer reckons them (its block's thickness
## from its pages and its paper, the inner margin its page count asks). A page is 1 wide; heights are over the boards.
##
## THE SPINE STANDS UP UNDER THE GUTTER, the hollow of a book's back: the two open pages meet on it at one height (the crest,
## [method crest_of]). A page comes off the crest as a ROLL, a line of two arcs and then flat ([method roll_of]; `Vector4(a0, a1,
## l1, l2)`: it leaves at a0 off its flat, turns to a1 over l1 of its length and back to flat over l2). Onto a block higher than
## the crest it rises in one arc, the block's leaves nested under it round the joint where the block meets its board - its
## radius the block's thickness, no tighter than paper bends ([constant BEND_LEAST]) - so a thick book's gutter is as wide as
## it is deep, never a crease. The thicker block's page lies [constant GUTTER_SHARE] of its thickness over the crest where the
## thinner block is as high, on the thinner block's own top where it is lower, and never so far over it that it leaves the
## spine steeper than [constant ROLL_MOST]; a block lower than the crest then (the thin side of a book open near an end) has
## its page fall to it over a hump and a hollow, no steeper than [constant DRAPE_MOST].
##
## PAPER KEEPS ITS LENGTH: a leaf is a page wide along its own line ([method line]), so what is printed on it is nowhere
## stretched, and a leaf that turns further into the binding reaches less far out - the fore-edge of a block whose leaves fan
## is a ramp ([method profile]'s `fore`). The leaf shaders bend by the same line ([LeafLine]'s `roll_line`, line for line).
##
## Test: tests/geometry/book_section_unit.gd.

## How far over the spine the thicker block's page lies where the thinner block lets it: a share of the block's thickness.
const GUTTER_SHARE := 0.3
## The steepest a page leaves the spine for a block higher than it, and falls from it to one lower (radians).
const ROLL_MOST := PI / 3.0
const DRAPE_MOST := PI / 6.0
## The tightest paper turns into a binding (the top leaf's radius, page widths).
const BEND_LEAST := 0.1
## How far apart a block's section is cut along a turning leaf (page widths), and how many steps its fore-edge takes.
const CUT := 0.006
const FORE_STEPS := 8

## A printer's leaf (millimeters): white and cream book paper as a print-on-demand press reckons a spine (a page 0.002252 and
## 0.0025 in), and the thin paper a scripture is printed on.
const LEAF_WHITE := 0.1144
const LEAF_CREAM := 0.127
const LEAF_THIN := 0.05
## The inner margin a press asks of a page by the book's page count, `[pages up to, inches]`: the binding takes more of a page
## the thicker the book. The last holds for every book past it.
const INNER_BY_PAGES := [[150, 0.375], [300, 0.5], [500, 0.625], [700, 0.75], [828, 0.875]]


## How thick a block of [param pages] pages is on leaves [param leaf_mm] thick, on a page [param page_m] wide (page widths).
static func block_thick(pages: int, leaf_mm: float, page_m: float) -> float:
	return float(pages) * 0.5 * leaf_mm * 0.001 / maxf(page_m, 0.01)


## The margin a page of a book of [param pages] pages keeps at the spine, on a page [param page_m] wide (page widths): a
## press's own ([constant INNER_BY_PAGES]). A book's roll into its binding lies inside it.
static func inner_margin(pages: int, page_m: float) -> float:
	var inches := float(INNER_BY_PAGES[INNER_BY_PAGES.size() - 1][1])
	for row: Array in INNER_BY_PAGES:
		if pages <= int(row[0]):
			inches = float(row[1])
			break
	return inches * 0.0254 / maxf(page_m, 0.01)


## Where the two open pages meet the spine over the boards, with blocks [param left] and [param right] thick.
static func crest_of(left: float, right: float) -> float:
	var t := maxf(left, right)
	var least := t - maxf(t, BEND_LEAST) * (1.0 - cos(ROLL_MOST))
	return maxf(minf(minf(left, right), t * (1.0 - GUTTER_SHARE)), maxf(least, 0.0))


## The roll of the page open on a block [param thick] thick, off a spine standing [param crest] over the boards.
static func roll_of(thick: float, crest: float) -> Vector4:
	var d := thick - crest
	if d >= 0.0:
		var r := maxf(thick, BEND_LEAST)
		var phi := acos(clampf(1.0 - d / r, 0.0, 1.0))
		return Vector4(phi, 0.0, r * phi, 0.0)
	var h := -d
	var rd := maxf(BEND_LEAST, h / (2.0 * (1.0 - cos(DRAPE_MOST))))
	var psi := acos(clampf(1.0 - h / (2.0 * rd), 0.0, 1.0))
	return Vector4(0.0, -psi, rd * psi, rd * psi)


## [param roll] as far in as a book [param open] (0 shut, its leaves flat between its boards; 1 lying open).
static func opened(roll: Vector4, open: float) -> Vector4:
	return Vector4(roll.x * open, roll.y * open, roll.z, roll.w)


## [param roll] seen from the leaf's other face.
static func turned(roll: Vector4) -> Vector4:
	return Vector4(-roll.x, -roll.y, roll.z, roll.w)


## One arc of a leaf's line: on from [param p] heading [param th], [param ds] along a bend of curvature [param c].
static func _arc(p: Vector2, th: float, c: float, ds: float) -> Vector2:
	if absf(c) < 1e-4:
		return p + ds * Vector2(cos(th), sin(th))
	return p + Vector2(sin(th + c * ds) - sin(th), cos(th) - cos(th + c * ds)) / c


## A leaf's paper [param s] along it from the spine, in its own frame (along its flat, off it toward its face) from where it
## meets the spine: rolled as [param roll] and bent away from its face by [param crl] along all of it.
static func line(s: float, roll: Vector4, crl := 0.0) -> Vector2:
	var c1 := (roll.y - roll.x) / maxf(roll.z, 1e-5) - crl
	var c2 := -roll.y / maxf(roll.w, 1e-5) - crl
	var s1 := minf(s, roll.z)
	var p := _arc(Vector2.ZERO, roll.x, c1, s1)
	var th := roll.x + c1 * s1
	if s > roll.z:
		var s2 := minf(s - roll.z, roll.w)
		p = _arc(p, th, c2, s2)
		th += c2 * s2
		if s > roll.z + roll.w:
			p = _arc(p, th, -crl, s - roll.z - roll.w)
	return p


## Which way the paper heads [param s] along a leaf rolled as [param roll] (radians off its flat).
static func heading(s: float, roll: Vector4) -> float:
	if s < roll.z:
		return lerpf(roll.x, roll.y, s / maxf(roll.z, 1e-5))
	if s < roll.z + roll.w:
		return roll.y * (1.0 - (s - roll.z) / maxf(roll.w, 1e-5))
	return 0.0


## How far a leaf rolled as [param roll] comes up from the spine to its flat (down, below zero).
static func rise(roll: Vector4) -> float:
	return line(roll.z + roll.w, roll).y


## How far out from the spine the block under a leaf rolled as [param roll] comes down onto its board: where a rising roll
## goes flat, its leaves nested round that joint; at the spine itself under a page that lies flat or falls from it.
static func foot(roll: Vector4) -> float:
	return maxf(line(roll.z, roll).x, 0.0) if roll.x > 0.0 else 0.0


## Where the flat of a leaf rolled as [param roll] would meet the spine, were it flat all its length: from where its paper
## does, in its own frame. A point [param s] along the leaf, past its roll, lies `s` along its flat from here.
static func flat_from(roll: Vector4) -> Vector2:
	var whole := roll.z + roll.w
	var at := line(whole, roll)
	return Vector2(at.x - whole, at.y)


## How far along a leaf rolled as [param roll] the paper lies [param x] across from where it meets the spine.
static func along(x: float, roll: Vector4) -> float:
	var whole := roll.z + roll.w
	var end := line(whole, roll).x
	if x >= end:
		return whole + x - end
	var lo := 0.0
	var hi := whole
	for i in 24:
		var mid := 0.5 * (lo + hi)
		if line(mid, roll).x < x:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)


## A block in section under its top leaf: `top` the leaf's own line from the spine to its outer edge, `under` under each point
## of it the lowest leaf's there (the board, where the block lies square), `fore` the fore-edge from the top leaf's edge down
## to the board - each (across from where the leaf meets the spine, up over the boards).
class Profile:
	extends RefCounted
	var top := PackedVector2Array()
	var under := PackedVector2Array()
	var fore := PackedVector2Array()


## The block [param thick] thick under a leaf rolled as [param roll], in section ([Profile]). Pure.
static func profile(roll: Vector4, thick: float) -> Profile:
	var out := Profile.new()
	var start := thick - rise(roll)
	# (each arc with its own bend at both its ends, so the leaves under it meet where two arcs do)
	var cuts: Array[Vector2] = []
	var from := 0.0
	for seg: Vector2 in [Vector2(roll.z, (roll.y - roll.x) / maxf(roll.z, 1e-5)), Vector2(roll.w, -roll.y / maxf(roll.w, 1e-5))]:
		if seg.x > 1e-6:
			var n := ceili(seg.x / CUT)
			for i in n + 1:
				cuts.append(Vector2(minf(from + seg.x * float(i) / float(n), 1.0), seg.y))
			from += seg.x
	cuts.append(Vector2(minf(from, 1.0), 0.0))
	cuts.append(Vector2(1.0, 0.0))
	for c in cuts:
		var p := line(c.x, roll) + Vector2(0.0, start)
		var th := heading(c.x, roll) if c.y != 0.0 else 0.0
		# (a leaf under a hump lies inside it, no further than the hump's middle; under a hollow, outside it)
		var deep := minf(thick, -1.0 / c.y) if c.y < -1e-6 else thick
		var low := p + deep * Vector2(sin(th), -cos(th))
		out.top.append(p)
		out.under.append(Vector2(low.x, maxf(low.y, 0.0)))
	# the fore-edge: a leaf deeper in the block turns less far into the binding, and reaches that much further out
	var edge := out.top[out.top.size() - 1]
	for j in FORE_STEPS + 1:
		var d := thick * float(j) / float(FORE_STEPS)
		out.fore.append(Vector2(edge.x + _reach(roll, d), thick - d))
	return out


## How much further out than the top leaf's a leaf [param d] under it reaches, under a leaf rolled as [param roll].
static func _reach(roll: Vector4, d: float) -> float:
	var gain := 0.0
	for seg: Vector2 in [Vector2(roll.z, roll.y - roll.x), Vector2(roll.w, -roll.y)]:
		if seg.x <= 1e-6 or absf(seg.y) < 1e-6:
			continue
		gain -= seg.y * (minf(d, seg.x / absf(seg.y)) if seg.y < 0.0 else d)
	return maxf(gain, 0.0)
