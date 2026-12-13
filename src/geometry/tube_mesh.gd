extends RefCounted
class_name TubeMesh

## TubeMesh - a tube along a path, open at both ends: a cable, a wire, a coil ([method of]). Its sides are turned along the path
## with as little twist as they can be. Pure.
##
## Test: tests/geometry/tube_mesh_unit.gd.


## The tube along [param path] (m), [param radius] round (or [param radii], one a point), [param sides] round; empty for a path of
## fewer than two points.
static func of(path: PackedVector3Array, radius: float, sides := 8, radii := PackedFloat32Array()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	if n < 2:
		return st.commit()
	var points: Array[PackedVector3Array] = []
	var outward: Array[PackedVector3Array] = []
	var up := Vector3.UP
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		if absf(t.dot(up)) > 0.95:
			up = Vector3.RIGHT
		var bx := t.cross(up).normalized()
		var by := bx.cross(t).normalized()
		up = by
		var rr := radii[i] if i < radii.size() else radius
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var d := bx * cos(a) + by * sin(a)
			ring.append(path[i] + d * rr)
			out.append(d)
		points.append(ring)
		outward.append(out)
	for i in n - 1:
		for k in sides:
			# clockwise from outside: Godot's front faces
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				st.set_normal(outward[i + c.x][k + c.y])
				st.add_vertex(points[i + c.x][k + c.y])
	return st.commit()
