extends RefCounted
class_name Tiles

## Tiles - a land cut into square tiles round the middle one, each [constant ACROSS] centimeters across: which tile a place is in,
## how many tiles out it lies (its ring: 0 the middle tile, 1 the eight round it, and so on), what is drawn together far off, and
## the points and the parcels of a pattern that runs over all of them.
##
## NOTHING REPEATS FROM TILE TO TILE AND NOTHING ENDS AT A TILE'S EDGE: a pattern is a function of where a place is in the world -
## a lattice with each of its cells moved by its own number - never of where it is in its tile, so a wood, a patchwork of fields
## or a range of hills runs across every edge, and a tile is only what is placed, drawn and left out together.
##
## FAR TILES HOLD FEWER, LARGER THINGS ([method kept]): each of a pattern's points has a number of its own, and only those under
## the share its distance keeps are made, each wider to cover what the ones left out did.
##
## Pure. Test: tests/geometry/tiles_unit.gd.

## How wide a tile is (cm).
const ACROSS := 250.0
## The most tiles out from the middle a land goes.
const MOST := 24
## How far a lattice's point strays from the middle of its cell, a share of the cell, and how much wider than the spacing asked a
## cell is: two points stand about a spacing apart, never in rows.
const STRAY := 0.62
const CELL := 1.12
## How far a parcel's middle strays from its cell's (shaders/land.gdshader reads the same).
const PARCEL_STRAY := 0.7


## The tile [param p] (cm) is in, the middle one 0, 0.
static func of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / ACROSS + 0.5), floori(p.y / ACROSS + 0.5))


## How many tiles out from the middle one [param p] (cm) is.
static func ring(p: Vector2) -> int:
	var t := of(p)
	return maxi(absi(t.x), absi(t.y))


## How far from the middle (cm) a land of [param rings] tiles out reaches to each side.
static func reach(rings: int) -> float:
	return (float(rings) + 0.5) * ACROSS


## What the place [param p] is drawn together with: its tile near the middle, and squares of 2, 4 or 8 tiles farther out, as
## [param chunks] says (each `{from, across}`: from how many tiles out, how many tiles to a side). `Vector3i(x, z, across)`.
static func chunk(p: Vector2, chunks: Array) -> Vector3i:
	var t := of(p)
	for i in range(chunks.size() - 1, -1, -1):
		var row: Dictionary = chunks[i]
		var n := maxi(int(row["across"]), 1)
		var c := Vector2i(floori(float(t.x) / n), floori(float(t.y) / n))
		# how near the middle tile its nearest tile is: a square that reaches nearer is cut finer
		var near := maxi(_off(c.x * n, n), _off(c.y * n, n))
		if near >= int(row["from"]) or n == 1:
			return Vector3i(c.x, c.y, n)
	return Vector3i(t.x, t.y, 1)


## How far from 0 the nearest of the [param n] whole numbers from [param lo] is.
static func _off(lo: int, n: int) -> int:
	return 0 if lo <= 0 and lo + n > 0 else (lo if lo > 0 else -(lo + n - 1))


## The share of a pattern's points kept [param tiles] tiles out, as [param thin] says (each `{from, keep}`, the nearest first):
## all of them nearer than the first, eased from one to the next, the last's past it.
static func kept(tiles: float, thin: Array) -> float:
	var at := 0.0
	var keep := 1.0
	for row: Dictionary in thin:
		var from := float(row["from"])
		if tiles < from:
			return lerpf(keep, float(row["keep"]), (tiles - at) / maxf(from - at, 0.0001))
		at = from
		keep = float(row["keep"])
	return keep


## How many cells of a lattice [param spacing] cm apart rings [param from] to [param to] hold once thinned by [param thin].
static func count(from: int, to: int, spacing: float, thin: Array) -> float:
	var out := 0.0
	var each := pow(ACROSS / (maxf(spacing, 0.05) * CELL), 2.0)
	for r in range(from, to + 1):
		out += each * (1.0 if r == 0 else 8.0 * r) * kept(float(r), thin)
	return out


## How many steps a tile is kept in ([method scattered]).
const KEPT_STEPS := 16


