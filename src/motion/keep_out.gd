extends RefCounted
class_name KeepOut

## KeepOut - a sampled track kept out of what it must not pass into: at each sample, how far and which way the track must move to
## stand clear of every volume it keeps out of (a ball, a capsule or a box, each moving over time), and that push made smooth -
## the most needed a window either side taken, its rise and fall held to a speed, then averaged over the window - so what moves
## eases aside before it would meet a thing and back after, never jumping, and never less than any sample needs.
##
## The caller says what is needed ([method track]'s `need`: a sample and the push already found -> the push still needed there,
## zero where none), so a thing's own shape (a box's nearest corner, a brush's hard parts) is its own to measure; the measures
## most needs take are here ([method box_point], [method box_ball], [method segment_ball], [method box_box], [method
## box_ground]). A need that keeps
## one way (a push out in front) is never less than asked; one that turns (out of a ball) is worked out again until nothing is
## left ([constant PASSES]).
##
## Pure: samples in, a push a sample out. Gate: tests/motion/keep_out_unit.gd.

## How many times what is still needed is worked out again and added.
const PASSES := 3
## A push shorter than this is none (m).
const LEAST := 0.0001


## The push for each of [param n] samples taken [param rate] a second: what [param need] (`func(i: int, push: Vector3) ->
## Vector3`, the push still needed at sample i with [param push] already laid on) asks, made smooth over [param window] seconds
## either side and never rising or falling faster than [param speed] (m/s).
static func track(n: int, rate: float, need: Callable, window := 0.5, speed := 0.5) -> PackedVector3Array:
	var push := PackedVector3Array()
	push.resize(n)
	for _pass in PASSES:
		var raw := PackedVector3Array()
		raw.resize(n)
		var any := false
		for i in n:
			var v: Vector3 = need.call(i, push[i])
			if v.length() > LEAST:
				raw[i] = v
				any = true
		if not any:
			break
		var add := smooth(raw, rate, window, speed)
		for i in n:
			push[i] += add[i]
	return push


## [param raw] (a push a sample, [param rate] a second) made smooth: on each axis, each way, the most a window [param window]
## seconds either side asks, its rise and fall held to [param speed] m/s, then averaged over the same window (twice, half of it
## each time) - so no sample is pushed less than it asked, and the push is still at both ends of a stretch.
static func smooth(raw: PackedVector3Array, rate: float, window: float, speed: float) -> PackedVector3Array:
	var n := raw.size()
	var out := PackedVector3Array()
	out.resize(n)
	var h := maxi(int(window * rate), 0)
	var step := speed / maxf(rate, 1.0)
	for axis in 3:
		for way: Variant in [1.0, -1.0]:
			var f := PackedFloat32Array()
			f.resize(n)
			var any := false
			for i in n:
				var v := maxf(raw[i][axis] * way, 0.0)
				f[i] = v
				any = any or v > 0.0
			if not any:
				continue
			f = _blur(_blur(_held(_most(f, h), step), h / 2), h - h / 2)
			for i in n:
				out[i][axis] += f[i] * way
	return out


## A push track [param push] ([param rate] a second) at [param t] seconds, between its samples (held at its ends).
static func at(push: PackedVector3Array, rate: float, t: float) -> Vector3:
	if push.is_empty():
		return Vector3.ZERO
	var x := clampf(t * rate, 0.0, float(push.size() - 1))
	var i := int(x)
	if i >= push.size() - 1:
		return push[push.size() - 1]
	return push[i].lerp(push[i + 1], x - float(i))


## Whether [param push] moves anything at all.
static func moves(push: PackedVector3Array) -> bool:
	for p in push:
		if p.length() > LEAST:
			return true
	return false


# --- what a need measures --------------------------------------------------------------------------------------------------

## The point of box [param box] (in its own frame) placed at [param xf] nearest point [param p] (world): [param p] itself inside
## it.
static func box_point(xf: Transform3D, box: AABB, p: Vector3) -> Vector3:
	return xf * (xf.affine_inverse() * p).clamp(box.position, box.end)


## How box [param box] at [param xf] must move to stand [param r] from point [param c] (a ball's middle), out from it: zero where
## it already does. Inside, it is pushed out the way its middle lies.
static func box_ball(xf: Transform3D, box: AABB, c: Vector3, r: float) -> Vector3:
	var q := box_point(xf, box, c)
	var d := q - c
	if d.length() >= r:
		return Vector3.ZERO
	if d.length() > 1e-6:
		return d.normalized() * (r - d.length())
	# (its middle inside the box: out the way the box's middle lies, as far as that side's surface and the ball's reach)
	var mid := xf * box.get_center()
	var way := (mid - c).normalized() if (mid - c).length() > 1e-6 else Vector3.UP
	var reach := 0.0
	for k in 3:
		reach += absf(way.dot(xf.basis[k])) * box.size[k] * 0.5
	return way * (reach - (c - mid).dot(way) + r)


