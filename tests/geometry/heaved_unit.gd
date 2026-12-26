extends "res://tests/unit_ok_case.gd"

## A rough thing's surface stood up in its form (src/geometry/heaved.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=heaved_unit`)
##
## - a box's faces are cut into many and its outline is no longer straight, no point farther from where it was than asked, and it
##   is as shut as it was (control: the box as it was is straight).
## - it is the same made twice, and what it is made from is let be.

func _init() -> void:
	var box := BoxMesh.new().get_mesh_arrays()
	var by := 0.03
	var got := Heaved.of(box, by, 0.1)
	var v: PackedVector3Array = got[Mesh.ARRAY_VERTEX]
	_ok(v.size() > 1000 and (got[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < Heaved.MOST * 6, "cut small (%d points)"
		% v.size())
	var off := 0.0
	for p in v:
		off = maxf(off, absf(_out(p)))
	_ok(off > by * 0.2 and off <= by * 1.8, "stood out by as much as asked and no more (%.3f)" % off)
	var was := 0.0
	for p: Vector3 in box[Mesh.ARRAY_VERTEX]:
		was = maxf(was, absf(_out(p)))
	_ok(was < 1e-5, "CONTROL: the box itself is flat")
	_ok(_open(got) == 0, "no edge of it is one face's alone (%d)" % _open(got))
	_ok(Heaved.of(BoxMesh.new().get_mesh_arrays(), by, 0.1)[Mesh.ARRAY_VERTEX] == v, "the same made twice")
	print("heaved_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _out(p: Vector3) -> float:
	var a := p.abs()
	return maxf(a.x, maxf(a.y, a.z)) - 0.5


func _open(arrays: Array) -> int:
	var v := Thinned.corners(arrays)
	var place := Rounded.places(v)
	var seen := {}
	for t in range(0, v.size(), 3):
		for s in 3:
			var a := place[t + s]
			var b := place[t + (s + 1) % 3]
			var k := Vector2i(mini(a, b), maxi(a, b))
			seen[k] = int(seen.get(k, 0)) + 1
	return seen.values().filter(func(n: int) -> bool: return n % 2 == 1).size()
