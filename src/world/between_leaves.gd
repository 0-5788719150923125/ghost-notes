extends RefCounted
class_name BetweenLeaves

## BetweenLeaves - where a flat thing fixed to one page of a closed stretch of a book lies: in the block its sheet is in, at that
## sheet's height, so the block hides all of it but what stands past its edge - a clip, a ribbon, a pressed flower, a ticket kept
## between pages. Sheet k is pages 2k + 1 and 2k + 2 (page 0 is the cover's inside); read sheets lie in the left block showing
## their back, unread ones in the right showing their face.
##
## A page is measured in its own pixels, y down; the book in its units, a page's width one ([OpenBook]).
##
## Pure. Test: tests/world/between_leaves_unit.gd.

## Where it lies: in the left block or the right, seen from the other side of its sheet, and placed there - its own x and length
## the first two axes, up off the block the third, for a unit quad facing +Z.
class Lie extends RefCounted:
	var left := false
	var behind := false
	var xf := Transform3D.IDENTITY


## The page on the other side of page [param page]'s sheet; -1 for the cover's inside, which has none.
static func other_side(page: int) -> int:
	if page < 1:
		return -1
	return page + 1 if page % 2 == 1 else page - 1


## Which sheet page [param page] is on.
static func sheet_of(page: int) -> int:
	return (page - 1) / 2


## Whether sheet [param sheet] of [param book] lies in a block, under what is open: not one of the two lying open, nor the one a
## turning leaf uncovers.
static func shut_in(book: OpenBook, sheet: int) -> bool:
	return sheet != book.spread - 1 and sheet != book.spread and (book.turn_t < 0.0 or sheet != book.turn_to)


## Where a thing on page [param page] lies in [param book], a book of [param spreads] spreads: its middle at [param at] on the
## page, turned by [param angle], [param size] big, on a page [param px] big and [param tall] units tall.
static func lies(book: OpenBook, page: int, at: Vector2, angle: float, size: Vector2, px: Vector2, tall: float,
	spreads: int) -> Lie:
	var out := Lie.new()
	var sheet := sheet_of(page)
	out.left = sheet < book.spread
	out.behind = (sheet * 2 + 2 if out.left else sheet * 2 + 1) != page
	var across := Vector2.from_angle(angle)
	var along := Vector2(-across.y, across.x)
	if out.behind:
		at.x = px.x - at.x
		across.x = -across.x
		along.x = -along.x
	var k := 1.0 / px.x
	var x := at.x * k - 1.0 if out.left else at.x * k
	var many := maxi(1, book.spread - 1) if out.left else maxi(1, spreads - book.spread - 1)
	var deep := float(book.spread - 1 - sheet if out.left else sheet - book.spread) / float(many)
	var top := book.stack_depth.x if out.left else book.stack_depth.z
	var thick := book.stack_depth.y if out.left else book.stack_depth.w
	var y := top - clampf(deep, 0.0, 1.0) * (thick - 0.002) - 0.001
	out.xf = Transform3D(Basis(Vector3(across.x, 0.0, across.y) * size.x * k, -Vector3(along.x, 0.0, along.y) * size.y * k,
		Vector3(0.0, 0.001, 0.0)), Vector3(x, y, (at.y / px.y - 0.5) * tall))
	return out
