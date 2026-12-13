extends "res://tests/unit_ok_case.gd"

## between_leaves_unit - a flat thing kept between the pages of a book ([BetweenLeaves]): a train ticket in an atlas of twenty
## spreads.
##
## - Its page's sheet read, it lies in the left block, left of the spine; unread, in the right - where it is on the page, as far
##   down.
## - The sheets lying open, and the one a turning leaf uncovers, are no block's (control: the leaf down, it is).
## - The deeper its sheet, the lower it lies, between the block's top and its foot.
## - Shown from behind, it is mirrored across its page.
## - Both pages of a sheet are each other's other side; the cover's inside has none.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=between_leaves_unit`)

const PX := Vector2(1000, 1400)
const TICKET := Vector2(120, 60)


func _init() -> void:
	var atlas := OpenBook.new()
	atlas.spread = 10
	atlas.stack_depth = Vector4(0.05, 0.05, 0.04, 0.04)
	var at := Vector2(250, 1050)
	var unread := _lie(atlas, 25, at)       # sheet 12: the right block, its face up
	var read := _lie(atlas, 14, at)         # sheet 6: the left, its back up
	_ok(not unread.left and not unread.behind and unread.xf.origin.is_equal_approx(Vector3(0.25, unread.xf.origin.y, 0.35)),
		"unread, in the right block where it is on its page (%s)" % unread.xf.origin)
	_ok(read.left and not read.behind and absf(read.xf.origin.x + 0.75) < 1e-5, "read, in the left (%s)" % read.xf.origin)
	var behind := _lie(atlas, 26, at)
	_ok(behind.behind and absf(behind.xf.origin.x - 0.75) < 1e-5 and behind.xf.basis.x.x < 0.0,
		"from behind, mirrored across its page")
	atlas.turn_t = 0.5
	atlas.turn_to = 12
	var open := [BetweenLeaves.shut_in(atlas, 9), BetweenLeaves.shut_in(atlas, 10), BetweenLeaves.shut_in(atlas, 12)]
	atlas.turn_t = -1.0
	_ok(open == [false, false, false] and BetweenLeaves.shut_in(atlas, 12) and BetweenLeaves.shut_in(atlas, 8),
		"what is open is in no block (control: the leaf down)")
	var was := INF
	var falls := true
	for page in range(23, 39, 2):
		var y := _lie(atlas, page, at).xf.origin.y
		falls = falls and y < was and y > 0.0 and y < 0.04
		was = y
	_ok(falls, "the deeper its sheet, the lower")
	_ok(BetweenLeaves.other_side(7) == 8 and BetweenLeaves.other_side(8) == 7 and BetweenLeaves.other_side(0) == -1
		and BetweenLeaves.sheet_of(7) == BetweenLeaves.sheet_of(8), "a sheet's two pages (control: the cover's inside)")
	quit(0 if _fails == 0 else 1)


func _lie(book: OpenBook, page: int, at: Vector2) -> BetweenLeaves.Lie:
	return BetweenLeaves.lies(book, page, at, 0.2, TICKET, PX, 1.4, 20)
