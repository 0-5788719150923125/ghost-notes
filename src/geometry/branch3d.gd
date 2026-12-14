extends RefCounted
class_name Branch3D

## Branch3D - a bracketed L-system that emits segments in three dimensions, plus the tapered-tube loft that turns them into
## drawable faces. The 3D form of [Filament]'s recursion, with two rules a plant needs:
##
##   Multi-child whorls: a node throws 2-4 children at once from one point, deterministically, rather than forking by a coin
##   per step (the difference between a vine and a crown).
##
##   A divergence roll: successive whorls are rotated about the parent's own axis by a fixed angle, so a branch system reads as
##   a spiral staircase rather than a flat fan. [constant DIVERGENCE] holds the four angles botany uses, not a range.
##
## [method sample_species] rolls one [Species], the whole genome: fork angle and how it tightens with depth, the
## divergence roll, length and width ratios between parent and child, child count, clear trunk below the crown, a leader
## fraction (how nearly straight the continuing axis runs, which gives a tree a trunk), gravitropism, phototropism toward the
## sun, droop on the outer orders, buttress flare at the base, and trunk lean.
##
## The budget is part of the algorithm: axis count is children^depth. Growth proceeds level by level and a level is accepted
## only if it fits whole (a half-expanded level looks broken, a level short is a younger tree); [method sample_species] also
## trades depth against width.
##
## Coordinates: everything grows in local space with the base at the origin and +y up, and the finished model is rescaled so its
## real height is exactly the height asked for. A caller instances one model many times by scaling, yawing and bending it at
## draw time.
##
## The emitters add to the land's own [Terrain.FaceList], so a tree's faces depth-sort against the ground's in one list.

const UP := Vector3(0, 1, 0)

## The divergence angles between successive whorls that plants use: 137.5 degrees (golden angle, spiral phyllotaxis), 90
## (decussate), 180 (distichous), 120 (three-ranked whorl). Four discrete choices: the angle is a species trait, not a tolerance.
const DIVERGENCE: Array[float] = [137.5, 90.0, 180.0, 120.0]



## One species: the rule table its trees grow by.
class Species:
	extends RefCounted
	var depth := 4                  # orders of branching
	var children := 2               # axes a whorl throws
	var angle := 35.0               # the fork off the parent axis, degrees: narrow reads as a poplar, wide as an old oak
	var angle_falloff := 1.0        # how it scales per order: below 1 the twigs close toward the light, above 1 they splay
	var roll := 137.5               # between successive whorls, one of [constant DIVERGENCE]
	var ratio := 0.7                # a child axis's length to its parent's
	var leader := 0.25              # the first child's share of the fork angle: how nearly it continues the axis
	var leader_ratio := 1.1         # ...and how much longer than its siblings it is
	var taper := 0.7                # an axis's width at its tip to that at its foot
	var internodes := 3             # segments to an axis
	var crown := 0.5                # the share of the height the crown takes
	var tropism := 0.1              # how hard each internode re-aims upward; below 0 weeps
	var photo := 0.1                # how far that aim leans to the sun
	var droop := 0.1                # how the outer orders sag
	var lean := 0.05                # the trunk's own
	var flare := 1.5                # the foot's width to the trunk's
	var jitter := 0.1               # how unlike one node is to the next
	var leaf_size := 0.05           # a leaf mass's radius to the tree's height
	var lateral := 0.6              # how readily the trunk throws side branches between whorls

	## The same species in a record of its own, to be told otherwise.
	func copy() -> Species:
		var out := Species.new()
		for p: Dictionary in (get_script() as Script).get_script_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
				out.set(p["name"], get(p["name"]))
		return out


## One length of wood: its ends and their radii, its order (0 the trunk), and where along the longest path from the foot it
## begins and ends, 0..1, so one number reveals the tree with the growth front sweeping outward from the trunk.
class Segment:
	extends RefCounted
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var w0 := 0.0
	var w1 := 0.0
	var depth := 0
	var born0 := 0.0
	var born := 1.0


