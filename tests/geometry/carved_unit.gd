extends "res://tests/unit_ok_case.gd"

## carved_unit - a solid worked from a plain one as a row says ([Carved]). No renderer.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=carved_unit`)
##
## - A row told nothing is the plain solid and draws nothing; a seed is one solid. Control: another seed is another.
## - Each step does its own: cuts make four faces of one, in the face or out on the sphere; planes shave inward only; a stretch
##   is along its axes; a swell told patches leaves some corners where they were, and one told none moves nearly all.
## - A base told as a list is one of them, drawn, every one of them come to.
## - Things of other kinds than a body in a scene, as rows alone: a die's faces stay square to each other, and a pebble closes
##   into an engine mesh a set could stand ([ArrayMesh]).


func _initialize() -> void:
	print("carved_unit")
	_plain()
	_steps()
	_bases()
	_others()
	quit(1 if _fails > 0 else 0)


func _dice(seed := 4) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


func _farthest(m: Mesh3D) -> float:
	var far := 0.0
	for v in m.verts:
		far = maxf(far, v.length())
	return far


## How many corners of [param a] are elsewhere in [param b].
func _moved(a: Mesh3D, b: Mesh3D) -> int:
	var n := 0
	for i in a.verts.size():
		n += 1 if a.verts[i].distance_to(b.verts[i]) > 1e-4 else 0
	return n


func _plain() -> void:
	var dice := _dice()
	var m := Carved.mesh({}, dice)
	_ok(m.faces.size() == 20 and dice.state == _dice().state, "a row told nothing is the plain solid and draws nothing")
	var row := {"base": "cube", "cuts": 2, "swell": [{"roll": [0.1, 0.4]}, 3, 0.5, 2.0],
		"facets": {"roll": [2, 5], "whole": true}}
	var a := Carved.mesh(row, _dice())
	_ok(a.verts == Carved.mesh(row, _dice()).verts, "a seed is one solid")
	_ok(a.verts != Carved.mesh(row, _dice(5)).verts, "control: another seed is another")


func _steps() -> void:
	var flat := Carved.mesh({"base": "octahedron", "cuts": 2}, _dice())
	var ball := Carved.mesh({"base": "octahedron", "cuts": 2, "round": true}, _dice())
	var plain := Carved.mesh({"base": "octahedron"}, _dice())
	_ok(flat.faces.size() == plain.faces.size() * 16, "each cut makes four faces of one")
	var least := INF
	for v in ball.verts:
		least = minf(least, v.length())
	var low := INF
	for v in flat.verts:
		low = minf(low, v.length())
	_ok(is_equal_approx(least, _farthest(ball)) and low < least - 0.1,
		"round, its corners are on the sphere; else in the faces they cut")
	var shaved := Carved.mesh({"base": "octahedron", "cuts": 2, "round": true, "facets": 6, "facet_depth": 0.5}, _dice())
	_ok(_moved(ball, shaved) > 0 and _farthest(shaved) <= _farthest(ball) + 1e-5, "planes shave it inward only")
	var tall := Carved.mesh({"base": "octahedron", "stretch": [0.5, 2.0, 1.0]}, _dice())
	var even := true
	for i in plain.verts.size():
		even = even and tall.verts[i].is_equal_approx(plain.verts[i] * Vector3(0.5, 2.0, 1.0))
	_ok(even, "a stretch is along its axes")
	var ground := {"base": "cube", "cuts": 3}
	var whole := Carved.mesh(ground, _dice())
	var all := _moved(whole, Carved.mesh(ground.merged({"swell": [0.5, 4, 0.5, 2.0]}), _dice()))
	var some := _moved(whole, Carved.mesh(ground.merged({"swell": [0.5, 4, 0.5, 2.0], "patches": 1.2}), _dice()))
	_ok(some > 0 and some < whole.verts.size() and all > some, "told patches it swells in them alone (%d corners of %d; else %d)"
		% [some, whole.verts.size(), all])


func _bases() -> void:
	var seen := {}
	for s in 40:
		seen[Carved.mesh({"base": ["cube", "octahedron", "tetrahedron"]}, _dice(s)).faces.size()] = true
	_ok(seen.size() == 3, "a base told as a list is one of them, each come to")


func _others() -> void:
	var die := Carved.mesh({"base": "cube"}, _dice())
	var square := true
	for f: PackedInt32Array in die.faces:
		var n := (die.verts[f[1]] - die.verts[f[0]]).cross(die.verts[f[2]] - die.verts[f[0]]).normalized().abs()
		square = square and is_equal_approx(maxf(n.x, maxf(n.y, n.z)), 1.0)
	_ok(square, "a die's faces are square to each other")
	var pebble := Carved.mesh({"cuts": 2, "round": true, "swell": [0.1, 2, 0.5, 1.0], "stretch": [1.2, 0.5, 0.9]}, _dice())
	var edges := {}
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in pebble.verts:
		tool.add_vertex(v)
	for f: PackedInt32Array in pebble.faces:
		for k in 3:
			tool.add_index(f[k])
			var e := Vector2i(mini(f[k], f[(k + 1) % 3]), maxi(f[k], f[(k + 1) % 3]))
			edges[e] = int(edges.get(e, 0)) + 1
	tool.generate_normals()
	var made := tool.commit()
	_ok(edges.values().all(func(n: int) -> bool: return n == 2) and made.get_surface_count() == 1
		and made.get_aabb().size.y < made.get_aabb().size.x * 0.6, "a flat pebble closes, and stands as an engine mesh")
