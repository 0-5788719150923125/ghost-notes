extends "res://tests/unit_ok_case.gd"

## drawn_out_unit - how a flat thing comes out of a hollow one, is put back, is looked at there and is carried past it
## ([DrawnOut]), with no tree, on letters in a tin:
##
## - one taken out, and one put back, goes over the rim and never through a wall, its way begun and ended where it should be (the
##   control: straight from its place to the hand, it goes through);
## - one laid down past the tin is lifted over it, and down as it lands (the control: the arc alone is not enough), and laid clear
##   of it keeps the arc;
## - one on edge is looked at leaned to the eye, part of the way up, less where the picture's top would cut it; one lying is
##   turned over clear of every other, and both go back where they were;
## - with nothing kept, only the arc is left.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=drawn_out_unit`)

const LETTER := Vector2(0.11, 0.22)
const THICK := 0.0008
const ROW := {"label": "Letters", "blurb": "Letters kept in a tin.", "looked_at": 3,
	"open": {"file": {"pitch": 0.002, "fills": 0.4, "leans": 3}, "rise": 0.0004},
	"lidded": {"file": {}}, "piles": {"full": 0.5}, "handled": {"arc": 0.04, "looks": [4, 2]}}
const FOV := 40.0


func _init() -> void:
	var eye := Transform3D.IDENTITY.translated(Vector3(0.0, 0.9, 1.1)).looking_at(Vector3(0.0, 0.1, 0.0))
	var hand := Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.1, 0.6, 0.6))
	var stand := Basis(Vector3(1, 0, 0), PI * 0.5)
	var tall := _kept(Vector3(0.14, 0.2, 0.3), "upright", stand)
	var low := _kept(Vector3(0.4, 0.06, 0.5), "piles", stand)
	for out: DrawnOut in [tall, low]:
		var at := out.kept.taken[0]
		var way := func(f: float) -> Transform3D:
			return _gone(out, "pulled", f, at, hand, at)
		var back := func(f: float) -> Transform3D: return _gone(out, "let_in", f, hand, at, at)
		_ok(way.call(0.0).is_equal_approx(at) and way.call(1.0).is_equal_approx(hand) and _through(out, way) == 0,
			"%s: one taken out goes over the rim (%d steps through a wall)" % [out.kept.way, _through(out, way)])
		_ok(back.call(0.0).is_equal_approx(hand) and back.call(1.0).is_equal_approx(at) and _through(out, back) == 0,
			"%s: one put back goes over the rim (%d steps)" % [out.kept.way, _through(out, back)])
		var straight := func(f: float) -> Transform3D: return at.interpolate_with(hand, f)
		_ok(_through(out, straight) > 0, "%s: control: straight to the hand it goes through the wall" % out.kept.way)

	var lies := Transform3D(Basis.IDENTITY, Vector3(0.0, THICK, -0.4))
	var past := func(f: float) -> Transform3D:
		var xf := hand.interpolate_with(lies, f)
		xf.origin.y += tall.arc(hand, lies, f)
		return xf
	var alone := func(f: float) -> Transform3D:
		var xf := hand.interpolate_with(lies, f)
		xf.origin.y += sin(PI * f) * 0.04
		return xf
	_ok(_through(tall, past) == 0 and is_zero_approx(tall.arc(hand, lies, 1.0)),
		"laid down past the tin it is lifted over it, and lands")
	_ok(_through(tall, alone) > 0, "control: the arc alone takes it through the tin")
	_ok(is_equal_approx(tall.arc(hand, Transform3D(Basis.IDENTITY, Vector3(0.6, 0.0, 0.4)), 0.5), 0.04),
		"laid clear of it, it keeps the arc")
	var bare := DrawnOut.new(tall.handled)
	_ok(is_equal_approx(bare.arc(hand, lies, 0.5), 0.04), "with nothing kept, only the arc is left")

	_ok(tall.looks() == 4 and low.looks() == 2, "a search looks at more on edge than lying")
	for out: DrawnOut in [tall, low]:
		for which in out.looks():
			var seat := out.seat(which)
			var up := out.looked_at(which, 0.5, eye, FOV)
			_ok(out.looked_at(which, 0.0, eye, FOV).is_equal_approx(seat)
				and out.looked_at(which, 1.0, eye, FOV).is_equal_approx(seat)
				and up.origin.y > seat.origin.y + 0.03, "%s: one looked at comes up and goes back (%.0f mm)" % [out.kept.way,
				(up.origin.y - seat.origin.y) * 1000.0])
			var to_eye := (eye.origin - up.origin).normalized()
			var was := seat.basis.y.dot(to_eye)
			_ok(absf(up.basis.y.dot(to_eye)) > absf(was) if out == tall else (up.basis.y.dot(to_eye) < -0.5 and was > 0.0),
				"...turned to the eye (%.2f, from %.2f)" % [up.basis.y.dot(to_eye), was])
	var n := tall.seat(0)
	var rise := tall.rise_of(n, Vector3.UP, LETTER.y, Vector3.LEFT, eye, FOV)
	var by_top := tall.rise_of(n.translated(Vector3(0.0, 0.32, 0.0)), Vector3.UP, LETTER.y, Vector3.LEFT, eye, FOV)
	_ok(rise > by_top and by_top >= 0.4, "near the picture's top it is drawn up less (%.2f, %.2f)" % [by_top, rise])
	print("drawn_out_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _kept(size: Vector3, way: String, stand: Basis) -> DrawnOut:
	var room := AABB(Vector3(-size.x * 0.5, 0.002, -size.z * 0.5), size)
	var stock := Stocked.new(ROW, room, LETTER, THICK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var backs := PackedByteArray([0, 1, 0])
	return DrawnOut.around(stock, stock.kept(way, stock.wanted(way, 3), backs, stand, rng), room.grow(0.002), 1)


## How many of 80 steps of [param way] (0 to 1 -> where it is) have a corner inside a wall: under the rim and not inside the tin.
func _through(out: DrawnOut, way: Callable) -> int:
	var n := 0
	var hollow := out.stock.inner.grow(0.0006)
	hollow.size.y += 1.0
	for s in 81:
		var xf: Transform3D = way.call(float(s) / 80.0)
		for e in 21:
			# along the letter's two long sides, so a wall between its corners is found
			for side: float in [-0.5, 0.5]:
				var p := xf * Vector3(LETTER.x * side, 0.0, LETTER.y * (float(e) / 20.0 - 0.5))
				var walls := out.world.grow(-0.0005).has_point(p) and not hollow.has_point(p)
				if walls:
					n += 1
	return n


## One [param f] of the way [param way] (data/ways/) between [param from] and [param to], kept at [param at].
static func _gone(out: DrawnOut, way: String, f: float, from: Transform3D, to: Transform3D, at: Transform3D) -> Transform3D:
	var w := CarryWays.way(way)
	var places := func(on: String) -> Transform3D: return out.over(at) if on == "over" else (to if on == "to" else from)
	return CarryWays.keyed(w, f * w.secs, places, out.arced if way == "let_in" else Callable())