## One leaf mass at the end of a twig.
class Leaf:
	extends RefCounted
	var p := Vector3.ZERO
	var size := 0.0                 # its radius
	var phase := 0.0                # its own place in a flutter
	var hue := 0.0                  # how far off the tree's hue
	var ragged := 0.0               # what its outline is drawn from
	var along := 0.0                # 0 the innermost of the tree's leaves, 1 the outermost
	var born := 1.0                 # where its twig ends along the growth front
	# what stands it gives it
	var release := 99.0             # how far the season sheds before it falls; past 1, never
	var second := false             # whether it is in the second hue
	var dapple := 1.0               # its brightness beside its neighbors


## One of the few masses a distant crown comes down to.
class Puff:
	extends RefCounted
	var p := Vector3.ZERO
	var r := 0.0
	var ragged := 0.0


## One grown tree, its foot at the origin and +y up. Nothing changes it once it is grown and leaved.
class Model:
	extends RefCounted
	var segs: Array[Segment] = []
	var level_end := PackedInt32Array()     # past the last segment of each order: segments lie order by order, so a drawing
											# that stops early costs nothing
	var leaves: Array[Leaf] = []
	var puffs: Array[Puff] = []
	var height := 1.0
	var radius := 0.03
	var depth := 0                          # the orders it grew
	var crown := Vector3.ZERO               # the middle of its leaves, and how far they reach from it
	var crown_r := 0.3


## An axis yet to grow.
class Axis:
	extends RefCounted
	var p := Vector3.ZERO
	var dir := Vector3.UP
	var length := 1.0
	var w := 0.03
	var roll := 0.0
	var path := 0.0


## Roll one species. Depth and children are not independent draws: a wide species is capped shallow, because the level budget
## would discard the outer orders of a wide deep tree.
static func sample_species(rng: RandomNumberGenerator) -> Species:
	var sp := Species.new()
	sp.children = rng.randi_range(2, 4)
	sp.depth = rng.randi_range(3, 6)
	if sp.children >= 4:
		sp.depth = mini(sp.depth, 4)
	elif sp.children == 3:
		sp.depth = mini(sp.depth, 5)
	sp.angle = rng.randf_range(18.0, 55.0)
	sp.angle_falloff = rng.randf_range(0.78, 1.12)
	sp.roll = DIVERGENCE[rng.randi() % DIVERGENCE.size()]
	sp.ratio = rng.randf_range(0.55, 0.82)
	sp.leader = rng.randf_range(0.10, 0.45)
	sp.leader_ratio = rng.randf_range(1.0, 1.35)
	sp.taper = rng.randf_range(0.62, 0.78)
	sp.internodes = rng.randi_range(2, 4)
	sp.crown = rng.randf_range(0.25, 0.70)
	sp.tropism = rng.randf_range(-0.05, 0.34)
	sp.photo = rng.randf_range(0.0, 0.22)
	sp.droop = rng.randf_range(0.0, 0.34)
	sp.lean = rng.randf_range(0.0, 0.16)
	sp.flare = rng.randf_range(1.15, 1.95)
	sp.jitter = rng.randf_range(0.05, 0.22)
	sp.leaf_size = rng.randf_range(0.030, 0.085)
	sp.lateral = rng.randf_range(0.35, 1.0)
	return sp


