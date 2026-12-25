extends "res://tests/unit_ok_case.gd"

## thinned_unit - a thing in fewer faces with no holes in it ([Thinned]):
##
## - a thing of separate pieces (a wall of bricks) is closed still when thinned (control: the engine's own fewest faces of it are
##   seen through), in no more than twice the faces asked for;
## - what is closed is measured closed, and a lost side, or a side turned inside out, is measured open;
## - each face keeps its own color, and the same thing is thinned to the same faces;
## - a thing of few enough faces is itself.

# (what a thing of so many is asked for)
const MOST := 1024


func _init() -> void:
	var wall := _wall()
	var whole := Thinned.corners(wall.surface_get_arrays(0))
	var thin := Thinned.of(wall, MOST)
	var left := Thinned.corners(thin.surface_get_arrays(0))
	var by := Thinned.torn(whole, left)
	_ok(whole.size() / 3 > MOST * 8 and left.size() / 3 <= MOST * Thinned.MORE * Thinned.OVER,
		"few faces of many (%d of %d)" % [left.size() / 3, whole.size() / 3])
	_ok(by <= Thinned.TORN_MOST * 1.5, "...and closed still (%.3f open)" % by)
	var engine := Thinned.corners(Thinned._by_engine(wall.surface_get_arrays(0), MOST)[0])
	_ok(Thinned.torn(whole, engine) > by * 2.0, "control: the engine's as few are seen through (%.3f, %d faces)"
		% [Thinned.torn(whole, engine), engine.size() / 3])
	_ok(Thinned.torn(whole, whole) == 0.0, "a thing is closed where it is closed")
	var ball := MeshFaces.held(_ball())
	var topless := PackedVector3Array()
	var turned := PackedVector3Array()
	for i in range(0, ball.size(), 3):
		if ball[i].y + ball[i + 1].y + ball[i + 2].y < 0.9:
			topless.append_array(ball.slice(i, i + 3))
		turned.append_array([ball[i], ball[i + 2], ball[i + 1]])
	_ok(Thinned.torn(ball, topless) > 0.08, "a ball with its top gone is open (%.3f)" % Thinned.torn(ball, topless))
	_ok(Thinned.torn(ball, turned) > 0.6, "...and one turned inside out more so (%.3f)" % Thinned.torn(ball, turned))
	var tints := {}
	var own: PackedFloat32Array = thin.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	for i in range(0, own.size(), 4):
		tints[own[i]] = true
	_ok(tints.size() == 2, "each face is of a color the thing has (%s)" % [tints.keys()])
	_ok(Thinned.corners(Thinned.of(wall, MOST).surface_get_arrays(0)) == left, "thinned again, it is the same")
	_ok(Thinned.of(wall, whole.size()) == wall, "one of few enough is itself")
	quit(1 if _fails > 0 else 0)


static func _ball() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	return ball


# A wall of small rounded bricks, each a piece of its own, every other one darker.
static func _wall() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var parts := PackedFloat32Array()
	var brick := SphereMesh.new()
	brick.radius = 0.5
	brick.height = 1.0
	brick.radial_segments = 8
	brick.rings = 3
	var faces := MeshFaces.held(brick)
	for k in 160:
		var at := Transform3D(Basis.from_scale(Vector3(0.17, 0.17, 0.3)), Vector3((k % 10) * 0.1, (k / 10) * 0.1, 0.0))
		for p in faces:
			verts.append(at * p)
			normals.append(p.normalized())
			colors.append(Color.WHITE if (k + k / 10) % 2 == 0 else Color(0.5, 0.5, 0.5))
			parts.append(0.0)
	return TieredProps.joined({"verts": verts, "normals": normals, "colors": colors, "parts": parts})
