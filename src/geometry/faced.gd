extends RefCounted
class_name Faced

## Faced - faces drawn into a mesh by which way they are to be seen from, so what builds one never works out a winding.
##
## Test: tests/geometry/in_space_unit.gd.


## A quad [param a] [param b] [param c] [param d] into [param st], wound to face [param toward] (Godot's front faces wind
## clockwise as seen), its texture laid from above. Told by its diagonals: two of its corners may be one point.
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	var pts: Array[Vector3] = [a, c, b, a, d, c]
	if (c - a).cross(d - b).dot(toward) <= 0.0:
		pts = [a, b, c, a, c, d]
	for p in pts:
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(p)
