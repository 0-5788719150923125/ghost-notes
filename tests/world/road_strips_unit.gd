extends "res://tests/unit_ok_case.gd"
## Whole roads ([RoadStrips]), a unit of tests/world/world_units_check.gd: as many lanes as fit, a road along each street wide
## enough and none where one lies along a course, a mesh over the land its whole way and kerbs gone down where another crosses.
## Controls: a narrow street is no road, and away from the crossing the kerb stands.


func _init() -> void:
	_ok(RoadStrips.lanes_in(7.2, 1.25, 1.1) == 2 and RoadStrips.lanes_in(4.8, 1.25, 1.1) == 1
		and RoadStrips.lanes_in(1.0, 1.25, 1.1) == 1,
		"as many lanes as fit, never none")
	var spec: Dictionary = Schema.filled({"of": ["town"], "least": 4}, RoadStrips.SCHEMA)
	var p := Distribution.Placed.new()
	p.key = "town"
	p.winding = true
	for i in 20:
		p.streets.append_array([Vector2(i * 5 - 50, 0), Vector2(i * 5 - 45, 0)])
		p.street_wide.append(6.0)
	for i in 20:
		p.streets.append_array([Vector2(0, i * 5 - 50), Vector2(0, i * 5 - 45)])
		p.street_wide.append(5.0)
	for i in 10:
		p.streets.append_array([Vector2(i * 5 - 25, 70), Vector2(i * 5 - 20, 70)])
		p.street_wide.append(2.0)
	var placed: Array[Distribution.Placed] = [p]
	var none: Array[Courses.Line] = []
	var roads := RoadStrips.roads_of(spec, placed, none)
	_ok(roads.size() == 2, "a road along each street wide enough (%d); control: none along the narrow one" % roads.size())
	var holder := RoadStrips.built(spec, placed, none, null)
	var crossed := INF
	var stood := -INF
	var square: MeshInstance3D = holder.get_node_or_null("Squares")
	_ok(square != null and square.mesh.get_aabb().get_center().length() < 0.01 and square.mesh.get_aabb().size.x > 0.06,
		"where they meet there is a square, wider than either")
	for mi: MeshInstance3D in holder.get_children():
		if mi == square:
			continue
		var arrays := mi.mesh.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in at.size():
			var top := at[i].y * 100.0
			if c[i].r > 0.5 and absf(at[i].x) < 0.025 and absf(at[i].z) < 0.025:
				crossed = minf(crossed, top)
			elif c[i].r > 0.5 and maxf(absf(at[i].x), absf(at[i].z)) > 0.1:
				stood = maxf(stood, top)
	_ok(holder.get_child_count() == 3 and stood > RoadStrips.OVER, "its kerbs stand over the road (%.2f cm)" % stood)
	_ok(crossed < 0.0 or is_inf(crossed), "...and go down where another road crosses (%.2f cm)" % crossed)
	holder.free()
	quit(0 if _fails == 0 else 1)
