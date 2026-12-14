extends RefCounted
class_name Filed

## Filed - flat things kept in a hollow one: the room inside it ([method room_in]), and how they lie there - on edge, as records
## in a crate or toast in a rack ([method on_edge]), or in uneven piles on its floor ([method piled]). Pure: places only, whatever
## the things are; each lies flat with its width along x, its length along z and its thickness up, as a [Pile]'s.
##
## Test: tests/world/filed_unit.gd.

## The least clearance between piles side by side (meters).
const PILE_GAP := 0.006
## How untidy a collection kept in piles is ([method piled]), where 1 is things left as they fell.
const NEAT := 0.4


## How thick a hollow thing's walls are taken to be where its own room cannot be found (meters).
const WALL := 0.006


## The room in built thing [param b] as it stands at [param xf] ([method room_in]): less a [param wall] all round where that finds
## none.
static func room_of(b: Dictionary, xf: Transform3D, wall := WALL) -> AABB:
	var own := room_in(b)
	if own.has_volume():
		return xf * own
	var out := xf * (b["size"] as AABB)
	return AABB(out.position + Vector3(wall, wall, wall), out.size - Vector3(wall * 2.0, wall, wall * 2.0))


## The room inside a hollow thing [param b] as built ([method Props.build]: its space, meters): from over the middle of its floor,
## the nearest of its own walls each way - at two heights - and the floor under it, whatever it was built of; the front and back
## clear across its width and its sides along its length, so a post standing into a corner keeps what is filed behind it. (Its
## bounds less a wall would put things through one with a handle or a corner post.) Empty when a ray from the middle finds no wall
## or no floor: it is open on a side, or its middle is not inside it.
static func room_in(b: Dictionary) -> AABB:
	var size: AABB = b.get("size", AABB())
	var root: Node = b.get("node")
	var faces := PackedVector3Array()
	for m: Variant in b.get("meshes", []):
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := Transform3D()
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		faces.append_array(xf * MeshFaces.of(mi.mesh))
	if faces.is_empty() or not size.has_volume():
		return AABB()
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	var c := size.get_center()
	var down: Dictionary = tm.intersect_ray(Vector3(c.x, size.end.y + 0.01, c.z), Vector3.DOWN)
	if down.is_empty():
		return AABB()
	var floor_y := (down["position"] as Vector3).y
	var rim := size.end.y
	if rim - floor_y < 0.005:
		return AABB()
	var lo := Vector3(-INF, floor_y, -INF)
	var hi := Vector3(INF, rim, INF)
	# how far a ray from [param o] along an axis [param dir] goes before a wall, or NAN past every wall
	var wall := func(o: Vector3, dir: Vector3) -> float:
		var hit: Dictionary = tm.intersect_ray(o, dir)
		return ((hit["position"] as Vector3) - o).dot(dir) if not hit.is_empty() else NAN
	var heights := [floor_y + minf(0.01, (rim - floor_y) * 0.25), lerpf(floor_y, rim, 0.6)]
	for y: Variant in heights:
		var o := Vector3(c.x, y, c.z)
		var to := [wall.call(o, Vector3.LEFT), wall.call(o, Vector3.RIGHT), wall.call(o, Vector3.FORWARD),
			wall.call(o, Vector3.BACK)]
		if to.any(func(d: float) -> bool: return is_nan(d)):
			return AABB()
		lo.x = maxf(lo.x, c.x - float(to[0]))
		hi.x = minf(hi.x, c.x + float(to[1]))
		lo.z = maxf(lo.z, c.z - float(to[2]))
		hi.z = minf(hi.z, c.z + float(to[3]))
	for y: Variant in heights:
		for f: Variant in [0.03, 0.25, 0.75, 0.97]:
			var o := Vector3(lerpf(lo.x, hi.x, f), y, c.z)
			var back: float = wall.call(o, Vector3.FORWARD)
			var front: float = wall.call(o, Vector3.BACK)
			lo.z = maxf(lo.z, c.z - back) if not is_nan(back) else lo.z
			hi.z = minf(hi.z, c.z + front) if not is_nan(front) else hi.z
		for f: Variant in [0.25, 0.75]:
			var o := Vector3(c.x, y, lerpf(lo.z, hi.z, f))
			var left: float = wall.call(o, Vector3.LEFT)
			var right: float = wall.call(o, Vector3.RIGHT)
			lo.x = maxf(lo.x, c.x - left) if not is_nan(left) else lo.x
			hi.x = minf(hi.x, c.x + right) if not is_nan(right) else hi.x
	return AABB(lo, hi - lo) if hi.x > lo.x and hi.z > lo.z else AABB()


## [param count] things of [param size] (across x, and how tall as they stand), each [param thick], on edge in [param inner], from
## its front wall back: in [param rows] files side by side, [param pitch] from one to the next, the first [param front] clear of
## the wall. [param loose] (0 to 1): each a little aside and turned off true - never so far its sides touch the ones beside it, so
## one drawn up out of the file does not scrape through them. The last [param tail] lean back into what is left of the room, the
## last by [param lean] radians. [param stand] turns a thing lying flat to how it stands. `[Transform3D]`, its middle.
static func on_edge(inner: AABB, size: Vector2, thick: float, count: int, pitch: float, stand: Basis, rng: RandomNumberGenerator,
		rows := 1, front := 0.0, loose := 0.0, tail := 0, lean := 0.0) -> Array:
	var off_true := asin(clampf((pitch - thick) / (size.x * 0.5), 0.0, 1.0)) * 0.45
	var out: Array = []
	for i in count:
		var x := inner.position.x + inner.size.x * (float(i % rows) + 0.5) / float(rows)
		var z := inner.end.z - pitch * (float(i / rows) + 0.5) - front
		var b := stand
		var back := Basis(Vector3(1, 0, 0), -lean * float(i - (count - tail) + 1) / float(tail) if tail > 0 and i >= count - tail
			else 0.0)
		if loose > 0.0:
			x += rng.randf_range(-0.002, 0.002) * loose
			b = Basis(Vector3.UP, rng.randf_range(-1.0, 1.0) * off_true * loose) * stand
		out.append(Transform3D(back * b, Vector3(x, inner.position.y, z) + back * Vector3(0.0, size.y * 0.5, 0.0)))
	return out


