extends RefCounted
class_name Gathered

## Gathered - where what grows is gathered: hearts strewn about a land, smaller gatherings round each, thickest near it, and open
## ground between, their edges ragged (a cluster process of two generations). One field is asked by all that stands on a land, so
## they agree: the rows of a distribution by their laws ([constant Distribution.HANDED] `gather`, `stand`), and the ground's paint
## and its undergrowth by shaders/gathered.gdshaderinc, which is this in the shader's words. A change here is made there too.
##
## Test: tests/geometry/gathered_unit.gd.

const SALT := 7001
## How far apart hearts are where a land does not say (cm).
const SIZE := 90.0
## How far a place strays from the middle of its own cell.
const STRAY := 0.85


## How thick it is gathered at [param p] (cm) where hearts are about [param size] cm apart, and whose it is: x 0 on open ground to
## 1 in the thick of it, y a number 0 to 1 that all gathered round one heart shares.
static func at(p: Vector2, size: float) -> Vector2:
	var q := p / maxf(size, 0.01)
	q += Vector2(_noise(q * 3.1, SALT + 20) - 0.5, _noise(q * 3.1, SALT + 22) - 0.5) * 0.5 \
		+ Vector2(_noise(q * 9.7, SALT + 21) - 0.5, _noise(q * 9.7, SALT + 23) - 0.5) * 0.2
	var heart := _near(q, SALT, 0.75, 0.4, 1.05)
	if heart.x <= 0.0:
		return heart
	var part := _near(q * 3.3, SALT + 8, 0.6, 0.4, 1.2)
	return Vector2(smoothstep(0.0, 0.75, heart.x * 0.9 + part.x * 0.75 * smoothstep(0.0, 0.3, heart.x) - 0.12), heart.y)


# How near [param q] is to the nearest of the places strewn one to a cell, [param share] of them there, each [param least] to
# [param most] cells across: 1 at its middle, 0 from its edge on; and that one's number.
static func _near(q: Vector2, salt: int, share: float, least: float, most: float) -> Vector2:
	var cx := floori(q.x)
	var cy := floori(q.y)
	var out := Vector2.ZERO
	for j in range(cy - 1, cy + 2):
		for i in range(cx - 1, cx + 2):
			if WholeHash.cell(i, j, salt) >= share:
				continue
			var off := q - Vector2(float(i) + 0.5 + (WholeHash.cell(i, j, salt + 1) - 0.5) * STRAY,
				float(j) + 0.5 + (WholeHash.cell(i, j, salt + 2) - 0.5) * STRAY)
			var big := WholeHash.cell(i, j, salt + 3)
			var n := 1.0 - off.length() / lerpf(least, most, big * big)
			if n > out.x:
				out = Vector2(n, WholeHash.cell(i, j, salt + 4))
	return out


# The shader's `lnoise`.
static func _noise(p: Vector2, salt: int) -> float:
	var x := floori(p.x)
	var y := floori(p.y)
	var f := p - Vector2(x, y)
	var u := f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	return lerpf(lerpf(WholeHash.cell(x, y, salt), WholeHash.cell(x + 1, y, salt), u.x),
		lerpf(WholeHash.cell(x, y + 1, salt), WholeHash.cell(x + 1, y + 1, salt), u.x), u.y)
