extends RefCounted
class_name ShapeField

## ShapeField - a solid's signed distance, in its own space (meters): negative inside it, positive outside, and the way out.
## What every grain and loose thing on the table ([Particles]) is kept out of, made
## from the part as [Props] built it - never from its triangles, which are too slow to measure in GDScript:
##
##   - a lathe, exactly: a 2D field by radius and height of its profile as it was turned ([method Props.lathe_profile]), its lobes
##     and flat sides aside;
##   - an extrude, exactly: its outline's 2D field raised to its height - and, with a `wall`, hollowed as [method Props._extrude]
##     hollows it, its inside the outline drawn smaller about its middle above its floor;
##   - a sheet (a leaf, a feather, a page), exactly: its outline's 2D field, and across it the slab its thickness makes, bent and
##     folded as [method Props._sheet] bends it - never its box, which a bent feather fills five millimeters deep;
##   - a box, a ball, a ring, a crystal point and a tube's segments in closed forms, inside the box the built geometry measured;
##   - a mask as [FaceForm] builds it: its relief over its own front, its flat back, past its outline the rim - never its box;
##   - anything else as that box, its corners rounded.
##
## A warp's `scale` is undone before a point is measured (its distance scaled back by the least of it); its other bends are not.
## The 2D fields are kept only near the outline (a band of [constant BAND] cells, at least [constant FAR_LEAST] wide): what is
## further than that is far, which is all a particle asks.
##
## SOLIDS OF ONE SHAPE SHARE WHAT IS MADE OF IT ([member _grids], [member _surfaces]): a fern's two hundred leaves are five
## outlines, and a leaf's field is a tenth of a second of GDScript. Traps: [method _shape_key] names every member a sample
## reads - one added and left out of it hands a solid another's points (tests/world/shape_field_unit.gd changes each in turn);
## and a grid or the points [method surface_points] hands out are every such solid's, never changed by who reads them.

## A 2D field's cells along its longest side (at most), and the least and most a cell may be (meters).
const CELLS := 72
const CELL := Vector2(0.0003, 0.0016)
## How many cells either side of an outline its distance is measured (beyond, it is this far and no further) - and never nearer
## than FAR_LEAST (meters): past the band every point reads the band's distance, which must stay over the radius of the spheres a
## lump is made of.
const BAND := 6
const FAR_LEAST := 0.012

var kind := "box"             # lathe, extrude, box, ball, ring, capsules, mask
## The part's box as built, in its own space (meters): what a broad test asks of it.
var box := AABB()
var scale := Vector3.ONE      # a warp's scale, undone before a point is measured
var pivot := Vector3.ZERO     # ...about this
var _least := 1.0             # the least of the scale: a distance scaled back by it
var spec: PropPart = null     # the part as written, made safe
var ready := false
# a 2D field (lathe: x radius, y height; extrude: x and z), over [g0, g0 + cell * (gw - 1, gh - 1)]
var grid := PackedFloat32Array()
var gw := 0
var gh := 0
var cell := 0.001
var g0 := Vector2.ZERO
var prof: Array = []          # a lathe's profile, or an extrude's outline (meters)
# an extrude: its height, its hollow's floor and how much smaller its hollow's outline is, about its middle
var height := 0.0
var floor_y := 0.0
var k_in := 0.0
var mid2 := Vector2.ZERO
# a sheet: how thick it is, how it bends and folds, its width and length, and where its length starts and its width's middle
var thick := 0.0
var bend := 0.0
var fold := 0.0
var sheet_w := 0.0
var sheet_l := 0.0
var sheet_o := Vector2.ZERO
# a box's half sizes and its corners' radius; a ball's radii; a ring's radius and thickness; capsules' ends and radii
var half := Vector3.ONE
var round_r := 0.0
var radii := Vector3.ONE
var ring_r := 0.0
var ring_t := 0.0
var caps_a := PackedVector3Array()
var caps_b := PackedVector3Array()
var caps_r := PackedFloat32Array()
# a mask: its size (centimeters, [FaceForm]), how strongly its features stand out, and its back's depth behind its rim (meters)
var face_size := Vector3.ZERO
var face_relief := 1.0
var face_back := 0.0
var _surface := PackedVector3Array()   # [method surface_points], once made
var _surface_made := false
static var _making := Mutex.new()
## The 2D fields made, by what they are made from (`[a lathe's or not, the outline]` -> `[grid, gw, gh, cell, g0]`), and the
## surface points, by [method _shape_key] and how many were asked: read and written under [member _making]. Each is emptied
## once it holds [constant KEPT_MOST] (a field in use keeps its own arrays).
static var _grids := {}
static var _surfaces := {}
const KEPT_MOST := 512


