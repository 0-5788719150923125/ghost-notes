extends RefCounted
class_name Hull

## Hull - a convex outline made ready to be met many times ([method of]): each edge's normal and the outline's own extent along
## it, reckoned once. A shuffle's wash asks whether a card overlaps what stands on the table a hundred thousand times, and
## each answer by separating axes was every point of both outlines along every edge of both.
##
## Use: `Hull.of(outline)` once for a thing that stands still, then [method push_out] for each convex shape that may meet it.
## Its answers are [method Geo.span]'s numbers on the same axes in the same order, whatever was asked before: the axis that last
## parted a shape from it is only tried first ([member _parted]), since most shapes asked about are near it and clear of it.
## Trap: that memory makes one Hull one thread's at a time.
## Test: tests/geometry/hull_unit.gd.

var pts := PackedVector2Array()
## Each edge's unit normal (a zero-length edge's is `Vector2.ZERO`, and no axis), and the outline's extent along it.
var axes := PackedVector2Array()
var spans := PackedVector2Array()
## The axis that last parted a shape from this: -1 none; under the shape's own point count, that edge of the shape; past it, an
## edge of this.
var _parted := -1


## The convex outline [param outline], made ready: a copy of it, so one changed where it lies is seen to be another.
static func of(outline: PackedVector2Array) -> Hull:
	var h := Hull.new()
	h.pts = outline.duplicate()
	for i in outline.size():
		var e := outline[(i + 1) % outline.size()] - outline[i]
		var ax := Vector2(-e.y, e.x).normalized() if e.length_squared() >= 1e-12 else Vector2.ZERO
		h.axes.append(ax)
		h.spans.append(Geo.span(outline, ax) if ax != Vector2.ZERO else Vector2.ZERO)
	return h


## How far to move convex [param a] along [param dir] so it no longer overlaps this - the least such move, by separating axes;
## along the shortest way out when [param dir] is nothing. Zero when they do not overlap.
func push_out(a: PackedVector2Array, dir: Vector2) -> Vector2:
	var na := a.size()
	# the axis that parted the last shape, first: parted on any axis, they do not overlap
	if _parted >= 0:
		var ax := _axis_of(a, _parted)
		if ax != Vector2.ZERO:
			var ra := Geo.span(a, ax)
			var rb := Geo.span(pts, ax) if _parted < na else spans[_parted - na]
			if minf(ra.y, rb.y) - maxf(ra.x, rb.x) <= 0.0:
				return Vector2.ZERO
	var d := dir.normalized() if dir.length() > 1e-6 else Vector2.ZERO
	var need := INF
	var least := INF
	var least_ax := Vector2.ZERO
	for k in na + pts.size():
		var ax := _axis_of(a, k)
		if ax == Vector2.ZERO:
			continue
		var ra := Geo.span(a, ax)
		var rb := Geo.span(pts, ax) if k < na else spans[k - na]
		var o := minf(ra.y, rb.y) - maxf(ra.x, rb.x)
		if o <= 0.0:
			_parted = k
			return Vector2.ZERO
		if o < least:
			least = o
			least_ax = ax * (1.0 if ra.x + ra.y > rb.x + rb.y else -1.0)
		var along := d.dot(ax)
		if absf(along) > 1e-4:
			# moving a along d by s shifts it by s * along on this axis: past this outline's far side, or its near one
			var sep := (rb.y - ra.x) / along if along > 0.0 else (rb.x - ra.y) / along
			if sep >= 0.0:
				need = minf(need, sep)
	if need < INF:
		return d * (need + 0.0004)
	return least_ax * (least + 0.0004)


## Axis [param k] of a meeting with [param a]: the normal of [param a]'s edge k, then of this outline's edges;
## `Vector2.ZERO` for an edge of no length.
func _axis_of(a: PackedVector2Array, k: int) -> Vector2:
	if k >= a.size():
		return axes[k - a.size()] if k - a.size() < axes.size() else Vector2.ZERO
	var e := a[(k + 1) % a.size()] - a[k]
	return Vector2(-e.y, e.x).normalized() if e.length_squared() >= 1e-12 else Vector2.ZERO
