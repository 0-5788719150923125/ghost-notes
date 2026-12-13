extends "res://tests/unit_ok_case.gd"

## convex_unit - a solid from its corners alone ([Convex]): a cube's six faces and a wedge's five are found with their corners in
## order, a cube standing off to one side is the same cube, opposite faces are paired from both ends, and any face of a cube is
## turned onto any other by a turn that lays the cube onto itself. Its edges taken back, it stays inside its corners and closes:
## no gap, every edge of every triangle met by another running the other way. Controls: a turn that is no symmetry is told apart,
## a solid with a triangle left out does not close, and corners in one plane make no solid.
##
##     a unit of tests/geometry/geometry_units_check.gd (`-- --only=convex_unit`)

const WEDGE := [Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(0, 0, 3), Vector3(4, 0, 3), Vector3(0, 2, 0), Vector3(4, 2, 0)]


func _init() -> void:
	var cube := Convex.of(_cube(Vector3.ZERO))
	_ok(cube.faces.size() == 6 and cube.faces.all(func(f: Convex.Face) -> bool: return f.ring.size() == 4), "a cube is six squares")
	var wedge := Convex.of(PackedVector3Array(WEDGE))
	var corners := wedge.faces.map(func(f: Convex.Face) -> int: return f.ring.size())
	corners.sort()
	_ok(corners == [3, 3, 4, 4, 4], "a wedge is two triangles and three four-sided faces (%s)" % [corners])
	for c: Convex in [cube, wedge]:
		_ok(c.faces.all(func(f: Convex.Face) -> bool:
			var turned := 0.0
			for k in f.ring.size():
				var a := c.verts[f.ring[k]] - f.center
				var b := c.verts[f.ring[(k + 1) % f.ring.size()]] - f.center
				turned += a.signed_angle_to(b, f.normal)
			return is_equal_approx(turned, TAU) and (f.center - c.mid).dot(f.normal) \
				> 0.0), "each face looks out, its corners in order round it")
	var aside := Convex.of(_cube(Vector3(10, 3, -4)))
	_ok(aside.faces.size() == 6 and aside.mid.is_equal_approx(Vector3(10, 3, -4)), "a cube off to one side is the same cube")
	_ok(Convex.of(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3(1, 0, 1)])).faces.is_empty(),
		"corners in one plane make no solid")

	var pairs := cube.paired()
	_ok(range(3).all(func(k: int) -> bool: return cube.faces[pairs[k]].normal.is_equal_approx(-cube.faces[pairs[5 - k]].normal)),
		"opposite faces are as far from either end")
	var odd := wedge.paired()
	var seen := {}
	for f in odd:
		seen[f] = true
	_ok(seen.size() == 5 and not seen.has(-1), "a solid with faces that have none opposite still has a place for each (%s)"
		% [odd])

	var turns := true
	for a in 6:
		for b in 6:
			var r := cube.turn(a, b)
			turns = turns and cube.onto_itself(r) and is_equal_approx(r.determinant(), 1.0) \
				and (r * cube.faces[a].normal).is_equal_approx(cube.faces[b].normal)
	_ok(turns, "every face of a cube turns onto every other, the cube onto itself")
	_ok(not cube.onto_itself(Basis(Vector3.UP, 0.3)), "control: a turn that is none of its own is told apart")
	var up := cube.facing(Basis(Vector3.RIGHT, 0.1), Vector3.UP)
	_ok(cube.faces[int(up.x)].normal.is_equal_approx(Vector3.UP) and is_equal_approx(up.y, cos(0.1)),
		"which face looks up, and how squarely")

	for c: Convex in [cube, wedge]:
		for round: float in [0.0, 0.1, 0.4]:
			var tris := _body(c, round)
			_ok(tris.all(func(p: Vector3) -> bool: return p.distance_to(c.mid) <= c.reach * 1.001), "taken back %.1f, it is inside its corners" % round)
			_ok(_open(tris) == 0, "...and closed (%d edges open)" % _open(tris))
	_ok(_open(_body(cube, 0.1).slice(3)) == 3, "control: a triangle left out is three open edges")
	print("convex_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _cube(at: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				out.append(at + Vector3(x, y, z))
	return out


## Its triangles' corners, each wound by its normals as a builder winds it.
static func _body(c: Convex, round: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	c.body(round, func(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3) -> void:
		out.append_array([a, d, b] if (b - a).cross(d - a).dot(na + nb + nd) > 0.0 else [a, b, d]))
	return out


## How many edges of triangles [param p] are met by none running the other way.
static func _open(p: Array[Vector3]) -> int:
	var edges := {}
	for i in range(0, p.size(), 3):
		for k in 3:
			var a := p[i + k].snappedf(1e-4)
			var b := p[i + (k + 1) % 3].snappedf(1e-4)
			if edges.get([b, a], 0) > 0:
				edges[[b, a]] -= 1
			else:
				edges[[a, b]] = int(edges.get([a, b], 0)) + 1
	var out := 0
	for e: Variant in edges:
		out += int(edges[e])
	return out