## The solid part [param part] (made safe, [method Props.sanitize]) whose geometry as built lies in [param built] (its own space,
## meters): the field of its shape. Its 2D field is made when first asked ([method prepare]).
static func of(part: PropPart, built: AABB) -> ShapeField:
	var f := ShapeField.new()
	f.spec = part
	f.box = built
	var w: Dictionary = part.warp
	var sc: Vector3 = w.get("scale", Vector3.ONE)
	f.scale = Vector3(maxf(sc.x, 0.05), maxf(sc.y, 0.05), maxf(sc.z, 0.05))
	f._least = minf(f.scale.x, minf(f.scale.y, f.scale.z))
	f.pivot = Vector3(built.get_center().x, built.position.y, built.get_center().z)
	var shape := String(part.shape)
	var c := built.get_center()
	match shape:
		"lathe":
			f.kind = "lathe"
			f.prof = Props.lathe_profile(part)
		"extrude":
			f.kind = "extrude"
			f.prof = Props._outline2(part)
			if f.prof.size() < 3:
				f.kind = "box"
			else:
				f.height = (part.height if part.height > 0.0 else 2.0) * 0.01
				var wall := float(part.wall) * 0.01
				var mid := Vector2.ZERO
				for q: Variant in f.prof:
					mid += q
				mid /= float(f.prof.size())
				var reach := 0.0
				for q: Variant in f.prof:
					reach += (q as Vector2).distance_to(mid)
				reach = maxf(reach / float(f.prof.size()), 0.001)
				f.mid2 = mid
				if wall > 0.0:
					f.k_in = clampf(1.0 - wall / reach, 0.15, 0.95)
					f.floor_y = minf(wall, f.height * 0.5)
		"sheet":
			f.kind = "sheet"
			f._sheet_of(part)
			if f.prof.size() < 3:
				f.kind = "box"
		"ball":
			f.kind = "ball"
			f.radii = built.size * 0.5
		"ring":
			f.kind = "ring"
			f.ring_r = (part.radius if part.radius > 0.0 else 3.0) * 0.01
			f.ring_t = (part.thickness if part.thickness > 0.0 else 0.4) * 0.01
		"point":
			f.kind = "capsules"
			var r := minf(built.size.x, built.size.z) * 0.5
			f.caps_a.append(Vector3(c.x, built.position.y + r, c.z))
			f.caps_b.append(Vector3(c.x, maxf(built.end.y - r, built.position.y + r), c.z))
			f.caps_r.append(r)
		"tube":
			f.kind = "capsules"
			var raw: Array = []
			for q: Variant in (part.path as Array):
				raw.append((q as Vector3) * 0.01)
			var cv := Props._curve(raw, Props._rounds_m(part, raw.size()), part.smooth, 4)
			var pts: Array = cv["pts"]
			var src: PackedFloat32Array = cv["src"]
			var rs: PackedFloat32Array = part.radii
			var base_r := (part.radius if part.radius > 0.0 else 0.3) * 0.01
			for i in pts.size() - 1:
				var k := floori(src[i])
				var r := lerpf(Props._radius_at(rs, k, base_r), Props._radius_at(rs, k + 1, base_r), src[i] - float(k))
				f.caps_a.append(pts[i])
				f.caps_b.append(pts[i + 1])
				f.caps_r.append(r)
			if f.caps_a.is_empty():
				f.kind = "box"
		"mask":
			f.kind = "mask"
			f.face_size = part.size if part.size is Vector3 else FaceForm.size_of(part.size)
			f.face_relief = part.relief if part.relief > 0.0 else 1.0
			f.face_back = (part.thick if part.thick > 0.0 else FaceForm.THICK) * 0.01
		_:
			f.kind = "box"
	if f.kind == "box":
		f.half = built.size * 0.5
		f.round_r = minf(float(part.round) * 0.01, minf(f.half.x, minf(f.half.y, f.half.z))) \
			if shape == "box" else minf(f.half.x, minf(f.half.y, f.half.z)) * 0.3
	f.ready = not (f.kind in ["lathe", "extrude", "sheet"])
	return f


