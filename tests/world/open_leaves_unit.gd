extends "res://tests/unit_ok_case.gd"

## open_leaves_unit - an open book's leaves as what a pen writes on ([OpenLeaves]), on a hymnal: small, its pages nearly square,
## lying open at the middle of a thick block. No renderer.
##
## - Its spread is as wide and deep as its own row says (control: a composition book's is not), the pen parked past it.
## - A point of the spread laid on the book lies on the leaf's paper, risen out of the gutter (control: laid flat it does not), as
##   far over it as it was held, on its own side of the spine.
## - The pen set down lies on the desk, under the leaves.
## - With no book under it the spread is flat where it is.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=open_leaves_unit`)

const HYMNAL := {"label": "Hymnal", "blurb": "A thick little book of hymns.", "px": [800.0, 900.0], "width": 0.12,
	"park": [2.4, 0.5], "head": [0.1, 0.1], "room": [20.0, 40.0, 20.0, 30.0], "lie": [0.2, 0.02], "lie_toward": [1.0, 0.0]}


func _init() -> void:
	_ok(Schema.problems(HYMNAL, OpenLeaves.SCHEMA, "row").is_empty(), "the hymnal's row reads")
	var book := OpenBook.new()
	book.node = Node3D.new()
	book.node.transform = Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 0.12), Vector3(0.3, 0.8, -0.2))
	book.desk_y = -0.3
	book.spine_r = -0.1
	book.spine_l = -0.12
	var bend := Vector4(0.5, 0.2, 0.0, 0.0)
	book.roll_l = bend
	book.roll_r = bend
	var on := OpenLeaves.new(HYMNAL, book)
	var other := OpenLeaves.new(Data.read("leaves", "composition"))
	_ok(on.canvas() == Vector2(1600.0, 900.0) and on.size_m().is_equal_approx(Vector2(0.24, 0.135)) and on.park().x > 1600.0
		and on.rest_room() == Rect2(20.0, 40.0, 1560.0, 830.0) and not other.size_m().is_equal_approx(on.size_m()),
		"its spread is its row's (control: a composition book's is another)")
	var worst := 0.0
	var flat := 0.0
	var sides := true
	for x: float in [40.0, 500.0, 780.0, 820.0, 1200.0, 1590.0]:
		var at := on.to_world(Transform3D(Basis.IDENTITY, on.world(Vector2(x, 300.0), 0.006)))
		var local := book.node.transform.affine_inverse() * at.origin
		var paper := book.leaf_point(absf(x - 800.0) / 800.0, x >= 800.0)
		worst = maxf(worst, absf(local.y - paper.y - 0.05) + absf(absf(local.x) - paper.x))
		flat = maxf(flat, absf(paper.y))
		sides = sides and (local.x >= 0.0) == (x >= 800.0)
	_ok(worst < 1e-4 and sides and flat > 0.05,
		"what is laid on a leaf is on its paper, on its side of the spine (%.6f off; control: %.2f from flat)"
		% [worst, flat])
	var pen := on.to_world(on.lying(0, 0.004))
	var down := (book.node.transform.affine_inverse() * pen.origin).y
	_ok(absf(down - (book.desk_y + 0.004 / 0.12)) < 1e-4 and down < book.leaf_point(0.5, true).y,
		"the pen lies on the desk (%.3f)" % down)
	_ok(other.to_world(Transform3D(Basis.IDENTITY, other.world(Vector2(1100.0, 825.0), 0.0))).origin.is_zero_approx(),
		"with no book under it the middle of the spread is the middle of the world")
	book.node.free()
	print("open_leaves_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
