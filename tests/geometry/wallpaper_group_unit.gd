extends "res://tests/unit_ok_case.gd"

## The seventeen symmetries of a plane (src/geometry/wallpaper_group.gd):
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=wallpaper_group_unit`)
##
## - Each has as many copies to a cell as that symmetry has.
## - Each maps its own pattern onto itself: any copy moved by any other is a copy again, a whole number of cells away. Control:
##   the same copies with one turned a little are not closed.
## - The cells found cover the frame: every point of it is in one. Control: over half the frame they do not.

const ORDERS := {"p1": 1, "p2": 2, "pm": 2, "pg": 2, "cm": 4, "pmm": 4, "pmg": 4, "pgg": 4, "cmm": 8, "p4": 4, "p4m": 8,
	"p4g": 8, "p3": 3, "p3m1": 6, "p31m": 6, "p6": 6, "p6m": 12}


func _init() -> void:
	_ok(WallpaperGroup.GROUPS.keys().all(func(k: Variant) -> bool: return ORDERS.has(k)) and ORDERS.size() == 17, "there are seventeen")
	var wrong := PackedStringArray()
	var open := PackedStringArray()
	for name: String in ORDERS:
		var g := WallpaperGroup.make(name, 50.0, 1.2, 70.0)
		if g.order() != int(ORDERS[name]):
			wrong.append("%s %d" % [name, g.order()])
		if not _closed(g):
			open.append(name)
	_ok(wrong.is_empty(), "each has its own number of copies to a cell (%s)" % ", ".join(wrong))
	_ok(open.is_empty(), "each maps its pattern onto itself (%s)" % ", ".join(open))
	var bent := WallpaperGroup.make("p4", 50.0)
	bent.cosets[1].xf = bent.cosets[1].xf.rotated(0.1)
	_ok(not _closed(bent), "control: one copy turned a little, it does not")
	var sheared := WallpaperGroup.make("p1", 50.0, 1.2, 60.0)
	_ok(_covers(sheared, Vector2(300, 200), Vector2(300, 200)), "the cells found cover the frame")
	_ok(not _covers(sheared, Vector2(150, 100), Vector2(300, 200)), "control: those for half of it do not")
	print("wallpaper_group_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Whether every copy moved by every other is one of them again, whole cells away.
func _closed(g: WallpaperGroup) -> bool:
	var at := Transform2D(g.a1, g.a2, Vector2.ZERO).affine_inverse()
	for a in g.cosets:
		for b in g.cosets:
			var both := a.xf * b.xf
			if not g.cosets.any(func(c: WallpaperGroup.Coset) -> bool:
					var off := at * (both.origin - c.xf.origin)
					return both.x.distance_to(c.xf.x) < 0.001 and both.y.distance_to(c.xf.y) < 0.001 \
						and off.distance_to(off.round()) < 0.001 and c.flip == (a.flip != b.flip)):
				return false
	return true


func _covers(g: WallpaperGroup, asked: Vector2, frame: Vector2) -> bool:
	var held := {}
	for o in g.cell_offsets(asked, 0.0):
		held[Vector2i((Transform2D(g.a1, g.a2, Vector2.ZERO).affine_inverse() * o).round())] = true
	var at := Transform2D(g.a1, g.a2, Vector2.ZERO).affine_inverse()
	for i in 21:
		for j in 21:
			# Inside its cell and not on its side, where either of two would do.
			var p := at * (Vector2(i / 10.0 - 1.0, j / 10.0 - 1.0) * (frame - Vector2(90, 60)))
			if not held.has(Vector2i(p.floor())):
				return false
	return true
