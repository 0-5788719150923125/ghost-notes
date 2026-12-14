extends RefCounted
class_name EscapeTime

## EscapeTime - an escape-time set (the Mandelbrot set and its kin): how many steps of `z = z^power + c` a point of the plane
## takes to leave, a point on its edge worth looking at, and that point's own orbit, all in 64-bit floats.
##
## A family is the same iteration under another fold of the plane ([constant FAMILIES]), and shaders/fractal_field.gdshader
## draws the same ones by their place in that list: the two must agree, or a point is sought on another landscape than the one
## drawn. A family `held` keeps `c` where it is told and starts from the point instead (a Julia set).
##
## A POINT IS TWO FLOATS, NEVER A Vector2: 32 bits would round away the digits that are the whole place, deep in.
##
## Test: tests/geometry/escape_time_unit.gd

## Each family, in the shader's order: `fold` the point before the power (both its parts made positive, or `mirror`, the second
## turned over), `after` the first part of the result made positive, `held` as above.
const FAMILIES := {
	"mandelbrot": {},
	"julia": {"held": true},
	"burning_ship": {"fold": true},
	"tricorn": {"mirror": true},
	"celtic": {"after": true},
	"buffalo": {"fold": true, "after": true},
}

var power := 2
## The fixed `c` of a held family.
var held_x := 0.0
var held_y := 0.0

var _held := false
var _fold := false
var _mirror := false
var _after := false
var _squared := true


func _init(family := "mandelbrot", to_power := 2) -> void:
	if not FAMILIES.has(family):
		push_error("ghost: EscapeTime - no family named '%s' (%s)" % [family, ", ".join(FAMILIES.keys())])
	var row: Dictionary = FAMILIES.get(family, {})
	_held = bool(row.get("held", false))
	_fold = bool(row.get("fold", false))
	_mirror = bool(row.get("mirror", false))
	_after = bool(row.get("after", false))
	power = maxi(2, to_power)
	_squared = power == 2 and row.is_empty()


## Whether a point's own orbit ([method orbit]) can stand for its neighbors': the plain squared set alone, which can be looked at
## far deeper than 32-bit floats tell its points apart.
func squared() -> bool:
	return _squared


## Hold `c` at [param angle] round the main cardioid, [param off] it outward. The cardioid parts the sets that are one piece from
## dust, and the ones worth seeing stand within a hair of it.
func hold_by_cardioid(angle: float, off: float) -> void:
	var c := Vector2(cos(angle), sin(angle)) * 0.5 - Vector2(cos(2.0 * angle), sin(2.0 * angle)) * 0.25
	var out := c.normalized() if c.length() > 1e-6 else Vector2.RIGHT
	held_x = c.x + out.x * off
	held_y = c.y + out.y * off


## The step at which the point leaves, or [param cap] where it has not by then.
func escape(x: float, y: float, cap: int) -> int:
	var zx := x if _held else 0.0
	var zy := y if _held else 0.0
	var cx := held_x if _held else x
	var cy := held_y if _held else y
	for i in cap:
		if _fold:
			zx = absf(zx)
			zy = absf(zy)
		elif _mirror:
			zy = -zy
		var rx := zx
		var ry := zy
		for _k in power - 1:
			var nx := rx * zx - ry * zy
			ry = rx * zy + ry * zx
			rx = nx
		if _after:
			rx = absf(rx)
		zx = rx + cx
		zy = ry + cy
		if zx * zx + zy * zy > 4.0:
			return i
	return cap


## A point on the set's edge, as [x, y], true down to a view [param finest] across: the slowest to leave of a wide scatter, then
## of a few about it in half the reach each time, until the reach is under that. A point that never leaves is inside, and is never
## taken while one that leaves is found. The steps allowed grow as it narrows, up to [param most]: near the edge every point takes
## longer, and under one cap they would all score alike.
func edge_point(dice: RandomNumberGenerator, finest: float, most := 3000) -> PackedFloat64Array:
	var x := 0.0 if _held else -0.6
	var y := 0.0
	var reach := 1.35
	var mid := x
	var best := -1
	for _i in 40:
		var px := mid + dice.randf_range(-reach, reach)
		var py := dice.randf_range(-reach, reach)
		var n := escape(px, py, 220)
		if n > best and n < 220:
			best = n
			x = px
			y = py
	var cap := 260
	while reach > finest * 0.5:
		reach *= 0.5
		cap = mini(most, cap + 60)
		var bx := x
		var by := y
		var bn := escape(x, y, cap)
		if bn >= cap:
			bn = -1
		for _i in 6:
			var a := dice.randf() * TAU
			var r := reach * sqrt(dice.randf())
			var px := x + cos(a) * r
			var py := y + sin(a) * r
			var n := escape(px, py, cap)
			if n < cap and n > bn:
				bn = n
				bx = px
				by = py
		x = bx
		y = by
	return PackedFloat64Array([x, y])


## The point's own orbit, x and y in turn from 0, up to [param most] steps or until it leaves. Only the steps need 64 bits: what
## is kept is the orbit the points about it are measured from, where a small error is a small error in them.
func orbit(x: float, y: float, most: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0])
	var zx := 0.0
	var zy := 0.0
	for _i in most - 1:
		var nx := zx * zx - zy * zy + x
		zy = 2.0 * zx * zy + y
		zx = nx
		out.append(zx)
		out.append(zy)
		if zx * zx + zy * zy > 4.0:
			break
	return out