## Grow one tree of [param sp], exactly [param height] tall with a trunk of [param radius], toward [param sun], of at most
## [param budget] segments.
static func grow(sp: Species, rng: RandomNumberGenerator, height: float,
		radius: float, sun: Vector3, budget := 200) -> Model:
	var out := Model.new()
	out.height = height
	out.radius = radius
	var depth_max := sp.depth
	var children := sp.children
	var taper := sp.taper
	var base_angle := deg_to_rad(sp.angle)
	var roll_step := deg_to_rad(sp.roll)
	var jitter := sp.jitter
	var sun_dir := sun.normalized() if sun.length() > 1e-6 else UP
	# The heading every internode is pulled toward: vertical, biased toward the sun.
	var want := UP.lerp(sun_dir, clampf(sp.photo, 0.0, 1.0)).normalized()

	var segs := out.segs
	# The trunk axis is only the clear part of the tree; the crown is built above it by the leader, so the axis is shortened by
	# the crown fraction and the final rescale restores the requested height.
	var trunk := Axis.new()
	trunk.dir = _jog(UP, sp.lean, rng)
	trunk.length = height * (1.0 - sp.crown * 0.55)
	trunk.w = radius
	trunk.roll = rng.randf() * TAU
	var level: Array[Axis] = [trunk]
	var d := 0
	var deepest := 0
	while d <= depth_max and not level.is_empty():
		var next: Array[Axis] = []
		for ax in level:
			# Finer wood is drawn with fewer internodes: it curves less and costs less.
			var n := maxi(1, sp.internodes - (d >> 1))
			var alen := ax.length
			var aw := ax.w
			var pos := ax.p
			var dir := ax.dir
			var path := ax.path
			var roll := ax.roll
			var seg_len := alen / float(n)
			# Tropism is spent over the whole axis, so a twig and a trunk bend by the same total amount.
			var pull := clampf(sp.tropism - sp.droop * float(d) / float(maxi(1, depth_max)),
				-0.5, 0.8) / float(n)
			for i in n:
				dir = _jog(dir.lerp(want, pull).normalized(), jitter / float(n), rng)
				var t0 := float(i) / float(n)
				var t1 := float(i + 1) / float(n)
				# The buttress: only the trunk flares, only near the ground (cubed, confining the swelling to the base).
				var fl0 := 1.0
				var fl1 := 1.0
				if d == 0:
					fl0 = 1.0 + (sp.flare - 1.0) * pow(1.0 - t0, 3.0)
					fl1 = 1.0 + (sp.flare - 1.0) * pow(1.0 - t1, 3.0)
				var sg := Segment.new()
				sg.a = pos
				sg.b = pos + dir * seg_len
				sg.w0 = aw * lerpf(1.0, taper, t0) * fl0
				sg.w1 = aw * lerpf(1.0, taper, t1) * fl1
				sg.depth = d
				sg.born0 = path                        # (how far along, made a share of the longest below)
				path += seg_len
				sg.born = path
				segs.append(sg)
				pos = sg.b
				# A side branch off the trunk between whorls.
				if d == 0 and i < n - 1 and t1 > sp.crown * 0.6 and rng.randf() < sp.lateral:
					next.append(_child_at(pos, dir,
						roll + roll_step * float(i + 1) + rng.randf_range(-jitter, jitter),
						base_angle * rng.randf_range(0.85, 1.30),
						alen * sp.ratio * rng.randf_range(0.6, 0.9),
						aw * lerpf(1.0, taper, t1) * rng.randf_range(0.45, 0.68),
						roll + roll_step, path))
			deepest = maxi(deepest, d)
			if d >= depth_max:
				continue
			var tip_w := aw * taper
			var ang := base_angle * pow(sp.angle_falloff, float(d))
			for k in children:
				var phi := roll + TAU * float(k) / float(children) \
					+ rng.randf_range(-jitter, jitter)
				var theta := ang * rng.randf_range(0.8, 1.2)
				var clen := alen * sp.ratio * rng.randf_range(0.85, 1.15)
				var cw := tip_w * rng.randf_range(0.5, 0.72)
				if k == 0:
					theta *= sp.leader                 # the leader continues the axis
					clen *= sp.leader_ratio
					cw = tip_w * 0.92
				next.append(_child_at(pos, dir, phi, theta, clen, cw, roll + roll_step, path))
		# The level budget: accept the next order only if it fits whole.
		var est := next.size() * maxi(1, sp.internodes - ((d + 1) >> 1))
		if segs.size() + est > budget:
			next.clear()
		level = next
		d += 1

	# Normalize the growth front and put the silhouette back at the requested height. Widths are not rescaled: a radius passed as
	# a fraction of the final height is exactly that.
	var pmax := 0.001
	var ymax := 0.001
	for sg in segs:
		pmax = maxf(pmax, sg.born)
		ymax = maxf(ymax, maxf(sg.a.y, sg.b.y))
	var k := height / ymax
	out.depth = deepest
	out.level_end.resize(deepest + 1)
	for si in segs.size():
		var sg := segs[si]
		sg.a *= k
		sg.b *= k
		sg.born0 = clampf(sg.born0 / pmax, 0.0, 1.0)
		sg.born = clampf(sg.born / pmax, 0.0, 1.0)
		out.level_end[sg.depth] = si + 1
	for lk in range(1, out.level_end.size()):
		out.level_end[lk] = maxi(out.level_end[lk], out.level_end[lk - 1])
	_leaf(out, sp, rng)
	_mass(out, rng)
	return out


