extends RefCounted
class_name FigureParts

## FigureParts - the makers a part of a figure is made with: each a named algorithm over a row of numbers that a form writes from
## its measures ([FigureForm]), so a maker improved once lifts every figure that uses it (next/figure_modeling.md, "named
## makers"). Centimeters, a figure's frame (facing +z, its own left at +x, y up). Pure: any thread.
##
##   garment  A piece's own surface round the body's ([method garment]; FigureBuild makes it with the body's fields).
##   loft     A piece's skin along a path through its joints, through sections that are squared ovals with a front and a back
##            ([method loft]): {through, sections: [{at, w, fore, aft, square, turn, shift}], around, per, front, ends}.
##   wrap     A piece's skin over its field: a ball of directions, cut finer inside the cones it names, each point drawn in along
##            its ray onto the field (the piece's strokes, and its `openings`), its normal the field's slope ([method wrap]).
##            {middle, level, dense: [{toward, within}], openings: [opening]}.
##   opening  A hole in a wrap by direction from a middle - an eye's, an almond from four numbers and a tilt ([method opening]):
##            {at, r, top, bottom, wide, peak, tilt, reach?}, angles in radians round the middle, `r` the least radius it
##            cuts to, `reach` how far past it in `r`s (toward the nose less, to nothing at the inner corner).
##   lids     An upper and a lower shell whose edges are an opening's own curve, a lash along each ([method lids]): the
##            opening's numbers and {r, color, below, lash, low_lash}. The upper rides its eye's lid joint and blinks.
##   tube     A rod through points (a smooth curve through them where `smooth`) or round an `arc`, a radius at each
##            ([method tube]): {points | arc: {middle, a, b, from, to, count}, radii | r, segs, round}, `round` a ball at
##            each end (a finger's knuckles).
##   ball     An oval: {at, size (its widths), turn (degrees) | axes (three, or two: the second kept, the third across),
##            square} ([method ball]), `square` over 2 for a squarer one (a palm).
##   tufts    Ribbons rooted on a skin, combed and clumped ([method tufts]).
##   paint    A color at each point from its place ([method painted]): each row an oval's reach (`soft`, `gauss`, or a hard
##            `edge`), or a distance from strokes the piece names (`near`), held in front of, above or below a plane.
##
## A maker's mesh is `{verts, normals, index}` (centimeters), its triangles wound as Godot draws a front. Test:
## tests/world/head_wrap_unit.gd.

## How many times a wrap's ball of directions is cut (an icosahedron's edges halved each time), and the most it is cut.
const LEVEL := 5
const LEVEL_MOST := 6
## The most cones a wrap is cut finer inside, and the most openings it is cut with.
const DENSE_MOST := 8
const OPENINGS_MOST := 4
## How a wrap's points are drawn onto its field: the share of the field's value stepped each time (it is near a distance, and
## less than one), the most steps, how near counts as on it (centimeters), the block of points sampled from the strokes near
## it, and the width of the differences its normals are taken from.
const STEP_SHARE := 0.8
## Within how far of the surface (centimeters) a ray's step is the secant of its last two values.
const SECANT_NEAR := 0.6
const STEPS_MOST := 220
const ON := 0.002
const WRAP_BLOCK := 1.5
const SLOPE_H := 0.005
## An opening's skin stands back from the lids' edges (radians): over the upper lid, under the lower, past the corners.
const OPEN_ABOVE := 0.16
const OPEN_BELOW := 0.10
const OPEN_WIDE := 0.02
## How far past the eyeball an opening cuts unless it says (its `reach`, eyeball radii), and how round the cut's far end is
## (centimeters): the skin over an eye stands within it. Toward the nose the reach eases to nothing at the inner corner, from
## [constant REACH_INNER] of the way there, so the skin closes onto the eyeball where the lids meet - its directions on toward
## the corner cross the side of the nose and its bridge, which it never cuts.
const OPEN_REACH := 1.5
const REACH_SOFT := 0.3
const REACH_INNER := 0.4
## How round the join is between an opening's walls and the floor it cuts back to (centimeters), and its corners, where its
## upper and lower curves meet (radians): rounded, its slope is defined everywhere.
const FLOOR_SOFT := 0.1
const CORNER_SOFT := 0.06
## The share of a lid's curve over which it eases into the corner.
const EASE_END := 0.1
## The lids' edge at the eye's middle is this far up before the tilt (radians).
const LIFT := -0.01
## How far round a lid's shell reaches each way, and to how near the pole (radians); its rows and columns.
const LID_SPAN := 1.5
const LID_POLE := 1.4
const LID_GRID := Vector2i(9, 28)
## A lower lid sits a little inside the upper (a share of its radius), so the upper closes over it.
const LOWER_IN := 0.985


# --- wrap ------------------------------------------------------------------------------------------------------------------

## A skin over field [param f] ([method Props.field_of]; a piece's strokes) as [param row] says (`{middle, level, dense,
## openings}`, [method wrap_row]): `{verts, normals, index}` (centimeters). Each direction of the ball is a ray from outside
## toward `middle`, drawn in onto the surface ([method _march]); each point's normal is the field's slope there. A surface seen
## from `middle` in every direction (a head, a hand's palm) is made whole; where the skin turns along a ray (under a lip) its
## triangles stand as a wall as deep as the turn; what folds back on itself from there (an ear's rim) is a part of its own.
static func wrap(f: Dictionary, row: Dictionary) -> Dictionary:
	var mid: Vector3 = row["middle"]
	var dense: Array = row["dense"]
	var ball := directions(int(row["level"]), dense)
	var dirs: PackedVector3Array = ball[0]
	var index: PackedInt32Array = ball[1]
	var openings: Array = row["openings"]
	if row.get("grow") is Dictionary:
		openings = openings.duplicate()
		openings.append(row["grow"])
	var boxes := _boxes(f, float((row.get("grow", {}) as Dictionary).get("most", 0.0)))
	var r0 := 1.0
	for b: AABB in boxes:
		for c in 8:
			r0 = maxf(r0, (b.get_endpoint(c) - mid).length() + 0.5)
	var nears := {"grow": float((row.get("grow", {}) as Dictionary).get("most", 0.0))}
	var pts := PackedVector3Array()
	_march(f, openings, mid, dirs, pts, 0, r0, boxes, nears)
	# (the slope at each point as its normal)
	var n := dirs.size()
	var all := PackedInt32Array()
	all.resize(n)
	for i in n:
		all[i] = i
	var g := _slopes(f, openings, pts, all, nears, boxes)
	var normals := PackedVector3Array()
	normals.resize(n)
	for i in n:
		var s: Vector3 = g[i]
		normals[i] = s.normalized() if s.length_squared() > 1e-10 else dirs[i]
	return {"verts": pts, "normals": normals, "index": FigureFace.oriented(pts, normals, index)}


# Points [param pts] (grown to match) for directions [param dirs] from [param first] on (all of them, as the wrap uses it): each
# ray from [param r0] out toward [param mid], starting where it first enters a stroke's bounds, stepped in by the field's value -
# by the secant of its last two near the surface, where the field is all but straight along a ray - until it is within [constant
# ON] of it; one that crosses is drawn back between its last two.
static func _march(f: Dictionary, openings: Array, mid: Vector3, dirs: PackedVector3Array, pts: PackedVector3Array,
		first: int, r0: float, boxes: Array, nears: Dictionary) -> void:
	var n := dirs.size()
	pts.resize(n)
	var t := PackedFloat32Array()
	var t_prev := PackedFloat32Array()
	var d_prev := PackedFloat32Array()
	t.resize(n)
	t_prev.resize(n)
	d_prev.resize(n)
	d_prev.fill(-1.0)
	var live := PackedInt32Array()
	for i in range(first, n):
		var enter := r0
		for b: AABB in boxes:
			enter = minf(enter, _entry(b, mid + dirs[i] * r0, -dirs[i], r0))
		t[i] = maxf(enter - 0.01, 0.0)
		t_prev[i] = t[i]
		pts[i] = mid + dirs[i] * (r0 - t[i])
		live.append(i)
	var steps := 0
	while not live.is_empty() and steps < STEPS_MOST:
		steps += 1
		var d := _field_at(f, openings, pts, live, nears, boxes)
		var still := PackedInt32Array()
		for k in live.size():
			var i := live[k]
			var v := d[k]
			if absf(v) <= ON:
				continue
			var go: float
			if v < 0.0 and d_prev[i] > 0.0:
				go = (t_prev[i] + (t[i] - t_prev[i]) * d_prev[i] / (d_prev[i] - v)) - t[i]
			elif v < 0.0:
				go = v
			else:
				go = v * STEP_SHARE
				if d_prev[i] > v + 1e-5 and v < SECANT_NEAR:
					go = clampf(v * (t[i] - t_prev[i]) / (d_prev[i] - v), v * STEP_SHARE, v * 4.0)
				t_prev[i] = t[i]
				d_prev[i] = v
			go = go if absf(go) > 0.0002 else signf(go) * 0.0002
			t[i] += go
			if t[i] >= r0:
				pts[i] = mid
				continue
			pts[i] = mid + dirs[i] * (r0 - t[i])
			still.append(i)
		live = still


## The wrap a piece writes ([param v], its `wrap`) made safe: `{middle, level, dense, openings}` with Vector3s, or {} for none.
static func wrap_row(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var mid := FigureBody.v3(d.get("middle"))
	var dense: Array = []
	for c: Variant in (d.get("dense", []) as Array if d.get("dense") is Array else []):
		if c is Dictionary and dense.size() < DENSE_MOST:
			var toward := FigureBody.v3((c as Dictionary).get("toward"), mid + Vector3.BACK)
			if (toward - mid).length_squared() > 1e-6:
				dense.append({"dir": (toward - mid).normalized(),
					"within": clampf(float((c as Dictionary).get("within", 0.9)), -1.0, 0.9999)})
	var openings: Array = []
	for o: Variant in (d.get("openings", []) as Array if d.get("openings") is Array else []):
		if o is Dictionary and openings.size() < OPENINGS_MOST:
			openings.append(opening_row(o as Dictionary))
	return {"middle": mid, "level": clampi(int(d.get("level", LEVEL)), 1, LEVEL_MOST), "dense": dense, "openings": openings}


## A ball of directions round [param mid]: an icosahedron cut [param level] times, then every triangle whose corners all point
## inside a cone of [param dense] (`{dir, within}`: its axis, and the cosine of its half-width) cut once more, each cone in
## turn, its neighbors split to stay closed. `[directions, triangles]`, kept once made ([method Props.held]).
static func directions(level: int, dense: Array) -> Array:
	return Props.held(hash(["figure wrap dirs", level, dense]), func() -> Array:
		var t := (1.0 + sqrt(5.0)) * 0.5
		var v := PackedVector3Array([Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1),
			Vector3(-t, 0, -1), Vector3(-t, 0, 1)])
		for i in v.size():
			v[i] = v[i].normalized()
		var f := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6,
			7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
		for _i in level:
			f = _cut(v, f, Vector3.ZERO, -2.0)
		for c: Dictionary in dense:
			f = _cut(v, f, c["dir"], float(c["within"]))
		return [v, f])


# Triangles [param f] over directions [param v] (added to in place) with each whose corners all point within [param within]
# (a cosine) of [param dir] cut in four (every one, where [param within] is under -1), and each neighbor that shares a cut edge
# split to meet it.
static func _cut(v: PackedVector3Array, f: PackedInt32Array, dir: Vector3, within: float) -> PackedInt32Array:
	var chosen := PackedByteArray()
	chosen.resize(f.size() / 3)
	for k in range(0, f.size(), 3):
		var pick := within < -1.0 or (v[f[k]].dot(dir) > within and v[f[k + 1]].dot(dir) > within
			and v[f[k + 2]].dot(dir) > within)
		chosen[k / 3] = 1 if pick else 0
	return _split(v, f, chosen)


# Triangles [param f] over directions [param v] (added to in place) with each [param chosen] cut in four, and each neighbor
# that shares a cut edge split to meet it.
static func _split(v: PackedVector3Array, f: PackedInt32Array, chosen: PackedByteArray) -> PackedInt32Array:
	var mids := {}
	var split := {}
	for k in range(0, f.size(), 3):
		if chosen[k / 3] == 1:
			for e in 3:
				split[_edge(f[k + e], f[k + (e + 1) % 3])] = true
	var out := PackedInt32Array()
	for k in range(0, f.size(), 3):
		var a := f[k]
		var b := f[k + 1]
		var c := f[k + 2]
		if chosen[k / 3] == 1:
			var ab := _mid(v, mids, a, b)
			var bc := _mid(v, mids, b, c)
			var ca := _mid(v, mids, c, a)
			out.append_array(PackedInt32Array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca]))
			continue
		var cut := PackedInt32Array()
		for e in 3:
			if split.has(_edge(f[k + e], f[k + (e + 1) % 3])):
				cut.append(e)
		if cut.is_empty():
			out.append_array(PackedInt32Array([a, b, c]))
		elif cut.size() == 1:
			# one edge cut: the triangle in two, from its middle to the corner across
			var e := cut[0]
			var p := f[k + e]
			var q := f[k + (e + 1) % 3]
			var o := f[k + (e + 2) % 3]
			var x := _mid(v, mids, p, q)
			out.append_array(PackedInt32Array([p, x, o, x, q, o]))
		elif cut.size() == 2:
			# two edges cut share a corner: a fan from it
			var shared := f[k + 1] if cut[0] == 0 and cut[1] == 1 else (f[k + 2] if cut[0] == 1 else f[k])
			var i := 0
			for j in 3:
				if f[k + j] == shared:
					i = j
			var nxt := f[k + (i + 1) % 3]
			var prv := f[k + (i + 2) % 3]
			var x1 := _mid(v, mids, shared, nxt)
			var x2 := _mid(v, mids, prv, shared)
			out.append_array(PackedInt32Array([shared, x1, x2, x1, nxt, prv, x1, prv, x2]))
		else:
			var ab := _mid(v, mids, a, b)
			var bc := _mid(v, mids, b, c)
			var ca := _mid(v, mids, c, a)
			out.append_array(PackedInt32Array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca]))
	return out


