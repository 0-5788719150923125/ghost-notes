extends "res://tests/unit_ok_case.gd"

## The road between a bridge's end and where it goes on (src/world/approaches.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=approaches_unit`)
##
## - with a steep bank past a bridge, the road is surfaced from the deck to where a lane shows again, never under the land.
##   Control: on level ground, where the lane shows from the deck on, there is none.
## - by a portal it goes on into it, at its level, and its sides go down to the bank.


func _init() -> void:
	var courses := Courses.of([{"key": "road", "road": 3}], 3)
	var spec := {"shape": "plain", "height": 0, "reach": 400, "paint": {"streets": 1.0}}
	var level := Landform.of(spec, 3, 100.0)
	var hill := spec.duplicate(true)
	hill["mounds"] = [{"at": [60, 0], "height": 12, "size": 60, "top": 0.5}]
	var bank := Landform.of(hill, 3, 100.0)
	var line := courses[0].line(-200.0, 200.0, 1.0)
	var steep := 0
	for i in range(1, line.size()):
		if bank.slope_at(line[i].x, line[i].y) > Approaches.WORN:
			steep = i
			break
	_ok(steep > 0, "the bank is steep")
	var none: Array[PackedVector3Array] = []
	if steep > 0:
		var at := line[steep]
		var back := line[steep - 20]
		var ends := PackedVector3Array([Vector3(back.x, bank.height_at(back.x, back.y) + 0.2, back.y),
			Vector3(at.x, bank.height_at(at.x, at.y) + 0.2, at.y)])
		var got := Approaches.of(_bridge(ends), courses, bank, none, {}, 300.0)
		_ok(got.size() == 1 and not got[0].portal, "the road goes on up it (%d)" % got.size())
		var under := 0
		for s in got:
			for q in s.line.slice(1):
				under += 1 if q.y < bank.height_at(q.x, q.z) else 0
		_ok(under == 0, "never under the land (%d)" % under)
		_ok(Approaches.of(_bridge(ends), courses, level, none, {}, 300.0).is_empty(),
			"the control: on level ground there is none")
	var a := line[200]
	var m := line[202]
	var bore := PackedVector3Array()
	for k in 10:
		var p := line[202 + k * 3]
		bore.append(Vector3(p.x, 3.0, p.y))
	var bores: Array[PackedVector3Array] = [bore]
	var into := Approaches.of(_bridge(PackedVector3Array([Vector3(line[180].x, 3, line[180].y), Vector3(a.x, 3, a.y)])), courses,
		level,
		bores, {}, 300.0)
	_ok(into.size() == 1 and into[0].portal, "by a portal it is drawn to it (%d)" % into.size())
	if into.size() == 1:
		var last := into[0].line[into[0].line.size() - 1]
		_ok(Vector2(last.x, last.z).distance_to(a) > m.distance_to(a) + 2.0 and is_equal_approx(last.y, 3.0),
			"...and into it, at its level")
		var node := Approaches.built(into, level, null, {}, Color.BROWN)
		var box := (node.get_child(0) as MeshInstance3D).mesh.get_aabb()
		_ok(box.position.y < 0.0 and is_equal_approx(box.end.y, 0.03), "its sides go down to the bank")
		node.free()
	print("approaches_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _bridge(ends: PackedVector3Array) -> Array[Distribution.Placed]:
	var p := Distribution.Placed.new()
	p.key = "bridges"
	p.spans = ends
	p.span_wide = PackedFloat32Array([3.0])
	return [p] as Array[Distribution.Placed]