## How many piles of things of [param size] stand side by side on the floor of [param inner]: across, and
## front to back.
static func plots(inner: AABB, size: Vector2) -> Vector2i:
	return Vector2i(maxi(1, int(floor(inner.size.x / (size.x + PILE_GAP)))),
		maxi(1, int(floor(inner.size.z / (size.y + PILE_GAP)))))


## [param count] things of [param size] lying on the floor of
## [param inner], each [param pitch] above the one under it (less when the tallest pile would pass the
## rim). As many piles as fit side by side ([method plots]); the floor left over is shared out
## unevenly, each row of piles its own way. Every pile has its own height, stands somewhere in its plot,
## leans as it rises, and its things lie a hair off one another, now and then one askew. Nothing leaves
## its pile's plot. [param mess]: 0 is the squared grid (a test's control), [constant NEAT] a
## collection kept in piles, 1 things left as they fell.
## `[{rect: Rect2 (x, z), things: [Transform3D], bottom to top}]`.
static func piled(inner: AABB, size: Vector2, count: int, pitch: float, mess: float,
		rng: RandomNumberGenerator) -> Array:
	var plots := plots(inner, size)
	var on := 1.0 if mess > 0.0 else 0.0
	var piles: Array = []
	var deep := _shares(plots.y, inner.size.z, size.y, on, rng)
	var z := inner.position.z
	for r in plots.y:
		var wide := _shares(plots.x, inner.size.x, size.x, on, rng)
		var x := inner.position.x
		for c in plots.x:
			piles.append({"rect": Rect2(x, z, wide[c], deep[r]), "things": []})
			x += wide[c]
		z += deep[r]
	# The heights: the things shared out by weight, the odd ones over going to the first piles
	var weights := PackedFloat32Array()
	var sum := 0.0
	for p: Variant in piles:
		weights.append(lerpf(1.0, rng.randf_range(0.3, 1.0), on))
		sum += weights[-1]
	var heights := PackedInt32Array()
	var left := maxi(count, 0)
	for i in piles.size():
		heights.append(int(floor(float(maxi(count, 0)) * weights[i] / sum)))
		left -= heights[i]
	for i in left:
		heights[i % heights.size()] += 1
	var tallest := 1
	for h in heights:
		tallest = maxi(tallest, h)
	var step := minf(pitch, (inner.size.y - 0.004) / float(tallest))
	for i in piles.size():
		var plot: Rect2 = piles[i]["rect"]
		var way := PI if rng.randf() < 0.5 else 0.0
		var tilt := rng.randf_range(-0.06, 0.06) * mess
		var lean := Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(0.0, 0.1) * mess
		var free := (plot.size - size).max(Vector2.ZERO) * 0.5
		var spot := plot.get_center() + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * free * on
		var wander := Vector2.ZERO
		for j in heights[i]:
			wander += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.0005 * mess
			var turn := tilt + rng.randf_range(-1.0, 1.0) * (0.012 + 0.03 * mess) * on
			var off := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * (0.0005 + 0.0012 * mess) * on
			if rng.randf() < (0.02 + 0.08 * mess) * on:
				turn = tilt + rng.randf_range(-1.0, 1.0) * (0.06 + 0.25 * mess)
				off *= 3.0
			# kept on its own plot: turned less until it fits, then pushed back inside
			var half := _lying_half(size, turn)
			for tries in 6:
				if half.x * 2.0 <= plot.size.x and half.y * 2.0 <= plot.size.y:
					break
				turn = turn * 0.5 if tries < 5 else 0.0
				half = _lying_half(size, turn)
			var at := spot + lean * (float(j) * step) + wander + off
			var lo := plot.position + half
			var hi := plot.end - half
			at.x = clampf(at.x, lo.x, hi.x) if lo.x <= hi.x else plot.get_center().x
			at.y = clampf(at.y, lo.y, hi.y) if lo.y <= hi.y else plot.get_center().y
			(piles[i]["things"] as Array).append(Transform3D(Basis(Vector3.UP, way + turn),
				Vector3(at.x, inner.position.y + 0.001 + (float(j) + 0.5) * step, at.y)))
	return piles


## [param total] meters shared among [param n] plots, each at least a [param least] long: evenly, or
## ([param on] 1) the room left over shared by lot.
static func _shares(n: int, total: float, least: float, on: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var slack := maxf(total - least * float(n), 0.0)
	var weights := PackedFloat32Array()
	var sum := 0.0
	for i in n:
		weights.append(lerpf(1.0, rng.randf_range(0.25, 1.75), on))
		sum += weights[-1]
	var out := PackedFloat32Array()
	for i in n:
		out.append((total - slack) / float(n) + slack * weights[i] / sum)
	return out


## Half of what a thing of [param size] lying turned [param turn] covers, across and front to back.
static func _lying_half(size: Vector2, turn: float) -> Vector2:
	var c := absf(cos(turn))
	var s := absf(sin(turn))
	return Vector2(c * size.x + s * size.y, s * size.x + c * size.y) * 0.5
