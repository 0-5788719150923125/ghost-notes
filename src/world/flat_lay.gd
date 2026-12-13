extends RefCounted
class_name FlatLay

## FlatLay - flat things lying on a top: the room one takes turned as it lies ([method foot]), and how a lay of them steps clear
## of what stands beside it ([method clear_of]), whether two lie over each other ([method overlaps]), and where one stands in a
## room kept for it ([method stood_in]). A thing is where its middle lies and how far it is turned (`{pos, yaw}`).
##
## It slides out from under what lies on it ([method slid_out]), and lies as high as those it lies on make it ([method risen]).
##
## Pure. Tests: tests/world/flat_lay_unit.gd, tests/world/top_view_unit.gd.


## What a flat thing [param size] across by deep takes of the top at [param pos], turned by [param yaw]: a rectangle, x by z.
static func foot(pos: Vector3, yaw: float, size: Vector2) -> Rect2:
	var hx := absf(cos(yaw)) * size.x * 0.5 + absf(sin(yaw)) * size.y * 0.5
	var hz := absf(sin(yaw)) * size.x * 0.5 + absf(cos(yaw)) * size.y * 0.5
	return Rect2(pos.x - hx, pos.z - hz, hx * 2.0, hz * 2.0)


## How far the lay [param slots] (`[{pos, yaw}]`, each [param size]) steps to be clear of [param keep_out] (a rectangle, x by z):
## the smaller of back (-z) and aside, away from it. An offset (x, z), zero where nothing touches.
static func clear_of(slots: Array, size: Vector2, keep_out: Rect2) -> Vector2:
	var back := 0.0
	var aside := 0.0
	var right := keep_out.get_center().x > 0.0         # step aside away from it
	# one that a step would carry through it rules that step out: one nearer than it (stepping back), one past its far side
	# (stepping aside)
	var front := false
	var beyond := false
	for sl: Dictionary in slots:
		var r := foot(sl["pos"], float(sl["yaw"]), size)
		var x_over := r.position.x < keep_out.end.x and r.end.x > keep_out.position.x
		var z_over := r.position.y < keep_out.end.y and r.end.y > keep_out.position.y
		if x_over and z_over:
			back = maxf(back, r.end.y - keep_out.position.y)
			aside = maxf(aside, r.end.x - keep_out.position.x if right else keep_out.end.x - r.position.x)
		elif x_over and r.position.y >= keep_out.end.y:
			front = true
		elif z_over and (r.position.x >= keep_out.end.x if right else r.end.x <= keep_out.position.x):
			beyond = true
	if back <= 0.0:
		return Vector2.ZERO
	var go_aside := (aside < back or front) and not (beyond and not front)
	return Vector2(-aside if right else aside, 0.0) if go_aside else Vector2(0.0, -back)


## Do [param a] and [param b], each [param size], lie over each other? As turned rectangles, not their boxes (a turned one's box
## reaches past a neighbor it does not touch), by separating axes. Ones that merely touch (within a millimeter) do not.
static func overlaps(a: Dictionary, b: Dictionary, size: Vector2) -> bool:
	var ca := corners(a, size)
	var cb := corners(b, size)
	for axis: Variant in [_axis(float(a["yaw"]), 0), _axis(float(a["yaw"]), 1), _axis(float(b["yaw"]), 0),
		_axis(float(b["yaw"]), 1)]:
		var ra := _shadow(ca, axis)
		var rb := _shadow(cb, axis)
		if ra.y <= rb.x + 0.001 or rb.y <= ra.x + 0.001:
			return false
	return true


## The four corners of [param slot], [param size] (x, z).
static func corners(slot: Dictionary, size: Vector2) -> PackedVector2Array:
	var pos: Vector3 = slot["pos"]
	var c := Vector2(pos.x, pos.z)
	var across := _axis(float(slot["yaw"]), 0) * size.x * 0.5
	var along := _axis(float(slot["yaw"]), 1) * size.y * 0.5
	return PackedVector2Array([c - across - along, c + across - along, c + across + along, c - across + along])


