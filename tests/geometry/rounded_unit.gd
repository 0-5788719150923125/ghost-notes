extends "res://tests/unit_ok_case.gd"

## A mesh cut finer where it curves (src/geometry/rounded.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=rounded_unit`)
##
## - a ball of few sides comes nearer the ball it stands for, every point of it, with no gap between its faces (control: as it was
##   cut it is farther off than asked).
## - the rim of a drum shaded apart from its side is a circle, and its flat top stays flat.
## - a box, and a ball shaded flat, are let be.

func _init() -> void:
	var ball := _turned(10, 6, false)
	var by := 0.002
	var fine := Rounded.of(ball, by)
	_ok((ball[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == 300, "what it was made from is as it was")
	_ok(_off(ball) > by * 4.0, "as cut, a ball of ten sides is well inside its ball")
	_ok(_off(fine) < by * 2.0, "cut finer it is within twice what was asked (%.4f)" % _off(fine))
	_ok(_open(ball) == 0 and _open(fine) == 0, "no edge of it is any face's alone")
	var drum := _drum(12)
	var round := Rounded.of(drum, by)
	var least := 1.0
	var level := true
	for i: int in round[Mesh.ARRAY_INDEX]:
		var p: Vector3 = round[Mesh.ARRAY_VERTEX][i]
		level = level and p.y > -1e-6 and p.y < 1.0 + 1e-6
	for e in _edges(round):
		var a := e[0]
		var b := e[1]
		if minf(a.y, b.y) > 0.999 and minf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length()) > 0.9:
			var m := (a + b) * 0.5
			least = minf(least, Vector2(m.x, m.z).length())
	_ok(level and least > 1.0 - by * 2.0 and cos(PI / 12.0) < 1.0 - by * 2.0, "a drum's rim is round and its top flat (%.4f)"
		% least)
	_ok(_open(round) == 0, "its rim is shut")
	var flat := _turned(10, 6, true)
	_ok(is_same(Rounded.of(flat, by), flat), "what is shaded flat is let be")
	var box := BoxMesh.new().get_mesh_arrays()
	_ok(is_same(Rounded.of(box, by), box), "so is a box")
	print("rounded_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _soup(v: PackedVector3Array, n: PackedVector3Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	return out


func _turned(sides: int, rings: int, flat: bool) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var at := func(i: int, j: int) -> Vector3:
		var up := PI * j / rings
		return Vector3(sin(up) * cos(TAU * (i % sides) / sides), cos(up), sin(up) * sin(TAU * (i % sides) / sides))
	for j in rings:
		for i in sides:
			for t: Array in [[at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1)],
					[at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1)]]:
				var from: Vector3 = t[0]
				var up := ((t[1] as Vector3) - from).cross((t[2] as Vector3) - from)
				if up.length() < 1e-6:
					continue
				for p: Vector3 in t:
					v.append(p)
					n.append(up.normalized() if flat else p)
	return _soup(v, n)


func _drum(sides: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var b := Vector3(cos(TAU * ((i + 1) % sides) / sides), 0.0, sin(TAU * ((i + 1) % sides) / sides))
		v.append_array([a, b, b + Vector3.UP, a, b + Vector3.UP, a + Vector3.UP])
		n.append_array([a, b, b, a, b, a])
		v.append_array([a + Vector3.UP, b + Vector3.UP, Vector3.UP, a, b, Vector3.ZERO])
		n.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN])
	return _soup(v, n)


func _corners(arrays: Array) -> PackedVector3Array:
	return Thinned.corners(arrays)


func _edges(arrays: Array) -> Array[PackedVector3Array]:
	var v := _corners(arrays)
	var out: Array[PackedVector3Array] = []
	for t in range(0, v.size(), 3):
		for s in 3:
			out.append(PackedVector3Array([v[t + s], v[t + (s + 1) % 3]]))
	return out


# The most any face's middle is inside the ball of 1.
func _off(arrays: Array) -> float:
	var v := _corners(arrays)
	var out := 0.0
	for t in range(0, v.size(), 3):
		out = maxf(out, 1.0 - ((v[t] + v[t + 1] + v[t + 2]) / 3.0).length())
	return out


func _open(arrays: Array) -> int:
	var seen := {}
	for e in _edges(arrays):
		var a := Vector3i((e[0] * 1e4).round())
		var b := Vector3i((e[1] * 1e4).round())
		if a == b:
			continue
		var k := str(a, b) if a < b else str(b, a)
		seen[k] = int(seen.get(k, 0)) + 1
	return seen.values().count(1)
