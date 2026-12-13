extends RefCounted
class_name OpenLeaves

## OpenLeaves - the two leaves of an open book ([OpenBook]) as the surface a pen writes on, as [Pad] is a pad's: its canvas the
## leaves side by side - the left leaf's page from x = 0 to a page's width, the right leaf's on past it - in the book's page
## pixels. How big a leaf is, where the pen waits and where it lies are a row ([constant SCHEMA], `data/leaves/`).
##
## The pen's way is worked out flat, in meters ([method world]: from the spine, x right and z toward the reader, y up off the
## page), as a pad's is; [method to_world] lays that onto the book: a point onto the leaf's paper as far along it, where the leaf
## rolls out of the gutter onto its page block ([method OpenBook.leaf_point]; past the leaf's edge, as its edge lies), and a page
## as wide as the row's `width`, so a pen of a pad's size writes on it. The pen lying beside it lies on the desk.
##
## Test: tests/world/open_leaves_unit.gd, tests/format/notebook_check.gd.

const METERS := {"type": "number", "min": -5.0, "max": 5.0}
const PAGES := {"type": "number", "min": -4.0, "max": 4.0}
const PIXELS := {"type": "number", "min": 0.0, "max": 8192.0}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is made, in a sentence."},
	"px": {"type": "list", "of": PIXELS, "required": true, "blurb": "One page's pixels, across and down."},
	"width": {"type": "number", "min": 0.01, "max": 2.0, "required": true,
		"blurb": "A leaf's width (meters): what a book unit is."},
	"park": {"type": "list", "of": PAGES, "required": true,
		"blurb": "Where the pen waits off the leaves while one turns (shares of a page, from the spread's top left)."},
	"head": {"type": "list", "of": PAGES, "required": true,
		"blurb": "Where the nib waits with nothing to do (shares of a page, from the spread's top left)."},
	"room": {"type": "list", "of": PIXELS, "required": true,
		"blurb": "How far in from the spread's left, top, right and foot a resting nib is kept (px)."},
	"lie": {"type": "list", "of": METERS, "required": true,
		"blurb": "Where the pen lies beside the book: from the spine and from the leaves' middle toward the reader (meters)."},
	"lie_toward": {"type": "list", "of": {"type": "number"}, "default": [0.22, -1.0],
		"blurb": "...and which way its top points (across, toward the reader)."}}}

## One page's pixels, and a leaf's width in meters.
var page := Vector2.ONE
var width := 1.0

var _book: OpenBook
var _park := Vector2.ZERO
var _head := Vector2.ZERO
var _room := Rect2()
var _lie := Vector2.ZERO
var _toward := Vector3.FORWARD


## The leaves of [param book] (null: laid flat, as a plan made before any book is asks) as row [param of_row] has them.
func _init(of_row: Dictionary, book: OpenBook = null) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	_book = book
	page = _two(row["px"])
	width = float(row["width"])
	_park = _two(row["park"]) * page
	_head = _two(row["head"]) * page
	var r: Array = row["room"]
	_room = Rect2(float(r[0]), float(r[1]), page.x * 2.0 - float(r[0]) - float(r[2]), page.y - float(r[1]) - float(r[3]))
	_lie = _two(row["lie"])
	var toward := _two(row["lie_toward"])
	_toward = Vector3(toward.x, 0.0, toward.y).normalized()


static func _two(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


## The canvas: two leaves side by side (px), and in meters.
func canvas() -> Vector2:
	return Vector2(page.x * 2.0, page.y)


func size_m() -> Vector2:
	return canvas() / page.x * width


func park() -> Vector2:
	return _park


## Where the nib waits with nothing to do (px of the spread).
func head() -> Vector2:
	return _head


## Where a resting nib is kept (px of the spread): over the leaves, under the header and over the foot.
func rest_room() -> Rect2:
	return _room


## When the leaves lie open, the book seen (seconds of the show).
func opened() -> float:
	return float(_book.opened_by.call()) if _book != null and _book.opened_by.is_valid() else 0.0


## Point [param p] of the spread (px), [param lift] meters off the page: in the flat frame, meters ([method to_world]).
func world(p: Vector2, lift: float) -> Vector3:
	return Vector3((p.x - page.x) / page.x * width, lift, (p.y - page.y * 0.5) / page.x * width)


## The pen lying beside the book: its nib [param lie] meters over the desk, its top the way the row has it - in the flat frame,
## under the leaf's edge by as far as the desk is ([method to_world]). (One pen: [param _k] is a pad's pens' place, [method
## DressedTop.lying].)
func lying(_k: int, lie: float) -> Transform3D:
	var down: float = (_book.desk_y - _book.leaf_point(_lie.x / width, true).y) * width if _book != null else 0.0
	return Pen.frame(Vector3(_lie.x, lie + down, _lie.y), _toward)


## [param xf], a transform in the flat frame ([method world]), in the world: its origin on the leaf (or the desk) under it, as
## far over it as it is over the flat page, its basis a book unit to the leaf's width.
func to_world(xf: Transform3D) -> Transform3D:
	if _book == null or _book.node == null:
		return xf
	var o := xf.origin
	var x := o.x / width
	var on := _book.leaf_point(absf(x), x >= 0.0)
	var local := Transform3D(xf.basis.scaled(Vector3.ONE / width), Vector3(signf(x) * on.x, on.y + o.y / width, o.z / width))
	return (_book.node.global_transform if _book.node.is_inside_tree() else _book.node.transform) * local