## Leaf sites for [param out]: the outer two orders only, strided down to a cap (foliage is held in masses).
static func _leaf(out: Model, sp: Species, rng: RandomNumberGenerator) -> void:
	var outer: Array[Segment] = []
	var leaf_order := maxi(0, out.depth - 1)
	for sg in out.segs:
		if sg.depth >= leaf_order:
			outer.append(sg)
	# The cap is the foliage's grain: too few sites and each cluster is a third of the crown across and reads as colored card.
	var cap := 112
	var stride := maxi(1, ceili(float(outer.size()) / float(cap)))
	var lsize := sp.leaf_size * out.height
	# `along` is spread over the leaves' own range of born-fractions (raw, they all sit near 1.0, so a base-to-tip hue turn
	# keyed to it would be a constant offset).
	var blo := 1.0
	var bhi := 0.0
	for sg in outer:
		blo = minf(blo, sg.born)
		bhi = maxf(bhi, sg.born)
	var bspan := maxf(1e-3, bhi - blo)
	for oi in range(0, outer.size(), stride):
		var sg := outer[oi]
		var leaf := Leaf.new()
		leaf.p = sg.b
		leaf.size = lsize * rng.randf_range(0.7, 1.35)
		leaf.phase = rng.randf() * TAU
		leaf.hue = rng.randf_range(-0.035, 0.035)
		leaf.ragged = rng.randf() * TAU
		leaf.along = clampf((sg.born - blo) / bspan, 0.0, 1.0)
		leaf.born = sg.born
		out.leaves.append(leaf)


## The silhouette form of [param out]: a handful of puffs a distant tree comes down to, measured off the leaf mass so the far
## tree occupies the same space as the near one.
static func _mass(out: Model, rng: RandomNumberGenerator) -> void:
	var cen := Vector3.ZERO
	var crad := out.height * 0.22
	if not out.leaves.is_empty():
		for leaf in out.leaves:
			cen += leaf.p
		cen /= float(out.leaves.size())
		crad = 0.001
		for leaf in out.leaves:
			crad = maxf(crad, (leaf.p - cen).length())
	else:
		cen = Vector3(0.0, out.height * 0.72, 0.0)
	out.crown = cen
	out.crown_r = crad
	# The puff cloud must fit inside the crown it stands for: offsets and radii sum to 1.0, so the far tree is not bigger than
	# the near one.
	for _pi in rng.randi_range(4, 7):
		var off := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.8, 0.8),
			rng.randf_range(-1.0, 1.0))
		if off.length() > 1.0:
			off = off.normalized()
		var orad := rng.randf_range(0.40, 0.62)
		var puff := Puff.new()
		puff.p = cen + off * crad * (1.0 - orad)
		puff.r = crad * orad
		puff.ragged = rng.randf() * TAU
		out.puffs.append(puff)


# One child axis: a heading built from the parent's own frame - `phi` around the parent axis (the divergence roll), `theta` away
# from it (the fork angle).
static func _child_at(pos: Vector3, dir: Vector3, phi: float, theta: float,
		clen: float, cw: float, roll: float, path: float) -> Axis:
	var fx := dir.cross(UP)
	if fx.length() < 1e-4:
		fx = dir.cross(Vector3(1, 0, 0))
	fx = fx.normalized()
	var fz := fx.cross(dir).normalized()
	var cd := (dir * cos(theta) + (fx * cos(phi) + fz * sin(phi)) * sin(theta)).normalized()
	var out := Axis.new()
	out.p = pos
	out.dir = cd
	out.length = clen
	out.w = cw
	out.roll = roll
	out.path = path
	return out


# A small random deflection of a heading, so the structure does not read as machined.
static func _jog(v: Vector3, amount: float, rng: RandomNumberGenerator) -> Vector3:
	var n := v.normalized() if v.length() > 1e-6 else UP
	if amount <= 0.0:
		return n
	var r := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0),
		rng.randf_range(-1.0, 1.0))
	var out := n + r * amount
	return out.normalized() if out.length() > 1e-6 else n


