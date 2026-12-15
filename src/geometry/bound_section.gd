extends RefCounted
class_name BoundSection

## BoundSection - bound leaves lying open, in section across their spine: how the leaf open on each side leaves the spine and
## comes to lie on its block, from how thick the two blocks are - and a book's sizes as a printer reckons them (its block's
## thickness from its pages and its paper, the inner margin its page count asks). A page is 1 wide; heights are over the boards.
##
## THE TWO HALVES ARE ONE BLOCK, bound all its thickness to one spine: each is solid from its open page down to the board and
## in to the spine, where it meets the other, so a book's ends show paper from fore-edge to fore-edge and never what lies
## under it. The blocks share the book's one thickness, so what one gains as the leaves go over the other loses: open at its
## middle the two pages lie level and the gutter is a crease between them; anywhere else the thicker block's page comes down
## to the thinner's. The pages meet over the spine at one height (the crest, [method crest_of]), under the thinner block's top
## by [constant GUTTER_SHARE] of its thickness.
##
## A page comes off the crest as a ROLL, a line of two arcs and then flat ([method roll_of]; `Vector4(a0, a1, l1, l2)`: it
## leaves at a0 off its flat, turns to a1 over l1 of its length and back to flat over l2; a resting page's is one arc, a
## turning leaf's lies between two). It rises onto its block in an arc as wide as it has to be to leave the spine no steeper
## than [constant ROLL_MOST], never tighter than paper bends ([constant BEND_LEAST]) or than the block is thick; where that
## would roll more of the page than [constant ROLL_REACH] (a thick book open near an end) it leaves steeper, in that length,
## and at most upright - the shoulder of a thick block.
##
## PAPER KEEPS ITS LENGTH: a leaf is a page wide along its own line ([method line]), so what is printed on it is nowhere
## stretched, and a leaf that turns further into the binding reaches less far out - the fore-edge of a block leans out toward
## its board by the angle its page leaves the spine at, no more than [constant ROLL_MOST] ([method profile]'s `fore`, [method
## lean]). A book's leaves are bent by the same line
## (`bound_leaf` of data/bends/), and what keeps to their side of one ([LeafLine]'s `roll_line`, line for line).
##
## Test: tests/geometry/bound_section_unit.gd.

## How far under the thinner block's top the gutter lies: a share of that block's thickness, small - a book open at its middle
## lies almost flat across its spine.
const GUTTER_SHARE := 0.08
## The steepest a page leaves the spine where its roll has the room (radians), and the most of a page a roll takes (page
## widths) before it leaves steeper.
const ROLL_MOST := PI / 6.0
const ROLL_REACH := 0.3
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
	return minf(left, right) * (1.0 - GUTTER_SHARE)


## The roll of the page open on a block [param thick] thick, off a spine standing [param crest] over the boards (no higher than
## the block).
static func roll_of(thick: float, crest: float) -> Vector4:
	var d := maxf(thick - crest, 0.0)
	var r := maxf(maxf(thick, BEND_LEAST), d / (1.0 - cos(ROLL_MOST)))
	var phi := acos(clampf(1.0 - d / r, 0.0, 1.0))
	if r * phi > ROLL_REACH:
		phi = _turn_over(d / ROLL_REACH)
		r = d / (1.0 - cos(phi))
	return Vector4(phi, 0.0, r * phi, 0.0)


## The angle an arc turns through to rise [param share] of its own length (radians): a quarter turn at most.
static func _turn_over(share: float) -> float:
	var lo := 0.0
	var hi := PI * 0.5
	if share >= (1.0 - cos(hi)) / hi:
		return hi
	for i in 32:
		var mid := 0.5 * (lo + hi)
		if (1.0 - cos(mid)) / mid < share:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)


## [param roll] as far in as a book [param open] (0 shut, its leaves flat between its boards; 1 lying open).
static func opened(roll: Vector4, open: float) -> Vector4:
	return Vector4(roll.x * open, roll.y * open, roll.z, roll.w)


## [param roll] seen from the leaf's other face.
static func turned(roll: Vector4) -> Vector4:
	return Vector4(-roll.x, -roll.y, roll.z, roll.w)


## One arc of a leaf's line: on from [param p] heading [param th], [param ds] along a bend of curvature [param c].
static func _arc(p: Vector2, th: float, c: float, ds: float) -> Vector2:
	var q := 0.5 * c * ds
	return p + Vector2.from_angle(th + q) * ds * (1.0 - q * q / 6.0 if absf(q) < 1e-3 else sin(q) / q)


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


## A block in section under its top leaf, solid from it down to the board: `top` the leaf's own line from the spine to its
## outer edge, `fore` the fore-edge from the top leaf's edge down to the board - each (across from where the leaf meets the
## spine, up over the boards).
class Profile:
	extends RefCounted
	var top := PackedVector2Array()
	var fore := PackedVector2Array()


## The block [param thick] thick under a leaf rolled as [param roll], in section ([Profile]). Pure.
static func profile(roll: Vector4, thick: float) -> Profile:
	var out := Profile.new()
	var start := thick - rise(roll)
	var cuts := PackedFloat32Array()
	var whole := minf(roll.z + roll.w, 1.0)
	for i in ceili(whole / CUT):
		cuts.append(float(i) * CUT)
	cuts.append(whole)
	cuts.append(1.0)
	for c in cuts:
		out.top.append(line(c, roll) + Vector2(0.0, start))
	var edge := out.top[out.top.size() - 1]
	for j in FORE_STEPS + 1:
		var d := thick * float(j) / float(FORE_STEPS)
		out.fore.append(Vector2(edge.x + lean(roll, d), thick - d))
	return out


## How far the fore-edge of a block leans out from its top leaf's edge, [param deep] under it, under a leaf rolled as [param
## roll] (page widths): a leaf deeper in the block turns less far into the binding, and reaches that much further out.
static func lean(roll: Vector4, deep: float) -> float:
	if roll.x <= 0.0 or roll.z <= 1e-6:
		return 0.0
	return minf(roll.x, ROLL_MOST) * minf(deep, roll.z / roll.x)