## A sheet's outline and slab, as [method Props._sheet] builds it from [param part] (made safe): its outline across its own space
## (x, z, meters) - a named one's sides down its length as a feather's narrower vane and sweep are drawn, or its points - and what
## bends it.
func _sheet_of(part: PropPart) -> void:
	var sz: Vector2 = (part.size as Vector2 if part.size is Vector2 else Vector2(4.0, 6.0)) * 0.01
	thick = (part.thickness if part.thickness > 0.0 else 0.08) * 0.01
	bend = float(part.bend)
	fold = float(part.fold)
	prof = []
	var pts: Array = part.points
	if pts.size() >= 3:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Variant in pts:
			var v := (q as Vector2) * 0.01
			prof.append(v)
			lo = lo.min(v)
			hi = hi.max(v)
		sheet_w = hi.x - lo.x
		sheet_l = hi.y - lo.y
		sheet_o = Vector2((lo.x + hi.x) * 0.5, lo.y)
		return
	# ...placed by its middle ([method Props._shape]): its length from -l/2 to l/2
	var outline := part.outline if not part.outline.is_empty() else "leaf"
	var narrow := 0.5 if outline == "feather" else 1.0
	var sweep := 0.06 if outline == "feather" else 0.0
	sheet_w = sz.x
	sheet_l = sz.y
	sheet_o = Vector2(0.0, -sz.y * 0.5)
	var n := 28
	var left: Array = []
	var right: Array = []
	for j in n + 1:
		var t := float(j) / float(n)
		var hw := sz.x * 0.5 * Props._outline_w(outline, t)
		var x0 := -sweep * sz.y * sin(PI * t)
		left.append(Vector2(x0 - hw * narrow, t * sz.y + sheet_o.y))
		right.append(Vector2(x0 + hw, t * sz.y + sheet_o.y))
	prof = left
	for j in range(n, -1, -1):
		prof.append(right[j])


## How high the middle of a sheet's slab stands over [param x], [param z] (its own space, meters): its bend and fold, and half
## its thickness - where a sphere filling it lies ([method Particles.fill_shape]).
func sheet_mid(x: float, z: float) -> float:
	return Props.sheet_lift(x - sheet_o.x, z - sheet_o.y, sheet_w, sheet_l, bend, fold) + thick * 0.5


func _sheet_d(q: Vector3) -> float:
	var d2 := _at2(Vector2(q.x, q.z)).x
	var dy := absf(q.y - sheet_mid(q.x, q.z)) - thick * 0.5
	var ox := maxf(d2, 0.0)
	var oy := maxf(dy, 0.0)
	return sqrt(ox * ox + oy * oy) + minf(maxf(d2, dy), 0.0)


## Whether this solid has a hollow a thing can be put in: a lathe whose profile comes back down inside it, or a walled
## extrude.
func hollow() -> bool:
	if kind == "extrude":
		return k_in > 0.0
	if kind != "lathe" or prof.size() < 3:
		return false
	var top := -INF
	for q: Variant in prof:
		top = maxf(top, (q as Vector2).y)
	return top - (prof[prof.size() - 1] as Vector2).y > 0.003


