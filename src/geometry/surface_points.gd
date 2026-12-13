extends RefCounted
class_name SurfacePoints

## SurfacePoints - the surfaces of solid things as points a step apart, kept by the cube of space they fall in: whether a box held
## anywhere, turned any way, keeps clear of all of them is asked of the few cubes it reaches ([method clear]). Cheap enough for
## every frame of a thing carried through a crowded place, and true to the shapes themselves, never to their boxes.
##
## Filled once ([method add]), then read by any thread. Nothing thinner than the step with its gap round it may be asked about: it
## could pass between two points.
##
## Test: tests/geometry/surface_points_unit.gd.

## How far apart a surface's points are (m), and the side of the cube they are kept by.
var step := 0.015
var cell := 0.04
## Nothing under this height is kept, and no box may reach below it: the top they stand on.
var floor_y := -INF

var _cells := {}


func _init(over := -INF, apart := 0.015, cube := 0.04) -> void:
	floor_y = over
	step = apart
	cell = cube


## Every mesh shown under [param n], placed by [param xf]: each triangle in rows across it from its longest edge to the corner
## facing it, each point the middle of its stretch of its row (no edge twice), a triangle smaller than a step its middle.
func add(n: Node3D, xf: Transform3D) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and mi.visible:
		var f := xf * MeshFaces.held(mi.mesh)
		for t in range(0, f.size() - 2, 3):
			_triangle(PackedVector3Array([f[t], f[t + 1], f[t + 2]]))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null and c3.visible:
			add(c3, xf * c3.transform)


func _triangle(c: PackedVector3Array) -> void:
	if maxf(c[0].y, maxf(c[1].y, c[2].y)) < floor_y:
		return
	var e := 0
	for i: int in [1, 2]:
		if (c[(i + 1) % 3] - c[i]).length() > (c[(e + 1) % 3] - c[e]).length():
			e = i
	var p0 := c[e]
	var p1 := c[(e + 1) % 3]
	var apex := c[(e + 2) % 3]
	var base := p1 - p0
	var tall := (apex - p0).cross(base).length() / maxf(base.length(), 1e-6)
	if base.length() < step:
		_keep((p0 + p1 + apex) / 3.0)
		return
	var rows := maxi(1, ceili(tall / step))
	for r in rows:
		var s := (float(r) + 0.5) / float(rows)
		var q0 := p0.lerp(apex, s)
		var q1 := p1.lerp(apex, s)
		var k := maxi(1, ceili(q0.distance_to(q1) / step))
		for i in k:
			_keep(q0.lerp(q1, (float(i) + 0.5) / float(k)))


func _keep(p: Vector3) -> void:
	if p.y < floor_y:
		return
	var at := Vector3i((p / cell).floor())
	if not _cells.has(at):
		var none: Array[Vector3] = []
		_cells[at] = none
	(_cells[at] as Array[Vector3]).append(p)


## Whether a box [param body] (its own space) placed at [param xf] keeps [param gap] from every point and stays over the floor.
func clear(body: AABB, xf: Transform3D, gap: float) -> bool:
	var grown := body.grow(gap)
	var world := xf * grown
	if world.position.y < floor_y:
		return false
	var inv := xf.affine_inverse()
	var c0 := Vector3i((world.position / cell).floor())
	var c1 := Vector3i((world.end / cell).floor())
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			for z in range(c0.z, c1.z + 1):
				var at := Vector3i(x, y, z)
				if not _cells.has(at):
					continue
				var pts: Array[Vector3] = _cells[at]
				for p in pts:
					if grown.has_point(inv * p):
						return false
	return true
