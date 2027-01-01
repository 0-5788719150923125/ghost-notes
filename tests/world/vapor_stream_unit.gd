extends "res://tests/unit_ok_case.gd"

## vapor_stream_unit - a river of glowing vapor ([VaporStream]): one is made for each written with a line to run along (control: a
## line of one place makes none), it is seen as far as it goes and only in its share of the show.
##
## One with a `turn` is drawn as a cord.
##
## One told to run down a course lies along it at its level (control: a course there is none of makes none).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=vapor_stream_unit`)


func _init() -> void:
	var path := [[0, 100, 0], [100, 150, 0], [300, 100, 100]]
	var all := VaporStream.streams({"streams": [{"key": "a", "path": path, "wide": 20, "during": [0.4, 0.6]},
		{"key": "b", "path": [[0, 0, 0]]}]})
	_ok(all.size() == 1, "one for each that has a line; CONTROL: none along a single place")
	var s := all[0] as MeshInstance3D
	_ok(s.custom_aabb.has_point(Vector3(0, 1.0, 0)) and s.custom_aabb.has_point(Vector3(3.0, 1.0, 1.0)),
		"it is seen from one end to the other: %s" % s.custom_aabb)
	s.call(&"tick", 5.0, 0.5)
	var there := s.visible
	s.call(&"tick", 9.0, 0.7)
	_ok(there and not s.visible, "and only while it is there")
	s.free()
	var courses := Courses.of([{"key": "crack", "through": [[0, -6000], [0, 6000]], "wide": 260}], 1)
	var down := VaporStream.streams({"streams": [{"key": "v", "course": "crack", "level": -3, "reaches": 2000, "wide": 60,
		"flat": 0.1},
		{"key": "w", "course": "none"}]}, courses)
	_ok(down.size() == 1, "one down a course; CONTROL: none down one there is not")
	var box := (down[0] as MeshInstance3D).mesh.get_aabb()
	_ok(is_equal_approx(box.size.z, 40.0) and absf(box.position.y + 0.03) < 0.001 and box.size.x < 1.0,
		"...along it, at its level: %s" % box)
	down[0].free()
	var cords := VaporStream.streams({"streams": [{"key": "c", "path": path, "wide": 0.3, "turn": 2.0, "strands": 3},
		{"key": "d", "path": path, "wide": 20, "strands": 3}]})
	var of := cords.map(func(n: Node3D) -> Shader: return ((n as MeshInstance3D).material_override as ShaderMaterial).shader)
	_ok(of[0] == VaporStream.CORD and of[1] == VaporStream.SHADER, "one with a turn is a cord; CONTROL: one without a stream")
	for n in cords:
		n.free()
	print("vapor_stream_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