## The camera's screen-aligned right / up axes in world space, for billboards: `[right, up]`. [Lens3D] caches this
## internally but does not expose it.
static func cam_axes(lens: Lens3D) -> Array[Vector3]:
	var fwd := lens.look - lens.eye
	fwd = fwd.normalized() if fwd.length() > 1e-6 else Vector3(0, 0, -1)
	var right := fwd.cross(lens.up)
	right = right.normalized() if right.length() > 1e-6 else Vector3(1, 0, 0)
	return [right, right.cross(fwd).normalized()]


## The tapered-tube loft. One segment becomes a closed `sides`-gon tube from radius [param w0] to [param w1], back-face culled
## (safe because the tube is closed).
##
## Shading is the key light's n.l over an [param ambient] floor, plus [param rim], a term that peaks where
## the surface turns away from the eye, which is the only channel the audio glow drives on bark.
static func loft_tube(faces: Terrain.FaceList, lens: Lens3D, u: float, a: Vector3, b: Vector3,
		w0: float, w1: float, sides: int, col: Color, ldir: Vector3,
		ambient := 0.42, rim := 0.0) -> void:
	var axis := b - a
	var alen := axis.length()
	if alen < 1e-6 or sides < 3:
		return
	var dir := axis / alen
	var fx := dir.cross(UP)
	if fx.length() < 1e-4:
		fx = dir.cross(Vector3(1, 0, 0))
	fx = fx.normalized()
	var fz := fx.cross(dir).normalized()
	var vdir := (a + b) * 0.5 - lens.eye
	if vdir.length_squared() < 1e-12:
		return
	vdir = vdir.normalized()
	var offs := PackedVector3Array()
	for s in sides:
		var ang := TAU * float(s) / float(sides)
		offs.append(fx * cos(ang) + fz * sin(ang))
	for s in sides:
		var o0 := offs[s]
		var o1 := offs[(s + 1) % sides]
		var nrm := (o0 + o1).normalized()
		if nrm.dot(vdir) > 0.02:
			continue                                  # facing away - the tube is closed
		var r0 := lens.project(a + o0 * w0)
		var r1 := lens.project(a + o1 * w0)
		var r2 := lens.project(b + o1 * w1)
		var r3 := lens.project(b + o0 * w1)
		if r0.z <= lens.near or r1.z <= lens.near or r2.z <= lens.near or r3.z <= lens.near:
			continue
		var p0 := Vector2(r0.x, r0.y) * u
		var p1 := Vector2(r1.x, r1.y) * u
		var p2 := Vector2(r2.x, r2.y) * u
		var p3 := Vector2(r3.x, r3.y) * u
		if Terrain.quad_area(p0, p1, p2, p3) < 0.30:
			continue
		var sh := ambient + (1.0 - ambient) * clampf(nrm.dot(ldir), 0.0, 1.0)
		sh += rim * pow(clampf(1.0 - absf(nrm.dot(vdir)), 0.0, 1.0), 3.0)
		var lo := Color(col.r * sh, col.g * sh, col.b * sh, col.a)
		var k := sh * 1.07
		var hi := Color(col.r * k, col.g * k, col.b * k, col.a)
		faces.quad(p0, p1, p2, p3, lo, lo, hi, hi, (r0.z + r1.z + r2.z + r3.z) * 0.25)