## Points on its surface, about [param most] of them spread evenly over it (its own space, meters, warped): an even grid over its
## box, each point near the surface brought onto it along the way out - what another solid is measured against, a shape's own (a
## round lid's box corners stand out past a crock's rim: [method Work._aloft]). Made once.
func surface_points(most := 400) -> PackedVector3Array:
	if _surface_made:
		return _surface
	# ...one thread makes them, as [method prepare] makes the field (its lock; a [Mutex] is taken again by the thread holding it):
	# the bake's thread asks as a body meets this, the picture's as a plan finds a carry room, and a member given on two threads
	# at once is let go twice
	_making.lock()
	if _surface_made:
		_making.unlock()
		return _surface
	prepare()
	var key := [_shape_key(), most]
	if _surfaces.has(key):
		_surface = _surfaces[key]
		_surface_made = true
		_making.unlock()
		return _surface
	var b := box.grow(0.001)
	var s := b.size
	var area := maxf(2.0 * (s.x * s.y + s.y * s.z + s.z * s.x) * 0.6, 1e-6)
	var c := maxf(sqrt(area / float(most)), 0.0008)
	var n := Vector3i(maxi(int(ceil(s.x / c)), 1), maxi(int(ceil(s.y / c)), 1), maxi(int(ceil(s.z / c)), 1))
	# ...made aside and kept whole: the bake's thread and the picture's may both ask first
	var pts := PackedVector3Array()
	for i in n.x:
		for j in n.y:
			for k in n.z:
				var q := b.position \
					+ Vector3((float(i) + 0.5) * s.x / float(n.x), (float(j) + 0.5) * s.y / float(n.y), (float(k) + 0.5) * s.z
					/ float(n.z))
				var f := sample(q)
				if absf(f.x) < c * 0.6:
					pts.append(q - Vector3(f.y, f.z, f.w) * f.x)
	if pts.is_empty():
		pts.append(box.get_center())
	if _surfaces.size() >= KEPT_MOST:
		_surfaces.clear()
	_surfaces[key] = pts
	_surface = pts
	_surface_made = true
	_making.unlock()
	return pts


## Everything a sample of this solid reads ([method sample], [method surface_points]): two solids with the same are the same
## shape, point for point. (`grid`, `cell`, `g0`, `gw` and `gh` follow from the kind and the outline, `_least` from the scale.)
func _shape_key() -> Array:
	return [kind, box, scale, pivot, PackedVector2Array(prof), height, floor_y, k_in, mid2, thick, bend, fold, sheet_w, sheet_l,
		sheet_o, half, round_r, radii, ring_r, ring_t, caps_a, caps_b, caps_r, face_size, face_relief, face_back]