## The point of segment [param a] - [param b] nearest [param c].
static func segment_point(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 1e-12:
		return a
	return a + ab * clampf((c - a).dot(ab) / len2, 0.0, 1.0)


## How capsule [param a] - [param b] (radius [param r]) must move to stand out of ball [param c], radius [param big]: out from the
## ball's middle; zero where it already does.
static func segment_ball(a: Vector3, b: Vector3, r: float, c: Vector3, big: float) -> Vector3:
	var q := segment_point(a, b, c)
	var d := q - c
	var reach := big + r
	if d.length() >= reach:
		return Vector3.ZERO
	var way := d.normalized() if d.length() > 1e-6 else Vector3.UP
	return way * (reach - d.length())


## How box [param box_a] at [param xa] must move along [param way] (a unit direction) to stand [param clear] from box [param
## box_b] at [param xb]: zero where they already stand that far apart, by the axes that could part them.
static func box_box(xa: Transform3D, box_a: AABB, xb: Transform3D, box_b: AABB, way: Vector3, clear := 0.0) -> Vector3:
	var ax: Array = [xa.basis[0].normalized(), xa.basis[1].normalized(), xa.basis[2].normalized()]
	var bx: Array = [xb.basis[0].normalized(), xb.basis[1].normalized(), xb.basis[2].normalized()]
	var ha := box_a.size * 0.5 * xa.basis.get_scale()
	var hb := box_b.size * 0.5 * xb.basis.get_scale()
	var rel := (xb * box_b.get_center()) - (xa * box_a.get_center())
	var axes: Array = ax + bx
	for i in 3:
		for j in 3:
			var c := (ax[i] as Vector3).cross(bx[j])
			if c.length_squared() > 1e-8:
				axes.append(c.normalized())
	var least := INF
	for l: Variant in axes:
		var axis: Vector3 = l
		var ra := absf((ax[0] as Vector3).dot(axis)) * ha.x + absf((ax[1] as Vector3).dot(axis)) * ha.y \
			+ absf((ax[2] as Vector3).dot(axis)) * ha.z
		var rb := absf((bx[0] as Vector3).dot(axis)) * hb.x + absf((bx[1] as Vector3).dot(axis)) * hb.y \
			+ absf((bx[2] as Vector3).dot(axis)) * hb.z
		var reach := ra + rb + clear
		var s := rel.dot(axis)
		if absf(s) >= reach:
			return Vector3.ZERO
		# (moving a by t along the way changes b's offset on this axis by -t k: parted once it reaches the reach either side)
		var k := way.dot(axis)
		if absf(k) < 1e-6:
			continue
		var t := (s + reach) / k if k > 0.0 else (reach - s) / -k
		least = minf(least, absf(t))
	return way * least if least < INF else Vector3.ZERO


## How box [param box] at [param xf] must move up to stand [param clear] over the highest of [param surfaces] under it: zero where
## it already does. A surface is `{y, outline, thick}` (a set's ground: its top's height, the outline it holds - empty, everywhere
## - and how deep it is); one counts where a corner of the box is over it and the box reaches down into it or over it, never
## from under it (a thing beneath a table is held off the floor alone).
static func box_ground(xf: Transform3D, box: AABB, surfaces: Array, clear := 0.0) -> Vector3:
	var low := INF
	var high := -INF
	var corners: Array[Vector3] = []
	for i in 8:
		var c := xf * box.get_endpoint(i)
		corners.append(c)
		low = minf(low, c.y)
		high = maxf(high, c.y)
	var top := -INF
	for s: Variant in surfaces:
		var d: Dictionary = s
		var y := float(d["y"])
		if high <= y - float(d.get("thick", INF)) or y <= top:
			continue
		var o: PackedVector2Array = d.get("outline", PackedVector2Array())
		var over := o.size() < 3
		for c in corners:
			if over:
				break
			over = inside(o, Vector2(c.x, c.z))
		if over:
			top = y
	var need := top + clear - low
	return Vector3(0.0, need, 0.0) if need > LEAST else Vector3.ZERO


## Whether [param p] is inside outline [param poly] (x by z, any winding), by the count of its edges a line across from it
## crosses.
static func inside(poly: PackedVector2Array, p: Vector2) -> bool:
	var n := poly.size()
	if n < 3:
		return false
	var in_ := false
	var j := n - 1
	for i in n:
		var a := poly[i]
		var b := poly[j]
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y):
			in_ = not in_
		j = i
	return in_


# --- making it smooth ------------------------------------------------------------------------------------------------------

## The most of [param f] within [param h] samples either side of each (a running window, its candidates kept in order).
static func _most(f: PackedFloat32Array, h: int) -> PackedFloat32Array:
	var n := f.size()
	if h <= 0:
		return f
	var out := PackedFloat32Array()
	out.resize(n)
	var q := PackedInt32Array()
	var head := 0
	var j := 0
	for i in n:
		while j < n and j <= i + h:
			while q.size() > head and f[q[q.size() - 1]] <= f[j]:
				q.remove_at(q.size() - 1)
			q.append(j)
			j += 1
		while q[head] < i - h:
			head += 1
		out[i] = f[q[head]]
	return out


## [param f] never falling or rising faster than [param step] a sample: raised where it would, never lowered.
static func _held(f: PackedFloat32Array, step: float) -> PackedFloat32Array:
	var n := f.size()
	if step <= 0.0 or n == 0:
		return f
	for i in range(1, n):
		f[i] = maxf(f[i], f[i - 1] - step)
	for i in range(n - 2, -1, -1):
		f[i] = maxf(f[i], f[i + 1] - step)
	return f


## [param f] averaged over [param h] samples either side of each (fewer at its ends).
static func _blur(f: PackedFloat32Array, h: int) -> PackedFloat32Array:
	var n := f.size()
	if h <= 0 or n == 0:
		return f
	var sums := PackedFloat64Array()
	sums.resize(n + 1)
	for i in n:
		sums[i + 1] = sums[i] + f[i]
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var a := maxi(i - h, 0)
		var b := mini(i + h, n - 1)
		out[i] = float((sums[b + 1] - sums[a]) / float(b - a + 1))
	return out