## Points about [param spacing] cm apart over the tiles from [param from] to [param to] out, in no order, each handed to [param
## out] with the light it covers made up for what was left out round it ([member Layouts.Points.bulk]): fewer far off as [param
## thin] says, and [param share] of them all.
static func scattered(from: int, to: int, spacing: float, seed: int, thin: Array, share: float, out: Layouts.Points,
		strip := Rect2()) -> void:
	var cell := maxf(spacing, 0.05) * CELL
	var half := reach(to)
	var n := ceili(half / cell)
	var salt := WholeHash.mixed(seed & 0xFFFFFFFF)
	var salts := [salt ^ 0x1F1F, salt ^ 0x2E2E, salt ^ 0x3D3D, salt ^ 0x4C4C]
	out.extent = Rect2(-half, -half, half * 2.0, half * 2.0)
	var inner := reach(from - 1) if from > 0 else -1.0
	# (how many are kept at each step out, worked once)
	var keeps := PackedFloat32Array()
	for k in to * KEPT_STEPS + KEPT_STEPS * 2:
		keeps.append(kept(float(k) / KEPT_STEPS, thin) * share)
	var over := Rect2(-half, -half, half * 2.0, half * 2.0)
	if strip.has_area():
		over = over.intersection(strip)
		out.extent = over
	for j in range(maxi(-n, floori(over.position.y / cell) - 1), mini(n, ceili(over.end.y / cell) + 1) + 1):
		for i in range(maxi(-n, floori(over.position.x / cell) - 2), mini(n, ceili(over.end.x / cell) + 1) + 1):
			# a cheap look first: the most of the cells far off are left out
			var c := Vector2((float(i) + (0.5 if j % 2 != 0 else 0.0)) * cell, float(j) * cell)
			var far := maxf(absf(c.x), absf(c.y))
			if far > half + cell or far < inner - cell:
				continue
			var keep := keeps[mini(int(far / ACROSS * KEPT_STEPS), keeps.size() - 1)]
			if keep < 1.0 and WholeHash.cell(i, j, salts[0]) >= keep:
				continue
			var p := c + Vector2(WholeHash.cell(i, j, salts[1]) - 0.5, WholeHash.cell(i, j, salts[2]) - 0.5) * STRAY * cell
			var off := maxf(absf(p.x), absf(p.y))
			if off > half or off <= inner:
				continue
			out.at.append(p)
			out.lot.append(Vector2.ZERO)
			out.yaw.append(WholeHash.cell(i, j, salts[3]) * 360.0)
			out.base.append(0.0)
			out.bulk.append(1.0 / sqrt(maxf(keep, 0.0001)) if keep < 1.0 else 1.0)


## The middle of parcel [param i], [param j] of a patchwork of parcels about [param size] cm across, salted [param salt].
static func parcel(i: int, j: int, size: float, salt: int) -> Vector2:
	return Vector2(float(i) + 0.5 + (WholeHash.cell(i, j, salt) - 0.5) * PARCEL_STRAY,
		float(j) + 0.5 + (WholeHash.cell(i, j, salt ^ 0x55AA) - 0.5) * PARCEL_STRAY) * size


## The lines between the parcels of a patchwork about [param size] cm across over the tiles from [param from] to [param to] out:
## each `[a, b, i, j]`, the line's ends (cm) and a parcel beside it.
static func parcel_lines(from: int, to: int, size: float, salt: int) -> Array:
	var out: Array = []
	var half := reach(to)
	var inner := reach(from - 1) if from > 0 else -1.0
	var n := ceili(half / size)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var me := parcel(i, j, size, salt)
			var off := maxf(absf(me.x), absf(me.y))
			if off > half or off <= inner:
				continue
			# this parcel's outline: a wide square cut by the line halfway to each parcel near it, each side remembering which
			var poly := PackedVector2Array([me + Vector2(-2, -2) * size, me + Vector2(2, -2) * size, me + Vector2(2, 2) * size,
				me + Vector2(-2, 2) * size])
			var by: Array = [null, null, null, null]
			for dj in range(-2, 3):
				for di in range(-2, 3):
					if di == 0 and dj == 0:
						continue
					var other := Vector2i(i + di, j + dj)
					var o := parcel(other.x, other.y, size, salt)
					var cut := _cut(poly, by, (me + o) * 0.5, (o - me).normalized(), other)
					poly = cut[0]
					by = cut[1]
			for k in poly.size():
				if by[k] is Vector2i:
					var b: Vector2i = by[k]
					# each line once: from the one of its two parcels that comes first
					if b.y > j or (b.y == j and b.x > i):
						out.append([poly[k], poly[(k + 1) % poly.size()], i, j])
	return out


## Outline [param poly] (side k from point k to the next, beside [param by] k) less what lies past the line through [param at]
## facing [param way], the side the cut leaves beside [param who]: `[outline, sides]`.
static func _cut(poly: PackedVector2Array, by: Array, at: Vector2, way: Vector2, who: Vector2i) -> Array:
	var out := PackedVector2Array()
	var sides: Array = []
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var da := (a - at).dot(way)
		var db := (b - at).dot(way)
		if da <= 0.0:
			out.append(a)
			sides.append(by[k])
			if db > 0.0:
				out.append(a.lerp(b, da / (da - db)))
				sides.append(who)
		elif db <= 0.0:
			out.append(a.lerp(b, da / (da - db)))
			sides.append(by[k])
	return [out, sides]
