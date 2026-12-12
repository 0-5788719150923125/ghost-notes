extends "res://tests/unit_ok_case.gd"

## A bound book lying open, in section ([BookSection]), over a chapter's thin blocks, a scripture's and a novel a third of a page
## thick, each open at its middle, off its middle and near either end:
##
##   The two pages meet: each page's roll comes up (or down) from the crest to its own block's top, flat where it arrives.
##   Control: the roll of one block off the other pair's crest does not.
##
##   Paper keeps its length: a leaf's line is as long as the distance along it says, rolled or flat, so its print is nowhere
##   stretched, and the page reaches less far out the further it turns into the binding. Control: the same line read as if it
##   lay flat (its distance across) is shorter than the paper.
##
##   The gutter is never a crease: a page leaves the spine no steeper than [constant BookSection.ROLL_MOST], falls from it no
##   steeper than [constant BookSection.DRAPE_MOST], and turns no tighter than [constant BookSection.BEND_LEAST]. Control: the
##   thicker block's page brought down to the boards (no hollow under the spine) is steeper.
##
##   A page lies on its block: the block's section is under its page everywhere and over the boards, as thick as the block
##   where the page lies flat, and its fore-edge runs from the page's edge to the board, further out the deeper the leaf where
##   the page rolled up. Control: a page lying flat has a square fore-edge.
##
##   A press's sizes: a block's thickness goes by its pages and its paper, and the inner margin by the page count, holding the
##   roll of a book open at its middle inside it on a press's own paper. Control: a book of ten times the pages is ten times
##   as thick.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=book_section_unit`)

## The books: all their leaves' thickness (page widths).
const BOOKS := [0.059, 0.156, 0.33]
## How far through each lies open.
const OPEN_AT := [0.02, 0.2, 0.33, 0.5, 0.62, 0.8, 0.98]
## The least a block is (page widths).
const LEAST := 0.012


func _init() -> void:
	print("book_section_unit")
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
		var crest := BookSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BookSection.roll_of(thick, crest)
			worst = maxf(worst, absf(crest + BookSection.rise(roll) - thick))
			slope = maxf(slope, absf(BookSection.heading(roll.z + roll.w, roll)))
			slope = maxf(slope, absf(BookSection.line(1.0, roll).y - BookSection.line(0.9, roll).y) if roll.z + roll.w < 0.9
				else 0.0)
	_ok(worst < 1e-5 and slope < 1e-5, "a page does not come from the crest onto its own block, flat (%.6f off, %.6f tilted)"
		% [worst, slope])
	var off := BookSection.roll_of(0.2, BookSection.crest_of(0.05, 0.06))
	_ok(absf(BookSection.crest_of(0.2, 0.1) + BookSection.rise(off) - 0.2) > 0.01,
		"the control is wrong - a roll off another pair's crest lands on its block")


func _length() -> void:
	var worst := 0.0
	var short := 0.0
	for pair in _pairs():
		var crest := BookSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BookSection.roll_of(thick, crest)
			var run := 0.0
			var steps := 2000
			for i in steps:
				run += BookSection.line(float(i + 1) / float(steps),
					roll).distance_to(BookSection.line(float(i) / float(steps), roll))
			worst = maxf(worst, absf(run - 1.0))
			short = maxf(short, 1.0 - BookSection.line(1.0, roll).x)
			# (and the way back: how far along the paper a point across lies)
			for s: float in [0.01, 0.05, 0.3, 0.9]:
				worst = maxf(worst, absf(BookSection.along(BookSection.line(s, roll).x, roll) - s))
	_ok(worst < 1e-4, "a leaf's line is not its paper's own length (%.6f off)" % worst)
	_ok(short > 0.03, "the control is wrong - no page reaches less far across than its paper is long (%.4f)" % short)


func _gentle() -> void:
	var steep := 0.0
	var falls := 0.0
	var tight := INF
	for pair in _pairs():
		var crest := BookSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BookSection.roll_of(thick, crest)
			steep = maxf(steep, roll.x)
			falls = maxf(falls, -roll.y)
			for seg: Vector2 in [Vector2(roll.z, roll.y - roll.x), Vector2(roll.w, roll.y)]:
				if absf(seg.y) > 1e-6:
					tight = minf(tight, seg.x / absf(seg.y))
	_ok(steep <= BookSection.ROLL_MOST + 1e-5 and falls <= BookSection.DRAPE_MOST + 1e-5 and tight >= BookSection.BEND_LEAST
		- 1e-5,
		"a page leaves the spine at %.1f degrees, falls at %.1f, or turns in %.3f of a page" % [rad_to_deg(steep),
			rad_to_deg(falls), tight])
	_ok(BookSection.roll_of(0.3, 0.0).x > BookSection.ROLL_MOST + 0.3,
		"the control is wrong - a thick block's page brought down to the boards is no steeper")


func _blocks() -> void:
	var over := 0.0
	var thin := 0.0
	var ramp := true
	var ramps := 0
	for pair in _pairs():
		var crest := BookSection.crest_of(pair.x, pair.y)
		for thick: float in [pair.x, pair.y]:
			var roll := BookSection.roll_of(thick, crest)
			var p := BookSection.profile(roll, thick)
			for i in p.top.size():
				over = maxf(over, maxf(p.under[i].y - p.top[i].y, -p.under[i].y))
			var last := p.top.size() - 1
			thin = maxf(thin, absf(p.top[last].y - p.under[last].y - thick))
			ramp = ramp and p.fore[0].is_equal_approx(p.top[last]) and absf(p.fore[p.fore.size() - 1].y) < 1e-6
			for j in p.fore.size() - 1:
				ramp = ramp and p.fore[j + 1].x >= p.fore[j].x - 1e-6 and p.fore[j + 1].y < p.fore[j].y
			if roll.x > 0.2:
				ramps += 1
				ramp = ramp and p.fore[p.fore.size() - 1].x > p.fore[0].x + 0.01
	_ok(over < 1e-5 and thin < 1e-5,
		"a block does not lie under its page and over the boards, whole where the page is flat (%.5f, %.5f)"
		% [over, thin])
	_ok(ramp and ramps > 5, "a block's fore-edge does not run from its page's edge out and down to the board (%d rolled up)"
		% ramps)
	var square := BookSection.profile(Vector4.ZERO, 0.1)
	_ok(absf(square.fore[square.fore.size() - 1].x - square.fore[0].x) < 1e-6,
		"the control is wrong - a page lying flat has a fore-edge that is no square")


func _sizes() -> void:
	var thick := BookSection.block_thick(600, BookSection.LEAF_CREAM, 0.1524)
	_ok(absf(thick * 0.1524 - 600.0 * 0.0025 * 0.0254) < 1e-5 and absf(BookSection.block_thick(6000, BookSection.LEAF_CREAM,
		0.1524) - thick * 10.0) < 1e-6, "600 cream pages are not a press's 1.5 in of spine (%.4f m)" % (thick * 0.1524))
	var held := true
	var last := 0.0
	for row: Array in BookSection.INNER_BY_PAGES:
		var pages := int(row[0])
		var margin := BookSection.inner_margin(pages, 0.1524)
		var half := BookSection.block_thick(pages, BookSection.LEAF_CREAM, 0.1524) * 0.5
		var roll := BookSection.roll_of(half, BookSection.crest_of(half, half))
		held = held and margin > last and roll.z + roll.w <= margin
		last = margin
	_ok(held and is_equal_approx(BookSection.inner_margin(2000, 0.1524), last),
		"the inner margin does not grow with the page count, or a book open at its middle rolls past it")