## A flat thing's own directions: across it (0) and along it (1), turned by [param yaw] about the up axis.
static func _axis(yaw: float, which: int) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw)) if which == 0 else Vector2(sin(yaw), cos(yaw))


static func _shadow(pts: PackedVector2Array, axis: Vector2) -> Vector2:
	var lo := INF
	var hi := -INF
	for q in pts:
		var d := q.dot(axis)
		lo = minf(lo, d)
		hi = maxf(hi, d)
	return Vector2(lo, hi)


## Where a thing [param size] across and deep stands in the room kept for one ([param most] across and deep, about [param mid]):
## anywhere the room lets it, drawn by [param rng]; [param inward] (-1, 1, or 0 for neither) is the side whose half it keeps to.
## One as big as its room stands at [param mid].
static func stood_in(mid: Vector3, size: Vector2, most: Vector2, inward: float, rng: RandomNumberGenerator) -> Vector3:
	var room := ((most - size) * 0.5).max(Vector2.ZERO)
	var across := rng.randf_range(0.5, 1.0) * inward if inward != 0.0 else rng.randf_range(-1.0, 1.0)
	return mid + Vector3(room.x * across, 0.0, room.y * rng.randf_range(-0.8, 0.8))


## How far a thing lying at [param at] (x, z), turned [param yaw], must slide to come out from under those lying on it ([param over]:
## `{pos, yaw}` each) and off none lying beside it ([param beside]), the place kept for something else ([param keep]) or what it lies on
## ([param within]): the shortest way out, up to [param most] (meters), straight away from them where that is as short as any. Nothing
## where there is no way.
static func slid_out(at: Vector2, yaw: float, size: Vector2, over: Array[Dictionary], beside: Array[Dictionary], keep: Rect2,
		within: Rect2, most := 0.2, step := 0.004) -> Vector2:
	var from := Vector2.ZERO
	for o in over:
		from += Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z)
	var away := (at - from / maxf(float(over.size()), 1.0)).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	if not within.encloses(foot(Vector3(at.x, 0.0, at.y), yaw, size)):
		within = within.grow(1.0)      # it lies past the edge already: the edge is no wall to it
	var best := INF
	var way := Vector2.ZERO
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.0, -2.0, 2.4, -2.4, 2.8, -2.8]:
		var dir := away.rotated(turn)
		var d := step
		while d < minf(best, most):
			var p := at + dir * d
			var moved := {"pos": Vector3(p.x, 0.0, p.y), "yaw": yaw}
			var covers := foot(moved["pos"], yaw, size)
			if (keep.has_area() and covers.intersects(keep)) or not within.encloses(covers) \
					or beside.any(func(b: Dictionary) -> bool: return overlaps(moved, b, size)):
				break
			if not over.any(func(b: Dictionary) -> bool: return overlaps(moved, b, size)):
				best = d
				way = dir
				break
			d += step
	return way * (best + step) if best < INF else Vector2.ZERO


## How much higher thing [param k] lies than its own place says ([param heights]), on those set down before it that it overlaps: their
## thickness ([param thick]) above the highest. [param downs] is when each was set down (INF: it is not lying), [param laps] the things
## each overlaps. One put back lies on top, whatever order the places were made in.
static func risen(k: int, downs: PackedFloat32Array, heights: PackedFloat32Array, laps: Array, thick: float) -> float:
	if k >= downs.size() or downs[k] == INF or (laps[k] as Array).is_empty():
		return 0.0
	var order := range(downs.size()).filter(func(j: int) -> bool: return downs[j] < INF)
	order.sort_custom(func(a: int, b: int) -> bool: return downs[a] < downs[b] or (downs[a] == downs[b] and a < b))
	var high := {}
	for j: int in order:
		var h := heights[j]
		for i: int in laps[j]:
			if high.has(i):
				h = maxf(h, float(high[i]) + thick)
		high[j] = h
		if j == k:
			break
	return float(high[k]) - heights[k]