## The LOD form of the same segment: one camera-facing tapered ribbon instead of a tube. Built in screen space: a sub-pixel
## twig is discarded or rasterized as nothing, so widening to a floor of [param min_px] after projection keeps every twig a
## visible hairline.
static func loft_ribbon(faces: Terrain.FaceList, lens: Lens3D, u: float, a: Vector3, b: Vector3,
		w0: float, w1: float, ca: Color, cb: Color, min_px := 0.55) -> void:
	var axis := b - a
	if axis.length_squared() < 1e-12:
		return
	var view := (a + b) * 0.5 - lens.eye
	var side := axis.cross(view)
	if side.length_squared() < 1e-14:
		return
	side = side.normalized()
	var pa := lens.project(a)
	var pb := lens.project(b)
	if pa.z <= lens.near or pb.z <= lens.near:
		return
	var sa := lens.project(a + side)
	var sb := lens.project(b + side)
	var oa := Vector2(pa.x, pa.y) * u
	var ob := Vector2(pb.x, pb.y) * u
	var ea := (Vector2(sa.x, sa.y) * u - oa) * w0
	var eb := (Vector2(sb.x, sb.y) * u - ob) * w1
	var la := ea.length()
	var lb := eb.length()
	if la < min_px:
		ea = (ea / la) * min_px if la > 1e-6 else Vector2(min_px, 0.0)
	if lb < min_px:
		eb = (eb / lb) * min_px if lb > 1e-6 else Vector2(min_px, 0.0)
	# A point just past the near plane projects to coordinates in the millions: the near-plane test above catches most, this the
	# rest.
	if not (is_finite(oa.x) and is_finite(oa.y) and is_finite(ob.x) and is_finite(ob.y)):
		return
	if maxf(absf(oa.x), absf(oa.y)) > 1.0e6 or maxf(absf(ob.x), absf(ob.y)) > 1.0e6:
		return
	faces.quad(oa - ea, oa + ea, ob + eb, ob - eb, ca, ca, cb, cb, (pa.z + pb.z) * 0.5)


## A billboard cluster: one leaf mass, or one crown puff of a distant tree.
##
## A fan with an opaque core, a rim whose radius is modulated per vertex so the silhouette is broken, and a rim alpha that decides
## whether the thing has an edge at all. Not a textured quad: a second texture in the merged depth-sorted list cuts the batch at
## every crossing between land and foliage.
##
## [param hard]: at 0 the rim is fully transparent and the cluster is a soft radial gradient (a cloud puff); at 1 the rim carries
## the core's own alpha and the boundary is hard and jagged; between them is a leaf clump, mostly solid with the gradient
## compressed into a thin outer band.
##
## The silhouette takes two harmonics (a slow lobe for the mass's shape, a faster one for clumping) and a per-vertex hash for the
## leaf-scale break. The hash is keyed on `s % sides` so the closing vertex lands on the opening one.
static func billboard_fan(faces: Terrain.FaceList, lens: Lens3D, u: float, c: Vector3,
		right: Vector3, up: Vector3, r: float, core: Color, sides := 5,
		ragged := 0.25, phase := 0.0, hard := 0.0) -> void:
	if r <= 0.0 or core.a <= 0.004:
		return
	var pc := lens.project(c)
	if pc.z <= lens.near:
		return
	var pr := lens.project(c + right * r)
	var pu := lens.project(c + up * r)
	var o := Vector2(pc.x, pc.y) * u
	var ex := Vector2(pr.x, pr.y) * u - o
	var ey := Vector2(pu.x, pu.y) * u - o
	if ex.length() < 0.8 and ey.length() < 0.8:
		return                                        # sub-pixel: not worth the triangles
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(o)
	cols.append(core)
	var k := clampf(hard, 0.0, 1.0)
	# The rim keeps a share of the core's alpha and darkens a little as it goes: lit on top, shaded at its edge.
	var dim := lerpf(1.0, 0.74, k)
	var edge := Color(core.r * dim, core.g * dim, core.b * dim, core.a * k)
	for s in sides + 1:
		var si := s % sides
		var ang := TAU * float(si) / float(sides) + phase
		var jag := _rim_hash(si, phase) - 0.5
		var rr := 1.0 + ragged * (0.55 * sin(3.0 * ang + phase * 2.0)
			+ 0.30 * sin(7.0 * ang - phase * 1.3) + 0.75 * jag)
		pts.append(o + ex * (cos(ang) * rr) + ey * (sin(ang) * rr))
		cols.append(edge)
	faces.fan(pts, cols, pc.z)


# A deterministic 0..1 per rim vertex, keyed on the vertex index and the cluster's phase, so a cluster's outline is fixed for its
# lifetime and no two clusters share one.
static func _rim_hash(i: int, phase: float) -> float:
	return fposmod(sin(float(i) * 12.9898 + phase * 78.233) * 43758.5453, 1.0)
