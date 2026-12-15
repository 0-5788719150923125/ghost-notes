extends "res://tests/unit_ok_case.gd"

## A bound book lying open, in section ([BoundSection]), over a chapter's thin blocks, a scripture's and a novel a third of a page
## thick, each open at its middle, off its middle and near either end:
##
##   The two pages meet: each page's roll comes up (or down) from the crest to its own block's top, flat where it arrives.
##   Control: the roll of one block off the other pair's crest does not.
##
##   Paper keeps its length: a leaf's line is as long as the distance along it says, rolled or flat, so its print is nowhere
##   stretched, and the page reaches less far out the further it turns into the binding. Control: the same line read as if it
##   lay flat (its distance across) is shorter than the paper.
##
##   The gutter is gentle: a page leaves the spine no steeper than [constant BoundSection.ROLL_MOST] wherever its roll is
##   shorter than [constant BoundSection.ROLL_REACH], never past upright, and turns no tighter than [constant
##   BoundSection.BEND_LEAST]; a book open at its middle lies almost flat across its spine. Control: a thick block's page brought
##   down to the boards is steeper.
##
##   The blocks are one: the two share the book's thickness, the crest is under the thinner block's top, and each block's
##   section runs under its page from the spine, as thick as the block where the page lies flat, its fore-edge from the page's
##   edge to the board leaning out by no more than [constant LEAN_MOST] of the block's thickness. Control: a page lying flat
##   has a square fore-edge.
##
##   A press's sizes: a block's thickness goes by its pages and its paper, and the inner margin by the page count, holding the
##   roll of a book open at its middle inside it on a press's own paper. Control: a book of ten times the pages is ten times
##   as thick.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=bound_section_unit`)

## The books: all their leaves' thickness (page widths).
const BOOKS := [0.059, 0.156, 0.33]
## How far through each lies open.
const OPEN_AT := [0.02, 0.2, 0.33, 0.5, 0.62, 0.8, 0.98]
## The least a block is (page widths).
const LEAST := 0.012
## The most a block's fore-edge leans out, as a share of its thickness.
const LEAN_MOST := 0.6


func _init() -> void:
	print("bound_section_unit")
	_meets()
	_length()
	_gentle()
	_blocks()
	_sizes()
	quit(1 if _fails > 0 else 0)


## Each book's two blocks at each opening: `[left, right]`.
func _pairs() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for total: float in BOOKS:
		for at: float in OPEN_AT:
			var grows := total - LEAST * 2.0
			out.append(Vector2(LEAST + grows * at, LEAST + grows * (1.0 - at)))
	return out


func _meets() -> void:
	var worst := 0.0
	var slope := 0.0
	for pair in _pairs():
		var crest := BoundSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BoundSection.roll_of(thick, crest)
			worst = maxf(worst, absf(crest + BoundSection.rise(roll) - thick))
			slope = maxf(slope, absf(BoundSection.heading(roll.z + roll.w, roll)))
			slope = maxf(slope, absf(BoundSection.line(1.0, roll).y - BoundSection.line(0.9, roll).y) if roll.z + roll.w < 0.9
				else 0.0)
	_ok(worst < 1e-5 and slope < 1e-5, "a page does not come from the crest onto its own block, flat (%.6f off, %.6f tilted)"
		% [worst, slope])
	var off := BoundSection.roll_of(0.2, BoundSection.crest_of(0.05, 0.06))
	_ok(absf(BoundSection.crest_of(0.2, 0.1) + BoundSection.rise(off) - 0.2) > 0.01,
		"the control is wrong - a roll off another pair's crest lands on its block")


func _length() -> void:
	var worst := 0.0
	var short := 0.0
	for pair in _pairs():
		var crest := BoundSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BoundSection.roll_of(thick, crest)
			var run := 0.0
			var steps := 2000
			for i in steps:
				run += BoundSection.line(float(i + 1) / float(steps),
					roll).distance_to(BoundSection.line(float(i) / float(steps), roll))
			worst = maxf(worst, absf(run - 1.0))
			short = maxf(short, 1.0 - BoundSection.line(1.0, roll).x)
			# (and the way back: how far along the paper a point across lies)
			for s: float in [0.01, 0.05, 0.3, 0.9]:
				worst = maxf(worst, absf(BoundSection.along(BoundSection.line(s, roll).x, roll) - s))
	_ok(worst < 1e-4, "a leaf's line is not its paper's own length (%.6f off)" % worst)
	_ok(short > 0.005, "the control is wrong - no page reaches less far across than its paper is long (%.4f)" % short)