## The 2D field, made once: a lathe's by radius and height, an extrude's across its plan - each cell its distance to the outline
## (within the band; further is the band's), less inside.
func prepare() -> void:
	if ready:
		return
	# ...one thread makes it, and it is said ready once whole: the bake's thread samples it as the picture's measures it
	_making.lock()
	if ready:
		_making.unlock()
		return
	var key := [kind == "lathe", PackedVector2Array(prof)]
	if _grids.has(key):
		var kept: Array = _grids[key]
		grid = kept[0]
		gw = kept[1]
		gh = kept[2]
		cell = kept[3]
		g0 = kept[4]
		ready = true
		_making.unlock()
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q: Variant in prof:
		lo = Vector2(minf(lo.x, (q as Vector2).x), minf(lo.y, (q as Vector2).y))
		hi = Vector2(maxf(hi.x, (q as Vector2).x), maxf(hi.y, (q as Vector2).y))
	var ext := maxf(hi.x - lo.x, hi.y - lo.y)
	cell = clampf(ext / float(CELLS), CELL.x, CELL.y)
	var band := maxi(BAND, int(ceil(FAR_LEAST / cell)))
	var margin := cell * float(band + 2)
	if kind == "lathe":
		lo.x = 0.0
	g0 = lo - Vector2(0.0 if kind == "lathe" else margin, margin)
	gw = int(ceil((hi.x + margin - g0.x) / cell)) + 1
	gh = int(ceil((hi.y + margin - g0.y) / cell)) + 1
	var far := cell * float(band)
	grid = PackedFloat32Array()
	grid.resize(gw * gh)
	grid.fill(far)
	# the outline's own edges: a lathe's profile (its closing run up the axis is inside it, not a face of it), an
	# extrude's outline all round
	var n := prof.size()
	var edges := n - 1 if kind == "lathe" else n
	for e in edges:
		var a: Vector2 = prof[e]
		var b: Vector2 = prof[(e + 1) % n]
		var i0 := maxi(int(floor((minf(a.x, b.x) - g0.x) / cell)) - band, 0)
		var i1 := mini(int(ceil((maxf(a.x, b.x) - g0.x) / cell)) + band, gw - 1)
		var j0 := maxi(int(floor((minf(a.y, b.y) - g0.y) / cell)) - band, 0)
		var j1 := mini(int(ceil((maxf(a.y, b.y) - g0.y) / cell)) + band, gh - 1)
		var ab := b - a
		var l2 := maxf(ab.length_squared(), 1e-14)
		for j in range(j0, j1 + 1):
			var py := g0.y + float(j) * cell
			for i in range(i0, i1 + 1):
				var q := Vector2(g0.x + float(i) * cell, py)
				var t := clampf((q - a).dot(ab) / l2, 0.0, 1.0)
				var d := q.distance_to(a + ab * t)
				var k := j * gw + i
				if d < grid[k]:
					grid[k] = d
	# Inside is less: each row's crossings of the closed outline (a lathe's closed up its axis)
	for j in gh:
		var py := g0.y + float(j) * cell
		var xs := PackedFloat32Array()
		for e in n:
			var a: Vector2 = prof[e]
			var b: Vector2 = prof[(e + 1) % n]
			if (a.y > py) != (b.y > py):
				xs.append(a.x + (py - a.y) / (b.y - a.y) * (b.x - a.x))
		if xs.is_empty():
			continue
		xs.sort()
		var row := j * gw
		var c := 0
		for i in gw:
			var px := g0.x + float(i) * cell
			# a crossing at the cell counts (a lathe's axis, where its closing run is, is inside it)
			while c < xs.size() and xs[c] <= px:
				c += 1
			if c % 2 == 1:
				grid[row + i] = -grid[row + i]
	if _grids.size() >= KEPT_MOST:
		_grids.clear()
	_grids[key] = [grid, gw, gh, cell, g0]
	ready = true
	_making.unlock()


## A 2D field's distance at [param q] and its slope: `Vector3(d, dd/dx, dd/dy)`. Off the field, the edge's, and as far
## again as it is off.
func _at2(q: Vector2) -> Vector3:
	var fx := (q.x - g0.x) / cell
	var fy := (q.y - g0.y) / cell
	var cx := clampf(fx, 0.0, float(gw - 1) - 0.001)
	var cy := clampf(fy, 0.0, float(gh - 1) - 0.001)
	var i := int(cx)
	var j := int(cy)
	var tx := cx - float(i)
	var ty := cy - float(j)
	var k := j * gw + i
	var d00 := grid[k]
	var d10 := grid[k + 1]
	var d01 := grid[k + gw]
	var d11 := grid[k + gw + 1]
	var d := lerpf(lerpf(d00, d10, tx), lerpf(d01, d11, tx), ty)
	var gx := lerpf(d10 - d00, d11 - d01, ty) / cell
	var gy := lerpf(d01 - d00, d11 - d10, tx) / cell
	var off := Vector2((fx - cx) * cell, (fy - cy) * cell)
	return Vector3(d + off.length(), gx, gy)


