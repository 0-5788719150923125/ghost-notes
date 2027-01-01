extends "res://tests/unit_ok_case.gd"

## row_mirrors_unit - the polished faces somebody is seen in ([RowMirrors], [MirrorGlass]):
##
## - a row that says `mirrors` has one on each copy's front, as wide as it says, three at the most (control: one that does not,
##   none);
## - an eye before a face is seen from as far behind it, looking back out, its picture the right way up;
## - a face behind the eye, or far off, shows nothing (control: one before it does);
## - its own eye does not see it, and it is drawn from before any of it is in the frame (control: well out of it, not).
## - a crack heard on a face breaks it from there, and none before its time (control: one heard elsewhere leaves it whole).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=row_mirrors_unit`)


func _init() -> void:
	var copies := InstancedProps.Copies.new()
	for i in 5:
		copies.xforms.append(Transform3D(Basis(), Vector3(i, 0, 0)))
	var box := AABB(Vector3(-0.1, 0, -0.01), Vector3(0.2, 0.2, 0.02))
	_ok(RowMirrors.of("a", null, copies, box) == null, "CONTROL: a row that says nothing has none")
	var at := RowMirrors.of("a", {"across": 0.8}, copies, box)
	var faces: Array = at.get_meta("faces")
	_ok(faces.size() == RowMirrors.MOST, "a few of its copies have one: %d" % faces.size())
	var face: Transform3D = faces[1]
	_ok(face.origin.is_equal_approx(Vector3(1.0, 0.1, 0.01)), "on its front: %s" % face.origin)
	_ok(is_equal_approx(face.basis.x.length(), 0.08), "as wide as it says: %.3f" % face.basis.x.length())
	var lies := (RowMirrors.of("a", {"across": 1.0, "up": true}, copies, AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 0.02, 0.2)))
		.get_meta("faces") as Array)[0] as Transform3D
	_ok(lies.basis.z.normalized().is_equal_approx(Vector3.UP) and is_equal_approx(lies.origin.y, 0.02),
		"one lying on its back has it on its top, looking up: %s" % lies)
	var root := Node3D.new()
	root.add_child(at)
	_ok(RowMirrors.opened(root).size() == 3 and RowMirrors.opened(root).size() == 3 and at.get_child_count() == 3,
		"opened again, there are no more of them")
	root.free()
	var cam := Transform3D(Basis(), Vector3(0.3, 0.2, 0.5)).looking_at(Vector3(0.0, 0.1, 0.0))
	var wall := Transform3D()
	var back := MirrorGlass.reflected(cam.origin, wall)
	_ok(back.origin.is_equal_approx(Vector3(0.3, 0.2, -0.5)), "the eye behind it is as far behind it: %s" % back.origin)
	_ok(is_equal_approx(back.basis.determinant(), 1.0), "...and an eye, no eye turned inside out")
	_ok((-back.basis.z).is_equal_approx(Vector3(0, 0, 1)) and back.basis.y.y > 0.0,
		"...looking straight out of it, the right way up")
	_ok(MirrorGlass.aside(back, wall).is_equal_approx(Vector2(0.3, -0.2)), "...its window where the face is: %s"
		% MirrorGlass.aside(back, wall))
	_ok(MirrorGlass.before(cam, wall) > 0.0, "it shows what is before it")
	_ok(MirrorGlass.before(cam, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)) == 0.0, "CONTROL: nothing from behind it")
	_ok(MirrorGlass.before(cam.translated(Vector3(0, 0, 90)), wall) == 0.0, "...nor from far off")
	var frame: Array[Plane] = [Plane(Vector3.RIGHT, 1.0), Plane(Vector3.LEFT, 1.0)]
	_ok(MirrorGlass.in_frame(frame, Vector3(1.4, 0, 0), 0.5), "drawn while only its edge is in the frame")
	_ok(not MirrorGlass.in_frame(frame, Vector3(1.6, 0, 0), 0.5), "CONTROL: past the edge, not")
	var glass := MirrorGlass.new()
	glass.made(Color.WHITE, 0xfffff)
	_ok((glass.get_child(0) as MeshInstance3D).layers == MirrorGlass.FACE and (0xfffff & MirrorGlass.FACE) != 0,
		"its face is on a layer of its own, which a camera sees")
	glass.free()
	var hung := Node3D.new()
	hung.transform = Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * 2.0), Vector3(3, 1, 2))
	var pane := MirrorGlass.new()
	pane.made(Color.WHITE, 0xfffff)
	hung.add_child(pane)
	var struck := hung.transform * Vector3(0.3, -0.2, 0.05)
	var away := hung.transform * Vector3(3.0, 0.0, 0.0)
	var panes: Array[MirrorGlass] = [pane]
	HeardSpots.cracked(panes, PackedVector4Array([Vector4(away.x, away.y, away.z, 4.0)]))
	pane.at_time(9.0)
	_ok(not pane.broken(), "CONTROL: a crack heard away from it leaves it whole")
	var m := 1.0 / Earshot.METER
	var file := {"heard": {"places": [{"name": "the glass", "at": [[struck.x * m, struck.y * m, struck.z * m]],
		"sound": {"glass": {"at": 5.0}}}]}}
	HeardSpots.cracked(panes, HeardSpots.cracks_of(file))
	pane.at_time(4.9)
	_ok(not pane.broken(), "whole until it is struck")
	pane.at_time(5.0)
	_ok(pane.broken(), "then cracked, all at once")
	hung.free()
	quit(0 if _fails == 0 else 1)
