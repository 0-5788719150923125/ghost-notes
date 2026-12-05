extends RefCounted
class_name BookSurface

## BookSurface - the leaves of a bound book as the surface a pen writes on ([PagePart] with `surface: book`; a pad is
## [LegalPad]): a page of the pen's plan is a spread, its canvas the two leaves side by side - the left leaf's page from x = 0 to
## [constant BookLayout.PAGE]'s width, the right leaf's on past it - in the book's page pixels.
##
## The pen's way is worked out flat, in meters ([method world]: from the spine, x right and z toward the reader, y up off the
## page), as a pad's is; [method to_world] lays that onto the book: a point onto the leaf under it, risen as the leaf rises out of
## the gutter to its page block ([method BoundBookPart.leaf_height]; past the leaf's edge, as high as its edge), and a page as
## wide as [constant W_M] meters, so a pen of a pad's size writes on it. The pen lying beside it lies on the desk. It reaches the
## bound book through the format (`the_bound_book`).
##
## Test: tests/format/notebook_check.gd.

## A leaf's width in meters (a composition book's page): what a book unit is.
const W_M := 0.19
## Where the pen waits off the leaves while one turns (px of the spread: past the right leaf's outer edge, up by its head), and
## where it lies beside the book (meters from the spine, from the leaves' middle toward the reader) pointing up the desk.
const PARK := Vector2(BookLayout.PAGE.x * 2.0 + 260.0, BookLayout.PAGE.y * 0.08)
const LIE := Vector2(W_M * 1.24, W_M * 0.3)
const LIE_TOWARD := Vector3(0.22, 0.0, -1.0)

var _format: Format
var _bound: BoundBookPart = null


func _init(f: Format) -> void:
	_format = f


## The bound book (the part that answers `the_bound_book`).
func bound() -> BoundBookPart:
	if _bound == null and _format != null:
		_bound = _format.answerer("the_bound_book") as BoundBookPart
	return _bound


## The canvas: two leaves side by side (px), and in meters.
func canvas() -> Vector2:
	return Vector2(BookLayout.PAGE.x * 2.0, BookLayout.PAGE.y)


func size_m() -> Vector2:
	return Vector2(W_M * 2.0, W_M * BookKit.PAGE_H)


func park() -> Vector2:
	return PARK


## Where the nib waits with nothing to do: over the right leaf's head (px of the spread).
func head() -> Vector2:
	return Vector2(BookLayout.PAGE.x * 1.84, HandLayout.HEADER + HandLayout.RULE * 2.0)


## Where a resting nib is kept (px of the spread): over the leaves, under the header and over the foot.
func rest_room() -> Rect2:
	return Rect2(60.0, HandLayout.HEADER, canvas().x - 130.0, BookLayout.PAGE.y - 80.0 - HandLayout.HEADER)


## When the leaves lie open, the book seen (seconds of the show).
func opened() -> float:
	var b := bound()
	return float(b.opened_by()) if b != null else 0.0


## Point [param p] of the spread (px), [param lift] meters off the page: in the flat frame, meters ([method to_world]).
func world(p: Vector2, lift: float) -> Vector3:
	var w := BookLayout.PAGE.x
	return Vector3((p.x - w) / w * W_M, lift, (p.y / w - BookKit.PAGE_H * 0.5) * W_M)


## The pen lying beside the book: its nib [param lie] meters over the desk, its top up the desk - in the flat frame, under the
## leaf's edge by as far as the desk is ([method to_world]). (One pen: [param _k] is a pad's pens' place, [method
## DeskLook.pen_rest].)
func lying(_k: int, lie: float) -> Transform3D:
	var b := bound()
	var down: float = (b.desk_height() - b.leaf_height(LIE.x / W_M, true)) * W_M if b != null else 0.0
	return Pen.frame(Vector3(LIE.x, lie + down, LIE.y), LIE_TOWARD.normalized())


## [param xf], a transform in the flat frame ([method world]), in the world: its origin on the leaf (or the desk) under it, as
## far over it as it is over the flat page, its basis a book unit to [constant W_M] meters.
func to_world(xf: Transform3D) -> Transform3D:
	var b := bound()
	if b == null or b.book.node == null:
		return xf
	var o := xf.origin
	var x := o.x / W_M
	var y: float = b.leaf_height(absf(x), x >= 0.0) + o.y / W_M
	# (a resting leaf reaches a hair past the spine, BoundBookPart.LEAF_SHADER)
	var local := Transform3D(xf.basis.scaled(Vector3.ONE / W_M), Vector3(x - signf(x) * 0.006, y, o.z / W_M))
	var book: Node3D = b.book.node
	return (book.global_transform if book.is_inside_tree() else book.transform) * local
