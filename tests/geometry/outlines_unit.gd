extends "res://tests/unit_ok_case.gd"

## outlines_unit - the shapes a flat thing is cut or ruled in ([Outlines]), with no tree:
##
## - every shape stands inside its box, touches all four of its sides, can be drawn filled, and grown by 10 each of its sides is
##   10 further out (control: scaled to the same width instead, its ends are not);
## - a rectangle has four corners, an arch six of which four turn out, an oval none; cut, a rectangle has eight sides, an oval as
##   many as it had;
## - walked by its length, a way comes round to where it began, its inward side the middle's, and begins where it is told.
##
##     a unit of tests/geometry/geometry_units_check.gd (`-- --only=outlines_unit`)


func _init() -> void:
	var box := Rect2(20, 30, 200, 320)
	var off := PackedStringArray()
	var stretched := 0.0
	for shape: String in Outlines.SHAPES:
		var pts := Outlines.of(shape, box)
		var held := _box(pts)
		var grown := _box(Outlines.of(shape, box, 10.0))
		var want := held.grow(10.0)
		if not held.is_equal_approx(box) or not Outlines.drawable(pts) or grown.position.distance_to(want.position) > 2.1 \
			or grown.end.distance_to(want.end) > 2.1:
			off.append("%s %s grown %s" % [shape, held, grown])
		stretched = maxf(stretched, absf(held.size.y * want.size.x / held.size.x - want.size.y))
	_ok(off.is_empty() and stretched > 5.0,
		"every shape fills its box, and grown is that much further out all round (%s; control, scaled, %.1f off)"
		% [", ".join(off), stretched])
	var arch := Outlines.of("arch", box)
	_ok(Outlines.corners(Outlines.of("rect", box)).size() == 4 and Outlines.corners(arch).size() == 4
		and Outlines.corners(Outlines.of("oval", box)).is_empty(),
		"a rectangle and an arch turn out sharply at four corners, an oval at none (%d on the arch)"
			% Outlines.corners(arch).size())
	_ok(Outlines.clipped(Outlines.of("rect", box), 20.0).size() == 8 and Outlines.clipped(arch, 20.0) == arch,
		"a rectangle's corners are cut, another shape's are not")
	var way := Outlines.Way.round_of(Outlines.of("rect", box), Vector2(120, 0))
	var a := way.at(0.0)
	var b := way.at(way.length)
	_ok(absf(way.length - 1040.0) < 0.01 and a.origin.is_equal_approx(Vector2(120, 30)) and b.origin.is_equal_approx(a.origin)
		and a.y.is_equal_approx(Vector2.DOWN)
		and way.at(way.length * 0.5).y.is_equal_approx(Vector2.UP),
			"a way begins where it is told, comes round, and knows which side is in (%s)" % a)
	print("outlines_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _box(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r