static func _edge(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


static func _mid(v: PackedVector3Array, mids: Dictionary, a: int, b: int) -> int:
	var key := _edge(a, b)
	var got: Variant = mids.get(key)
	if got != null:
		return got
	v.append((v[a] + v[b]).normalized())
	mids[key] = v.size() - 1
	return v.size() - 1


# Each stroke's bounds as a block reads it ([method Props._near]), grown by [param grow] (centimeters), both sides where the
# field is mirrored.
static func _boxes(f: Dictionary, grow := 0.0) -> Array:
	var out: Array = []
	for e: Dictionary in (f["strokes"] as Array):
		if bool(e["carve"]):
			continue
		var b: AABB = (e["near"] as AABB).grow(grow)
		out.append(b)
		if bool(f["mirror"]):
			out.append(AABB(Vector3(-b.end.x, b.position.y, b.position.z), b.size))
	return out


# The field at points [param pts] named by [param ids] (in their order), with each of [param openings] cut from it; the points
# taken a block of [constant WRAP_BLOCK] at a time from the strokes near it (kept in [param nears] by block). A point no
# stroke reaches is as far as the nearest stroke's bounds ([param boxes]).
static func _field_at(f: Dictionary, openings: Array, pts: PackedVector3Array, ids: PackedInt32Array, nears: Dictionary,
		boxes: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(ids.size())
	var groups := {}
	for t in ids.size():
		var key := Vector3i((pts[ids[t]] / WRAP_BLOCK).floor())
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		var g: PackedInt32Array = groups[key]
		g.append(t)
		groups[key] = g
	var mirror := bool(f["mirror"])
	for key: Variant in groups:
		var ts: PackedInt32Array = groups[key]
		var near: Variant = nears.get(key)
		if near == null:
			near = Props._near(f, AABB(Vector3(key) * WRAP_BLOCK, Vector3.ONE * WRAP_BLOCK).grow(float(nears.get("grow", 0.0))))
			nears[key] = near
		var q := PackedVector3Array()
		q.resize(ts.size())
		for j in ts.size():
			q[j] = pts[ids[ts[j]]]
		if ((near as Array)[0] as PackedInt32Array).is_empty():
			for j in ts.size():
				var least := 1e9
				for b: AABB in boxes:
					least = minf(least, _box_distance(b, q[j]))
				out[ts[j]] = maxf(least, 0.01)
			continue
		var d := Props._sample(f, near as Array, q)
		for j in ts.size():
			var v := d[j]
			var p := q[j]
			if mirror:
				p.x = absf(p.x)
			for o: Dictionary in openings:
				if o.has("hairline"):
					v -= cap_thick(p, o)
				else:
					v = -Props._smin(-v, opening(p, o), float(o["soft"]))
			out[ts[j]] = v
	return out


# The field's slope at points [param pts] named by [param ids] (centered differences of [constant SLOPE_H]), by point.
static func _slopes(f: Dictionary, openings: Array, pts: PackedVector3Array, ids: PackedInt32Array, nears: Dictionary,
		boxes: Array) -> PackedVector3Array:
	var q := PackedVector3Array()
	q.resize(ids.size() * 6)
	var steps: Array[Vector3] = [Vector3(SLOPE_H, 0, 0), Vector3(-SLOPE_H, 0, 0), Vector3(0, SLOPE_H, 0),
		Vector3(0, -SLOPE_H, 0), Vector3(0, 0, SLOPE_H), Vector3(0, 0, -SLOPE_H)]
	var all := PackedInt32Array()
	all.resize(q.size())
	for t in ids.size():
		for k in 6:
			q[t * 6 + k] = pts[ids[t]] + steps[k]
	for i in all.size():
		all[i] = i
	var d := _field_at(f, openings, q, all, nears, boxes)
	var out := PackedVector3Array()
	out.resize(pts.size())
	for t in ids.size():
		var o := t * 6
		out[ids[t]] = Vector3(d[o] - d[o + 1], d[o + 2] - d[o + 3], d[o + 4] - d[o + 5]) / (2.0 * SLOPE_H)
	return out


# How far along ray [param from] + [param dir] * t (centimeters) it enters box [param b], or [param most] where it does not
# before then.
static func _entry(b: AABB, from: Vector3, dir: Vector3, most: float) -> float:
	var lo := 0.0
	var hi := most
	for a in 3:
		if absf(dir[a]) < 1e-9:
			if from[a] < b.position[a] or from[a] > b.end[a]:
				return most
			continue
		var t0 := (b.position[a] - from[a]) / dir[a]
		var t1 := (b.end[a] - from[a]) / dir[a]
		lo = maxf(lo, minf(t0, t1))
		hi = minf(hi, maxf(t0, t1))
	return lo if lo <= hi else most


static func _box_distance(b: AABB, p: Vector3) -> float:
	var lo := b.position - p
	var hi := p - b.end
	return Vector3(maxf(maxf(lo.x, hi.x), 0.0), maxf(maxf(lo.y, hi.y), 0.0), maxf(maxf(lo.z, hi.z), 0.0)).length()


# --- openings and lids -----------------------------------------------------------------------------------------------------

## An opening as a row writes it ([param d]) made safe: `{at, r, top, bottom, wide, peak, tilt, soft, reach}`.
static func opening_row(d: Dictionary) -> Dictionary:
	return {"at": FigureBody.v3(d.get("at")), "r": clampf(float(d.get("r", 1.25)), 0.1, 10.0),
		"top": clampf(float(d.get("top", 0.34)), -0.5, 1.4), "bottom": clampf(float(d.get("bottom", 0.28)), -0.5, 1.4),
		"wide": clampf(float(d.get("wide", 1.25)), 0.3, 1.5), "peak": clampf(float(d.get("peak", 0.11)), -0.6, 0.6),
		"tilt": clampf(float(d.get("tilt", 0.035)), -0.3, 0.3), "soft": clampf(float(d.get("soft", 0.18)), 0.0, 2.0),
		"reach": clampf(float(d.get("reach", OPEN_REACH)), 0.0, 100.0)}


## How high the lids' edge stands round an opening [param o] at [param az] (radians round its middle, outward positive), the
## upper's where [param upper] says, else the lower's (radians above its middle; the lower's below it): two curves that meet at
## the corners, `wide` either way, the upper highest `peak` toward the nose and the lower lowest `peak` outward, the outer
## corner higher by `tilt` a radian. Each eases into its corner (its reach rounded off over [constant EASE_END] of its span),
## so the opening's walls are smooth there.
static func margin(az: float, upper: bool, o: Dictionary) -> float:
	var tilt := float(o["tilt"])
	var peak := float(o["peak"])
	var wide := float(o["wide"])
	var base := LIFT + tilt * az
	if upper:
		var pk := -peak
		var span := maxf(wide - peak if az < pk else wide + peak, 0.05)
		var g := cos(Props._smin(absf(az - pk) / span, 1.0, EASE_END) * PI * 0.5)
		return base + (float(o["top"]) - (LIFT + tilt * pk)) * g
	var pk := peak
	var span := maxf(wide + peak if az < pk else wide - peak, 0.05)
	var g := maxf(cos(Props._smin(absf(az - pk) / span, 1.0, EASE_END) * PI * 0.5), 0.0)
	return base + (-float(o["bottom"]) - (LIFT + tilt * pk)) * pow(g, 1.1)


## How far point [param q] is outside the opening [param o] (centimeters, below 0 inside it): the skin outside its middle
## within an almond of directions - its lids' edges, stood back by [constant OPEN_ABOVE] and [constant OPEN_BELOW] - that wraps
## round its outer side, so an eye is seen from the side as well as the front; never nearer the middle than `r`, nor further
## past it than its `reach` of it (less toward the nose). A wrap cuts it out of its field.
static func opening(q: Vector3, o: Dictionary) -> float:
	var e: Vector3 = o["at"]
	var d := q - e
	var r := d.length()
	var side := d.x if e.x >= 0.0 else -d.x
	var az := atan2(side, d.z)
	var el := atan2(d.y, Vector2(d.z, side).length())
	var ang := -Props._smin(Props._smin(-(el - (margin(az, true, o) + OPEN_ABOVE)), -((margin(az, false, o) - OPEN_BELOW) - el),
		CORNER_SOFT), -(absf(az) - (float(o["wide"]) + OPEN_WIDE)), CORNER_SOFT)
	var floor_r := float(o["r"])
	var cone := -Props._smin(-ang * maxf(r, floor_r), -(floor_r - r), FLOOR_SOFT)
	var inner := smoothstep(REACH_INNER, 1.0, -az / float(o["wide"])) if az < 0.0 else 0.0
	return -Props._smin(-cone, -(r - floor_r * (1.0 + float(o.get("reach", OPEN_REACH)) * (1.0 - inner))), REACH_SOFT)


## The lids over an opening ([param o], [method opening_row]; its `at` the eye's middle) at radius [param r] (centimeters):
## `{upper, lower, lash, low_lash}`, each a mesh - shells from the opening's edge curve toward the eye's poles, and a lash along
## each edge, the upper's flicked out at its outer corner.
static func lids(o: Dictionary, r: float) -> Dictionary:
	var e: Vector3 = o["at"]
	var s := 1.0 if e.x >= 0.0 else -1.0
	var out := {}
	for upper: bool in [true, false]:
		var rr := r if upper else r * LOWER_IN
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var cols := LID_GRID.y + 1
		for j in LID_GRID.x + 1:
			for i in cols:
				var az := lerpf(-LID_SPAN, LID_SPAN, float(i) / float(LID_GRID.y))
				var m := margin(az, upper, o)
				var pole := LID_POLE if upper else -LID_POLE
				var el := m + (pole - m) * pow(float(j) / float(LID_GRID.x), 1.4)
				var n := _around(az, el, s)
				verts.append(e + n * rr)
				normals.append(n)
		var index := PackedInt32Array()
		for j in LID_GRID.x:
			for i in LID_GRID.y:
				var a := j * cols + i
				index.append_array(PackedInt32Array([a, a + 1, a + cols + 1, a, a + cols + 1, a + cols]))
		out["upper" if upper else "lower"] = {"verts": verts, "normals": normals,
			"index": FigureFace.oriented(verts, normals, index)}
	var lp := PackedVector3Array()
	var lr := PackedFloat32Array()
	for i in 41:
		var az := -1.20 + 2.70 * float(i) / 40.0
		var lift := maxf(0.0, az - 1.26)
		lp.append(e + _around(az, margin(minf(az, 1.26), true, o) + lift * 0.7, s) * (r + 0.05 + lift * 0.4))
		lr.append(0.02 + 0.05 * minf(1.0, (az + 1.2) / 2.0) * (1.0 - minf(1.0, lift / 0.24)) + 0.01)
	out["lash"] = tube(lp, lr, 6)
	var low := PackedVector3Array()
	var low_r := PackedFloat32Array()
	for i in 31:
		var az := -1.0 + 2.2 * float(i) / 30.0
		low.append(e + _around(az, margin(az, false, o), s) * (r * LOWER_IN + 0.03))
		low_r.append(0.035)
	out["low_lash"] = tube(low, low_r, 6)
	return out


# The direction at [param az] round and [param el] up from an eye's middle (forward +z), outward to side [param s].
static func _around(az: float, el: float, s: float) -> Vector3:
	return Vector3(sin(az) * s * cos(el), sin(el), cos(az) * cos(el))


# --- lofts ------------------------------------------------------------------------------------------------------------------

## The most points a loft runs through, sections it is given, and points round each ring.
const LOFT_POINTS_MOST := 16
const LOFT_SECTIONS_MOST := 24
const LOFT_AROUND_MOST := 64

## A skin along a path as [param row] says: `{through: [points], sections: [{at, w, fore, aft, square, turn, shift}], around,
## per, front, ends}` (centimeters). The path is a smooth curve through `through`; each section stands at `at` along it (0 the
## first point, 1 the next, and so on) and is a squared oval - `w` its half-width across, `fore` and `aft` how far it reaches in
## front and behind, `square` over 2 for a squarer one, turned `turn` degrees about the path and moved by `shift` [across,
## forward]. Between sections each number eases from one to the next; a ring every `per` centimeters, `around` points round
## each. Its front is `front` (the figure's forward unless it says) made square to the path. Each end is closed round where
## `ends` says (`[start, end]`, true by default). `{verts, normals, index}`.
static func loft(row: Dictionary) -> Dictionary:
	var lo := _loft_of(row)
	if lo.is_empty():
		return {}
	var around := clampi(int(row.get("around", 24)), 6, LOFT_AROUND_MOST)
	var per := clampf(float(row.get("per", 1.0)), 0.1, 20.0)
	var ends: Array = row.get("ends", [true, true]) if row.get("ends") is Array else [true, true]
	# (rings along the path, a ring every `per` centimeters)
	var rings := maxi(ceili(float(lo["length"]) / per), 2)
	var centres := PackedVector3Array()
	var frames: Array[Basis] = []
	var shapes: Array[PackedFloat32Array] = []
	var prev_front: Vector3 = lo["front"]
	for k in rings + 1:
		var st := _loft_at(lo, lerpf(float(lo["s0"]), float(lo["s1"]), float(k) / float(rings)), prev_front)
		prev_front = (st[1] as Basis).z
		centres.append(st[0] as Vector3)
		frames.append(st[1] as Basis)
		shapes.append(st[2] as PackedFloat32Array)
	var verts := PackedVector3Array()
	for k in rings + 1:
		verts.append_array(_ring(centres[k], frames[k], shapes[k], around, 1.0))
	var index := PackedInt32Array()
	for k in rings:
		for j in around:
			var a := k * around + j
			var b := k * around + (j + 1) % around
			index.append_array(PackedInt32Array([a, b, b + around, a, b + around, a + around]))
	# (round ends: rings drawn in toward the path's end over as far as the section is wide, then a point)
	for e in 2:
		if not bool(ends[e]):
			continue
		var k0 := 0 if e == 0 else rings
		var sh: PackedFloat32Array = shapes[k0]
		var reach := minf(sh[1], (sh[2] + sh[3]) * 0.5)
		var t: Vector3 = frames[k0].y * (-1.0 if e == 0 else 1.0)
		var first_ring := k0 * around
		var steps := 4
		for m in range(1, steps):
			var ph := PI * 0.5 * float(m) / float(steps)
			var ring_start := verts.size()
			verts.append_array(_ring(centres[k0] + t * reach * sin(ph), frames[k0], sh, around, cos(ph)))
			for j in around:
				var a := first_ring + j
				var b := first_ring + (j + 1) % around
				var c := ring_start + (j + 1) % around
				var d := ring_start + j
				# (wound as the rings along are: the start's cap the other way round)
				index.append_array(PackedInt32Array([a, b, c, a, c, d] if e == 1 else [a, c, b, a, d, c]))
			first_ring = ring_start
		var tip := verts.size()
		verts.append(centres[k0] + t * reach)
		for j in around:
			var a := first_ring + j
			var b := first_ring + (j + 1) % around
			index.append_array(PackedInt32Array([a, b, tip] if e == 1 else [a, tip, b]))
	var normals := _normals_of(verts, index)
	return {"verts": verts, "normals": normals, "index": FigureFace.oriented(verts, normals, index)}


## How many ovals a piece's lofts stand for its field with, at most ([method strokes_of]; Props' MAX_STROKES a field).
const LOFT_STROKES := 44
## The least step between a loft's ovals, centimeters: shorter ones swell the field where it narrows.
const LOFT_STEP_LEAST := 2.5
## How far along its path each oval reaches either way, in steps between them: neighbors overlap, so the tube between is whole.
const LOFT_OVERLAP := 2.0
## How much a loft's ovals blend into each other, a share of the step between them: as much as the step, the dip between two is
## filled.
const LOFT_BLEND := 1.0
## How far each oval is drawn in for its blend, a share of it: what melting into its neighbors lifts the field.
const LOFT_LIFT := 0.3
## How much of a squared section's corner its oval is grown to reach (0 none, 1 all, the sides then that much too full).
const LOFT_CORNER := 0.7


## The strokes piece [param p]'s field is read from ([method Props.field_of]; a worn thing kept off it, a shell held over it):
## its own, or where it is made of lofts and writes none, ovals along each - one a station, its section's width and its reach
## in front and behind, and a dome at each end ([method loft_strokes]), [param most] in all shared by length, no nearer than
## [constant LOFT_STEP_LEAST]. A loft that is not mirrored stands on the middle (a mirrored piece's field is read on both
## sides).
static func strokes_of(p: Dictionary, most := LOFT_STROKES) -> Array:
	var own: Array = p.get("strokes", []) if p.get("strokes") is Array else []
	if not own.is_empty() or not (p.get("loft") is Dictionary or p.get("loft") is Array):
		return own
	var list: Array = p["loft"] if p["loft"] is Array else [p["loft"]]
	var los: Array = []
	var total := 0.0
	for r: Variant in list:
		var lo := _loft_of(r as Dictionary) if r is Dictionary else {}
		if not lo.is_empty():
			los.append(lo)
			total += float(lo["length"])
	var out: Array = []
	for lo: Dictionary in los:
		var n := maxi(mini(int(floor(float(most - 2 * los.size()) * float(lo["length"]) / maxf(total, 0.001))),
			ceili(float(lo["length"]) / LOFT_STEP_LEAST) + 1), 3)
		out.append_array(loft_strokes(lo, n))
	return out


## Ovals along loft [param lo] ([method _loft_of]) standing for its field: [param count] stations, each oval its section's width
## across, its reach in front and behind deep, grown by the narrowing between two, up to [constant LOFT_OVERLAP] steps long either
## way (shorter where a neighbor's section is narrower, so none stands past the loft between them, and near an end, which only the
## end's own passes, by a step), and a dome at each end as far as its round end reaches. Strokes as a sculpt writes them
## (centimeters).
static func loft_strokes(lo: Dictionary, count: int) -> Array:
	var out: Array = []
	var s0 := float(lo["s0"])
	var s1 := float(lo["s1"])
	var step := float(lo["length"]) / float(maxi(count - 1, 1))
	var prev: Vector3 = lo["front"]
	var at: Array = []
	for k in count:
		var st := _loft_at(lo, lerpf(s0, s1, float(k) / float(maxi(count - 1, 1))), prev)
		prev = (st[1] as Basis).z
		at.append(st)
	# (between two ovals each is narrower by its width at half a step from its middle: each grown by that, so the field is
	# nowhere thinner than the loft)
	var grow := 1.0 / sqrt(1.0 - pow(0.5 / LOFT_OVERLAP, 2.0))
	for k in count:
		var st: Array = at[k]
		var sh: PackedFloat32Array = st[2]
		var from_end := mini(k, count - 1 - k)
		var grown := sh.duplicate()
		var steps := 1.0
		if from_end > 0:
			# (as long as it can be without standing past the loft half a step toward a narrower neighbor, where the loft is
			# midway between the two; none reaching past an end's station, whose own is a step long and not grown, the end's
			# dome filling between)
			var r := 1.0
			for n: int in [k - 1, k + 1]:
				var nsh: PackedFloat32Array = (at[n] as Array)[2]
				for e: int in [1, 2, 3]:
					r = minf(r, nsh[e] / maxf(sh[e], 0.01))
			var half := (1.0 + r) / (2.0 * grow)
			steps = clampf(0.5 / sqrt(maxf(1.0 - half * half, 1e-4)), 1.0, minf(LOFT_OVERLAP, float(from_end)))
			for e: int in [1, 2, 3]:
				grown[e] *= grow
		out.append(_oval(st[0] as Vector3, st[1] as Basis, grown, step * steps * 2.0, step * LOFT_BLEND))
		if k == 0 or k == count - 1:
			var reach := minf(sh[1], (sh[2] + sh[3]) * 0.5)
			out.append(_oval(st[0] as Vector3, st[1] as Basis, sh, reach * 2.0, step * LOFT_BLEND))
	return out


# An oval stroke for a loft's section [param sh] at [param c] in frame [param fr], [param along] long down the path, melting
# [param blend] centimeters into those before it.
static func _oval(c: Vector3, fr: Basis, sh: PackedFloat32Array, along: float, blend: float) -> Dictionary:
	var x := fr.x * cos(sh[5]) + fr.z * sin(sh[5])
	var z := -fr.x * sin(sh[5]) + fr.z * cos(sh[5])
	var at := c + fr.x * sh[6] + fr.z * sh[7] + z * (sh[2] - sh[3]) * 0.5
	var e := Basis(x, fr.y, z).orthonormalized().get_euler() * (180.0 / PI)
	# (a squared section's corners stand out past an oval's by 2^(1/2 - 1/square): the oval grown by most of it)
	var grow := pow(2.0, (0.5 - 1.0 / sh[4]) * LOFT_CORNER)
	# (drawn in by what melting into its neighbors lifts the field)
	var lift := blend * LOFT_LIFT * 2.0
	var wide := sh[1] * 2.0 * grow
	var deep := (sh[2] + sh[3]) * grow
	return {"points": [[at.x, at.y, at.z]], "size": [maxf(wide - lift, wide * 0.5), maxf(along, 0.1),
		maxf(deep - lift, deep * 0.5)], "turn": [e.x, e.y, e.z], "blend": blend}


# A loft row [param row] read: `{through, secs, front, s0, s1, length}` - its path's points, its sections (each [method
# _section_at]'s numbers, sorted along), its front, where along the path it starts and ends, and its length (centimeters).
# {} where it has fewer than two points or no section.
static func _loft_of(row: Dictionary) -> Dictionary:
	var through := PackedVector3Array()
	for q: Variant in (row.get("through", []) as Array if row.get("through") is Array else []):
		if through.size() < LOFT_POINTS_MOST:
			through.append(FigureBody.v3(q))
	var secs: Array = []
	for r: Variant in (row.get("sections", []) as Array if row.get("sections") is Array else []):
		if r is Dictionary and secs.size() < LOFT_SECTIONS_MOST:
			var d: Dictionary = r
			var shift := FigureBody.v3(d.get("shift"))
			secs.append(PackedFloat32Array([float(d.get("at", 0.0)), maxf(float(d.get("w", 1.0)), 0.01),
				maxf(float(d.get("fore", d.get("w", 1.0))), 0.01),
					maxf(float(d.get("aft", d.get("fore", d.get("w", 1.0)))), 0.01),
				clampf(float(d.get("square", 2.0)), 1.0, 8.0), deg_to_rad(float(d.get("turn", 0.0))), shift.x, shift.y]))
	if through.size() < 2 or secs.is_empty():
		return {}
	secs.sort_custom(func(a: PackedFloat32Array, b: PackedFloat32Array) -> bool: return a[0] < b[0])
	var s0 := clampf((secs[0] as PackedFloat32Array)[0], 0.0, float(through.size() - 1))
	var s1 := clampf((secs[secs.size() - 1] as PackedFloat32Array)[0], s0 + 0.001, float(through.size() - 1))
	var length := 0.0
	var last := _path_at(through, s0)
	for k in 64:
		var here := _path_at(through, lerpf(s0, s1, float(k + 1) / 64.0))
		length += here.distance_to(last)
		last = here
	return {"through": through, "secs": secs, "front": FigureBody.v3(row.get("front"), Vector3.BACK), "s0": s0, "s1": s1,
		"length": length}


# Loft [param lo] at [param sp] along its path: [middle, frame (x across, y along, z its front square to the path), section]; the
# front kept from [param prev] where the path runs along the asked front.
static func _loft_at(lo: Dictionary, sp: float, prev: Vector3) -> Array:
	var through: PackedVector3Array = lo["through"]
	var last := float(through.size() - 1)
	var c := _path_at(through, sp)
	var t := (_path_at(through, minf(sp + 0.01, last)) - _path_at(through, maxf(sp - 0.01, 0.0))).normalized()
	var front0: Vector3 = lo["front"]
	var f := front0 - t * front0.dot(t)
	f = f.normalized() if f.length_squared() > 1e-6 else (prev - t * prev.dot(t)).normalized()
	return [c, Basis(f.cross(t).normalized(), t, f), _section_at(lo["secs"] as Array, sp)]


# A ring of a loft: [param around] points round [param c] in frame [param fr] (x across, y along, z forward), its section
# [param sh] ([method _section_at]) drawn in by [param scale].
static func _ring(c: Vector3, fr: Basis, sh: PackedFloat32Array, around: int, scale: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var e := 2.0 / sh[4]
	var turn := sh[5]
	for j in around:
		var th := TAU * float(j) / float(around)
		var cs := cos(th)
		var sn := sin(th)
		var x := signf(cs) * pow(absf(cs), e) * sh[1]
		var z := signf(sn) * pow(absf(sn), e) * (sh[2] if sn > 0.0 else sh[3])
		var xr := x * cos(turn) - z * sin(turn)
		var zr := x * sin(turn) + z * cos(turn)
		out.append(c + fr.x * (xr * scale + sh[6]) + fr.z * (zr * scale + sh[7]))
	return out


# A loft's section at [param sp] along its path: each number eased (a smooth step) between the sections either side.
static func _section_at(secs: Array, sp: float) -> PackedFloat32Array:
	var first: PackedFloat32Array = secs[0]
	if sp <= first[0]:
		return first
	for i in range(1, secs.size()):
		var b: PackedFloat32Array = secs[i]
		if sp <= b[0]:
			var a: PackedFloat32Array = secs[i - 1]
			var t := smoothstep(a[0], b[0], sp)
			var out := PackedFloat32Array()
			for k in a.size():
				out.append(lerpf(a[k], b[k], t))
			return out
	return secs[secs.size() - 1]


# A point on the smooth curve through [param pts] (Catmull-Rom) at [param sp] (0 the first point, 1 the next...).
static func _path_at(pts: PackedVector3Array, sp: float) -> Vector3:
	var n := pts.size()
	var i := clampi(floori(sp), 0, n - 2)
	var u := clampf(sp - float(i), 0.0, 1.0)
	var p0 := pts[i - 1] if i > 0 else pts[0] * 2.0 - pts[1]
	var p1 := pts[i]
	var p2 := pts[i + 1]
	var p3 := pts[i + 2] if i + 2 < n else pts[n - 1] * 2.0 - pts[n - 2]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u)


# Each point's normal from the triangles round it (each weighed by its area), for a mesh whose winding is not yet known: the
# side pointing away from the mesh's middle.
static func _normals_of(verts: PackedVector3Array, index: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(verts.size())
	for k in range(0, index.size(), 3):
		var a := verts[index[k]]
		var f := (verts[index[k + 1]] - a).cross(verts[index[k + 2]] - a)
		for j in 3:
			n[index[k + j]] += f
	var mid := Vector3.ZERO
	for v in verts:
		mid += v
	mid /= float(maxi(verts.size(), 1))
	var outward := 0.0
	for i in verts.size():
		outward += n[i].dot(verts[i] - mid)
	var flip := -1.0 if outward < 0.0 else 1.0
	for i in n.size():
		n[i] = (n[i] * flip).normalized() if n[i].length_squared() > 1e-14 else (verts[i] - mid).normalized()
	return n


# --- garments ---------------------------------------------------------------------------------------------------------------

## The names a garment's point formulas read: its height (centimeters), the angle round it (radians, 0 at its front, a quarter
## turn its left), how far down it is (0 at its top edge, 1 at its hem), how much it faces its side and its front (the angle's
## sine and cosine), and how far down it has fallen from where it hangs to its hem (0 above, 1 at the hem).
const GARMENT_NAMES: Array[String] = ["h", "a", "u", "side", "front", "down"]
const GARMENT_RINGS_MOST := 96
const GARMENT_AROUND_MOST := 96
const GARMENT_HOLES_MOST := 4
## How far out a ring's rays start (centimeters), and how many steps each takes in to the body at most.
const GARMENT_REACH := 70.0
const GARMENT_STEPS := 40
## How far off the body a garment is kept at least, centimeters, in so many passes.
const GARMENT_KEEP := 0.35
const GARMENT_KEEP_PASSES := 3
## How far round a hole's limb (its whole bone) the cloth passes under it, against the hole's round, unless its `limb` says.
const HOLE_LIMB := 1.5

## A garment round a body as [param row] says: `{top, hem, rings, around, neck, ease, full, folds, hang, holes, slits, thick}`
## (centimeters). Rings by height from its top edge - drawn down by `neck` (how far below `top` at each angle round it) - to its
## `hem`; each point as far out as the body is there - the hull of the pieces it covers ([param cover], their fields), so it
## bridges the legs and the spine's groove as cloth does - plus an `ease`, a `full`ness and `folds`, each a number or a formula of
## where it is ([constant GARMENT_NAMES]); below `hang` it falls, never narrower than above. A hole is cut round each joint
## `holes` names (`{joint, from, to, r, limb?}`: its bone from `from` to `to` of the way along, `r` round, both sides) for an arm
## to come through, its edge laid on that round; beside its limb (the whole bone, `limb` of its round) the cloth passes under the
## limb as it lies, kept off the pieces it covers alone and over the worn things below only where it meets them
## ([method kept_off]'s `shallow`) - never pushed round the limb, so it hides there and a raised arm shows it whole. A `slit`
## (`{a, wide, below}`: degrees round from the front and wide, both sides; none at 0 wide) is cut below a height, so a skirt parts
## into panels. Kept off the whole body ([param keep], every piece's field) and the worn things below it ([param lower],
## [method worn_layer]s) by [constant GARMENT_KEEP] - its inside too - made `thick` with a rim at its edges, its UVs round (0 at
## the front) and down. `{verts, normals, index, uvs, outer_verts, outer_normals, outer_index}`, centimeters (`outer_`: its
## outside alone); {} where it is no height.
static func garment(cover: Array, keep: Array, row: Dictionary, rest: Dictionary, lower: Array = []) -> Dictionary:
	var top := float(row.get("top", 140.0))
	var hem := float(row.get("hem", 20.0))
	if top <= hem + 1.0 or cover.is_empty():
		return {}
	var rings := clampi(int(row.get("rings", 40)), 2, GARMENT_RINGS_MOST)
	var around := clampi(int(row.get("around", 48)), 8, GARMENT_AROUND_MOST)
	var hang := float(row.get("hang", top))
	var thick := clampf(float(row.get("thick", 0.3)), 0.0, 5.0)
	var cut_by := _holes(row, rest)
	var holes: Array = cut_by[0]
	var limbs: Array = cut_by[1]
	var names := PackedStringArray(GARMENT_NAMES)
	var ease_c := _formula(row.get("ease", 1.0), names)
	var full_c := _formula(row.get("full", 0.0), names)
	var folds_c := _formula(row.get("folds", 0.0), names)
	var neck_c := _formula(row.get("neck", 0.0), names)
	var angles := PackedFloat32Array()
	var tops := PackedFloat32Array()
	for j in around:
		var a := TAU * float(j) / float(around)
		angles.append(a)
		tops.append(top - maxf(Formula.run(neck_c, {"h": top, "a": a, "u": 0.0, "side": sin(a), "front": cos(a), "down": 0.0}),
			0.0))
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var base_above := PackedFloat32Array()
	base_above.resize(around)
	for k in rings + 1:
		var u := float(k) / float(rings)
		# (rings finer near the top, where the body turns most)
		var uu := pow(u, 1.15)
		var hs := PackedFloat32Array()
		for j in around:
			hs.append(lerpf(tops[j], hem, uu))
		var hull := _hull_reach(cover, hs, angles, rest)
		for j in around:
			var a := angles[j]
			var h := hs[j]
			var down := clampf((hang - h) / maxf(hang - hem, 0.001), 0.0, 1.0)
			var v := {"h": h, "a": a, "u": u, "side": sin(a), "front": cos(a), "down": down}
			var base := hull[j] + Formula.run(ease_c, v)
			if h < hang and k > 0:
				base = maxf(base, base_above[j])
			base_above[j] = base
			var r := maxf(base + Formula.run(full_c, v) + Formula.run(folds_c, v), 0.5)
			pts.append(Vector3(sin(a) * r, h, _axis_z(rest, h) + cos(a) * r))
			uvs.append(Vector2(a / TAU, u))
	# (cut: 1 by a hole, 2 by a slit - `{a: degrees round from the front, wide: degrees, below: a height}`, both sides)
	var cut := PackedByteArray()
	cut.resize(pts.size())
	var slits: Array = row.get("slits", []) if row.get("slits") is Array else []
	for i in pts.size():
		if _in_hole(pts[i], holes):
			cut[i] = 1
			continue
		var a := angles[i % around]
		for sv: Variant in slits:
			if not (sv is Dictionary):
				continue
			var sd: Dictionary = sv
			var mid := deg_to_rad(float(sd.get("a", 90.0)))
			var half := deg_to_rad(float(sd.get("wide", 10.0))) * 0.5
			var off := minf(absf(angle_difference(a, mid)), absf(angle_difference(a, -mid)))
			if half > 0.0 and off <= half and pts[i].y < float(sd.get("below", hem)):
				cut[i] = 2
	# (a hole's edge laid on its round: each point beside a cut one moved to where the grid's line between them crosses it)
	var moved := pts.duplicate()
	for i in pts.size():
		if cut[i] != 0:
			continue
		var k := i / around
		var j := i % around
		var sum := Vector3.ZERO
		var count := 0
		var jr := (j + 1) % around
		var jl := (j + around - 1) % around
		# (its eight neighbors, so a point cut off only at a corner lies on the round too)
		for nb: int in [k * around + jr, k * around + jl, i - around, i + around, (k - 1) * around + jr, (k - 1) * around + jl,
				(k + 1) * around + jr, (k + 1) * around + jl]:
			if nb < 0 or nb >= pts.size() or cut[nb] != 1:
				continue
			var lo := 0.0
			var hi := 1.0
			for step in 10:
				var m := (lo + hi) * 0.5
				if _in_hole(pts[i].lerp(pts[nb], m), holes):
					hi = m
				else:
					lo = m
			sum += pts[i].lerp(pts[nb], lo)
			count += 1
		if count > 0:
			moved[i] = sum / float(count)
	pts = moved
	var by_limb := _by_limb(pts, limbs)
	if not keep.is_empty():
		# (its inside, `thick` in from it, kept off too; in passes, a field's slope being no true distance)
		for pass_i in GARMENT_KEEP_PASSES:
			pts = _kept_out_by(keep, cover, pts, by_limb, GARMENT_KEEP + thick)
	if not lower.is_empty():
		# (off the worn things below it along its rays from its upright middle)
		var mids := PackedVector3Array()
		for q in pts:
			mids.append(Vector3(0.0, q.y, _axis_z(rest, q.y)))
		pts = kept_off(lower, pts, mids, GARMENT_KEEP + thick, by_limb)
	var index := PackedInt32Array()
	for k in rings:
		for j in around:
			var a := k * around + j
			var b := k * around + (j + 1) % around
			if cut[a] != 0 or cut[b] != 0 or cut[a + around] != 0 or cut[b + around] != 0:
				continue
			index.append_array(PackedInt32Array([a, b + around, b, a, a + around, b + around]))
	if index.is_empty():
		return {}
	# (wound to face out: its first triangle against the way out from the middle)
	var f0 := (pts[index[1]] - pts[index[0]]).cross(pts[index[2]] - pts[index[0]])
	var out0 := pts[index[0]] - Vector3(0.0, pts[index[0]].y, _axis_z(rest, pts[index[0]].y))
	if f0.dot(out0) < 0.0:
		for t in range(0, index.size(), 3):
			var keep_i := index[t + 1]
			index[t + 1] = index[t + 2]
			index[t + 2] = keep_i
	# (only the points a triangle uses: a cut one is gone)
	var remap := PackedInt32Array()
	remap.resize(pts.size())
	remap.fill(-1)
	var used := PackedVector3Array()
	var used_uv := PackedVector2Array()
	for t in index.size():
		var i := index[t]
		if remap[i] < 0:
			remap[i] = used.size()
			used.append(pts[i])
			used_uv.append(uvs[i])
		index[t] = remap[i]
	pts = used
	uvs = used_uv
	var normals := _wound_normals(pts, index)
	var outer_n := pts.size()
	if thick > 0.0:
		var got := _thickened(pts, normals, index, uvs, thick)
		pts = got[0]
		index = got[1]
		uvs = got[2]
		# (the inside, drawn in along normals that are not the body's slope, kept off again)
		if not keep.is_empty():
			pts = _kept_out_by(keep, cover, pts, _by_limb(pts, limbs), GARMENT_KEEP * 0.5)
		normals = _wound_normals(pts, index)
	index = FigureFace.oriented(pts, normals, index)
	var outer_i := PackedInt32Array()
	for t in range(0, index.size() - 2, 3):
		if index[t] < outer_n and index[t + 1] < outer_n and index[t + 2] < outer_n:
			outer_i.append_array(PackedInt32Array([index[t], index[t + 1], index[t + 2]]))
	return {"verts": pts, "normals": normals, "index": index, "uvs": uvs, "outer_verts": pts.slice(0, outer_n),
		"outer_normals": normals.slice(0, outer_n), "outer_index": outer_i}


# A garment [param row]'s `holes` on the body at rest ([param rest]): `[holes, limbs]`, each a list of `[a, b, r]` capsules, both
# sides - a hole round its bone from `from` to `to` of the way along, its limb the whole bone, `limb` of the hole's `r` round
# ([constant HOLE_LIMB] unless it says; 0 none).
static func _holes(row: Dictionary, rest: Dictionary) -> Array:
	var holes: Array = []
	var limbs: Array = []
	for hv: Variant in (row.get("holes", []) as Array if row.get("holes") is Array else []):
		if not (hv is Dictionary) or holes.size() >= GARMENT_HOLES_MOST * 2:
			continue
		var h: Dictionary = hv
		var j := String(h.get("joint", ""))
		if not rest.has(j):
			continue
		var j0: Vector3 = rest[j]
		var j1: Vector3 = rest.get(FigureBody.next_in(j, rest), j0)
		var a := j0.lerp(j1, clampf(float(h.get("from", 0.0)), 0.0, 1.0))
		var b := j0.lerp(j1, clampf(float(h.get("to", 1.0)), 0.0, 1.0))
		var r := clampf(float(h.get("r", 6.0)), 0.5, 40.0)
		var lr := r * clampf(float(h.get("limb", HOLE_LIMB)), 0.0, 4.0)
		holes.append([a, b, r])
		limbs.append([j0, j1, lr])
		if j.ends_with("_l"):
			holes.append([Vector3(-a.x, a.y, a.z), Vector3(-b.x, b.y, b.z), r])
			limbs.append([Vector3(-j0.x, j0.y, j0.z), Vector3(-j1.x, j1.y, j1.z), lr])
	return [holes, limbs]


# Which of points [param pts] are beside a hole's limb ([param limbs], `[a, b, r]` capsules): 1 for those, else 0.
static func _by_limb(pts: PackedVector3Array, limbs: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(pts.size())
	if limbs.is_empty():
		return out
	for i in pts.size():
		out[i] = 1 if _in_hole(pts[i], limbs) else 0
	return out


# Points [param pts] kept [param margin] off every piece's field ([param keep]), but those [param by_limb] marks off only the
# pieces the garment covers ([param cover]): beside a hole's limb the cloth is never pushed round it.
static func _kept_out_by(keep: Array, cover: Array, pts: PackedVector3Array, by_limb: PackedByteArray,
		margin: float) -> PackedVector3Array:
	if by_limb.count(1) == 0:
		return Props.kept_out(keep, pts, margin)
	var free := PackedVector3Array()
	var held := PackedVector3Array()
	for i in pts.size():
		if by_limb[i] != 0:
			held.append(pts[i])
		else:
			free.append(pts[i])
	free = Props.kept_out(keep, free, margin)
	held = Props.kept_out(cover, held, margin)
	var out := PackedVector3Array()
	out.resize(pts.size())
	var f := 0
	var h := 0
	for i in pts.size():
		if by_limb[i] != 0:
			out[i] = held[h]
			h += 1
		else:
			out[i] = free[f]
			f += 1
	return out


# Whether [param p] is inside any of [param holes] (`[a, b, r]` capsules).
static func _in_hole(p: Vector3, holes: Array) -> bool:
	for hole: Array in holes:
		var a: Vector3 = hole[0]
		var ab: Vector3 = (hole[1] as Vector3) - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		if p.distance_to(a + ab * t) < float(hole[2]):
			return true
	return false


# How far out from a garment's middle the hull of the body ([param cover], fields) reaches at each of [param angles] (radians,
# 0 the front), each at its own height [param hs]: each ray walked in from [constant GARMENT_REACH] to where it meets the body,
# the hull round what they meet (and the middle), and each ray's reach to that hull.
static func _hull_reach(cover: Array, hs: PackedFloat32Array, angles: PackedFloat32Array, rest: Dictionary) -> PackedFloat32Array:
	var n := angles.size()
	var lo := INF
	var hi := -INF
	var mids := PackedFloat32Array()
	for j in n:
		lo = minf(lo, hs[j])
		hi = maxf(hi, hs[j])
		mids.append(_axis_z(rest, hs[j]))
	var box := AABB(Vector3(-GARMENT_REACH, lo - 1.0, mids[0] - GARMENT_REACH), Vector3(GARMENT_REACH * 2.0,
		hi - lo + 2.0, GARMENT_REACH * 2.0))
	var nears: Array = []
	for f: Dictionary in cover:
		var nr := Props._near(f, box)
		if not (nr[0] as PackedInt32Array).is_empty():
			nears.append([f, nr])
	var t := PackedFloat32Array()
	t.resize(n)
	t.fill(GARMENT_REACH)
	var done := PackedByteArray()
	done.resize(n)
	if not nears.is_empty():
		for step in GARMENT_STEPS:
			var p := PackedVector3Array()
			for j in n:
				p.append(Vector3(sin(angles[j]) * t[j], hs[j], mids[j] + cos(angles[j]) * t[j]))
			var d := Props._union_at(nears, p)
			var moving := false
			for j in n:
				if done[j] == 1:
					continue
				if d[j] < ON * 100.0:
					done[j] = 1
					continue
				t[j] -= maxf(d[j] * STEP_SHARE, 0.15)
				if t[j] <= 0.0:
					t[j] = 0.0
					done[j] = 1
				else:
					moving = true
			if not moving:
				break
	# (the hull of what the rays met, seen from above about the middle)
	var met: Array[Vector2] = [Vector2.ZERO]
	for j in n:
		if t[j] > 0.0 and done[j] == 1:
			met.append(Vector2(sin(angles[j]), cos(angles[j])) * t[j])
	var hull := Geometry2D.convex_hull(PackedVector2Array(met))
	var out := PackedFloat32Array()
	out.resize(n)
	for j in n:
		var dir := Vector2(sin(angles[j]), cos(angles[j]))
		var far := t[j]
		for e in range(hull.size() - 1):
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, dir * GARMENT_REACH * 2.0, hull[e],
				hull[e + 1])
			if hit != null:
				far = maxf(far, (hit as Vector2).length())
		out[j] = far
	return out


# The z of a garment's middle at height [param h]: the spine's, joint to joint (below the hips, theirs).
static func _axis_z(rest: Dictionary, h: float) -> float:
	var chain: Array[String] = ["hips", "spine", "chest", "neck"]
	var below: Vector3 = rest.get("hips", Vector3.ZERO)
	if h <= below.y:
		return below.z
	for name: String in chain:
		if not rest.has(name):
			continue
		var at: Vector3 = rest[name]
		if h <= at.y:
			return lerpf(below.z, at.z, (h - below.y) / maxf(at.y - below.y, 0.001))
		below = at
	return below.z


# Each point's normal from the triangles round it as they are wound (each weighed by its area).
static func _wound_normals(verts: PackedVector3Array, index: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(verts.size())
	for k in range(0, index.size(), 3):
		var a := verts[index[k]]
		var f := (verts[index[k + 1]] - a).cross(verts[index[k + 2]] - a)
		for j in 3:
			n[index[k + j]] += f
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 1e-14 else Vector3.UP
	return n


# A sheet ([param pts], [param index] wound to face out, [param normals]) made [param thick] thick: its inside a copy drawn in
# along its normals and wound the other way, a rim joining them along every edge only one triangle has. [verts, index, uvs].
static func _thickened(pts: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array, uvs: PackedVector2Array,
		thick: float) -> Array:
	var n := pts.size()
	var verts := pts.duplicate()
	var uv := uvs.duplicate()
	for i in n:
		verts.append(pts[i] - normals[i] * thick)
		uv.append(uvs[i])
	var out := index.duplicate()
	var edges := {}
	for t in range(0, index.size(), 3):
		out.append_array(PackedInt32Array([index[t] + n, index[t + 2] + n, index[t + 1] + n]))
		for e in 3:
			var i := index[t + e]
			var j := index[t + (e + 1) % 3]
			var key := Vector2i(mini(i, j), maxi(i, j))
			if edges.has(key):
				edges[key] = Vector2i(-1, -1)
			else:
				edges[key] = Vector2i(i, j)
	for key: Vector2i in edges:
		var ij: Vector2i = edges[key]
		if ij.x < 0:
			continue
		out.append_array(PackedInt32Array([ij.y, ij.x, ij.x + n, ij.y, ij.x + n, ij.y + n]))
	return [verts, out, uv]


# --- plates and worn layers -------------------------------------------------------------------------------------------------

## A worn thing's outside ([param verts], [param normals] and triangles [param index], centimeters) as a layer what is worn over
## it keeps off ([method kept_off], [method plate]): its triangles binned by [constant LAYER_CELL].
static func worn_layer(verts: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array) -> Dictionary:
	if index.size() < 3:
		return {}
	var bins := {}
	for t in range(0, index.size() - 2, 3):
		var lo := verts[index[t]].min(verts[index[t + 1]]).min(verts[index[t + 2]])
		var hi := verts[index[t]].max(verts[index[t + 1]]).max(verts[index[t + 2]])
		for x in range(floori(lo.x / LAYER_CELL), floori(hi.x / LAYER_CELL) + 1):
			for y in range(floori(lo.y / LAYER_CELL), floori(hi.y / LAYER_CELL) + 1):
				for z in range(floori(lo.z / LAYER_CELL), floori(hi.z / LAYER_CELL) + 1):
					# (a packed array out of a dictionary is a copy: put back)
					var key := Vector3i(x, y, z)
					var bin: PackedInt32Array = bins.get(key, PackedInt32Array())
					bin.append(t)
					bins[key] = bin
	return {"verts": verts, "normals": normals, "index": index, "bins": bins}


## How far [param p] is outside layer [param layer] ([method worn_layer]) - from its nearest point on the layer's faces, along
## the layer's way out there - and that way: [depth, normal]; depth INF where none of it is within a cell or [param p] lies
## beside its edge rather than square to it ([constant LAYER_SQUARE]).
static func layer_depth(layer: Dictionary, p: Vector3) -> Array:
	var verts: PackedVector3Array = layer["verts"]
	var normals: PackedVector3Array = layer["normals"]
	var index: PackedInt32Array = layer["index"]
	var bins: Dictionary = layer["bins"]
	var c := Vector3i((p / LAYER_CELL).floor())
	var best := INF
	var bq := Vector3.ZERO
	var bt := -1
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				var ids: Variant = bins.get(c + Vector3i(dx, dy, dz))
				if ids == null:
					continue
				for t: int in (ids as PackedInt32Array):
					var q := _on_triangle(p, verts[index[t]], verts[index[t + 1]], verts[index[t + 2]])
					var d := p.distance_squared_to(q)
					if d < best:
						best = d
						bq = q
						bt = t
	if bt < 0:
		return [INF, Vector3.ZERO]
	var n := (normals[index[bt]] + normals[index[bt + 1]] + normals[index[bt + 2]]).normalized()
	var off := p - bq
	var dist := sqrt(best)
	var along := off.dot(n)
	if dist > 1e-4 and absf(along) < LAYER_SQUARE * dist:
		return [INF, n]
	return [dist if along >= 0.0 else -dist, n]


## How far along the ray from [param origin] along [param dir] (a unit) the farthest crossing of layer [param layer]'s faces
## between [param t0] and [param t1] is (centimeters); -1 where it crosses none there.
static func layer_hit(layer: Dictionary, origin: Vector3, dir: Vector3, t0: float, t1: float) -> float:
	var verts: PackedVector3Array = layer["verts"]
	var index: PackedInt32Array = layer["index"]
	var bins: Dictionary = layer["bins"]
	var far := -1.0
	var seen := {}
	var steps := maxi(ceili((t1 - t0) / LAYER_CELL), 1)
	for k in steps + 1:
		var c := Vector3i(((origin + dir * lerpf(t0, t1, float(k) / float(steps))) / LAYER_CELL).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					var ids: Variant = bins.get(c + Vector3i(dx, dy, dz))
					if ids == null:
						continue
					for t: int in (ids as PackedInt32Array):
						if seen.has(t):
							continue
						seen[t] = true
						var hit: Variant = Geometry3D.segment_intersects_triangle(origin + dir * t0, origin + dir * t1,
							verts[index[t]], verts[index[t + 1]], verts[index[t + 2]])
						if hit != null:
							far = maxf(far, ((hit as Vector3) - origin).dot(dir))
	return far


# The point of triangle [param a] [param b] [param c] nearest [param p].
static func _on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var den := va + vb + vc
	if absf(den) < 1e-12:
		return a
	return a + ab * (vb / den) + ac * (vc / den)


## Points [param pts] kept [param margin] centimeters outside each of [param layers] ([method worn_layer]), along the ray to each
## from its [param origins] point: where that ray crosses a layer's faces less than [constant LAYER_BAND] behind the point, or
## less than [param margin] in front of it, the point is moved out to the farthest crossing and the margin past it; and where
## the layer's first face past it within [constant LAYER_REACH] faces out along the ray, the point is under it, and is moved
## out past that face (a face toward the middle is another limb's layer beside it, left be) - but a point [param shallow] marks
## (1), which is only moved where it meets a layer.
static func kept_off(layers: Array, pts: PackedVector3Array, origins: PackedVector3Array, margin: float,
		shallow := PackedByteArray()) -> PackedVector3Array:
	var out := pts.duplicate()
	for layer: Dictionary in layers:
		if layer.is_empty():
			continue
		for i in out.size():
			var off := out[i] - origins[i]
			var t := off.length()
			if t < 1e-3:
				continue
			var dir := off / t
			var hit := layer_hit(layer, origins[i], dir, maxf(t - LAYER_BAND, 0.0), t + margin)
			if hit >= 0.0 and t < hit + margin:
				out[i] = origins[i] + dir * (hit + margin)
				continue
			if i < shallow.size() and shallow[i] != 0:
				continue
			var under := layer_exit(layer, origins[i], dir, t, t + LAYER_REACH)
			if under >= 0.0:
				out[i] = origins[i] + dir * (under + margin)
	return out


## The triangles of [param index] that are a worn thing's outside: each face of points [param cm] (normals [param normals],
## centimeters) looking away from the nearest of [param bones] (`[from, to]` segments), or from its middle where it names none
## - so a solid strap or a shell, inside and out, is a layer to keep off by its outer face alone.
static func outside(cm: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array,
		bones: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	if cm.is_empty():
		return out
	var mid := AABB(cm[0], Vector3.ZERO)
	for q in cm:
		mid = mid.expand(q)
	for t in range(0, index.size() - 2, 3):
		var c := (cm[index[t]] + cm[index[t + 1]] + cm[index[t + 2]]) / 3.0
		var from := on_bones(c, bones) if not bones.is_empty() else mid.get_center()
		if (normals[index[t]] + normals[index[t + 1]] + normals[index[t + 2]]).dot(c - from) > 0.0:
			out.append_array(PackedInt32Array([index[t], index[t + 1], index[t + 2]]))
	return out


## The nearest point to [param v] on [param bones] (`[from, to]` segments); [param v] itself for none.
static func on_bones(v: Vector3, bones: Array) -> Vector3:
	var best := v
	var least := INF
	for b: Array in bones:
		var c := Geometry3D.get_closest_point_to_segment(v, b[0], b[1])
		if v.distance_to(c) < least:
			least = v.distance_to(c)
			best = c
	return best


## Points [param cm] of a solid piece worn over [param layers] ([method worn_layer]s) lifted onto them whole: each moved out
## along the ray from the nearest of its [param bones] by how far the outermost layer stands off the body ([param keep], its
## fields) there, and [param margin] - so it lies on what is under it as it lay on the skin, as thick as it was. A point with
## no layer over the skin under it stays.
static func lifted(cm: PackedVector3Array, bones: Array, keep: Array, layers: Array, margin: float) -> PackedVector3Array:
	var out := cm.duplicate()
	if cm.is_empty() or layers.is_empty() or bones.is_empty():
		return out
	var box := AABB(cm[0], Vector3.ZERO)
	for q in cm:
		box = box.expand(q)
	var nears: Array = []
	for f: Dictionary in keep:
		var nr := Props._near(f, box.grow(LAYER_REACH))
		if not (nr[0] as PackedInt32Array).is_empty():
			nears.append([f, nr])
	var above := Props._union_at(nears, cm) if not nears.is_empty() else PackedFloat32Array()
	for i in cm.size():
		var from := on_bones(cm[i], bones)
		var off := cm[i] - from
		var t := off.length()
		if t < 1e-3:
			continue
		var dir := off / t
		# (where the skin is along the ray: as far in as the point stands off it)
		var skin := maxf(t - (maxf(above[i], 0.0) if not above.is_empty() else 0.0), 0.0)
		var top := -1.0
		for layer: Dictionary in layers:
			if not layer.is_empty():
				top = maxf(top, layer_exit(layer, from, dir, skin, skin + LAYER_REACH))
		if top >= 0.0:
			out[i] = cm[i] + dir * (top - skin + margin)
	return out


## How far along the ray from [param origin] along [param dir] (a unit) the first crossing of layer [param layer]'s faces
## between [param t0] and [param t1] is, where that face looks out along the ray (its normal toward [param dir]: the ray leaves
## the layer there); -1 where the first crossing faces back, or there is none.
static func layer_exit(layer: Dictionary, origin: Vector3, dir: Vector3, t0: float, t1: float) -> float:
	var verts: PackedVector3Array = layer["verts"]
	var normals: PackedVector3Array = layer["normals"]
	var index: PackedInt32Array = layer["index"]
	var bins: Dictionary = layer["bins"]
	var near := INF
	var out := false
	var seen := {}
	var steps := maxi(ceili((t1 - t0) / LAYER_CELL), 1)
	for k in steps + 1:
		var c := Vector3i(((origin + dir * lerpf(t0, t1, float(k) / float(steps))) / LAYER_CELL).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					var ids: Variant = bins.get(c + Vector3i(dx, dy, dz))
					if ids == null:
						continue
					for t: int in (ids as PackedInt32Array):
						if seen.has(t):
							continue
						seen[t] = true
						var hit: Variant = Geometry3D.segment_intersects_triangle(origin + dir * t0, origin + dir * t1,
							verts[index[t]], verts[index[t + 1]], verts[index[t + 2]])
						if hit == null:
							continue
						var d := ((hit as Vector3) - origin).dot(dir)
						if d < near:
							near = d
							out = (normals[index[t]] + normals[index[t + 1]] + normals[index[t + 2]]).dot(dir) > 0.0
	return near if out and near < INF else -1.0


## The names a plate's formulas read ([method plate]): how far along it is (`s`: a share of its bone for a `round` chart,
## degrees from its pole for a `ball`), round it (`a`: degrees from the front toward the figure's side), and the same as shares
## of the plate (`u` along, `v` round; 0 to 1).
const PLATE_NAMES: Array[String] = ["s", "a", "u", "v"]
## The most rows and columns a plate's grid has, lames a plate has and copies along its edges.
const PLATE_GRID_MOST := 80
const PLATE_LAMES_MOST := 8
const PLATE_COPIES_MOST := 96
## How far behind a worn layer a point is still taken to lie on it (centimeters): past that, behind it is inside the body.
const LAYER_BAND := 3.0
## How far out past a point a worn layer it lies under is looked for (centimeters): as thick as anything worn under another.
const LAYER_REACH := 15.0
## The cell a worn layer's triangles are binned by (centimeters), and how squarely a point must face a layer's nearest point
## to be in front of it or behind it (the cosine) rather than beside its edge.
const LAYER_CELL := 2.0
const LAYER_SQUARE := 0.7
## How squarely a worn layer must face a plate's normal to push it out (the cosine): one more aslant is beside it.
const LAYER_FACING := 0.5
## How steeply a plate rides up over the edge of a layer under it: centimeters of lift a centimeter along it.
const LAYER_RAMP := 0.5
## How far out a plate's rays reach at most (centimeters) and their step out, before each is closed on the surface by halves.
const PLATE_REACH := 30.0
const PLATE_STEP := 0.75
const PLATE_HALVES := 8
## Passes a plate's normals are smoothed in, and its inside before it is pushed out to its ease again, so it bridges the
## hollows under it as a plate does.
const PLATE_SMOOTH := 1
const PLATE_BRIDGE := 3
## Passes a plate's inside is pushed out to its ease from the nearest of what is under it, and the steps down a field's slope
## that find that nearest point.
const PLATE_EASE_PASSES := 2
const PLATE_FALL := 5

## A plate as [param row] says: a patch of the surface under it - the outermost of [param under] (the fields of the body's pieces
## it lies over) and [param lower] (the worn things below it, [method worn_layer]s) - between its cuts, pushed out by `ease`, made
## `thick`, with a `rim` rolled up along its edges `rim_wide` centimeters wide; UVs round and along. Its chart: `round` (rays
## square to the bone of `joint`, from it `s` [from, to] shares of the bone along) or `ball` (rays from `joint`, `s` [from, to]
## degrees from its pole - back up its bone, or `pole` [x, y, z]); both `a` [from, to] degrees round from the front toward the
## figure's side, `rows` by `around`. Each end of `s` may be a formula of `a`, and `ease`, `thick` and `rim` formulas of [constant
## PLATE_NAMES]. `lames` [rows over this one] makes each in order, each laid over those before it. `copies` [{shape (rivet or
## slab), size [w, h, d], every, in, edges [top, bottom, sides]}] are set along its edges, `every` centimeters apart and `in` from
## the edge. `{verts, normals, index, uvs, outer_verts, outer_normals, outer_index, lames}`, centimeters (`outer_`: its outsides
## alone; `lames`: each lame's `inner` and `outer` grids, their `normals`, `cols` a row, and the `ease` and the thickness -
## `tall`, its rim's with it - asked at each point); {} where nothing is laid.
static func plate(under: Array, lower: Array, row: Dictionary, rest: Dictionary) -> Dictionary:
	var lames: Array = []
	if row.get("lames") is Array and not (row["lames"] as Array).is_empty():
		for lv: Variant in row["lames"]:
			if lv is Dictionary and lames.size() < PLATE_LAMES_MOST:
				var one := row.duplicate()
				one.erase("lames")
				one.merge(lv as Dictionary, true)
				lames.append(one)
	else:
		lames.append(row)
	var below := lower.duplicate()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var uvs := PackedVector2Array()
	var outer_v := PackedVector3Array()
	var outer_n := PackedVector3Array()
	var made: Array = []
	var outer_i := PackedInt32Array()
	var outer_base := 0
	for one: Dictionary in lames:
		var m := _plate_one(under, below, one, rest)
		if m.is_empty():
			continue
		var base := verts.size()
		verts.append_array(m["verts"] as PackedVector3Array)
		normals.append_array(m["normals"] as PackedVector3Array)
		uvs.append_array(m["uvs"] as PackedVector2Array)
		for i: int in (m["index"] as PackedInt32Array):
			index.append(base + i)
		outer_v.append_array(m["outer_verts"] as PackedVector3Array)
		outer_n.append_array(m["outer_normals"] as PackedVector3Array)
		made.append(m["lame"])
		for i: int in (m["outer_index"] as PackedInt32Array):
			outer_i.append(outer_base + i)
		outer_base += (m["outer_verts"] as PackedVector3Array).size()
		below.append(worn_layer(m["outer_verts"] as PackedVector3Array, m["outer_normals"] as PackedVector3Array,
			m["outer_index"] as PackedInt32Array))
	if verts.is_empty():
		return {}
	return {"verts": verts, "normals": normals, "index": index, "uvs": uvs, "outer_verts": outer_v, "outer_normals": outer_n,
		"outer_index": outer_i, "lames": made}


# One plate of [method plate] (a lame).
static func _plate_one(under: Array, lower: Array, row: Dictionary, rest: Dictionary) -> Dictionary:
	var j := String(row.get("joint", ""))
	if not rest.has(j):
		return {}
	var j0: Vector3 = rest[j]
	var j1: Vector3 = rest.get(FigureBody.next_in(j, rest), j0 + Vector3.DOWN)
	var t := (j1 - j0).normalized() if j1.distance_to(j0) > 0.01 else Vector3.DOWN
	var bone := maxf(j1.distance_to(j0), 1.0)
	var ball_chart := String(row.get("chart", "round")) == "ball"
	var pole := -t
	if row.get("pole") is Array and (row["pole"] as Array).size() >= 3:
		pole = FigureBody.v3(row["pole"]).normalized()
	var axis := pole if ball_chart else t
	# (the front square to its axis, and its side - the figure's +x, the left - square to both)
	var front := (Vector3.BACK - axis * axis.z).normalized()
	var side := front.cross(axis) if front.cross(axis).x > 0.0 else axis.cross(front)
	var rows := clampi(int(row.get("rows", 20)), 2, PLATE_GRID_MOST)
	var around := clampi(int(row.get("around", 28)), 2, PLATE_GRID_MOST)
	var names := PackedStringArray(PLATE_NAMES)
	var a_span: Array = row.get("a", [-90.0, 90.0]) if row.get("a") is Array else [-90.0, 90.0]
	var a0 := float(a_span[0])
	var a1 := float(a_span[1]) if a_span.size() > 1 else a0 + 90.0
	var s_span: Array = row.get("s", [0.0, 1.0]) if row.get("s") is Array else [0.0, 1.0]
	var s0_c := _formula(s_span[0], names)
	var s1_c := _formula(s_span[1] if s_span.size() > 1 else 1.0, names)
	var ease_c := _formula(row.get("ease", 0.5), names)
	var thick_c := _formula(row.get("thick", 0.3), names)
	var rim_c := _formula(row.get("rim", 0.0), names)
	var rim_wide := clampf(float(row.get("rim_wide", 0.8)), 0.05, 10.0)
	# (the rays: each point's start and way out)
	var origin := PackedVector3Array()
	var way := PackedVector3Array()
	var vars: Array[Dictionary] = []
	for r in rows + 1:
		var u := float(r) / float(rows)
		for c in around + 1:
			var v := float(c) / float(around)
			var a := lerpf(a0, a1, v)
			var at := {"s": 0.0, "a": a, "u": u, "v": v}
			var s := lerpf(Formula.run(s0_c, at), Formula.run(s1_c, at), u)
			at["s"] = s
			vars.append(at)
			var round_dir := front * cos(deg_to_rad(a)) + side * sin(deg_to_rad(a))
			if ball_chart:
				origin.append(j0)
				way.append((axis * cos(deg_to_rad(s)) + round_dir * sin(deg_to_rad(s))).normalized())
			else:
				origin.append(j0 + t * s * bone)
				way.append(round_dir)
	var got := _surface_reach(under, lower, origin, way)
	if got.is_empty():
		return {}
	var reach: PackedFloat32Array = got[0]
	var lift: PackedFloat32Array = got[1]
	var n := origin.size()
	var cols := around + 1
	# (where a layer under it lifts it, the lift eased off round that over the rows about it, so it rides up over the edge
	# beneath rather than stepping; `ride` how much higher than it must each point is)
	var ride := _ramped(lift, origin, way, reach, rows, cols)
	var base := PackedVector3Array()
	base.resize(n)
	for i in n:
		reach[i] += ride[i]
		base[i] = origin[i] + way[i] * reach[i]
	var nrm := _grid_normals(base, way, rows, cols)
	# (its sizes along and round, for how far each point is from an edge)
	var len_u := 0.0
	var len_v := 0.0
	for c in cols:
		for r in rows:
			len_u += base[(r + 1) * cols + c].distance_to(base[r * cols + c])
	for r in rows + 1:
		for c in around:
			len_v += base[r * cols + c + 1].distance_to(base[r * cols + c])
	len_u /= float(cols)
	len_v /= float(rows + 1)
	# (a pole - an end of `s` at 0 all round a ball - and a closed round are no edges)
	var pole_top := ball_chart and absf(Formula.run(s0_c, vars[0])) < 0.5 and absf(Formula.run(s0_c, vars[around])) < 0.5
	var closed := a1 - a0 >= 359.9
	var inner := PackedVector3Array()
	var eases := PackedFloat32Array()
	var tall := PackedFloat32Array()
	var uvs := PackedVector2Array()
	for i in n:
		var at: Dictionary = vars[i]
		var e := maxf(Formula.run(ease_c, at), 0.0)
		var th := clampf(Formula.run(thick_c, at), 0.02, 5.0)
		var u := float(at["u"])
		var v := float(at["v"])
		var edge := minf((u if not pole_top else INF) * len_u, (1.0 - u) * len_u)
		if not closed:
			edge = minf(edge, minf(v, 1.0 - v) * len_v)
		var rim := maxf(Formula.run(rim_c, at), 0.0) * (1.0 - smoothstep(0.0, rim_wide, edge))
		inner.append(base[i] + nrm[i] * e)
		eases.append(e)
		tall.append(th + rim)
		uvs.append(Vector2(v, u))
	inner = _eased(under, lower, inner, nrm, eases)
	# (bridging the hollows under it, as a plate does: its inside smoothed, then pushed out to its ease again; `bridge` how much
	# higher than its ease each point stands for it)
	var plain := inner.duplicate()
	inner = _eased(under, lower, _smoothed(inner, rows, cols), nrm, eases)
	var bridge := PackedFloat32Array()
	bridge.resize(n)
	for i in n:
		bridge[i] = maxf((inner[i] - plain[i]).dot(nrm[i]), 0.0)
	# (its outside square to its inside as eased)
	nrm = _grid_normals(inner, way, rows, cols)
	var outer := PackedVector3Array()
	for i in n:
		outer.append(inner[i] + nrm[i] * tall[i])
	# (the mesh: its outside, its inside, and a wall round its edge)
	var verts := outer.duplicate()
	var normals := nrm.duplicate()
	var all_uv := uvs.duplicate()
	verts.append_array(inner)
	for i in n:
		normals.append(-nrm[i])
	all_uv.append_array(uvs)
	var index := PackedInt32Array()
	var outer_index := PackedInt32Array()
	for r in rows:
		for c in around:
			var q0 := r * cols + c
			var q1 := q0 + 1
			var q2 := q0 + cols + 1
			var q3 := q0 + cols
			outer_index.append_array(PackedInt32Array([q0, q1, q2, q0, q2, q3]))
			index.append_array(PackedInt32Array([q0 + n, q2 + n, q1 + n, q0 + n, q3 + n, q2 + n]))
	index.append_array(outer_index)
	# (its edge's segments: the top row's unless a pole, the bottom's, and each side's unless closed)
	var segs: Array[Vector2i] = []
	for c in around:
		if not pole_top:
			segs.append(Vector2i(c, c + 1))
		segs.append(Vector2i(rows * cols + c + 1, rows * cols + c))
	if not closed:
		for r in rows:
			segs.append(Vector2i(r * cols + around, (r + 1) * cols + around))
			segs.append(Vector2i((r + 1) * cols, r * cols))
	var mid := Vector3.ZERO
	for q in base:
		mid += q
	mid /= float(n)
	for sg in segs:
		var i0 := sg.x
		var i1 := sg.y
		var at := verts.size()
		var o := ((outer[i0] + outer[i1]) * 0.5 - mid)
		var wn := (o - nrm[i0] * o.dot(nrm[i0])).normalized()
		verts.append_array(PackedVector3Array([outer[i0], outer[i1], inner[i1], inner[i0]]))
		for w in 4:
			normals.append(wn)
		all_uv.append_array(PackedVector2Array([uvs[i0], uvs[i1], uvs[i1], uvs[i0]]))
		index.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))
	var m := {"verts": verts, "normals": normals, "index": index}
	var copies := _plate_copies(row, outer, nrm, rows, cols)
	if not copies.is_empty():
		var with_copies := joined([m, copies])
		for i in (copies["verts"] as PackedVector3Array).size():
			all_uv.append(Vector2.ZERO)
		m = with_copies
	return {"verts": m["verts"], "normals": m["normals"], "uvs": all_uv,
		"index": FigureFace.oriented(m["verts"] as PackedVector3Array, m["normals"] as PackedVector3Array,
			m["index"] as PackedInt32Array), "outer_verts": outer, "outer_normals": nrm, "outer_index": outer_index,
		"lame": {"inner": inner, "outer": outer, "normals": nrm, "cols": cols, "ease": eases, "tall": tall, "ride": ride,
			"bridge": bridge}}


# How far out along each ray ([param origin], [param way]) it leaves what is under it, centimeters: the fields of [param under],
# marched out from its start to the first point outside them all and closed by halves - so a ray from a limb's bone lies on that
# limb, never on the trunk across from it (unless they touch: a plate's angles keep it off the side of a limb that does) - then
# out past each worn layer of [param lower] it lies just behind ([constant LAYER_BAND]) and faces. A ray that meets nothing within
# [constant PLATE_REACH] takes its nearest neighbor's reach; [] where none meets anything.
static func _surface_reach(under: Array, lower: Array, origin: PackedVector3Array, way: PackedVector3Array) -> Array:
	var n := origin.size()
	var box := AABB(origin[0], Vector3.ZERO)
	for i in n:
		box = box.expand(origin[i]).expand(origin[i] + way[i] * PLATE_REACH)
	var nears: Array = []
	for f: Dictionary in under:
		nears.append(Props._near(f, box.grow(2.0)))
	var own := PackedInt32Array()
	own.resize(n)
	own.fill(-1)
	var reach := PackedFloat32Array()
	reach.resize(n)
	reach.fill(-1.0)
	var was_in := PackedByteArray()
	was_in.resize(n)
	var t := 0.0
	var todo := PackedInt32Array(range(n))
	while t <= PLATE_REACH and not todo.is_empty():
		var pts := PackedVector3Array()
		for i in todo:
			pts.append(origin[i] + way[i] * t)
		var inside := _inside_own(under, nears, own, todo, pts)
		var left := PackedInt32Array()
		for k in todo.size():
			var i := todo[k]
			if inside[k]:
				was_in[i] = 1
				left.append(i)
			elif was_in[i] == 1:
				reach[i] = t
			else:
				left.append(i)
		todo = left
		t += PLATE_STEP
	var met := PackedInt32Array()
	var lo := PackedFloat32Array()
	var hi := PackedFloat32Array()
	for i in n:
		if reach[i] >= 0.0:
			met.append(i)
			lo.append(maxf(reach[i] - PLATE_STEP, 0.0))
			hi.append(reach[i])
	if met.is_empty():
		return []
	for h in PLATE_HALVES:
		var pts := PackedVector3Array()
		for k in met.size():
			pts.append(origin[met[k]] + way[met[k]] * (lo[k] + hi[k]) * 0.5)
		var inside := _inside_own(under, nears, own, met, pts)
		for k in met.size():
			if inside[k]:
				lo[k] = (lo[k] + hi[k]) * 0.5
			else:
				hi[k] = (lo[k] + hi[k]) * 0.5
	for k in met.size():
		reach[met[k]] = hi[k]
	# (out past the worn layers over it: to the farthest crossing of their faces within the band, each in turn - one over
	# another lifting it again)
	var lift := PackedFloat32Array()
	lift.resize(n)
	for i in met:
		var t0 := reach[i]
		for again in 2:
			for layer: Dictionary in lower:
				if layer.is_empty():
					continue
				var hit := layer_hit(layer, origin[i], way[i], reach[i], reach[i] + LAYER_BAND)
				if hit > reach[i]:
					reach[i] = hit + 0.01
		lift[i] = reach[i] - t0
	for i in n:
		if reach[i] < 0.0:
			var best := INF
			for k in met.size():
				var d := absi(met[k] - i)
				if d < best:
					best = d
					reach[i] = reach[met[k]]
					lift[i] = lift[met[k]]
	return [reach, lift]


# Whether each of [param pts] (rays [param ids]) is inside its ray's own field ([param own]: an index into [param under], -1
# for any of them; [param nears] each field's strokes near).
static func _inside_own(under: Array, nears: Array, own: PackedInt32Array, ids: PackedInt32Array,
	pts: PackedVector3Array) -> Array[bool]:
	var out: Array[bool] = []
	out.resize(pts.size())
	out.fill(false)
	for k in under.size():
		var d := Props._sample(under[k] as Dictionary, nears[k] as Array, pts)
		for i in pts.size():
			if (own[ids[i]] < 0 or own[ids[i]] == k) and d[i] < 0.0:
				out[i] = true
	return out


# A plate's grid [param pts] ([param rows] + 1 rows of [param cols]) smoothed [constant PLATE_BRIDGE] passes: each point drawn
# halfway to its neighbors' middle, one on its edge along its edge alone.
static func _smoothed(pts: PackedVector3Array, rows: int, cols: int) -> PackedVector3Array:
	var out := pts.duplicate()
	for pass_i in PLATE_BRIDGE:
		var next := out.duplicate()
		for r in rows + 1:
			for c in cols:
				var on_row := r == 0 or r == rows
				var on_col := c == 0 or c == cols - 1
				if on_row and on_col:
					continue
				var sum := Vector3.ZERO
				var count := 0
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					if (on_row and d.x != 0) or (on_col and d.y != 0):
						continue
					var rr := r + d.x
					var cc := c + d.y
					if rr >= 0 and rr <= rows and cc >= 0 and cc < cols:
						sum += out[rr * cols + cc]
						count += 1
				if count > 0:
					next[r * cols + c] = out[r * cols + c].lerp(sum / float(count), 0.5)
		out = next
	return out


# The normals of a plate's grid [param pts] ([param rows] + 1 rows of [param cols]), each facing out along its ray's [param way],
# smoothed [constant PLATE_SMOOTH] passes.
static func _grid_normals(pts: PackedVector3Array, way: PackedVector3Array, rows: int, cols: int) -> PackedVector3Array:
	var n := pts.size()
	var around := cols - 1
	var nrm := PackedVector3Array()
	nrm.resize(n)
	for r in rows + 1:
		for c in cols:
			var i := r * cols + c
			var du := pts[mini(r + 1, rows) * cols + c] - pts[maxi(r - 1, 0) * cols + c]
			var dv := pts[r * cols + mini(c + 1, around)] - pts[r * cols + maxi(c - 1, 0)]
			var nn := du.cross(dv).normalized()
			if nn.dot(way[i]) < 0.0:
				nn = -nn
			nrm[i] = nn if nn.length_squared() > 0.5 else way[i]
	for pass_i in PLATE_SMOOTH:
		var sm := nrm.duplicate()
		for r in rows + 1:
			for c in cols:
				var sum := nrm[r * cols + c] * 2.0
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var rr := r + d.x
					var cc := c + d.y
					if rr >= 0 and rr <= rows and cc >= 0 and cc < cols:
						sum += nrm[rr * cols + cc]
				sm[r * cols + c] = sum.normalized()
		nrm = sm
	return nrm


# How much higher than it must each point of a plate's grid ([param rows] + 1 rows of [param cols]) rides, so that where the
# layers under it lift it ([param lift] along its ray, [param origin] and [param way], reaching [param reach]) the lift falls
# off round it by no more than [constant LAYER_RAMP] a centimeter.
static func _ramped(lift: PackedFloat32Array, origin: PackedVector3Array, way: PackedVector3Array, reach: PackedFloat32Array,
		rows: int, cols: int) -> PackedFloat32Array:
	var n := lift.size()
	var top := lift.duplicate()
	var at := PackedVector3Array()
	at.resize(n)
	for i in n:
		at[i] = origin[i] + way[i] * (reach[i] - lift[i])
	for pass_i in maxi(rows, cols):
		var changed := false
		for r in rows + 1:
			for c in cols:
				var i := r * cols + c
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var rr := r + d.x
					var cc := c + d.y
					if rr < 0 or rr > rows or cc < 0 or cc >= cols:
						continue
					var j := rr * cols + cc
					var want := top[j] - at[i].distance_to(at[j]) * LAYER_RAMP
					if want > top[i] + 1e-4:
						top[i] = want
						changed = true
		if not changed:
			break
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = top[i] - lift[i]
	return out


# Points [param pts] each pushed out to its [param ease] (centimeters) from the nearest of what is under it: [param under]'s
# fields (the nearest point found by falling down their slope, [constant PLATE_FALL] steps) and [param lower]'s layers that
# face the way it does ([param nrm], [constant LAYER_FACING]).
static func _eased(under: Array, lower: Array, pts: PackedVector3Array, nrm: PackedVector3Array,
	ease: PackedFloat32Array) -> PackedVector3Array:
	var box := AABB(pts[0], Vector3.ZERO)
	for q in pts:
		box = box.expand(q)
	var nears: Array = []
	for f: Dictionary in under:
		nears.append(Props._near(f, box.grow(4.0)))
	var out := pts.duplicate()
	for pass_i in PLATE_EASE_PASSES:
		var on := nearest_on(under, nears, out)
		for i in out.size():
			var off := out[i] - on[i]
			var d := off.length()
			if d < ease[i] and d > 1e-4:
				out[i] += off / d * (ease[i] - d)
		for layer: Dictionary in lower:
			if layer.is_empty():
				continue
			for i in out.size():
				var got := layer_depth(layer, out[i])
				var d := float(got[0])
				if d < ease[i] and d > -LAYER_BAND and (got[1] as Vector3).dot(nrm[i]) > LAYER_FACING:
					out[i] += (got[1] as Vector3) * (ease[i] - d)
	return out


## The point of the surface of fields [param under] (their union; [param nears] each one's strokes near) nearest each of
## [param pts]: found by falling down the union's slope, [constant PLATE_FALL] steps.
static func nearest_on(under: Array, nears: Array, pts: PackedVector3Array) -> PackedVector3Array:
	var q := pts.duplicate()
	if under.is_empty():
		return q
	var h := 0.05
	var probes: Array[Vector3] = [Vector3(h, 0, 0), Vector3(-h, 0, 0), Vector3(0, h, 0), Vector3(0, -h, 0), Vector3(0, 0, h),
		Vector3(0, 0, -h)]
	for step in PLATE_FALL:
		var at := PackedVector3Array()
		for p in q:
			at.append(p)
			for o in probes:
				at.append(p + o)
		var d := _union_of(under, nears, at)
		for i in q.size():
			var b := i * 7
			var g := Vector3(d[b + 1] - d[b + 2], d[b + 3] - d[b + 4], d[b + 5] - d[b + 6]) / (2.0 * h)
			var gg := g.length_squared()
			if gg > 1e-8:
				q[i] -= g * d[b] / gg
	return q


# The union of fields [param under] ([param nears] each one's strokes near) at each of [param pts].
static func _union_of(under: Array, nears: Array, pts: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(pts.size())
	out.fill(INF)
	for k in under.size():
		var d := Props._sample(under[k] as Dictionary, nears[k] as Array, pts)
		for i in pts.size():
			out[i] = minf(out[i], d[i])
	return out


# The copies along a plate's edges ([method plate]'s `copies`): each set on its outside ([param outer], [param nrm]: a grid of
# [param rows] + 1 rows of [param cols]), turned to the edge, half sunk.
static func _plate_copies(row: Dictionary, outer: PackedVector3Array, nrm: PackedVector3Array, rows: int,
	cols: int) -> Dictionary:
	var list: Array = []
	var count := 0
	for cv: Variant in (row.get("copies", []) as Array if row.get("copies") is Array else []):
		if not (cv is Dictionary):
			continue
		var cd: Dictionary = cv
		var size := FigureBody.v3(cd.get("size", [0.6, 0.4, 0.6]))
		var every := maxf(float(cd.get("every", 3.0)), 0.3)
		var inset := maxf(float(cd.get("in", 0.6)), 0.0)
		var slab := String(cd.get("shape", "rivet")) == "slab"
		var edges: Array = cd.get("edges", ["bottom"]) if cd.get("edges") is Array else ["bottom"]
		# (each edge a line of grid points, with the next line in toward the middle)
		var lines: Array = []
		if edges.has("top"):
			lines.append([range(cols), cols])
		if edges.has("bottom"):
			lines.append([range(rows * cols, rows * cols + cols), -cols])
		if edges.has("sides"):
			var first: Array = []
			var last: Array = []
			for r in rows + 1:
				first.append(r * cols)
				last.append(r * cols + cols - 1)
			lines.append([first, 1])
			lines.append([last, -1])
		for line: Array in lines:
			var ids: Array = line[0]
			var step_in := int(line[1])
			var walked := every * 0.5
			for k in range(1, ids.size()):
				var i0 := int(ids[k - 1])
				var i1 := int(ids[k])
				var seg := outer[i1] - outer[i0]
				var l := seg.length()
				while walked <= l and count < PLATE_COPIES_MOST:
					var f := walked / l
					var at := outer[i0].lerp(outer[i1], f)
					var nn := nrm[i0].lerp(nrm[i1], f).normalized()
					var inward := (outer[clampi(i0 + step_in, 0, outer.size() - 1)] - outer[i0]).normalized()
					at += inward * inset + nn * size.y * 0.15
					var along := seg.normalized()
					var axes := Basis(along, nn, along.cross(nn).normalized())
					list.append(ball(at, size * 0.5, axes, 6 if not slab else 4, 10 if not slab else 8, 2.0 if not slab else 6.0))
					count += 1
					walked += every
				walked -= l
	return joined(list) if not list.is_empty() else {}


# --- hair -------------------------------------------------------------------------------------------------------------------

## A hairline and the cap's thickness as a row writes them ([param d]) made safe: `{middle, hairline: [[degrees, up]...],
## ragged: [amount, every, amount, every], thick: [at the hairline, at the top], rise: [up, up], fade, most}` - heights
## (centimeters) over `middle`, degrees round it from the front.
static func hairline_row(d: Dictionary) -> Dictionary:
	var table := PackedVector2Array()
	for r: Variant in (d.get("hairline", []) as Array if d.get("hairline") is Array else []):
		if r is Array and (r as Array).size() >= 2:
			table.append(Vector2(deg_to_rad(float(r[0])), float(r[1])))
	if table.is_empty():
		table = PackedVector2Array([Vector2(0, 0), Vector2(PI, 0)])
	var rag: Array = d.get("ragged", [0, 9, 0, 17]) if d.get("ragged") is Array else [0, 9, 0, 17]
	var thick := FigureBody.v2(d.get("thick"), Vector2(0.16, 1.28))
	var rise := FigureBody.v2(d.get("rise"), Vector2(1, 9))
	return {"middle": FigureBody.v3(d.get("middle")), "hairline": table,
		"ragged": PackedFloat32Array([float(rag[0]), float(rag[1]), float(rag[2]), float(rag[3])]) if rag.size() >= 4
			else PackedFloat32Array([0, 9, 0, 17]),
		"thick": thick, "rise": Vector2(rise.x, maxf(rise.y, rise.x + 0.01)),
		"fade": maxf(float(d.get("fade", 1.2)), 0.01), "most": maxf(thick.x, thick.y)}


## How high hairline [param c] ([method hairline_row]) stands at [param az] round its middle (radians from the front; either
## side alike), centimeters over its middle: its table, ragged near the front.
static func hairline_at(az: float, c: Dictionary) -> float:
	var a := absf(az)
	var table: PackedVector2Array = c["hairline"]
	var h := table[table.size() - 1].y
	if a <= table[0].x:
		h = table[0].y
	else:
		for i in range(1, table.size()):
			if a <= table[i].x:
				h = lerpf(table[i - 1].y, table[i].y, (a - table[i - 1].x) / maxf(table[i].x - table[i - 1].x, 1e-6))
				break
	var rag: PackedFloat32Array = c["ragged"]
	return h + (rag[0] * sin(az * rag[1]) + rag[2] * sin(az * rag[3] + 1.0)) * clampf(1.2 - a, 0.0, 1.0)


## How far point [param p] is over hairline [param c] (centimeters; below 0 under it), and the cap's thickness there: as thick
## as its `thick` from the hairline to the top, rising over `rise`, faded in over `fade` above the hairline.
static func over_hairline(p: Vector3, c: Dictionary) -> float:
	var q := p - (c["middle"] as Vector3)
	return q.y - hairline_at(atan2(absf(q.x), q.z), c)


static func cap_thick(p: Vector3, c: Dictionary) -> float:
	var q := p - (c["middle"] as Vector3)
	var above := q.y - hairline_at(atan2(absf(q.x), q.z), c)
	var t: Vector2 = c["thick"]
	var rise: Vector2 = c["rise"]
	return lerpf(t.x, t.y, clampf((q.y - rise.x) / (rise.y - rise.x), 0.0, 1.0)) * smoothstep(0.0, float(c["fade"]), above)


## A hair cap over field [param f] as [param row] says ([method hairline_row]), wrapped from [param mid] at `level`: the skin
## grown by the cap's thickness, kept above its hairline (less `under`). `{verts, normals, index}`.
static func cap(f: Dictionary, row: Dictionary, mid: Vector3) -> Dictionary:
	var c := hairline_row(row)
	var m := FigureParts.wrap(f,
		{"middle": mid, "level": clampi(int(row.get("level", 4)), 1, LEVEL_MOST), "dense": [], "openings": [],
		"grow": c})
	var verts: PackedVector3Array = m["verts"]
	var normals: PackedVector3Array = m["normals"]
	var index: PackedInt32Array = m["index"]
	var under := float(row.get("under", 0.2))
	var h := PackedFloat32Array()
	h.resize(verts.size())
	for i in verts.size():
		var p := verts[i]
		p.x = absf(p.x)
		h[i] = over_hairline(p, c) + under
	# (a triangle with any corner over the line is kept, and each corner under it moved to where its edges toward the corners
	# over it cross the line: the cap's edge follows the hairline, not its triangles)
	var keep := PackedByteArray()
	keep.resize(verts.size())
	var cross := PackedVector3Array()
	cross.resize(verts.size())
	var cross_n := PackedVector3Array()
	cross_n.resize(verts.size())
	var crossings := PackedInt32Array()
	crossings.resize(verts.size())
	for k in range(0, index.size(), 3):
		var any := false
		for j in 3:
			any = any or h[index[k + j]] > 0.0
		if not any:
			continue
		for j in 3:
			var a := index[k + j]
			keep[a] = 1
			if h[a] > 0.0:
				continue
			for o: int in [1, 2]:
				var b := index[k + (j + o) % 3]
				if h[b] > 0.0:
					var t := h[a] / (h[a] - h[b])
					cross[a] += verts[a].lerp(verts[b], t)
					cross_n[a] += normals[a].lerp(normals[b], t)
					crossings[a] += 1
	var moved := verts.duplicate()
	var moved_n := normals.duplicate()
	for i in verts.size():
		if crossings[i] > 0:
			moved[i] = cross[i] / float(crossings[i])
			moved_n[i] = cross_n[i].normalized()
	var shown := PackedInt32Array()
	for k in range(0, index.size(), 3):
		if keep[index[k]] == 1 and keep[index[k + 1]] == 1 and keep[index[k + 2]] == 1 \
				and (h[index[k]] > 0.0 or h[index[k + 1]] > 0.0 or h[index[k + 2]] > 0.0):
			shown.append_array(PackedInt32Array([index[k], index[k + 1], index[k + 2]]))
	return _kept({"verts": moved, "normals": moved_n, "index": shown}, keep)


# Mesh [param m] with only its triangles whose corners are all [param keep], its points renumbered.
static func _kept(m: Dictionary, keep: PackedByteArray) -> Dictionary:
	var verts: PackedVector3Array = m["verts"]
	var normals: PackedVector3Array = m["normals"]
	var index: PackedInt32Array = m["index"]
	var at := PackedInt32Array()
	at.resize(verts.size())
	at.fill(-1)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var i2 := PackedInt32Array()
	for k in range(0, index.size(), 3):
		if keep[index[k]] == 0 or keep[index[k + 1]] == 0 or keep[index[k + 2]] == 0:
			continue
		for j in 3:
			var i := index[k + j]
			if at[i] < 0:
				at[i] = v2.size()
				v2.append(verts[i])
				n2.append(normals[i])
			i2.append(at[i])
	return {"verts": v2, "normals": n2, "index": i2}


## The names a tuft's formulas read, beside those its `let` names: its root's place over the hair's middle (`x` its side,
## `up`, `fwd`, `az` round from the front and `above` its hairline, centimeters and radians), `u` how far along its line, `r1`
## to `r4` a draw for each tuft and `c1` `c2` for its clump, each from 0 to 1.
const TUFT_NAMES := ["x", "up", "fwd", "az", "above", "u", "r1", "r2", "r3", "r4", "c1", "c2"]
## The most tufts a row makes, and the most steps along one.
const TUFTS_MOST := 6000
const TUFT_STEPS_MOST := 32
## How near a tuft may come to the skin it grows from before it is pushed back out (centimeters).
const TUFT_OFF := 0.1

static var _formulas := {}
static var _formulas_lock := Mutex.new()


## Ribbons of hair rooted on a skin ([param f], a piece's field; grown by its cap where `cap` gives one), as [param row] says:
## `{seed, count, line | cover, length, width, lift, curl, let, comb, steps, segs, thick, sink, clump, color, tip}`. Roots lie
## along a `line` of stations `[x, y, half-width, angle]` (a brow: traced onto the skin from the front, spread `spread` along it,
## each tuft laid at its station's angle in the face's plane) or over the `cover` of the skin above the cap's hairline. Each
## tuft's length, width, lift off the skin and curl back toward it are formulas of its root ([constant TUFT_NAMES], and the named
## values of `let`, worked in order); a covering's are combed (`comb`: away from a `whorl`, a `sweep` and a `fall` each weighed by
## a formula, a `toss` the same for a whole clump, `jitter` for each, a `part` away from the middle), clumped (`clump`: so many to
## a clump, their tips drawn together by `pull`, their lengths drawn from `lengths`), and kept `off` the skin (centimeters).
## Colored from `color` at the root to `tip`, each tuft a tone of its own. Long hair `hang`s ([method _hung]): each clump's middle
## path a guide that falls under its weight, kept off the skin and off [param world] (`{fields, layers}`: the body's other pieces
## and the worn things on it), and its tufts carried along it. `{verts, normals, index, colors, roots, paths}`, centimeters:
## `paths` each step's points, every tuft's in order; hung hair adds `rides`, the point of `paths` each vertex goes with (step k
## of tuft i at k * tufts + i).
static func tufts(f: Dictionary, row: Dictionary, mid: Vector3, world: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(row.get("seed", 1))
	var c: Dictionary = hairline_row(row["cap"] as Dictionary) if row.get("cap") is Dictionary else {}
	var openings: Array = [c] if not c.is_empty() else []
	var hair_mid: Vector3 = c["middle"] if not c.is_empty() else FigureBody.v3(row.get("middle"), mid)
	var count := clampi(int(row.get("count", 200)), 1, TUFTS_MOST)
	var nears := {"grow": float(c.get("most", 0.0))}
	var boxes := _boxes(f, float(c.get("most", 0.0)))
	var roots := PackedVector3Array()
	var us := PackedFloat32Array()
	var angles := PackedFloat32Array()
	if row.get("line") is Array and (row["line"] as Array).size() >= 2:
		var line: Array = row["line"]
		var spread := FigureBody.v2(row.get("spread"), Vector2(1.3, 1.6))
		for i in count:
			# (along the line as a Kumaraswamy draw - a beta's shape - then across it by its width)
			var u := pow(1.0 - pow(1.0 - rng.randf(), 1.0 / maxf(spread.y, 0.1)), 1.0 / maxf(spread.x, 0.1))
			var st := _station(line, u)
			var at := Vector3(st[0], st[1] + (rng.randf() - 0.5) * st[2] * 2.3, 0.0)
			roots.append(at)
			us.append(u)
			angles.append(st[3] + rng.randfn(0.0, float(row.get("angle_spread", 0.22))))
		# (each traced onto the skin from the front)
		var front := PackedVector3Array()
		var dirs := PackedVector3Array()
		for p in roots:
			var from := Vector3(p.x, p.y, mid.z + 30.0)
			dirs.append(Vector3.FORWARD)
			front.append(from)
		roots = _traced(f, openings, front, dirs, boxes, nears)
	else:
		var dirs := PackedVector3Array()
		var want := count * 3
		for i in want:
			dirs.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
		var pts := PackedVector3Array()
		var r0 := 1.0
		for b: AABB in boxes:
			for k in 8:
				r0 = maxf(r0, (b.get_endpoint(k) - mid).length() + 0.5)
		_march(f, openings, mid, dirs, pts, 0, r0, boxes, nears)
		var inset := float(row.get("inset", 0.3))
		for p in pts:
			if roots.size() >= count:
				break
			var q := p
			q.x = absf(q.x)
			if c.is_empty() or over_hairline(q, c) > inset:
				roots.append(p)
				us.append(0.0)
				angles.append(0.0)
	var n := roots.size()
	if n == 0:
		return {}
	var all := PackedInt32Array()
	all.resize(n)
	for i in n:
		all[i] = i
	var normals := _slopes(f, openings, roots, all, nears, boxes)
	for i in n:
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-12 else (roots[i] - mid).normalized()
	# (clumps: each tuft to the nearest of so many chosen roots)
	var per_clump := maxi(int((row.get("clump", {}) as Dictionary).get("size", 1)) if row.get("clump") is Dictionary else 1, 1)
	var m := maxi(n / per_clump, 1)
	var centres := PackedVector3Array()
	for k in m:
		centres.append(roots[rng.randi_range(0, n - 1)])
	var which := PackedInt32Array()
	which.resize(n)
	for i in n:
		var best := 0
		var bd := INF
		for k in m:
			var dd := roots[i].distance_squared_to(centres[k])
			if dd < bd:
				bd = dd
				best = k
		which[i] = best
	var cr1 := PackedFloat32Array()
	var cr2 := PackedFloat32Array()
	var toss_dir := PackedVector3Array()
	for k in m:
		cr1.append(rng.randf())
		cr2.append(rng.randf())
		toss_dir.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
	# (each tuft's numbers from its formulas)
	var lets: Array = []
	var names := PackedStringArray(TUFT_NAMES)
	if row.get("let") is Dictionary:
		for k: Variant in row["let"]:
			lets.append([String(k), _formula(row["let"][k], names)])
			names.append(String(k))
	var fields := {}
	for key: String in ["length", "width", "lift", "curl"]:
		fields[key] = _formula(row.get(key, 0.0), names)
	var comb: Dictionary = row.get("comb", {}) if row.get("comb") is Dictionary else {}
	for key: String in ["sweep", "fall", "toss", "jitter", "part"]:
		fields[key] = _formula(comb.get(key, 0.0), names)
	var whorl := FigureBody.v3(comb.get("whorl"), hair_mid + Vector3(0, 9, -5))
	var sweep_dir := FigureBody.v3(comb.get("toward"), Vector3.RIGHT)
	var clump_row: Dictionary = row.get("clump", {}) if row.get("clump") is Dictionary else {}
	var lengths := FigureBody.v2(clump_row.get("lengths"), Vector2(1, 1))
	var dirs := PackedVector3Array()
	var L := PackedFloat32Array()
	var W := PackedFloat32Array()
	var lift := PackedFloat32Array()
	var curl := PackedFloat32Array()
	for i in n:
		var q := roots[i] - hair_mid
		var vars := {"x": absf(q.x), "up": q.y, "fwd": q.z, "az": atan2(absf(q.x), q.z), "u": us[i],
			"above": over_hairline(Vector3(absf(roots[i].x), roots[i].y, roots[i].z), c) if not c.is_empty() else 0.0,
			"r1": rng.randf(), "r2": rng.randf(), "r3": rng.randf(), "r4": rng.randf(), "c1": cr1[which[i]],
			"c2": cr2[which[i]]}
		for l: Array in lets:
			vars[l[0]] = Formula.run(l[1] as Array, vars)
		var nn := normals[i]
		var d: Vector3
		if row.get("line") is Array:
			var s := 1.0 if roots[i].x >= 0.0 else -1.0
			d = Vector3(cos(angles[i]) * s, sin(angles[i]), 0.0)
		else:
			d = _along(roots[i] - whorl, nn) + sweep_dir * Formula.run(fields["sweep"], vars) \
				+ _along(Vector3.DOWN, nn) * Formula.run(fields["fall"], vars) \
				+ toss_dir[which[i]] * Formula.run(fields["toss"], vars) \
				+ Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * Formula.run(fields["jitter"], vars) \
				+ _along(Vector3(signf(roots[i].x), 0, 0), nn) * Formula.run(fields["part"], vars)
		dirs.append(_along(d, nn))
		L.append(maxf(Formula.run(fields["length"], vars) * lerpf(lengths.x, lengths.y, cr1[which[i]]), 0.01))
		W.append(maxf(Formula.run(fields["width"], vars), 0.005))
		lift.append(Formula.run(fields["lift"], vars))
		curl.append(Formula.run(fields["curl"], vars))
	# (each tuft's path: off the skin by its lift, curling back toward it, and pushed out where it comes too near)
	var steps := clampi(int(row.get("steps", 5)), 1, TUFT_STEPS_MOST)
	var sink := float(row.get("sink", 0.15))
	var paths: Array[PackedVector3Array] = []
	var p := PackedVector3Array()
	var d := PackedVector3Array()
	p.resize(n)
	d.resize(n)
	for i in n:
		p[i] = roots[i] - normals[i] * sink
		d[i] = dirs[i] * cos(lift[i]) + normals[i] * sin(lift[i])
	paths.append(p.duplicate())
	var off := float(row.get("off", TUFT_OFF))
	for k in range(1, steps + 1):
		for i in n:
			d[i] = (d[i] - normals[i] * (curl[i] / float(steps))).normalized()
			p[i] += d[i] * (L[i] / float(steps))
		_kept_off(f, openings, p, all, nears, boxes, off)
		paths.append(p.duplicate())
	var hung := row.get("hang") is Dictionary
	if hung:
		var got := _hung(paths, which, m, row["hang"] as Dictionary, f, openings, nears, boxes, world, hair_mid, rng)
		paths = got["paths"]
	# (clumped: the tips drawn toward their clump's)
	var pull := float(clump_row.get("pull", 0.0))
	if pull > 0.0 and per_clump > 1:
		var meet := PackedVector3Array()
		meet.resize(m)
		var cnt := PackedInt32Array()
		cnt.resize(m)
		for i in n:
			meet[which[i]] += paths[steps][i]
			cnt[which[i]] += 1
		for k in range(1, steps + 1):
			var a := float(k) / float(steps)
			var row_k: PackedVector3Array = paths[k]
			for i in n:
				row_k[i] += (meet[which[i]] / float(maxi(cnt[which[i]], 1)) - paths[steps][i]) * pull * a * a
			paths[k] = row_k
		for k in range(1, steps + 1):
			if hung:
				paths[k] = _hair_kept(paths[k], all, f, openings, nears, boxes, world.get("fields", []) as Array,
					world.get("layers", []) as Array, float((row["hang"] as Dictionary).get("off", 0.3)))
			else:
				_kept_off(f, openings, paths[k], all, nears, boxes, off)
	# (a hung tuft lies flat to what is nearest under it: the way it would be pushed off it from a little farther out)
	var faces: Array[PackedVector3Array] = []
	if hung:
		var reach := float((row["hang"] as Dictionary).get("off", 0.3)) + HAIR_FACE_REACH
		for k in steps + 1:
			var probe := _hair_kept(paths[k], all, f, openings, nears, boxes, world.get("fields", []) as Array,
				world.get("layers", []) as Array, reach)
			var face := PackedVector3Array()
			face.resize(n)
			for i in n:
				var push := probe[i] - paths[k][i]
				if push.length_squared() > 1e-8:
					face[i] = push.normalized()
				else:
					var q := paths[k][i] - hair_mid
					q.y *= clampf(1.0 + q.y / 10.0, 0.0, 1.0)
					face[i] = q.normalized() if q.length_squared() > 1e-6 else normals[i]
			faces.append(face)
	# (the mesh: a flattened ring at each step, tapering to the tip)
	var segs := clampi(int(row.get("segs", 5)), 3, 12)
	var thick := clampf(float(row.get("thick", 0.4)), 0.05, 1.0)
	var base := Color(String(row.get("color", "#c4542a"))).srgb_to_linear()
	var tip := Color(String(row.get("tip", row.get("color", "#c4542a")))).srgb_to_linear()
	var tones := FigureBody.v2(row.get("tones"), Vector2(0.86, 1.14))
	var root_dark := float(row.get("root_dark", 0.28))
	var tip_share := float(row.get("tip_share", 0.45))
	var verts := PackedVector3Array()
	var vnorm := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var rides := PackedInt32Array()
	var per := steps + 1
	for i in n:
		var first := verts.size()
		var tone := rng.randf_range(tones.x, tones.y)
		for k in steps:
			var a: Vector3 = paths[k][i]
			var t := (paths[k + 1][i] - a).normalized()
			var face: Vector3 = faces[k][i] if hung else normals[i]
			var side := t.cross(face)
			side = side.normalized() if side.length_squared() > 1e-8 else t.cross(normals[i]).normalized()
			var up := side.cross(t)
			var w := W[i] * pow(1.0 - float(k) / float(steps), 0.7)
			var along := float(k) / float(steps)
			var col := _tuft_color(base, tip, tone, along, root_dark, tip_share)
			for j in segs:
				var ph := TAU * float(j) / float(segs)
				var o := side * cos(ph) * w * 0.5 + up * sin(ph) * w * 0.5 * thick
				verts.append(a + o)
				vnorm.append((side * cos(ph) + up * sin(ph) / thick).normalized())
				colors.append(col)
				if hung:
					rides.append(k * n + i)
		if hung:
			rides.append(steps * n + i)
		verts.append(paths[steps][i])
		vnorm.append(dirs[i])
		colors.append(_tuft_color(base, tip, tone, 1.0, root_dark, tip_share))
		var tip_i := first + steps * segs
		for k in steps - 1:
			for j in segs:
				var a := first + k * segs + j
				var b := first + k * segs + (j + 1) % segs
				index.append_array(PackedInt32Array([a, b, b + segs, a, b + segs, a + segs]))
		for j in segs:
			index.append_array(PackedInt32Array([first + (steps - 1) * segs + j, first + (steps - 1) * segs + (j + 1) % segs,
				tip_i]))
	var out := {"verts": verts, "normals": vnorm, "index": FigureFace.oriented(verts, vnorm, index), "colors": colors,
		"roots": roots, "paths": paths}
	if hung:
		out["rides"] = rides
	return out


## Weights [param w] (`[bones, weights]`, [param per] to a point) worked for a few points, given to each vertex from the point
## [param rides] names for it.
static func ridden(w: Array, rides: PackedInt32Array, per: int) -> Array:
	var wb: PackedInt32Array = w[0]
	var wv: PackedFloat32Array = w[1]
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	bones.resize(rides.size() * per)
	ws.resize(rides.size() * per)
	for i in rides.size():
		for k in per:
			bones[i * per + k] = wb[rides[i] * per + k]
			ws[i * per + k] = wv[rides[i] * per + k]
	return [bones, ws]


## How far past its `off` (centimeters) a hung tuft feels for what is under it, to lie flat to it.
const HAIR_FACE_REACH := 1.5

## How long hair's guides settle ([method _hung]) once grown: passes, each a fall of so many centimeters where a guide is
## past its hold, the lengths held and every point kept off what is under it.
const HANG_PASSES := 12
const HANG_FALL := 0.6

# Tufts [param paths] (each step's points, every tuft's; [param which] each one's clump of [param m]) hung as long hair as
# [param hang] says (`{off, volume, hold, spread, wave, fan, draw}`). Each clump's guide starts at its tufts' mean root and first
# step and grows a step at a time along the skin the way it was combed for `hold` centimeters, turning after to fall, leaning
# out to the side by `spread` (out from the head's middle [param hair_mid], across the body); then settles
# ([constant HANG_PASSES]), its steps' lengths held from the root out. A guide is kept `off` plus `volume` centimeters off the
# skin ([param f], [param openings], [param nears], [param boxes]) and [param world]'s fields and layers, the volume coming in
# over its hold; then is waved (`wave` [height, length] centimeters, sideways to the head, as it leaves its hold). Each
# tuft rides its guide at its root's offset from the guide's, widened along it by `fan` (so locks that part keep covering)
# and drawn in toward the tip by `draw`, and is kept `off` again.
static func _hung(paths: Array[PackedVector3Array], which: PackedInt32Array, m: int, hang: Dictionary, f: Dictionary,
		openings: Array, nears: Dictionary, boxes: Array, world: Dictionary, hair_mid: Vector3,
		rng: RandomNumberGenerator) -> Dictionary:
	var steps := paths.size() - 1
	var n := paths[0].size()
	var per := steps + 1
	var cnt := PackedInt32Array()
	cnt.resize(m)
	for i in n:
		cnt[which[i]] += 1
	# (the guides, flat: clump c's step k at c * per + k; their roots and first steps the means of their tufts')
	var g := PackedVector3Array()
	g.resize(m * per)
	for k in 2:
		for i in n:
			g[which[i] * per + k] += paths[k][i]
	var seg := PackedFloat32Array()
	seg.resize(m)
	for c in m:
		for k in 2:
			g[c * per + k] /= float(maxi(cnt[c], 1))
	for k in steps:
		for i in n:
			seg[which[i]] += paths[k + 1][i].distance_to(paths[k][i]) / float(steps) / float(maxi(cnt[which[i]], 1))
	var off := float(hang.get("off", 0.3))
	var volume := float(hang.get("volume", 0.0))
	var spread := float(hang.get("spread", 0.0))
	var hold := maxf(float(hang.get("hold", 6.0)), 0.01)
	var mean_seg := 0.0
	for c in m:
		mean_seg += seg[c] / float(m)
	var offs := PackedFloat32Array()
	offs.resize(per)
	for k in per:
		offs[k] = off + volume * smoothstep(0.0, 0.6 * hold, mean_seg * float(k))
	var fields: Array = world.get("fields", [])
	var layers: Array = world.get("layers", [])
	# (grown: each step along the skin from the last, turning from the comb to the fall past the hold)
	var heading := PackedVector3Array()
	heading.resize(m)
	var held := PackedFloat32Array()
	held.resize(m * per)
	for c in m:
		heading[c] = (g[c * per + 1] - g[c * per]).normalized()
		held[c * per] = 1.0
		held[c * per + 1] = 1.0
	for k in range(2, per):
		var at := PackedVector3Array()
		var ids := PackedInt32Array()
		for c in m:
			at.append(g[c * per + k - 1])
			ids.append(c)
		var slope := _slopes(f, openings, at, ids, nears, boxes)
		for c in m:
			var w := 1.0 - smoothstep(0.4 * hold, 1.4 * hold, seg[c] * float(k - 1))
			held[c * per + k] = w
			var nn := slope[c].normalized() if slope[c].length_squared() > 1e-12 else (at[c] - hair_mid).normalized()
			var d := (_along(heading[c], nn) * w + _fall_of(at[c], hair_mid, spread) * (1.0 - w)).normalized()
			heading[c] = d
			g[c * per + k] = at[c] + d * seg[c]
		g = _hair_kept(g, _step_ids(m, per, k), f, openings, nears, boxes, fields, layers, offs[k])
	# (settled: past the hold each falls, its lengths held, kept off)
	var free := PackedInt32Array()
	for c in m:
		for k in range(2, per):
			free.append(c * per + k)
	for pass_i in HANG_PASSES:
		for i in free:
			g[i] += _fall_of(g[i], hair_mid, spread) * (HANG_FALL * (1.0 - held[i]))
		_followed(g, m, per, seg)
		for k in range(2, per):
			g = _hair_kept(g, _step_ids(m, per, k), f, openings, nears, boxes, fields, layers, offs[k])
	# (waved: sideways to the head, from a fifth of the way down)
	var wave := FigureBody.v2(hang.get("wave"), Vector2.ZERO)
	if wave.x > 0.0 and wave.y > 0.0:
		for c in m:
			# (neighbors near in phase: by where the lock grows round the head, and a little of its own)
			var root := g[c * per] - hair_mid
			var phase := atan2(root.x, root.z) * 1.5 + root.y * 0.25 + rng.randf() * 1.2
			var moved := PackedVector3Array()
			moved.resize(per)
			for k in per:
				moved[k] = g[c * per + k]
			for k in range(2, per):
				var t := (g[c * per + k] - g[c * per + k - 1]).normalized()
				var out_h := g[c * per + k] - hair_mid
				out_h.y = 0.0
				var side := t.cross(out_h.normalized() if out_h.length_squared() > 1e-6 else Vector3.BACK).normalized()
				moved[k] += side * wave.x * sin(TAU * seg[c] * float(k) / wave.y + phase) * (1.0 - held[c * per + k])
			for k in per:
				g[c * per + k] = moved[k]
		for k in range(2, per):
			g = _hair_kept(g, _step_ids(m, per, k), f, openings, nears, boxes, fields, layers, offs[k])
	# (each tuft along its guide at its root's offset from the guide's, drawn in toward the tip)
	var draw := float(hang.get("draw", 0.4))
	var fan := float(hang.get("fan", 0.0))
	var out: Array[PackedVector3Array] = []
	for k in per:
		var row_k := PackedVector3Array()
		row_k.resize(n)
		var a := float(k) / float(maxi(steps, 1))
		for i in n:
			var c := which[i] * per
			row_k[i] = paths[k][i] if k < 2 else g[c + k] + (paths[0][i] - g[c]) * (1.0 - draw * a * a) * (1.0 + fan * a)
		out.append(row_k)
	# (kept off again, the tufts each)
	var flat := PackedVector3Array()
	var ids := PackedInt32Array()
	for k in per:
		flat.append_array(out[k])
	for k in range(2, per):
		for i in n:
			ids.append(k * n + i)
	flat = _hair_kept(flat, ids, f, openings, nears, boxes, fields, layers, off)
	for k in per:
		out[k] = flat.slice(k * n, (k + 1) * n)
	return {"paths": out}


# Which way a hanging guide's point [param p] falls: down, leaning [param spread] out to the side it is on of the head's
# middle [param mid] (the farther out the more, up to the head's half-width).
static func _fall_of(p: Vector3, mid: Vector3, spread: float) -> Vector3:
	return Vector3(clampf((p.x - mid.x) / 8.0, -1.0, 1.0) * spread, -1.0, 0.0).normalized()


# The flat indices of step [param k] of each of [param m] guides of [param per] points.
static func _step_ids(m: int, per: int, k: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(m)
	for c in m:
		out[c] = c * per + k
	return out


# Guides [param g] ([param m] of [param per] points each, flat) with each step's length held to its guide's [param seg], from
# the root out: each point where its step from the last reaches.
static func _followed(g: PackedVector3Array, m: int, per: int, seg: PackedFloat32Array) -> void:
	for c in m:
		for k in range(2, per):
			var a := g[c * per + k - 1]
			var d := g[c * per + k] - a
			var l := d.length()
			g[c * per + k] = a + (d / l * seg[c] if l > 1e-6 else Vector3.DOWN * seg[c])


# Points [param pts] (those [param ids] names) kept [param off] centimeters off the skin ([param f]: [param openings],
# [param nears], [param boxes]), the body's [param fields] and the worn [param layers] round it.
static func _hair_kept(pts: PackedVector3Array, ids: PackedInt32Array, f: Dictionary, openings: Array, nears: Dictionary,
		boxes: Array, fields: Array, layers: Array, off: float) -> PackedVector3Array:
	var out := pts.duplicate()
	_kept_off(f, openings, out, ids, nears, boxes, off)
	if not fields.is_empty() or not layers.is_empty():
		var some := PackedVector3Array()
		for i in ids:
			some.append(out[i])
		if not fields.is_empty():
			some = Props.kept_out(fields, some, off)
		for layer: Dictionary in layers:
			if layer.is_empty():
				continue
			for t in some.size():
				var got := layer_depth(layer, some[t])
				var d := float(got[0])
				if d < off and d > -LAYER_BAND:
					some[t] += (got[1] as Vector3) * (off - d)
		for t in ids.size():
			out[ids[t]] = some[t]
	return out


# Points [param p] (those [param ids] names) nearer the skin than [param off] (centimeters) pushed back out along its slope.
static func _kept_off(f: Dictionary, openings: Array, p: PackedVector3Array, ids: PackedInt32Array, nears: Dictionary,
		boxes: Array, off: float) -> void:
	var sd := _field_at(f, openings, p, ids, nears, boxes)
	var near := PackedInt32Array()
	for t in ids.size():
		if sd[t] < off:
			near.append(ids[t])
	if near.is_empty():
		return
	var g := _slopes(f, openings, p, near, nears, boxes)
	var dd := _field_at(f, openings, p, near, nears, boxes)
	for t in near.size():
		var i := near[t]
		p[i] += g[i].normalized() * (off - dd[t])


# A tuft's color [param along] its length (0 at the root): its tone of [param base], darker at the root by [param root_dark],
# toward [param tip] by [param tip_share] at its end.
static func _tuft_color(base: Color, tip: Color, tone: float, along: float, root_dark: float, tip_share: float) -> Color:
	var b := Vector3(base.r, base.g, base.b) * tone * (1.0 - root_dark * (1.0 - along)) * (1.0 - tip_share * along * along)
	var c := b + Vector3(tip.r, tip.g, tip.b) * (tip_share * along * along)
	return Color(c.x, c.y, c.z).linear_to_srgb()


# A line's station at [param u] (0 to 1 along it): `[x, y, half-width, angle]`, between the two it falls between.
static func _station(line: Array, u: float) -> PackedFloat32Array:
	var t := clampf(u, 0.0, 0.999999) * float(line.size() - 1)
	var i := floori(t)
	var a: Array = line[i]
	var b: Array = line[mini(i + 1, line.size() - 1)]
	var out := PackedFloat32Array()
	for k in 4:
		out.append(lerpf(float(a[k]), float(b[k]), t - float(i)))
	return out


# [param v] along the surface whose normal is [param n], made a unit.
static func _along(v: Vector3, n: Vector3) -> Vector3:
	var t := v - n * v.dot(n)
	return t.normalized() if t.length_squared() > 1e-12 else _perp(n)


# A formula a row writes ([param v]: a number, or text over [param names]) compiled once: its steps for [method Formula.run].
static func _formula(v: Variant, names: PackedStringArray) -> Array:
	if v is float or v is int:
		return [[Formula.NUM, float(v)]]
	var key := hash([str(v), names])
	_formulas_lock.lock()
	var got: Variant = _formulas.get(key)
	_formulas_lock.unlock()
	if got != null:
		return got
	var c := Formula.compile(str(v), names)
	if not bool(c["ok"]):
		push_warning("FigureParts: the formula '%s' does not read: %s" % [str(v), c["error"]])
	var code: Array = c["code"] if bool(c["ok"]) else [[Formula.NUM, 0.0]]
	_formulas_lock.lock()
	_formulas[key] = code
	_formulas_lock.unlock()
	return code


# Each of [param from] traced along [param dirs] onto the field (and its `openings`): where it first meets the surface.
static func _traced(f: Dictionary, openings: Array, from: PackedVector3Array, dirs: PackedVector3Array, boxes: Array,
		nears: Dictionary) -> PackedVector3Array:
	var n := from.size()
	var t := PackedFloat32Array()
	t.resize(n)
	var pts := from.duplicate()
	var live := PackedInt32Array()
	for i in n:
		var enter := 60.0
		for b: AABB in boxes:
			enter = minf(enter, _entry(b, from[i], dirs[i], 60.0))
		t[i] = maxf(enter - 0.01, 0.0)
		pts[i] = from[i] + dirs[i] * t[i]
		live.append(i)
	var steps := 0
	while not live.is_empty() and steps < STEPS_MOST:
		steps += 1
		var d := _field_at(f, openings, pts, live, nears, boxes)
		var still := PackedInt32Array()
		for k in live.size():
			var i := live[k]
			if d[k] <= ON or t[i] > 60.0:
				continue
			t[i] += maxf(d[k] * STEP_SHARE, 0.0005)
			pts[i] = from[i] + dirs[i] * t[i]
			still.append(i)
		live = still
	return pts


# --- tubes and balls -------------------------------------------------------------------------------------------------------

## A rod through [param pts] (centimeters), [param radii] round at each, [param segs] round, its ends capped unless
## [param closed] (a ring, its last point joined to its first): `{verts, normals, index}`. Its rings turn with the line, never
## twisting about it.
static func tube(pts: PackedVector3Array, radii: PackedFloat32Array, segs := 8, closed := false) -> Dictionary:
	var n := pts.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	if n < 2:
		return {"verts": verts, "normals": normals, "index": index}
	var u_prev := Vector3.ZERO
	for i in n:
		var t: Vector3
		if closed:
			t = (pts[(i + 1) % n] - pts[(i - 1 + n) % n]).normalized()
		else:
			t = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u: Vector3
		if i == 0:
			u = _perp(t)
		else:
			u = (u_prev - t * u_prev.dot(t)).normalized()
		u_prev = u
		var w := t.cross(u).normalized()
		for k in segs:
			var th := TAU * float(k) / float(segs)
			var dir := u * cos(th) + w * sin(th)
			verts.append(pts[i] + dir * radii[mini(i, radii.size() - 1)])
			normals.append(dir)
	for i in (n if closed else n - 1):
		var j := (i + 1) % n
		for k in segs:
			var a := i * segs + k
			var b := i * segs + (k + 1) % segs
			var c := j * segs + (k + 1) % segs
			var d := j * segs + k
			index.append_array(PackedInt32Array([a, b, c, a, c, d]))
	if not closed:
		for end: int in [0, n - 1]:
			var c := verts.size()
			var axis := (pts[1] - pts[0]).normalized() * -1.0 if end == 0 else (pts[n - 1] - pts[n - 2]).normalized()
			verts.append(pts[end])
			normals.append(axis)
			for k in segs:
				index.append_array(PackedInt32Array([end * segs + k, end * segs + (k + 1) % segs, c]))
	return {"verts": verts, "normals": normals, "index": FigureFace.oriented(verts, normals, index)}


static func _perp(t: Vector3) -> Vector3:
	var u := t.cross(Vector3.UP)
	if u.length_squared() < 1e-6:
		u = t.cross(Vector3.RIGHT)
	return u.normalized()


## A smooth curve through [param pts] (Catmull-Rom, [param per] points a span), its ends where the first and last are.
static func curve(pts: PackedVector3Array, per: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if pts.size() < 2:
		return pts
	var p := PackedVector3Array([pts[0] * 2.0 - pts[1]])
	p.append_array(pts)
	p.append(pts[pts.size() - 1] * 2.0 - pts[pts.size() - 2])
	for k in range(1, p.size() - 2):
		for i in per:
			var u := float(i) / float(per)
			out.append(0.5 * ((2.0 * p[k]) + (-p[k - 1] + p[k + 1]) * u + (2.0 * p[k - 1] - 5.0 * p[k] + 4.0 * p[k + 1]
				- p[k + 2]) * u * u + (-p[k - 1] + 3.0 * p[k] - 3.0 * p[k + 1] + p[k + 2]) * u * u * u))
	out.append(p[p.size() - 2])
	return out


## An oval about [param at] (centimeters) of half-widths [param radii], its axes [param axes] (columns): `{verts, normals,
## index}`, [param rings] rings of [param segs]; a superellipsoid, squarer, where [param square] is over 2.
static func ball(at: Vector3, radii: Vector3, axes := Basis.IDENTITY, rings := 12, segs := 20, square := 2.0) -> Dictionary:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var e := 2.0 / maxf(square, 1.0)
	for i in rings + 1:
		var th := PI * float(i) / float(rings)
		for j in segs + 1:
			var ph := TAU * float(j) / float(segs)
			var u := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			# (squarer than an oval where `square` is over 2: each axis raised to 2/square, its sign kept)
			var q := Vector3(signf(u.x) * pow(absf(u.x), e), signf(u.y) * pow(absf(u.y), e), signf(u.z) * pow(absf(u.z), e))
			verts.append(at + axes * (q * radii))
			var g := Vector3(signf(q.x) * pow(absf(q.x), square - 1.0), signf(q.y) * pow(absf(q.y), square - 1.0),
				signf(q.z) * pow(absf(q.z), square - 1.0)) / radii
			normals.append((axes * g).normalized() if g.length_squared() > 1e-12 else (axes * u).normalized())
	var index := PackedInt32Array()
	for i in rings:
		for j in segs:
			var a := i * (segs + 1) + j
			var b := a + segs + 1
			index.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	return {"verts": verts, "normals": normals, "index": FigureFace.oriented(verts, normals, index)}


## A part row's mesh ([param row], its numbers already worked out of a form's formulas): a `tube`, a `ball`. {} for a maker
## there is none of, or a row it cannot make.
static func made(row: Dictionary) -> Dictionary:
	match String(row.get("make", "")):
		"tube":
			var pts := PackedVector3Array()
			if row.get("arc") is Dictionary:
				var a: Dictionary = row["arc"]
				var mid := FigureBody.v3(a.get("middle"))
				var ax := FigureBody.v3(a.get("a"), Vector3.RIGHT)
				var bx := FigureBody.v3(a.get("b"), Vector3.UP)
				var count := clampi(int(a.get("count", 24)), 2, 256)
				var from := float(a.get("from", 0.0))
				var to := float(a.get("to", TAU))
				for i in count:
					var ph := lerpf(from, to, float(i) / float(count - 1))
					pts.append(mid + ax * cos(ph) + bx * sin(ph))
			else:
				for q: Variant in (row.get("points", []) as Array if row.get("points") is Array else []):
					pts.append(FigureBody.v3(q))
				if bool(row.get("smooth", false)) and pts.size() >= 3:
					pts = curve(pts, clampi(int(row.get("per", 6)), 1, 32))
			var radii := PackedFloat32Array()
			if row.get("radii") is Array and not (row["radii"] as Array).is_empty():
				var given: Array = row["radii"]
				for i in pts.size():
					var at := float(i) / float(maxi(pts.size() - 1, 1)) * float(given.size() - 1)
					var lo := floori(at)
					var hi := mini(lo + 1, given.size() - 1)
					radii.append(maxf(lerpf(float(given[lo]), float(given[hi]), at - float(lo)), 0.005))
			else:
				for i in pts.size():
					radii.append(maxf(float(row.get("r", 0.2)), 0.005))
			var rod := tube(pts, radii, clampi(int(row.get("segs", 8)), 3, 32), bool(row.get("closed", false)))
			if bool(row.get("round", false)) and pts.size() >= 2:
				# (round ends: a ball at each, as wide as the rod there - a finger's knuckles)
				var segs := clampi(int(row.get("segs", 8)), 3, 32)
				for end: int in [0, pts.size() - 1]:
					var r := radii[end]
					rod = joined([rod, ball(pts[end], Vector3.ONE * r, Basis.IDENTITY, maxi(segs / 2, 4), segs)])
			return rod
		"ball":
			var size := FigureBody.v3(row.get("size"), Vector3.ONE)
			var axes := Basis.IDENTITY
			if row.get("axes") is Array and (row["axes"] as Array).size() == 3:
				var ax: Array = row["axes"]
				axes = Basis(FigureBody.v3(ax[0], Vector3.RIGHT).normalized(), FigureBody.v3(ax[1], Vector3.UP).normalized(),
					FigureBody.v3(ax[2], Vector3.BACK).normalized())
			elif row.get("axes") is Array and (row["axes"] as Array).size() == 2:
				# (two axes: the second kept, the first made square to it, the third across both)
				var ax: Array = row["axes"]
				var y := FigureBody.v3(ax[1], Vector3.UP).normalized()
				var x := FigureBody.v3(ax[0], Vector3.RIGHT)
				x = (x - y * x.dot(y)).normalized()
				axes = Basis(x, y, x.cross(y).normalized())
			elif row.get("turn") is Array:
				axes = Basis.from_euler(FigureBody.v3(row["turn"]) * (PI / 180.0))
			return ball(FigureBody.v3(row.get("at")), (size * 0.5).max(Vector3.ONE * 0.005), axes,
				clampi(int(row.get("rings", 12)), 4, 64), clampi(int(row.get("segs", 20)), 6, 96),
				clampf(float(row.get("square", 2.0)), 1.0, 8.0))
	return {}


## Meshes [param list] as one.
static func joined(list: Array) -> Dictionary:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for m: Dictionary in list:
		var base := verts.size()
		verts.append_array(m["verts"] as PackedVector3Array)
		normals.append_array(m["normals"] as PackedVector3Array)
		for i: int in (m["index"] as PackedInt32Array):
			index.append(base + i)
	return {"verts": verts, "normals": normals, "index": index}


## Mesh [param m] mirrored across x: its points and normals, and its triangles wound again.
static func mirrored(m: Dictionary) -> Dictionary:
	var verts: PackedVector3Array = (m["verts"] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (m["normals"] as PackedVector3Array).duplicate()
	for i in verts.size():
		verts[i].x = -verts[i].x
		normals[i].x = -normals[i].x
	var index: PackedInt32Array = (m["index"] as PackedInt32Array).duplicate()
	for k in range(0, index.size() - 2, 3):
		var t := index[k + 1]
		index[k + 1] = index[k + 2]
		index[k + 2] = t
	var out := m.duplicate()
	out["verts"] = verts
	out["normals"] = normals
	out["index"] = index
	return out


# --- paint ------------------------------------------------------------------------------------------------------------------

## The colors of points [param cm] (centimeters at rest) painted from [param base] by rows [param rows] in order, each mixed in
## light's own arithmetic: `{color | times, amount, at, size | r, falloff, edge, near, within, power, ahead, above, below}` -
## `times` a color the base is multiplied by, so paint keeps to whatever skin it is laid on. An oval's
## reach about `at` falls off `soft` ((1 - d^2)^2), as a `gauss` (e^-d^2; a width of 0 reaches all along that axis) or to a
## hard `edge` (centimeters wide at its rim); `near` names strokes of the piece ([param strokes], each its `what`), and the
## color falls off over `within` centimeters from their surface, to the power `power`. `ahead` holds it in front of z, `above`
## and `below` over and under y. Where [param mirror] says, every point is painted as its mirror across x is.
static func painted(cm: PackedVector3Array, base: Color, rows: Array, strokes: Array, mirror: bool) -> PackedColorArray:
	var lin := PackedVector3Array()
	lin.resize(cm.size())
	var b := base.srgb_to_linear()
	lin.fill(Vector3(b.r, b.g, b.b))
	for r: Variant in rows:
		if not (r is Dictionary):
			continue
		var row: Dictionary = r
		var c := (base * Color(String(row["times"])) if row.get("times") is String
			else Color(String(row.get("color", "#ffffff")))).srgb_to_linear()
		var cv := Vector3(c.r, c.g, c.b)
		var amount := clampf(float(row.get("amount", 1.0)), 0.0, 1.0)
		var dist := PackedFloat32Array()
		if row.get("near") is Array:
			var names: Array = row["near"]
			var chosen: Array = []
			for s: Variant in strokes:
				if s is Dictionary and names.has(String((s as Dictionary).get("what", ""))):
					chosen.append(s)
			var f := Props.field_of(chosen, mirror)
			if f.is_empty():
				continue
			var box := AABB(cm[0] if not cm.is_empty() else Vector3.ZERO, Vector3.ZERO)
			for v in cm:
				box = box.expand(v)
			dist = Props._sample(f, Props._near(f, box.grow(1.0)), cm)
		var at := FigureBody.v3(row.get("at"))
		var size := FigureBody.v3(row.get("size"), Vector3.ONE * float(row.get("r", 1.0)))
		var falloff := String(row.get("falloff", "soft"))
		var edge := maxf(float(row.get("edge", 0.1)), 0.001)
		var within := maxf(float(row.get("within", 0.3)), 0.001)
		var power := clampf(float(row.get("power", 1.0)), 0.1, 8.0)
		var ahead: Variant = row.get("ahead")
		var above: Variant = row.get("above")
		var below: Variant = row.get("below")
		for i in cm.size():
			var p := cm[i]
			if mirror:
				p.x = absf(p.x)
			if (ahead is float or ahead is int) and p.z <= float(ahead):
				continue
			if (above is float or above is int) and p.y <= float(above):
				continue
			if (below is float or below is int) and p.y > float(below):
				continue
			var w := 0.0
			if not dist.is_empty():
				w = pow(clampf(1.0 - dist[i] / within, 0.0, 1.0), power)
			else:
				var d := p - at
				var q := Vector3(d.x / size.x if size.x > 0.0 else 0.0, d.y / size.y if size.y > 0.0 else 0.0,
					d.z / size.z if size.z > 0.0 else 0.0)
				match falloff:
					"gauss":
						w = exp(-q.length_squared())
					"edge":
						w = clampf((size.x - d.length()) / edge, 0.0, 1.0)
					_:
						var d2 := q.length_squared()
						w = (1.0 - d2) * (1.0 - d2) if d2 < 1.0 else 0.0
			w *= amount
			if w > 0.0:
				lin[i] = lin[i].lerp(cv, w)
	var out := PackedColorArray()
	out.resize(cm.size())
	for i in cm.size():
		out[i] = Color(lin[i].x, lin[i].y, lin[i].z).linear_to_srgb()
	return out
