extends "res://tests/unit_ok_case.gd"

## wire_clip_unit - a clip of bent wire gripping a sheet ([WireClip]): a giant one, three times as wide for its length.
##
## - Only its bend stands past the sheet's edge, from either side, and no further than the edge is the wire brought back over the
##   sheet's face (control: the whole wire, not cut there, comes back over it).
## - The back shows the big loop, as wide as the row says and all its length; the front the small one, inside it and short of it.
## - Where it reaches is its length in from its bend, whichever way it is turned.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=wire_clip_unit`)

const GIANT := {"long": 300.0, "half": 80.0, "gap": 30.0, "past": 40.0}


func _init() -> void:
	var giant := WireClip.new(GIANT)
	var front := _box(giant.path(false))
	var back := _box(giant.path(true))
	_ok(absf(front.position.y) < 0.5 and absf(back.position.y) < 0.5, "its bend is past the edge (%.1f, %.1f)"
		% [front.position.y, back.position.y])
	_ok(absf(back.size.x - 160.0) < 1.0 and absf(back.end.y - 300.0) < 0.5, "from behind, its big loop (%s)" % back)
	_ok(front.size.x < back.size.x and front.end.y < 300.0 * 0.85 and front.end.y > 150.0,
		"in front, the small one inside it (%s)" % front)
	var ends := giant.path(false)
	var cut := absf(ends[-1].y - 40.0)
	var begins := absf(giant.path(true)[0].y - 40.0)
	_ok(cut < 0.01 and begins < 0.01, "the wire goes round the edge there, never back over the face (%.2f, %.2f)" % [cut, begins])
	_ok(300.0 - giant._whole(false)[-1].y > 41.0, "control: the whole wire comes back over it")
	_ok(giant.reaches(Vector2(10, 20), PI * 0.5).distance_to(Vector2(-290, 20)) < 0.01 and giant.reaches(Vector2(10, 20), 0.0)
		.distance_to(Vector2(10, 320)) < 0.01, "it reaches its length in from its bend")
	quit(0 if _fails == 0 else 1)


func _box(wire: PackedVector2Array) -> Rect2:
	var out := Rect2(wire[0], Vector2.ZERO)
	for p in wire:
		out = out.expand(p)
	return out