func _gentle() -> void:
	var held := true
	var steep := 0.0
	var tight := INF
	var dip := 0.0
	for pair in _pairs():
		var crest := BoundSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BoundSection.roll_of(thick, crest)
			steep = maxf(steep, roll.x)
			held = held and roll.x >= 0.0 and roll.x <= PI * 0.5 + 1e-5 and roll.y == 0.0 and roll.w == 0.0
			held = held and (roll.x <= BoundSection.ROLL_MOST + 1e-5 or roll.z >= BoundSection.ROLL_REACH - 1e-4)
			if roll.x > 1e-6:
				tight = minf(tight, roll.z / roll.x)
			if is_equal_approx(pair.x, pair.y):
				dip = maxf(dip, (thick - crest) / thick)
	_ok(held and tight >= BoundSection.BEND_LEAST - 1e-5,
		"a page leaves the spine steeper than its roll's length asks (%.1f degrees at most), or turns in %.3f of a page"
			% [rad_to_deg(steep), tight])
	_ok(dip > 0.0 and dip < 0.1,
		"a book open at its middle does not lie almost flat across its spine (a gutter %.2f of a block deep)"
		% dip)
	_ok(BoundSection.roll_of(0.3, 0.0).x > BoundSection.ROLL_MOST + 0.3,
		"the control is wrong - a thick block's page brought down to the boards is no steeper")


func _blocks() -> void:
	var off := 0.0
	var ramp := true
	var ramps := 0
	for pair in _pairs():
		var crest := BoundSection.crest_of(pair.x, pair.y)
		off = maxf(off, maxf(crest - minf(pair.x, pair.y), 0.0))
		for thick: float in [pair.x, pair.y]:
			var roll := BoundSection.roll_of(thick, crest)
			var p := BoundSection.profile(roll, thick)
			var last := p.top.size() - 1
			off = maxf(off, maxf(absf(p.top[0].x), absf(p.top[0].y - crest)))
			off = maxf(off, absf(p.top[last].y - thick))
			for i in last:
				ramp = ramp and p.top[i + 1].x >= p.top[i].x and p.top[i + 1].y >= p.top[i].y - 1e-6
			ramp = ramp and p.fore[0].is_equal_approx(p.top[last]) and absf(p.fore[p.fore.size() - 1].y) < 1e-6
			for j in p.fore.size() - 1:
				ramp = ramp and p.fore[j + 1].x >= p.fore[j].x - 1e-6 and p.fore[j + 1].y < p.fore[j].y
			ramp = ramp and BoundSection.lean(roll, thick) <= thick * LEAN_MOST
			if roll.x > 0.2:
				ramps += 1
				ramp = ramp and p.fore[p.fore.size() - 1].x > p.fore[0].x + 1e-4
	_ok(off < 1e-5,
		"a block's section does not run from the crest at the spine, under the thinner block's top, to its own top (%.5f)"
		% off)
	_ok(ramp and ramps > 5,
		"a block's page does not rise to it, or its fore-edge does not run a little out and down to the board (%d rolled up)"
			% ramps)
	var square := BoundSection.profile(Vector4.ZERO, 0.1)
	_ok(absf(square.fore[square.fore.size() - 1].x - square.fore[0].x) < 1e-6,
		"the control is wrong - a page lying flat has a fore-edge that is no square")


func _sizes() -> void:
	var thick := BoundSection.block_thick(600, BoundSection.LEAF_CREAM, 0.1524)
	_ok(absf(thick * 0.1524 - 600.0 * 0.0025 * 0.0254) < 1e-5 and absf(BoundSection.block_thick(6000, BoundSection.LEAF_CREAM,
		0.1524) - thick * 10.0) < 1e-6, "600 cream pages are not a press's 1.5 in of spine (%.4f m)" % (thick * 0.1524))
	var held := true
	var last := 0.0
	for row: Array in BoundSection.INNER_BY_PAGES:
		var pages := int(row[0])
		var margin := BoundSection.inner_margin(pages, 0.1524)
		var half := BoundSection.block_thick(pages, BoundSection.LEAF_CREAM, 0.1524) * 0.5
		var roll := BoundSection.roll_of(half, BoundSection.crest_of(half, half))
		held = held and margin > last and roll.z + roll.w <= margin
		last = margin
	_ok(held and is_equal_approx(BoundSection.inner_margin(2000, 0.1524), last),
		"the inner margin does not grow with the page count, or a book open at its middle rolls past it")