## The distance at [param p] (its own space, meters) and which way is out: `Vector4(d, nx, ny, nz)`, the normal unit length (or
## up, where it cannot be told).
func sample(p: Vector3) -> Vector4:
	if not ready:
		prepare()
	var q := p
	if scale != Vector3.ONE:
		q = pivot + (p - pivot) / scale
	var out := _local(q)
	if scale != Vector3.ONE:
		var n := Vector3(out.y, out.z, out.w) / scale
		var l := n.length()
		n = n / l if l > 1e-9 else Vector3.UP
		out = Vector4(out.x * _least, n.x, n.y, n.z)
	return out


## The distance alone at [param p]: [method sample]'s, to the bit, without the way out - which a sheet and an extrude find by
## six more distances. What asks only whether a point is inside, or how deep.
func distance(p: Vector3) -> float:
	if not ready:
		prepare()
	var q := p
	if scale != Vector3.ONE:
		q = pivot + (p - pivot) / scale
	# (a sample's distance is a Vector4's: each is rounded as one is)
	var d := 0.0
	match kind:
		"extrude":
			d = Vector2(_extrude_d(q), 0.0).x
		"sheet":
			d = Vector2(_sheet_d(q), 0.0).x
		_:
			d = _local(q).x
	if scale != Vector3.ONE:
		d = Vector2(d * _least, 0.0).x
	return d


func _local(q: Vector3) -> Vector4:
	if kind == "lathe":
		var r := sqrt(q.x * q.x + q.z * q.z)
		var s := _at2(Vector2(r, q.y))
		var n := Vector3(s.y * q.x / r, s.z, s.y * q.z / r) if r > 1e-6 else Vector3(0.0, signf(s.z) if s.z != 0.0 else 1.0, 0.0)
		return _with(s.x, n)
	match kind:
		"lathe":
			var r := sqrt(q.x * q.x + q.z * q.z)
			var s := _at2(Vector2(r, q.y))
			var n := Vector3(s.y * q.x / r, s.z, s.y * q.z / r) if r > 1e-6 \
				else Vector3(0.0, signf(s.z) if s.z != 0.0 else 1.0, 0.0)
			return _with(s.x, n)
		"extrude":
			var d := _extrude_d(q)
			var e := cell * 0.5
			var n := Vector3(_extrude_d(q + Vector3(e, 0, 0)) - _extrude_d(q - Vector3(e, 0, 0)),
				_extrude_d(q + Vector3(0, e, 0)) - _extrude_d(q - Vector3(0, e, 0)),
				_extrude_d(q + Vector3(0, 0, e)) - _extrude_d(q - Vector3(0, 0, e)))
			return _with(d, n)
		"sheet":
			var d := _sheet_d(q)
			var e := minf(cell * 0.5, thick * 0.25)
			var n := Vector3(_sheet_d(q + Vector3(e, 0, 0)) - _sheet_d(q - Vector3(e, 0, 0)),
				_sheet_d(q + Vector3(0, e, 0)) - _sheet_d(q - Vector3(0, e, 0)),
				_sheet_d(q + Vector3(0, 0, e)) - _sheet_d(q - Vector3(0, 0, e)))
			return _with(d, n)
		"ball":
			var c := box.get_center()
			var rr := Vector3(maxf(radii.x, 1e-4), maxf(radii.y, 1e-4), maxf(radii.z, 1e-4))
			var v := q - c
			var k0 := (v / rr).length()
			var k1 := (v / (rr * rr)).length()
			var d := k0 * (k0 - 1.0) / maxf(k1, 1e-9)
			return _with(d, v / (rr * rr))
		"ring":
			var c := box.get_center()
			var v := q - c
			var rr := sqrt(v.x * v.x + v.z * v.z)
			var t := Vector2(rr - ring_r, v.y)
			var d := t.length() - ring_t
			var radial := Vector3(v.x / rr, 0.0, v.z / rr) if rr > 1e-6 else Vector3.RIGHT
			return _with(d, radial * t.x + Vector3.UP * t.y)
		"mask":
			return _mask_d(q)
		"capsules":
			var best := INF
			var bn := Vector3.UP
			for i in caps_a.size():
				var a := caps_a[i]
				var ab := caps_b[i] - a
				var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
				var v := q - (a + ab * t)
				var d := v.length() - caps_r[i]
				if d < best:
					best = d
					bn = v
			return _with(best, bn)
	# a box, its corners rounded
	var c := box.get_center()
	var v := q - c
	var inner := half - Vector3(round_r, round_r, round_r)
	var w := Vector3(absf(v.x), absf(v.y), absf(v.z)) - inner
	var outside := Vector3(maxf(w.x, 0.0), maxf(w.y, 0.0), maxf(w.z, 0.0))
	var d := outside.length() + minf(maxf(w.x, maxf(w.y, w.z)), 0.0) - round_r
	var n := Vector3(signf(v.x) * outside.x, signf(v.y) * outside.y, signf(v.z) * outside.z)
	if n.length() < 1e-9:
		# inside: out through the nearest face
		if w.x >= w.y and w.x >= w.z:
			n = Vector3(signf(v.x), 0.0, 0.0)
		elif w.y >= w.z:
			n = Vector3(0.0, signf(v.y), 0.0)
		else:
			n = Vector3(0.0, 0.0, signf(v.z))
	return _with(d, n)


## A mask's distance at [param q] ([FaceForm]: x across its middle, y up from its chin, z out of its rim): inside its outline, in
## front of the face by its height over the rim along its normal, or behind its flat back - between them, inside, the nearer; past
## its outline, out of the rim across and over or under the rim's edge.
func _mask_d(q: Vector3) -> Vector4:
	var w := face_size.x * 0.005
	var h := face_size.y * 0.01
	var r := FaceForm.outside(q.x / w, q.y / h)
	if r < 1.0:
		var front := FaceForm.height(q.x / w, q.y / h, face_relief) * face_size.z * 0.01
		var n := FaceForm.normal(q.x * 100.0, q.y * 100.0, face_size, face_relief)
		if q.z >= front:
			return _with((q.z - front) * n.z, n)
		if q.z <= -face_back:
			return _with(-face_back - q.z, Vector3(0.0, 0.0, -1.0))
		var to_front := (front - q.z) * n.z
		var to_back := q.z + face_back
		return _with(-minf(to_front, to_back), n if to_front < to_back else Vector3(0.0, 0.0, -1.0))
	var v := Vector2(q.x, q.y - FaceForm.MIDDLE * h)
	var across := v.length() * (1.0 - 1.0 / r)
	var dz := maxf(maxf(q.z, -face_back - q.z), 0.0)
	var dir := v / maxf(v.length(), 1e-9)
	return _with(Vector2(across, dz).length(), Vector3(dir.x * across, dir.y * across, signf(q.z + face_back * 0.5) * dz))


static func _with(d: float, n: Vector3) -> Vector4:
	var l := n.length()
	var u := n / l if l > 1e-9 else Vector3.UP
	return Vector4(d, u.x, u.y, u.z)


## An extrude's distance at [param q]: its outline raised to its height, less its hollow.
func _extrude_d(q: Vector3) -> float:
	var d2 := _at2(Vector2(q.x, q.z)).x
	var outer := _prism(d2, q.y, 0.0, height)
	if k_in <= 0.0:
		return outer
	var inner2 := _at2(mid2 + (Vector2(q.x, q.z) - mid2) / k_in).x * k_in
	return maxf(outer, -_prism(inner2, q.y, floor_y, height + cell * 4.0))


## A prism's distance: [param d2] across, between heights [param y0] and [param y1].
static func _prism(d2: float, y: float, y0: float, y1: float) -> float:
	var dy := maxf(y0 - y, y - y1)
	var ox := maxf(d2, 0.0)
	var oy := maxf(dy, 0.0)
	return sqrt(ox * ox + oy * oy) + minf(maxf(d2, dy), 0.0)
